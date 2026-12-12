class_name FinanceService
extends RefCounted
## Custos financeiros e patrimoniais (ECO-04, ECO-05):
## - juros diários sobre empréstimos (capitalizados no saldo devedor);
## - parcela mínima periódica da dívida, debitada no fechamento;
## - depreciação linear dos equipamentos e revenda de melhorias com deságio;
## - despesas obrigatórias que o caixa não cobre viram "contas a pagar", com multa,
##   e são quitadas automaticamente assim que houver dinheiro. Nenhuma despesa some.


# ------------------------------------------------------------ bens (depreciação e revenda)

## Registra um bem depreciável já lançado em "equipamentos".
static func add_asset(b: Business, asset_id: String, name: String, cost: int, life_days: int) -> void:
	b.assets[asset_id] = {"name": name, "cost": cost, "book": cost, "life": maxi(life_days, 1)}


## Saves antigos não tinham a lista de bens: reparte o saldo de equipamentos entre as
## melhorias (pelo preço) e a estrutura da banca (o resto).
static func ensure_assets(c: Campaign, b: Business) -> void:
	if not b.assets.is_empty():
		return
	var left := b.ledger.balance("equipamentos")
	for u in c.cfg("upgrades", []):
		if b.has_upgrade(str(u["id"])) and left > 0:
			var v := mini(int(u["price"]), left)
			b.assets[str(u["id"])] = {"name": str(u["name"]), "cost": int(u["price"]), "book": v, "life": int(c.cfg("upgrade_life_days", 120))}
			left -= v
	if left > 0:
		b.assets["estrutura"] = {"name": "Estrutura da banca", "cost": left, "book": left, "life": int(c.cfg("structure_life_days", 360))}


## Depreciação linear do dia, de todos os bens com valor contábil.
static func depreciate(c: Campaign, b: Business) -> int:
	ensure_assets(c, b)
	var total := 0
	for k in b.assets:
		var a: Dictionary = b.assets[k]
		var dep := mini(int(a["book"]), maxi(1, int(round(float(a["cost"]) / float(a["life"])))))
		if dep <= 0:
			continue
		a["book"] = int(a["book"]) - dep
		total += dep
	if total > 0:
		b.ledger.post(c.now, "Depreciação dos equipamentos", [
			{"account": "depreciacao", "debit": total},
			{"account": "equipamentos", "credit": total},
		], "depreciacao")
	return total


## Quanto a revenda de uma melhoria renderia agora.
static func resale_value(c: Campaign, b: Business, upgrade_id: String) -> int:
	ensure_assets(c, b)
	var a: Dictionary = b.assets.get(upgrade_id, {})
	if a.is_empty():
		return 0
	return Money.round_to(int(int(a["book"]) * float(c.cfg("resale_ratio", 0.6))), 10)


## Vende uma melhoria pelo valor contábil com deságio; a diferença vira perda na DRE.
static func sell_upgrade(c: Campaign, business_id: String, upgrade_id: String) -> Dictionary:
	var b := c.get_business(business_id)
	if b == null or not b.has_upgrade(upgrade_id):
		return {"ok": false, "reason": "Você não tem essa melhoria."}
	ensure_assets(c, b)
	var a: Dictionary = b.assets.get(upgrade_id, {})
	var book := int(a.get("book", 0))
	var price := resale_value(c, b, upgrade_id)
	var lines: Array = []
	if price > 0:
		lines.append({"account": "caixa", "debit": price})
	if book - price > 0:
		lines.append({"account": "baixas", "debit": book - price})
	if book > 0:
		lines.append({"account": "equipamentos", "credit": book})
	if not lines.is_empty():
		b.ledger.post(c.now, "Venda de equipamento: %s" % a.get("name", upgrade_id), lines, "investimento")
	b.assets.erase(upgrade_id)
	b.upgrades.erase(upgrade_id)
	c.emit("STOCK_UPDATED", {"business_id": business_id})
	c.emit("MONEY_CHANGED", {"business_id": business_id})
	return {"ok": true, "price": price}


# ------------------------------------------------------------ empréstimo

static func daily_rate(c: Campaign) -> float:
	return float(c.cfg("loan_daily_rate", 0.004))


## Juros do dia sobre o saldo devedor, somados à dívida.
static func accrue_interest(c: Campaign, b: Business) -> int:
	var debt := b.ledger.balance("emprestimos")
	if debt <= 0:
		return 0
	var j := int(round(debt * daily_rate(c)))
	if j <= 0:
		return 0
	b.ledger.post(c.now, "Juros do empréstimo (%.1f%% ao dia)" % (daily_rate(c) * 100.0), [
		{"account": "juros", "debit": j},
		{"account": "emprestimos", "credit": j},
	], "juros")
	return j


