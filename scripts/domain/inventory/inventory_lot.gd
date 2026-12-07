class_name InventoryLot
extends RefCounted
## Lote de mercadoria (TDD §10). Locais: "carrinho", "banca", "transito".

var id: String
var product_id: String
var qty: int
var supplier_id: String
var acquired_at: int
var expires_at: int
var base_quality: float
var location: String
var arrives_at: int = -1


static func create(lot_id: String, product_id_value: String, quantity: int, supplier: String, now: int, shelf_minutes: int, quality_value: float, loc: String) -> InventoryLot:
	var l := InventoryLot.new()
	l.id = lot_id
	l.product_id = product_id_value
	l.qty = quantity
	l.supplier_id = supplier
	l.acquired_at = now
	l.expires_at = now + maxi(shelf_minutes, 60)
	l.base_quality = quality_value
	l.location = loc
	return l


func shelf_span() -> int:
	return maxi(expires_at - acquired_at, 1)


## Frescor 1.0 (recém-chegado) → 0.0 (vencendo).
func freshness(now: int) -> float:
	return clampf(float(expires_at - now) / float(shelf_span()), 0.0, 1.0)


## Qualidade percebida cai com a perda de frescor.
func quality(now: int) -> float:
	return clampf(base_quality * (0.45 + 0.55 * sqrt(freshness(now))), 0.0, 1.0)


func is_expired(now: int) -> bool:
	return now >= expires_at


func to_dict() -> Dictionary:
	return {
		"id": id, "product_id": product_id, "qty": qty, "supplier_id": supplier_id,
		"acquired_at": acquired_at, "expires_at": expires_at, "base_quality": base_quality,
		"location": location, "arrives_at": arrives_at,
	}


static func from_dict(d: Dictionary) -> InventoryLot:
	var l := InventoryLot.new()
	l.id = str(d["id"])
	l.product_id = str(d["product_id"])
	l.qty = int(d["qty"])
	l.supplier_id = str(d.get("supplier_id", ""))
	l.acquired_at = int(d["acquired_at"])
	l.expires_at = int(d["expires_at"])
	l.base_quality = float(d["base_quality"])
	l.location = str(d["location"])
	l.arrives_at = int(d.get("arrives_at", -1))
	return l
