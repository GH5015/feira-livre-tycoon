class_name Business
extends RefCounted
## Empresa/estabelecimento (TDD §18.1). Jogador e IA usam exatamente a mesma estrutura e as mesmas regras.

var id: String
var name: String
var owner: String = "ai"          ## "player" ou "ai"
var owner_name: String = ""
var market_id: String = "vila_esperanca"
var inventory := Inventory.new()
var ledger := Ledger.new()
var prices: Dictionary = {}       ## product_id -> centavos
var display: Array[String] = []   ## produtos expostos
var display_slots: int = 6
var reputation: float = 50.0      ## 0..100
var upgrades: Array[String] = []
var is_open: bool = true
var xepa: bool = false
var active: bool = true
var attraction_until: int = -1    ## pregão ativo até
var color: Color = Color("#2d7dd2")
var ai: Dictionary = {}           ## estratégia da IA (markup, foco, ...)
var stats: Dictionary = {"served": 0, "lost": 0, "sales": 0}
var day_stats: Dictionary = {"served": 0, "lost": 0, "sales": 0, "revenue": 0, "sold_units": {}, "sold_revenue": {}, "missed": {}}
var opened_day: int = 1
## Bens depreciáveis: id -> {name, cost, book, life} (centavos; vida útil em dias). O saldo da
## conta "equipamentos" é sempre a soma dos `book` (valor contábil).
var assets: Dictionary = {}
var payables: Array = []          ## contas a pagar: [{memo, amount, since_day}]
var fiado := false                ## vende fiado para quem não tem o dinheiro todo (GD-03)
var receivables: Array = []       ## fiado: [{name, profile_id, amount, day, due, risk}]
var auto_haggle: int = 0          ## GD-13: aceita sozinho pechincha até X% (0 = sempre pergunta)
var micro: Dictionary = {}        ## microcrédito: {principal, installment, next_due, late}


func cash() -> int:
	return ledger.balance("caixa")


func is_player() -> bool:
	return owner == "player"


func has_upgrade(upgrade_id: String) -> bool:
	return upgrades.has(upgrade_id)


func effective_slots() -> int:
	return display_slots + (3 if has_upgrade("expositor") else 0)


## Preço praticado agora (com desconto de xepa, se ativo).
func price_of(product_id: String, xepa_discount: float) -> int:
	var p := int(prices.get(product_id, 0))
	if xepa and p > 0:
		p = maxi(10, Money.round_to(int(p * (1.0 - xepa_discount)), 10))
	return p


## Ofertas visíveis ao público: produtos expostos, com preço e estoque na banca.
func offers(now: int, xepa_discount: float) -> Array:
	var out: Array = []
	if not active or not is_open:
		return out
	for pid in display:
		var q := inventory.qty(pid, "banca")
		var price := price_of(pid, xepa_discount)
		if q > 0 and price > 0:
			out.append({"product_id": pid, "price": price, "qty": q, "quality": inventory.next_quality(pid, "banca", now)})
	return out


func offer_for(product_id: String, now: int, xepa_discount: float) -> Dictionary:
	for o in offers(now, xepa_discount):
		if o["product_id"] == product_id:
			return o
	return {}


func reset_day_stats() -> void:
	day_stats = {"served": 0, "lost": 0, "sales": 0, "revenue": 0, "sold_units": {}, "sold_revenue": {}, "missed": {}}


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "owner": owner, "owner_name": owner_name, "market_id": market_id,
		"inventory": inventory.to_dict(), "ledger": ledger.to_dict(),
		"prices": prices.duplicate(), "display": Array(display), "display_slots": display_slots,
		"reputation": reputation, "upgrades": Array(upgrades), "is_open": is_open, "xepa": xepa,
		"active": active, "attraction_until": attraction_until, "color": color.to_html(),
		"ai": ai.duplicate(true), "stats": stats.duplicate(true), "day_stats": day_stats.duplicate(true),
		"opened_day": opened_day, "assets": assets.duplicate(true), "payables": payables.duplicate(true),
		"fiado": fiado, "auto_haggle": auto_haggle, "receivables": receivables.duplicate(true), "micro": micro.duplicate(),
	}


static func from_dict(d: Dictionary) -> Business:
	var b := Business.new()
	b.id = str(d["id"])
	b.name = str(d["name"])
	b.owner = str(d.get("owner", "ai"))
	b.owner_name = str(d.get("owner_name", ""))
	b.market_id = str(d.get("market_id", "vila_esperanca"))
	b.inventory = Inventory.from_dict(d.get("inventory", {}))
	b.ledger = Ledger.from_dict(d.get("ledger", {}))
	var pr: Dictionary = d.get("prices", {})
	for k in pr:
		b.prices[k] = int(pr[k])
	for pid in d.get("display", []):
		b.display.append(str(pid))
	b.display_slots = int(d.get("display_slots", 6))
	b.reputation = float(d.get("reputation", 50.0))
	for u in d.get("upgrades", []):
		b.upgrades.append(str(u))
	b.is_open = bool(d.get("is_open", true))
	b.xepa = bool(d.get("xepa", false))
	b.active = bool(d.get("active", true))
	b.attraction_until = int(d.get("attraction_until", -1))
	b.color = Color.html(str(d.get("color", "#2d7dd2")))
	b.ai = d.get("ai", {})
	b.stats = d.get("stats", b.stats)
	b.day_stats = d.get("day_stats", b.day_stats)
	b.opened_day = int(d.get("opened_day", 1))
	var a: Variant = d.get("assets", {})
	if a is Dictionary:
		for k in a:
			var row: Dictionary = a[k]
			b.assets[str(k)] = {"name": str(row.get("name", k)), "cost": int(row.get("cost", 0)), "book": int(row.get("book", 0)), "life": int(row.get("life", 120))}
	var pay: Variant = d.get("payables", [])
	if pay is Array:
		for p in pay:
			if p is Dictionary:
				b.payables.append({"memo": str(p.get("memo", "")), "amount": int(p.get("amount", 0)), "since_day": int(p.get("since_day", 1))})
	b.fiado = d.get("fiado", false) == true
	var ah: Variant = d.get("auto_haggle", 0)
	b.auto_haggle = clampi(int(ah), 0, 30) if (ah is int or ah is float) else 0
	var rec: Variant = d.get("receivables", [])
	if rec is Array:
		for r in rec:
			if r is Dictionary:
				b.receivables.append({"name": str(r.get("name", "")), "profile_id": str(r.get("profile_id", "")), "amount": int(r.get("amount", 0)),
					"day": int(r.get("day", 1)), "due": int(r.get("due", 1)), "risk": float(r.get("risk", 0.1))})
	var mc: Variant = d.get("micro", {})
	if mc is Dictionary and not (mc as Dictionary).is_empty():
		b.micro = {"principal": int(mc.get("principal", 0)), "installment": int(mc.get("installment", 0)), "next_due": int(mc.get("next_due", 1)), "late": int(mc.get("late", 0))}
	return b
