class_name ExpansionService
extends RefCounted
## Crescimento da banca (GD-01b):
##  · Kombi — transporte próprio: frete das compras sai por bem menos (só combustível) e é
##    o que permite levar mercadoria para uma segunda banca.
##  · Segunda banca — um ponto noutra feira do circuito, tocado por ajudantes. O jogador manda
##    mercadoria para lá; o resultado depende de preço, qualidade e de quem está atendendo.
##  · Contratos de fornecimento — entrega diária garantida com preço travado (mais barato),
##    mas é compromisso: sem caixa, a entrega vira conta a pagar com multa.
## Estado em b.stats["kombi"|"branch"|"contracts"] (serializado com a banca).

const KOMBI_PRICE := 250000
const KOMBI_LIFE := 360
const BRANCH_LICENSE := 60000


# ------------------------------------------------------------------ Kombi

static func has_kombi(b: Business) -> bool:
	return b != null and b.assets.has("kombi")


static func buy_kombi(c: Campaign, business_id: String) -> Dictionary:
	var b := c.get_business(business_id)
	if b == null or has_kombi(b):
		return {"ok": false, "reason": "Você já tem uma Kombi."}
	if b.cash() < KOMBI_PRICE:
		return {"ok": false, "reason": "Dinheiro insuficiente (%s)." % Money.fmt(KOMBI_PRICE)}
	FinanceService.ensure_assets(c, b)
	b.ledger.post(c.now, "Compra da Kombi (usada)", [
		{"account": "equipamentos", "debit": KOMBI_PRICE},
		{"account": "caixa", "credit": KOMBI_PRICE},
	], "kombi")
	FinanceService.add_asset(b, "kombi", "Kombi", KOMBI_PRICE, KOMBI_LIFE)
	c.emit("KOMBI_BOUGHT", {"business_id": b.id})
	return {"ok": true}


## Vende a Kombi pelo valor contábil com deságio (saída de emergência para quem ficou sem caixa).
## Sem Kombi, a segunda banca fecha: a mercadoria de lá volta para a principal.
static func sell_kombi(c: Campaign, business_id: String) -> Dictionary:
	var b := c.get_business(business_id)
	if b == null or not has_kombi(b):
		return {"ok": false, "reason": "Você não tem Kombi."}
	var a: Dictionary = b.assets["kombi"]
	var book := int(a.get("book", 0))
	var price := Money.round_to(int(book * float(c.cfg("resale_ratio", 0.6))), 10)
	var lines: Array = []
	if price > 0:
		lines.append({"account": "caixa", "debit": price})
	if book - price > 0:
		lines.append({"account": "baixas", "debit": book - price})
	if book > 0:
		lines.append({"account": "equipamentos", "credit": book})
	if not lines.is_empty():
		b.ledger.post(c.now, "Venda da Kombi", lines, "kombi")
	b.assets.erase("kombi")
	if not branch(b).is_empty():
		for pid in b.inventory.products_in("banca2"):
			b.inventory.transfer(pid, b.inventory.qty(pid, "banca2"), "banca2", "banca", func() -> String: return c.new_id("lot"))
		for e in branch_staff(c, b):
			e.assignment = ""
		b.stats.erase("branch")
	c.emit("STOCK_UPDATED", {"business_id": b.id})
	c.emit("MONEY_CHANGED", {"business_id": b.id})
	return {"ok": true, "price": price}


static func kombi_resale(c: Campaign, b: Business) -> int:
	if not has_kombi(b):
		return 0
	return Money.round_to(int(int(b.assets["kombi"].get("book", 0)) * float(c.cfg("resale_ratio", 0.6))), 10)


## Frete com Kombi própria: só o combustível (fração do frete do fornecedor).
static func freight_for(c: Campaign, b: Business, supplier_fee: int) -> int:
	if has_kombi(b):
		return Money.round_to(int(supplier_fee * float(c.cfg("kombi_freight_share", 0.35))), 10)
	return supplier_fee


# ------------------------------------------------------------------ segunda banca

static func branch(b: Business) -> Dictionary:
	return b.stats.get("branch", {})


