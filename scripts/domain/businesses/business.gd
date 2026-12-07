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
var day_stats: Dictionary = {"served": 0, "lost": 0, "sales": 0, "revenue": 0, "sold_units": {}}
var opened_day: int = 1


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
	day_stats = {"served": 0, "lost": 0, "sales": 0, "revenue": 0, "sold_units": {}}


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "owner": owner, "owner_name": owner_name, "market_id": market_id,
		"inventory": inventory.to_dict(), "ledger": ledger.to_dict(),
		"prices": prices.duplicate(), "display": Array(display), "display_slots": display_slots,
		"reputation": reputation, "upgrades": Array(upgrades), "is_open": is_open, "xepa": xepa,
		"active": active, "attraction_until": attraction_until, "color": color.to_html(),
		"ai": ai.duplicate(true), "stats": stats.duplicate(true), "day_stats": day_stats.duplicate(true),
		"opened_day": opened_day,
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
	return b
