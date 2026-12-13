class_name CreditService
extends RefCounted
## Crédito na feira (GD-03): duas decisões com risco.
##  · Fiado — vender para o freguês que não tem o dinheiro todo. Ganha venda e fidelidade;
##    arrisca o calote. O freguês paga em até uma semana; quem não paga vira despesa.
##  · Microcrédito da Cooperativa da Vila — dinheiro rápido com juros menores que os do
##    empréstimo da Cida, mas com parcela semanal obrigatória; atrasar gera multa.

const MICRO_OPTIONS := [50000, 100000, 200000]


# ------------------------------------------------------------------ fiado

## Quanto da compra pode ir para o caderninho. Zero se a banca não vende fiado ou se já
## está no limite.
static func credit_room(c: Campaign, b: Business, shopper: Dictionary) -> int:
	if b == null or not b.is_player() or not b.fiado:
		return 0
	var name := str(shopper.get("name", ""))
	for r in b.receivables:
		if str(r["name"]) == name and name != "":
			return 0   # já deve: não leva mais fiado
	var limit := int(c.cfg("fiado_limit", 40000))
	return clampi(limit - b.ledger.balance("fiado"), 0, int(c.cfg("fiado_max_sale", 2500)))


## Registra a parte fiada de uma venda já lançada (a venda entrou no caixa; o fiado tira de lá).
static func register_fiado(c: Campaign, b: Business, shopper: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var rng := c.stream("fiado")
	var profile_risk := float(c.cfg("fiado_risk", 0.12))
	var risk := clampf(profile_risk + rng.randf_range(-0.08, 0.12), 0.02, 0.4)
	b.ledger.post(c.now, "Fiado: %s" % shopper.get("name", "freguês"), [
		{"account": "fiado", "debit": amount},
		{"account": "caixa", "credit": amount},
	], "fiado")
	b.receivables.append({"name": str(shopper.get("name", "")), "profile_id": str(shopper.get("profile_id", "")),
		"amount": amount, "day": c.day(), "due": c.day() + int(c.cfg("fiado_days", 7)), "risk": risk})
	# Quem leva fiado fica grato: volta mais.
	var pid := str(shopper.get("profile_id", ""))
	if c.loyalty.has(pid):
		var l: Dictionary = c.loyalty[pid]
		l[b.id] = clampf(float(l.get(b.id, 0.0)) + 0.02, -0.5, 1.0)


## Fechamento: fregueses pagam o caderninho (alguns antes do prazo); vencido há 3 dias sem
## pagar vira calote.
static func collect(c: Campaign, b: Business) -> Dictionary:
	var rng := c.stream("fiado")
	var got := 0
	var lost := 0
	for r in b.receivables.duplicate():
		var amt := int(r["amount"])
		var pays := false
		var defaults := false
		if c.day() >= int(r["due"]) + 3:
			defaults = true
		elif c.day() >= int(r["due"]):
			pays = rng.randf() > float(r["risk"]) * 1.5
		else:
			pays = rng.randf() < 0.18
		if pays:
			b.ledger.post(c.now, "Recebido do fiado: %s" % r["name"], [
				{"account": "caixa", "debit": amt},
				{"account": "fiado", "credit": amt},
			], "fiado")
			got += amt
			b.receivables.erase(r)
		elif defaults:
			b.ledger.post(c.now, "Calote do fiado: %s" % r["name"], [
				{"account": "calote", "debit": amt},
				{"account": "fiado", "credit": amt},
			], "fiado")
			lost += amt
			b.receivables.erase(r)
	if b.is_player() and got > 0:
		c.flags["fiado_received"] = int(c.flags.get("fiado_received", 0)) + got
	if b.is_player() and (got > 0 or lost > 0):
		c.emit("FIADO_SETTLED", {"business_id": b.id, "received": got, "lost": lost})
	return {"received": got, "lost": lost}


static func receivables_total(b: Business) -> int:
	var t := 0
	for r in b.receivables:
		t += int(r["amount"])
	return t


# ------------------------------------------------------------------ microcrédito

static func take_micro(c: Campaign, business_id: String, amount: int) -> Dictionary:
	var b := c.get_business(business_id)
	if b == null or not MICRO_OPTIONS.has(amount):
		return {"ok": false, "reason": "Valor inválido."}
	if b.ledger.balance("microcredito") > 0:
		return {"ok": false, "reason": "Quite o microcrédito atual antes de pedir outro."}
	if b.reputation < float(c.cfg("micro_min_reputation", 40)):
		return {"ok": false, "reason": "A cooperativa só empresta para banca com boa reputação (mín. %d)." % int(c.cfg("micro_min_reputation", 40))}
	var weeks := 4
	var rate := float(c.cfg("micro_daily_rate", 0.002))
	var installment := Money.round_to(int(ceil(amount * (1.0 + rate * 7.0 * weeks) / weeks)), 10)
	b.ledger.post(c.now, "Microcrédito da Cooperativa da Vila", [
		{"account": "caixa", "debit": amount},
		{"account": "microcredito", "credit": amount},
	], "micro")
	b.micro = {"principal": amount, "installment": installment, "next_due": c.day() + 7, "late": 0}
	c.emit("MICROCREDIT_TAKEN", {"business_id": b.id, "amount": amount, "installment": installment})
	return {"ok": true, "installment": installment}


static func pay_micro(c: Campaign, business_id: String, amount: int) -> Dictionary:
	var b := c.get_business(business_id)
	if b == null:
		return {"ok": false, "reason": "Banca inválida."}
	amount = mini(amount, b.ledger.balance("microcredito"))
	if amount <= 0 or b.cash() < amount:
		return {"ok": false, "reason": "Nada a pagar ou caixa insuficiente."}
	b.ledger.post(c.now, "Amortização do microcrédito", [
		{"account": "microcredito", "debit": amount},
		{"account": "caixa", "credit": amount},
	], "micro")
	if b.ledger.balance("microcredito") <= 0:
		b.micro = {}
	return {"ok": true}


## Fechamento: juros do dia e, no vencimento, a parcela semanal (o que faltar vira conta a pagar com multa).
static func micro_day(c: Campaign, b: Business) -> void:
	var bal := b.ledger.balance("microcredito")
	if bal <= 0:
		b.micro = {}
		return
	var j := int(round(bal * float(c.cfg("micro_daily_rate", 0.002))))
	if j > 0:
		b.ledger.post(c.now, "Juros do microcrédito", [
			{"account": "juros", "debit": j},
			{"account": "microcredito", "credit": j},
		], "micro")
	if b.micro.is_empty() or c.day() < int(b.micro.get("next_due", 0)):
		return
	var due := mini(int(b.micro["installment"]), b.ledger.balance("microcredito"))
	var r := FinanceService.charge(c, b, due, "microcredito", "Parcela do microcrédito", "micro")
	if int(r["deferred"]) > 0:
		b.micro["late"] = int(b.micro.get("late", 0)) + 1
		b.reputation = maxf(0.0, b.reputation - 1.0)
	b.micro["next_due"] = c.day() + 7
	if b.ledger.balance("microcredito") <= 0:
		b.micro = {}


# ------------------------------------------------------------------ aplicação (ECO-01)

static func deposit(c: Campaign, business_id: String, amount: int) -> Dictionary:
	var b := c.get_business(business_id)
	if b == null or amount <= 0 or b.cash() < amount:
		return {"ok": false, "reason": "Caixa insuficiente."}
	b.ledger.post(c.now, "Aplicação na cooperativa", [
		{"account": "aplicacao", "debit": amount},
		{"account": "caixa", "credit": amount},
	], "aplicacao")
	return {"ok": true}


static func withdraw(c: Campaign, business_id: String, amount: int) -> Dictionary:
	var b := c.get_business(business_id)
	amount = mini(amount, b.ledger.balance("aplicacao") if b else 0)
	if amount <= 0:
		return {"ok": false, "reason": "Nada aplicado."}
	b.ledger.post(c.now, "Resgate da aplicação", [
		{"account": "caixa", "debit": amount},
		{"account": "aplicacao", "credit": amount},
	], "aplicacao")
	return {"ok": true}


static func savings_day(c: Campaign, b: Business) -> void:
	var y := int(floor(b.ledger.balance("aplicacao") * float(c.cfg("savings_daily_rate", 0.0005))))
	if y > 0:
		b.ledger.post(c.now, "Rendimento da aplicação", [
			{"account": "aplicacao", "debit": y},
			{"account": "rendimentos", "credit": y},
		], "aplicacao")
