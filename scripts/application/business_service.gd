class_name BusinessService
extends RefCounted
## Ações administrativas/operacionais do jogador sobre a própria banca.
## A IA usa as mesmas regras por meio do CompetitorAI.


static func set_price(c: Campaign, business_id: String, product_id: String, price: int) -> Dictionary:
	var b := c.get_business(business_id)
	if b == null or price < 0 or price > 1000000:
		return {"ok": false, "reason": "Preço inválido."}
	b.prices[product_id] = price
	c.emit("STOCK_UPDATED", {"business_id": business_id})
	return {"ok": true}


static func toggle_display(c: Campaign, business_id: String, product_id: String) -> Dictionary:
	var b := c.get_business(business_id)
	if b.display.has(product_id):
		b.display.erase(product_id)
	else:
		if b.display.size() >= b.effective_slots():
			return {"ok": false, "reason": "A banca só tem %d espaços de exposição." % b.effective_slots()}
		b.display.append(product_id)
		if int(b.prices.get(product_id, 0)) <= 0:
			b.prices[product_id] = suggested_price(c, b, product_id)
	c.emit("STOCK_UPDATED", {"business_id": business_id})
	return {"ok": true}


## Preço sugerido: referência de mercado, nunca abaixo do custo + 15%.
## Preço sugerido (ECO-03). Sem histórico: 25% acima da referência (o freguês de feira aceita
## pagar acima do preço de mercado por frescor e atendimento). Com histórico recente, ajusta
## pelo resultado do último dia: esgotou → sobe; encalhou → desce.
static func suggested_price(c: Campaign, b: Business, product_id: String) -> int:
	var ref := c.reference_price(product_id)
	var cost := b.inventory.avg_cost(product_id)
	var p := float(ref) * 1.25
	var mem: Dictionary = (b.stats.get("price_memory", {}) as Dictionary).get(product_id, {})
	if not mem.is_empty() and int(mem.get("day", -99)) >= c.day() - 3 and int(mem.get("price", 0)) > 0:
		var sold := int(mem.get("sold", 0))
		var left := int(mem.get("left", 0))
		p = float(mem["price"])
		if sold > 0 and left == 0:
			p *= 1.08
		elif sold == 0:
			p *= 0.9
		elif left > sold:
			p *= 0.95
	p = clampf(p, float(cost) * 1.15, float(ref) * 2.2)
	return maxi(10, Money.round_to(int(p), 10))


## Guarda, no fechamento, como cada produto exposto foi vendido a que preço (base da sugestão).
static func remember_prices(c: Campaign, b: Business) -> void:
	var mem: Dictionary = b.stats.get("price_memory", {})
	var sold_units: Dictionary = b.day_stats.get("sold_units", {})
	for pid in b.display:
		var price := int(b.prices.get(pid, 0))
		if price <= 0:
			continue
		mem[pid] = {"price": price, "sold": int(sold_units.get(pid, 0)), "left": b.inventory.qty(pid, "banca"), "day": c.day()}
	b.stats["price_memory"] = mem


## Organiza o estoque: descarrega o carrinho na banca (exige estar na banca).
static func unload_cart(c: Campaign, business_id: String, product_id: String = "") -> int:
	var b := c.get_business(business_id)
	var moved := 0
	var pids: Array[String] = b.inventory.products_in("carrinho")
	for pid in pids:
		if product_id != "" and pid != product_id:
			continue
		moved += b.inventory.transfer(pid, b.inventory.qty(pid, "carrinho"), "carrinho", "banca", func() -> String: return c.new_id("lot"))
	# Sugere preço e expõe automaticamente o que couber, para não frustrar o jogador iniciante
	for pid in pids:
		if int(b.prices.get(pid, 0)) <= 0:
			b.prices[pid] = suggested_price(c, b, pid)
		if b.display.has(pid):
			continue
		if b.display.size() >= b.effective_slots():
			# Vitrine cheia: um produto esgotado na banca cede o lugar à mercadoria nova.
			for old in b.display:
				if b.inventory.qty(old, "banca") <= 0:
					b.display.erase(old)
					break
		if b.display.size() < b.effective_slots():
			b.display.append(pid)
	if moved > 0:
		c.emit("STOCK_UPDATED", {"business_id": business_id})
	return moved


