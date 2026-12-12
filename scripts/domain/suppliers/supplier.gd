class_name Supplier
extends RefCounted
## Fornecedor (TDD §15). Tem capacidade, estoque, preço que responde à demanda e relacionamento com cada comprador.

var id: String
var name: String
var kind: String
var npc: String
var visitable: bool
var open_from: int
var open_to: int
var delivery_fee: int
var delivery_minutes: int
var reputation: float
var reliability: float
var description: String
## product_id -> {price_mult, quality, capacity, stock, price_index, sold_today, sold_yesterday}
var items: Dictionary = {}
var relationship: Dictionary = {}   ## business_id -> volume acumulado em centavos
var negotiated: Dictionary = {}     ## business_id -> {day, discount, tried}


static func from_dict(d: Dictionary) -> Supplier:
	var s := Supplier.new()
	s.id = str(d["id"])
	s.name = str(d["name"])
	s.kind = str(d.get("kind", ""))
	s.npc = str(d.get("npc", ""))
	s.visitable = bool(d.get("visitable", false))
	s.open_from = int(d.get("open_from", 240))
	s.open_to = int(d.get("open_to", 660))
	s.delivery_fee = int(d.get("delivery_fee", 2000))
	s.delivery_minutes = int(d.get("delivery_minutes", 120))
	s.reputation = float(d.get("reputation", 0.7))
	s.reliability = float(d.get("reliability", 0.9))
	s.description = str(d.get("description", ""))
	var it: Dictionary = d.get("items", {})
	for pid in it:
		var src: Dictionary = it[pid]
		var cap := int(src.get("capacity", 20))
		s.items[pid] = {
			"price_mult": float(src.get("price_mult", 0.55)),
			"quality": float(src.get("quality", 0.7)),
			"capacity": cap,
			"stock": int(src.get("stock", cap)),
			"price_index": float(src.get("price_index", 1.0)),
			"sold_today": int(src.get("sold_today", 0)),
			"sold_yesterday": int(src.get("sold_yesterday", 0)),
			"event_mult": float(src.get("event_mult", 1.0)),
		}
	var rel: Dictionary = d.get("relationship", {})
	for k in rel:
		s.relationship[k] = int(rel[k])
	s.negotiated = d.get("negotiated", {})
	return s


const ITEM_STATE := ["stock", "price_index", "sold_today", "sold_yesterday", "event_mult"]


## Só o que muda durante a campanha; o resto vem de res://data (TEC-08).
func to_state() -> Dictionary:
	var it := {}
	for pid in items:
		var row := {}
		for k in ITEM_STATE:
			row[k] = items[pid][k]
		it[pid] = row
	return {"items": it, "relationship": relationship.duplicate(), "negotiated": negotiated.duplicate(true)}


## Aplica o estado salvo sobre um fornecedor montado a partir dos dados do jogo.
## Produtos que deixaram de existir no fornecedor são ignorados; os novos começam do zero.
func apply_state(st: Dictionary) -> void:
	var it: Dictionary = st.get("items", {})
	for pid in it:
		if not items.has(pid):
			continue
		for k in ITEM_STATE:
			if (it[pid] as Dictionary).has(k):
				items[pid][k] = int(it[pid][k]) if items[pid][k] is int else float(it[pid][k])
		items[pid]["stock"] = clampi(int(items[pid]["stock"]), 0, int(items[pid]["capacity"]))
	for k in st.get("relationship", {}):
		relationship[str(k)] = int(st["relationship"][k])
	negotiated = (st.get("negotiated", {}) as Dictionary).duplicate(true)


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "kind": kind, "npc": npc, "visitable": visitable,
		"open_from": open_from, "open_to": open_to, "delivery_fee": delivery_fee,
		"delivery_minutes": delivery_minutes, "reputation": reputation, "reliability": reliability,
		"description": description, "items": items.duplicate(true),
		"relationship": relationship.duplicate(), "negotiated": negotiated.duplicate(true),
	}


func sells(product_id: String) -> bool:
	return items.has(product_id)


func is_open_at(minute_of_day: int) -> bool:
	return minute_of_day >= open_from and minute_of_day < open_to


## Desconto por relacionamento: até 6% conforme o volume comprado historicamente.
func relationship_discount(business_id: String) -> float:
	var vol := float(relationship.get(business_id, 0))
	return clampf(vol / 1000000.0 * 0.06, 0.0, 0.06)


func negotiated_discount(business_id: String, day: int) -> float:
	var n: Dictionary = negotiated.get(business_id, {})
	if int(n.get("day", -1)) == day:
		return float(n.get("discount", 0.0))
	return 0.0


## Preço da caixa (pack) para um comprador, em centavos.
func pack_price(product: ProductDef, month: int, business_id: String, day: int) -> int:
	var it: Dictionary = items[product.id]
	var unit := float(product.base_price) * float(it["price_mult"]) * float(it["price_index"]) * float(it["event_mult"]) * product.season_price_factor(month)
	unit *= (1.0 - relationship_discount(business_id) - negotiated_discount(business_id, day))
	return maxi(10, Money.round_to(int(round(unit * product.pack)), 10))


func unit_cost_hint(product: ProductDef, month: int, business_id: String, day: int) -> int:
	return pack_price(product, month, business_id, day) / maxi(product.pack, 1)


## Reposição diária: a pressão da demanda de ontem move o índice de preço (inflação emergente, não aleatória).
func daily_restock(catalog: ProductCatalog, month: int, rng: RandomNumberGenerator) -> void:
	for pid in items:
		var it: Dictionary = items[pid]
		var p := catalog.get_product(pid)
		if p == null:
			continue
		var cap := int(it["capacity"])
		var sold := int(it["sold_today"])
		var pressure := float(sold) / float(maxi(cap, 1))
		var idx := float(it["price_index"])
		if pressure > 0.7:
			idx *= 1.04
		elif pressure < 0.3:
			idx *= 0.985
		else:
			idx *= 1.0 + (pressure - 0.5) * 0.02
		idx = lerpf(idx, 1.0, 0.03)  # tendência de longo prazo ao preço de equilíbrio
		it["price_index"] = clampf(idx, 0.75, 1.6)
		var supply := p.season_supply_factor(month) * rng.randf_range(0.85, 1.15)
		var em := float(it["event_mult"])
		if em > 1.0:
			supply /= em  # quebra de safra: menos oferta
		it["stock"] = maxi(1, int(round(cap * supply)))
		it["sold_yesterday"] = sold
		it["sold_today"] = 0