static func open_branch(c: Campaign, business_id: String) -> Dictionary:
	var b := c.get_business(business_id)
	if b == null or not branch(b).is_empty():
		return {"ok": false, "reason": "A segunda banca já está aberta."}
	if not has_kombi(b):
		return {"ok": false, "reason": "Precisa de uma Kombi para levar mercadoria à segunda banca."}
	if b.cash() < BRANCH_LICENSE:
		return {"ok": false, "reason": "A licença do ponto custa %s." % Money.fmt(BRANCH_LICENSE)}
	b.ledger.post(c.now, "Licença do segundo ponto (prefeitura)", [
		{"account": "taxas", "debit": BRANCH_LICENSE},
		{"account": "caixa", "credit": BRANCH_LICENSE},
	], "banca2")
	b.stats["branch"] = {"opened_day": c.day(), "last": {}}
	c.emit("BRANCH_OPENED", {"business_id": b.id})
	return {"ok": true}


static func assign(c: Campaign, business_id: String, employee_id: String, to_branch: bool) -> Dictionary:
	var b := c.get_business(business_id)
	var e: Employee = c.employees.get(employee_id)
	if b == null or e == null or e.employer_id != business_id:
		return {"ok": false, "reason": "Funcionário não pertence à banca."}
	if to_branch and branch(b).is_empty():
		return {"ok": false, "reason": "Abra a segunda banca primeiro."}
	e.assignment = "banca2" if to_branch else ""
	return {"ok": true}


static func branch_staff(c: Campaign, b: Business) -> Array[Employee]:
	var out: Array[Employee] = []
	for e in c.hired_by(b.id):
		if e.assignment == "banca2":
			out.append(e)
	return out


## Manda mercadoria da banca principal para a segunda (ou de volta, com `back`).
static func send_stock(c: Campaign, business_id: String, product_id: String, qty: int, back: bool = false) -> Dictionary:
	var b := c.get_business(business_id)
	if b == null or branch(b).is_empty():
		return {"ok": false, "reason": "Sem segunda banca."}
	var from := "banca2" if back else "banca"
	var to := "banca" if back else "banca2"
	qty = mini(qty, b.inventory.qty(product_id, from))
	if qty <= 0:
		return {"ok": false, "reason": "Nada para mandar."}
	b.inventory.transfer(product_id, qty, from, to, func() -> String: return c.new_id("lot"))
	c.emit("STOCK_UPDATED", {"business_id": b.id})
	return {"ok": true, "qty": qty}


## Feira onde a segunda banca trabalha hoje: a próxima do circuito (nunca a do jogador).
static func branch_market(c: Campaign) -> Dictionary:
	var here := str(MarketCircuit.today(c)["id"])
	for m in MarketCircuit.all():
		if str(m["id"]) != here:
			return m
	return MarketCircuit.today(c)


## Um dia da segunda banca, simulado em agregado no fim da feira. Fregueses chegam conforme
## o movimento da feira e a velocidade da equipe; cada um decide pela mesma curva de preço
## dos fregueses visíveis (DemandModel.buy_probability).
static func run_branch_day(c: Campaign, b: Business) -> Dictionary:
	var br := branch(b)
	if br.is_empty():
		return {}
	var staff: Array[Employee] = []
	for e in branch_staff(c, b):
		if e.present_today:
			staff.append(e)
	var m := branch_market(c)
	var out := {"market": str(m["name"]), "customers": 0, "revenue": 0, "staff": staff.size()}
	if staff.is_empty():
		out["note"] = "ninguém da equipe veio: a segunda banca não abriu"
		br["last"] = out
		return out
	var rng := c.stream("banca2")
	var speed := 0.0
	var service := 0.0
	for e in staff:
		speed += 1.0 / e.service_factor()
		service += e.atendimento
	service /= staff.size()
	var n := int(round(float(c.cfg("branch_customers", 45)) * float(m.get("crowd", 1.0)) * minf(speed, 2.2) / 1.6 * float(c.weather.get("customer_mult", 1.0))))
	var vcut := MarketEffects.vertice_branch_cut(c)   # REF-06: o Vértice disputa a freguesia de lá
	if vcut > 0.0:
		n = int(round(n * (1.0 - vcut)))
	var mults: Dictionary = m.get("profiles", {})
	# ECO-07: cada freguês traz uma lista de compras, como na banca principal (antes levava um
	# único produto sorteado e a segunda banca dava prejuízo mesmo bem tocada). Só a fração da
	# freguesia que passa pela banca entra na conta (o resto compra dos concorrentes de lá).
	for i in range(n):
		if b.inventory.products_in("banca2").is_empty():
			break
		var prof := _pick_profile(c, mults, rng)
		var shopper := DemandModel.make_shopper(c, prof, rng)
		var bought_any := false
		for pid in shopper["list"]:
			var price := branch_price(c, b, pid)
			var have := b.inventory.qty(pid, "banca2")
			if price <= 0 or have <= 0 or price > DemandModel.budget_left(shopper):
				continue
			var p := c.catalog.get_product(pid)
			var quality := b.inventory.next_quality(pid, "banca2", c.now)
			if quality < float(shopper["qd"]) * 0.62:
				continue
			var wtp := DemandModel.willingness_to_pay(shopper, c.reference_price(pid), quality, 45.0 + 15.0 * service, 0.0)
			if rng.randf() >= DemandModel.buy_probability(float(price) / maxf(wtp, 1.0)):
				continue
			var base_qty := float(shopper["qty_mult"]) * (1.0 + rng.randf() * 0.8)
			var qty := clampi(int(round(base_qty * clampf(pow(wtp / float(price), p.elasticity), 0.5, 1.8))), 1, have)
			qty = mini(qty, DemandModel.budget_left(shopper) / price)
			if qty <= 0:
				continue
			var r := SaleService.sell(c, b.id, pid, qty, price, "", "banca2")
			if r.get("ok", false):
				shopper["spent"] = int(shopper["spent"]) + int(r["revenue"])
				out["revenue"] = int(out["revenue"]) + int(r["revenue"])
				out["gross"] = int(out.get("gross", 0)) + int(r["revenue"]) - int(r["cost"])
				bought_any = true
		if bought_any:
			out["customers"] = int(out["customers"]) + 1
	br["last"] = out
	b.stats["branch"] = br
	if b.is_player():
		c.emit("BRANCH_DAY", out)
	return out


