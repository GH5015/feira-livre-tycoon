class_name Inventory
extends RefCounted
## Estoque por lotes com custo médio ponderado (TDD §10).
## O custo total de cada produto é mantido em centavos inteiros, de forma que
## a soma das baixas sempre fecha com o valor contábil do estoque.
## A baixa física prioriza o lote que vence primeiro (FEFO).

var lots: Array[InventoryLot] = []
var cost_totals: Dictionary = {}   ## product_id -> int (centavos)


func add_lot(lot: InventoryLot, total_cost: int) -> void:
	assert(lot.qty > 0)
	lots.append(lot)
	cost_totals[lot.product_id] = int(cost_totals.get(lot.product_id, 0)) + total_cost


func total_qty(product_id: String) -> int:
	var t := 0
	for l in lots:
		if l.product_id == product_id:
			t += l.qty
	return t


func qty(product_id: String, location: String) -> int:
	var t := 0
	for l in lots:
		if l.product_id == product_id and l.location == location:
			t += l.qty
	return t


func products_in(location: String) -> Array[String]:
	var out: Array[String] = []
	for l in lots:
		if l.location == location and l.qty > 0 and not out.has(l.product_id):
			out.append(l.product_id)
	return out


func all_products() -> Array[String]:
	var out: Array[String] = []
	for l in lots:
		if l.qty > 0 and not out.has(l.product_id):
			out.append(l.product_id)
	return out


func avg_cost(product_id: String) -> int:
	var q := total_qty(product_id)
	if q <= 0:
		return 0
	return int(round(float(cost_totals.get(product_id, 0)) / float(q)))


func total_value() -> int:
	var t := 0
	for k in cost_totals:
		t += int(cost_totals[k])
	return t


func _cost_for(product_id: String, q: int) -> int:
	var tq := total_qty(product_id)
	var total := int(cost_totals.get(product_id, 0))
	if q >= tq:
		return total
	return int(round(float(total) * float(q) / float(tq)))


func _sorted_lots(product_id: String, location: String) -> Array[InventoryLot]:
	var c: Array[InventoryLot] = []
	for l in lots:
		if l.product_id == product_id and l.location == location and l.qty > 0:
			c.append(l)
	c.sort_custom(func(a: InventoryLot, b: InventoryLot) -> bool: return a.expires_at < b.expires_at)
	return c


## Qualidade do próximo lote a sair (o freguês recebe o mais antigo).
func next_quality(product_id: String, location: String, now: int) -> float:
	var c := _sorted_lots(product_id, location)
	if c.is_empty():
		return 0.0
	return c[0].quality(now)


func next_expiry(product_id: String, location: String) -> int:
	var c := _sorted_lots(product_id, location)
	if c.is_empty():
		return -1
	return c[0].expires_at


## Baixa de estoque. Retorna {ok, cost, avg_quality}. Não altera nada se faltar estoque.
func remove(product_id: String, q: int, location: String, now: int) -> Dictionary:
	if q <= 0 or qty(product_id, location) < q:
		return {"ok": false, "reason": "estoque insuficiente"}
	var cost := _cost_for(product_id, q)
	var remaining := q
	var quality_sum := 0.0
	for l in _sorted_lots(product_id, location):
		var take: int = mini(remaining, l.qty)
		quality_sum += l.quality(now) * take
		l.qty -= take
		remaining -= take
		if remaining == 0:
			break
	cost_totals[product_id] = int(cost_totals.get(product_id, 0)) - cost
	_cleanup()
	return {"ok": true, "cost": cost, "avg_quality": quality_sum / float(q)}


## Transferência física entre locais da mesma empresa (custo inalterado).
func transfer(product_id: String, q: int, from_loc: String, to_loc: String, lot_id_factory: Callable) -> int:
	var moved := 0
	for l in _sorted_lots(product_id, from_loc):
		if moved >= q:
			break
		var take: int = mini(q - moved, l.qty)
		if take == l.qty:
			l.location = to_loc
		else:
			l.qty -= take
			var nl := InventoryLot.create(lot_id_factory.call(), l.product_id, take, l.supplier_id, l.acquired_at, 0, l.base_quality, to_loc)
			nl.expires_at = l.expires_at
			lots.append(nl)
		moved += take
	_merge_same()
	return moved


## Remove lotes vencidos e devolve as perdas [{product_id, qty, cost}].
func expire(now: int) -> Array:
	var losses: Array = []
	var expired: Array[InventoryLot] = []
	for l in lots:
		if l.location != "transito" and l.qty > 0 and l.is_expired(now):
			expired.append(l)
	for l in expired:
		var cost := _cost_for(l.product_id, l.qty)
		cost_totals[l.product_id] = int(cost_totals.get(l.product_id, 0)) - cost
		losses.append({"product_id": l.product_id, "qty": l.qty, "cost": cost, "location": l.location})
		l.qty = 0
	_cleanup()
	return losses


## Entregas de frete que chegaram vão para a banca. Retorna lotes recebidos.
func arrive(now: int) -> Array[InventoryLot]:
	var arrived: Array[InventoryLot] = []
	for l in lots:
		if l.location == "transito" and l.arrives_at >= 0 and now >= l.arrives_at:
			l.location = "banca"
			arrived.append(l)
	return arrived


func weight_in(location: String, catalog: ProductCatalog) -> float:
	var w := 0.0
	for l in lots:
		if l.location == location:
			var p := catalog.get_product(l.product_id)
			if p:
				w += p.weight * l.qty
	return w


func _cleanup() -> void:
	var kept: Array[InventoryLot] = []
	for l in lots:
		if l.qty > 0:
			kept.append(l)
	lots = kept
	for k in cost_totals.keys():
		if total_qty(k) == 0:
			# Resíduo de arredondamento não pode ficar órfão: com estoque zerado, o custo também zera.
			cost_totals.erase(k)


## Junta frações de um mesmo lote que voltaram ao mesmo local (mantém a lista enxuta).
func _merge_same() -> void:
	var seen: Dictionary = {}
	var kept: Array[InventoryLot] = []
	for l in lots:
		var key := "%s|%s|%d|%s|%.3f|%d" % [l.product_id, l.location, l.expires_at, l.supplier_id, l.base_quality, l.arrives_at]
		if seen.has(key):
			(seen[key] as InventoryLot).qty += l.qty
		else:
			seen[key] = l
			kept.append(l)
	lots = kept


func to_dict() -> Dictionary:
	var arr: Array = []
	for l in lots:
		arr.append(l.to_dict())
	return {"lots": arr, "cost_totals": cost_totals.duplicate()}


static func from_dict(d: Dictionary) -> Inventory:
	var inv := Inventory.new()
	for ld in d.get("lots", []):
		inv.lots.append(InventoryLot.from_dict(ld))
	var ct: Dictionary = d.get("cost_totals", {})
	for k in ct:
		inv.cost_totals[k] = int(ct[k])
	return inv