static func buy_upgrade(c: Campaign, business_id: String, upgrade_id: String) -> Dictionary:
	var b := c.get_business(business_id)
	var up: Dictionary = {}
	for u in c.cfg("upgrades", []):
		if u["id"] == upgrade_id:
			up = u
	if up.is_empty():
		return {"ok": false, "reason": "Melhoria inexistente."}
	if b.has_upgrade(upgrade_id):
		return {"ok": false, "reason": "Você já tem essa melhoria."}
	var price := int(up["price"])
	if b.cash() < price:
		return {"ok": false, "reason": "Dinheiro insuficiente (%s)." % Money.fmt(price)}
	FinanceService.ensure_assets(c, b)   # antes do lançamento: reparte só o que já havia
	b.ledger.post(c.now, "Melhoria: %s" % up["name"], [
		{"account": "equipamentos", "debit": price},
		{"account": "caixa", "credit": price},
	], "investimento")
	b.upgrades.append(upgrade_id)
	FinanceService.add_asset(b, upgrade_id, str(up["name"]), price, int(c.cfg("upgrade_life_days", 120)))
	c.emit("STOCK_UPDATED", {"business_id": business_id})
	return {"ok": true}


## Compra a melhoria só se, depois dela, o caixa ficar acima da reserva (usado pela IA).
static func buy_upgrade_if_affordable(c: Campaign, business_id: String, upgrade_id: String, reserve: int) -> Dictionary:
	var b := c.get_business(business_id)
	for u in c.cfg("upgrades", []):
		if u["id"] == upgrade_id:
			if b.cash() - int(u["price"]) < reserve:
				return {"ok": false, "reason": "reserva"}
			var r := buy_upgrade(c, business_id, upgrade_id)
			r["name"] = u["name"]
			return r
	return {"ok": false, "reason": "inexistente"}


static func pay_debt(c: Campaign, business_id: String, amount: int) -> Dictionary:
	var b := c.get_business(business_id)
	var debt := b.ledger.balance("emprestimos")
	amount = mini(amount, debt)
	if amount <= 0:
		return {"ok": false, "reason": "Não há dívida a pagar."}
	if b.cash() < amount:
		return {"ok": false, "reason": "Caixa insuficiente."}
	b.ledger.post(c.now, "Amortização — Cooperativa de Crédito Feirense", [
		{"account": "emprestimos", "debit": amount},
		{"account": "caixa", "credit": amount},
	], "divida")
	FinanceService.note_debt_payment(c, amount)
	c.emit("MONEY_CHANGED", {"business_id": business_id})
	return {"ok": true, "paid": amount, "remaining": debt - amount}


static func hire(c: Campaign, business_id: String, employee_id: String) -> Dictionary:
	var e: Employee = c.employees.get(employee_id)
	if e == null or e.is_hired():
		return {"ok": false, "reason": "Candidato indisponível."}
	if c.hired_by(business_id).size() >= 2:
		return {"ok": false, "reason": "A banca comporta no máximo 2 ajudantes."}
	e.employer_id = business_id
	e.hired_day = c.day()
	e.present_today = true
	e.satisfaction = 0.7
	c.emit("EMPLOYEE_HIRED", {"business_id": business_id, "employee_id": employee_id, "name": e.name})
	return {"ok": true}


static func dismiss(c: Campaign, business_id: String, employee_id: String) -> Dictionary:
	var e: Employee = c.employees.get(employee_id)
	if e == null or e.employer_id != business_id:
		return {"ok": false, "reason": "Funcionário não pertence à banca."}
	e.employer_id = ""
	e.assignment = ""
	c.emit("EMPLOYEE_DISMISSED", {"business_id": business_id, "employee_id": employee_id, "name": e.name})
	return {"ok": true}


static func set_xepa(c: Campaign, business_id: String, on: bool) -> Dictionary:
	var b := c.get_business(business_id)
	if on and c.minute_of_day() < int(c.cfg("xepa_from", 720)):
		return {"ok": false, "reason": "A xepa só começa às %s." % Clock.hhmm(int(c.cfg("xepa_from", 720)))}
	b.xepa = on
	c.emit("STOCK_UPDATED", {"business_id": business_id})
	return {"ok": true}


## Pregão: o feirante grita as ofertas e atrai a freguesia por um tempo.
static func pregao(c: Campaign, business_id: String) -> Dictionary:
	var b := c.get_business(business_id)
	var cost := float(c.cfg("pregao_energy", 12))
	var last := int(c.flags.get("last_pregao", -9999))
	if c.now - last < int(c.cfg("pregao_cooldown", 45)):
		return {"ok": false, "reason": "Poupe a garganta! Espere mais %d min." % (int(c.cfg("pregao_cooldown", 45)) - (c.now - last))}
	if float(c.player["energy"]) < cost:
		return {"ok": false, "reason": "Sem energia para gritar."}
	c.player["energy"] = float(c.player["energy"]) - cost
	var dur := int(c.cfg("pregao_minutes", 30)) * (2 if b.has_upgrade("megafone") else 1)
	b.attraction_until = c.now + dur
	c.flags["last_pregao"] = c.now
	return {"ok": true, "minutes": dur}