## Preço na segunda banca: o da plaquinha da principal; produto sem preço definido (só mandado
## para a banca 2) sai pelo preço sugerido, em vez de ficar encalhado sem preço.
static func branch_price(c: Campaign, b: Business, product_id: String) -> int:
	var p := b.price_of(product_id, 0.0)
	return p if p > 0 else BusinessService.suggested_price(c, b, product_id)


static func _pick_profile(c: Campaign, mults: Dictionary, rng: RandomNumberGenerator) -> CustomerProfile:
	var total := 0.0
	for p in c.profiles:
		total += p.weight * float(mults.get(p.id, 1.0))
	var r := rng.randf() * total
	for p in c.profiles:
		r -= p.weight * float(mults.get(p.id, 1.0))
		if r <= 0.0:
			return p
	return c.profiles[0]


## Fechamento da segunda banca: taxa do ponto e combustível da Kombi.
static func branch_costs(c: Campaign, b: Business) -> void:
	if branch(b).is_empty():
		return
	var m := branch_market(c)
	var br := branch(b)
	var last: Dictionary = br.get("last", {})
	if int(last.get("staff", 0)) > 0:
		var fee := int(m.get("fee", 1500))
		var fuel := int(c.cfg("kombi_fuel_per_day", 800))
		FinanceService.charge(c, b, fee, "taxas", "Taxa do segundo ponto (%s)" % m["name"], "banca2")
		FinanceService.charge(c, b, fuel, "fretes", "Combustível da Kombi", "kombi")
		# ECO-07: resultado do dia da banca 2 visível ao jogador (venda − custo da mercadoria −
		# taxa − combustível − salário de quem trabalhou lá).
		var wages := 0
		for e in branch_staff(c, b):
			wages += e.salary
		last["costs"] = fee + fuel + wages
		last["result"] = int(last.get("gross", 0)) - fee - fuel - wages
		if b.is_player():
			# GD-11: sequência de dias de trabalho com resultado positivo na banca 2
			var streak := int(c.flags.get("branch_streak", 0)) + 1 if int(last["result"]) > 0 else 0
			c.flags["branch_streak"] = streak
			c.flags["branch_streak_best"] = maxi(streak, int(c.flags.get("branch_streak_best", 0)))
		br["last"] = last
		b.stats["branch"] = br


# ------------------------------------------------------------------ contratos

static func contracts(b: Business) -> Array:
	return b.stats.get("contracts", [])


## Contrato de fornecimento: `packs` caixas por dia durante `days` dias, preço travado com desconto.
static func sign_contract(c: Campaign, business_id: String, supplier_id: String, product_id: String, packs: int, days: int = 14) -> Dictionary:
	var b := c.get_business(business_id)
	var s := c.get_supplier(supplier_id)
	var p := c.catalog.get_product(product_id)
	if b == null or s == null or p == null or not s.sells(product_id) or packs <= 0 or packs > 5:
		return {"ok": false, "reason": "Contrato inválido."}
	for k in contracts(b):
		if str(k["supplier_id"]) == supplier_id and str(k["product_id"]) == product_id:
			return {"ok": false, "reason": "Já existe contrato para esse produto com esse fornecedor."}
	var price := Money.round_to(int(s.pack_price(p, c.month(), b.id, c.day()) * (1.0 - float(c.cfg("contract_discount", 0.1)))), 10)
	var list := contracts(b).duplicate(true)
	list.append({"supplier_id": supplier_id, "product_id": product_id, "packs": packs, "pack_price": price, "until": c.day() + days})
	b.stats["contracts"] = list
	return {"ok": true, "pack_price": price}