## Parcela mínima: a cada N dias, o que faltar para a parcela é debitado no fechamento.
## Retorna {due, charged, deferred} (0s fora de dia de vencimento).
static func installment(c: Campaign, b: Business, day: int) -> Dictionary:
	var every := int(c.cfg("loan_installment_every", 5))
	var debt := b.ledger.balance("emprestimos")
	var out := {"due": 0, "charged": 0, "deferred": 0}
	if not b.is_player() or every <= 0 or day % every != 0 or debt <= 0:
		return out
	var minimum := mini(int(c.cfg("loan_installment", 30000)), debt)
	var paid_window := int(c.flags.get("loan_paid_window", 0))
	c.flags["loan_paid_window"] = 0
	var due := maxi(0, minimum - paid_window)
	out["due"] = due
	if due <= 0:
		return out
	var paid := mini(due, maxi(b.cash(), 0))
	if paid > 0:
		b.ledger.post(c.now, "Parcela mínima da Cooperativa", [
			{"account": "emprestimos", "debit": paid},
			{"account": "caixa", "credit": paid},
		], "divida")
	var short := due - paid
	if short > 0:
		# O que faltou continua devido, com multa somada ao saldo do empréstimo.
		var fine := maxi(1, int(round(short * float(c.cfg("late_fee", 0.02)))))
		b.ledger.post(c.now, "Multa por parcela em atraso", [
			{"account": "juros", "debit": fine},
			{"account": "emprestimos", "credit": fine},
		], "juros")
		c.flags["loan_late"] = int(c.flags.get("loan_late", 0)) + 1
		c.emit("PAYABLE_CREATED", {"business_id": b.id, "memo": "Parcela mínima da Cooperativa", "amount": short + fine})
	out["charged"] = paid
	out["deferred"] = short
	return out


## Registra pagamento voluntário (conta para a parcela da janela atual).
static func note_debt_payment(c: Campaign, amount: int) -> void:
	c.flags["loan_paid_window"] = int(c.flags.get("loan_paid_window", 0)) + amount


# ------------------------------------------------------------ contas a pagar

## Cobra uma despesa obrigatória. O que o caixa não cobre vira conta a pagar com multa.
## `debit_account`: conta debitada (despesa, ou "emprestimos" para amortização).
static func charge(c: Campaign, b: Business, amount: int, debit_account: String, memo: String, tag: String) -> Dictionary:
	if amount <= 0:
		return {"paid": 0, "deferred": 0}
	var paid := mini(amount, maxi(b.cash(), 0))
	var deferred := amount - paid
	if paid > 0:
		b.ledger.post(c.now, memo, [
			{"account": debit_account, "debit": paid},
			{"account": "caixa", "credit": paid},
		], tag)
	if deferred > 0:
		var fine := maxi(1, int(round(deferred * float(c.cfg("late_fee", 0.02)))))
		b.ledger.post(c.now, "%s — em aberto (multa de %s)" % [memo, Money.fmt(fine)], [
			{"account": debit_account, "debit": deferred},
			{"account": "juros", "debit": fine},
			{"account": "contas_pagar", "credit": deferred + fine},
		], tag)
		b.payables.append({"memo": memo, "amount": deferred + fine, "since_day": c.day()})
		if b.is_player():
			c.emit("PAYABLE_CREATED", {"business_id": b.id, "memo": memo, "amount": deferred + fine})
	return {"paid": paid, "deferred": deferred}


## Quita contas a pagar, das mais antigas para as mais novas, com o caixa disponível.
static func settle_payables(c: Campaign, b: Business) -> int:
	var total := 0
	while not b.payables.is_empty() and b.cash() > 0:
		var p: Dictionary = b.payables[0]
		var amt := mini(int(p["amount"]), b.cash())
		b.ledger.post(c.now, "Pagamento de conta em aberto: %s" % p["memo"], [
			{"account": "contas_pagar", "debit": amt},
			{"account": "caixa", "credit": amt},
		], "contas")
		p["amount"] = int(p["amount"]) - amt
		total += amt
		if int(p["amount"]) <= 0:
			b.payables.pop_front()
	return total


static func payables_total(b: Business) -> int:
	var t := 0
	for p in b.payables:
		t += int(p["amount"])
	return t