## Romper antes do prazo: multa de dois dias de entrega.
static func cancel_contract(c: Campaign, business_id: String, index: int) -> Dictionary:
	var b := c.get_business(business_id)
	var list := contracts(b).duplicate(true) if b else []
	if index < 0 or index >= list.size():
		return {"ok": false, "reason": "Contrato inexistente."}
	var k: Dictionary = list[index]
	var fee := int(k["pack_price"]) * int(k["packs"]) * 2
	FinanceService.charge(c, b, fee, "juros", "Multa por romper contrato com %s" % c.get_supplier(str(k["supplier_id"])).name, "contrato")
	list.remove_at(index)
	b.stats["contracts"] = list
	return {"ok": true, "fee": fee}


## Entregas da manhã. O que o caixa não cobre vira conta a pagar (com multa).
static func deliver_contracts(c: Campaign, b: Business) -> void:
	var keep: Array = []
	for k in contracts(b):
		if c.day() > int(k["until"]):
			if b.is_player():
				c.flags["contracts_completed"] = int(c.flags.get("contracts_completed", 0)) + 1
			continue
		keep.append(k)
		var s := c.get_supplier(str(k["supplier_id"]))
		var p := c.catalog.get_product(str(k["product_id"]))
		if s == null or p == null:
			continue
		var goods := int(k["pack_price"]) * int(k["packs"])
		var quality: float = float((s.items.get(p.id, {}) as Dictionary).get("quality", p.base_quality))
		var lot := InventoryLot.create(c.new_id("lot"), p.id, p.pack * int(k["packs"]), s.id, c.now, int(p.shelf_life_minutes * PurchaseService.shelf_modifier(c, b, p)), quality, "transito")
		lot.arrives_at = c.now + 60
		b.inventory.add_lot(lot, goods)
		FinanceService.charge(c, b, goods, "estoque", "Contrato: %d cx %s — %s" % [int(k["packs"]), p.name, s.name], "contrato")
		s.relationship[b.id] = int(s.relationship.get(b.id, 0)) + goods
	b.stats["contracts"] = keep


# ------------------------------------------------------------------ propaganda (ECO-01)

const ADS := {
	"radio": {"name": "Anúncio na rádio comunitária", "price": 10000, "days": 3, "crowd": 0.15, "pull": 0.2},
	"panfleto": {"name": "Panfletos no bairro", "price": 6000, "days": 0, "reputation": 1.5},
}


static func advertise(c: Campaign, business_id: String, kind: String) -> Dictionary:
	var b := c.get_business(business_id)
	var ad: Dictionary = ADS.get(kind, {})
	if b == null or ad.is_empty():
		return {"ok": false, "reason": "Propaganda inválida."}
	if b.cash() < int(ad["price"]):
		return {"ok": false, "reason": "Dinheiro insuficiente (%s)." % Money.fmt(int(ad["price"]))}
	if kind == "panfleto" and int(b.stats.get("flyer_day", -1)) == c.day():
		return {"ok": false, "reason": "Já distribuiu panfletos hoje."}
	if kind == "radio" and ad_active(c, b):
		return {"ok": false, "reason": "O anúncio ainda está no ar."}
	b.ledger.post(c.now, str(ad["name"]), [
		{"account": "marketing", "debit": int(ad["price"])},
		{"account": "caixa", "credit": int(ad["price"])},
	], "propaganda")
	if kind == "radio":
		b.stats["ad_until_day"] = c.day() + int(ad["days"])
	else:
		b.stats["flyer_day"] = c.day()
		b.reputation = clampf(b.reputation + float(ad["reputation"]), 0.0, 100.0)
	return {"ok": true}


## Anúncio no ar: vale do dia seguinte à contratação até `ad_until_day`.
static func ad_active(c: Campaign, b: Business) -> bool:
	return b != null and int(b.stats.get("ad_until_day", -1)) >= c.day() and int(b.stats.get("ad_until_day", -1)) - c.day() < int(ADS["radio"]["days"])
