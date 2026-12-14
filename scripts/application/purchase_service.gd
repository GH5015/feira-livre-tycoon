class_name PurchaseService
extends RefCounted
## Compra de mercadorias (TDD §3.2 / §15). Vale para jogador e IA.
## Modos: "carry" (leva no carrinho, só no fornecedor visitável),
##        "frete" (entrega na banca após o prazo do fornecedor, paga frete por pedido).


static func quote(c: Campaign, business_id: String, supplier_id: String, product_id: String, packs: int) -> Dictionary:
	var s := c.get_supplier(supplier_id)
	var p := c.catalog.get_product(product_id)
	if s == null or p == null or not s.sells(product_id):
		return {"ok": false, "reason": "Fornecedor não vende este produto."}
	var pack_price := s.pack_price(p, c.month(), business_id, c.day())
	return {"ok": true, "pack_price": pack_price, "total": pack_price * packs, "units": p.pack * packs, "weight": p.weight * p.pack * packs}


## UX-02: plano de reposição — o que a banca vendeu no último dia (+15%) menos o que ainda tem
## na banca e no carrinho, em caixas inteiras, só do que este fornecedor vende e tem em estoque.
## Retorna [{product_id, packs, total}] na ordem do catálogo.
static func restock_plan(c: Campaign, business_id: String, supplier_id: String) -> Array:
	var b := c.get_business(business_id)
	var s := c.get_supplier(supplier_id)
	var out: Array = []
	if b == null or s == null:
		return out
	var mem: Dictionary = b.stats.get("price_memory", {})
	for pid in c.catalog.order:
		if not s.sells(pid) or not mem.has(pid):
			continue
		var sold := int((mem[pid] as Dictionary).get("sold", 0))
		if sold <= 0:
			continue
		var p := c.catalog.get_product(pid)
		var have := b.inventory.qty(pid, "banca") + b.inventory.qty(pid, "carrinho")
		var need := int(ceil(sold * 1.15)) - have
		if need <= 0:
			continue
		var packs := mini(int(ceil(float(need) / float(p.pack))), int(s.items[pid]["stock"]))
		if packs <= 0:
			continue
		out.append({"product_id": pid, "packs": packs, "total": s.pack_price(p, c.month(), business_id, c.day()) * packs})
	return out


## Executa a compra. Valida tudo antes de alterar qualquer estado (operação atômica).
static func buy(c: Campaign, business_id: String, supplier_id: String, product_id: String, packs: int, mode: String, charge_freight: bool = true) -> Dictionary:
	var b := c.get_business(business_id)
	var s := c.get_supplier(supplier_id)
	var p := c.catalog.get_product(product_id)
	if b == null or s == null or p == null:
		return {"ok": false, "reason": "Dados inválidos."}
	if packs <= 0:
		return {"ok": false, "reason": "Quantidade inválida."}
	if not s.sells(product_id):
		return {"ok": false, "reason": "%s não vende %s." % [s.name, p.name]}
	if not s.is_open_at(c.minute_of_day()):
		return {"ok": false, "reason": "%s está fechado agora (%s às %s)." % [s.name, Clock.hhmm(s.open_from), Clock.hhmm(s.open_to)]}
	var it: Dictionary = s.items[product_id]
	if int(it["stock"]) < packs:
		return {"ok": false, "reason": "Só restam %d caixas de %s." % [int(it["stock"]), p.name]}
	if mode == "carry" and not s.visitable:
		return {"ok": false, "reason": "Este fornecedor só entrega por frete."}
	var pack_price := s.pack_price(p, c.month(), business_id, c.day())
	var goods := pack_price * packs
	var freight := ExpansionService.freight_for(c, b, s.delivery_fee) if (mode == "frete" and charge_freight) else 0
	if b.cash() < goods + freight:
		return {"ok": false, "reason": "Dinheiro insuficiente: precisa de %s." % Money.fmt(goods + freight)}
	if mode == "carry" and b.is_player():
		var w := b.inventory.weight_in("carrinho", c.catalog) + p.weight * p.pack * packs
		if w > c.carry_capacity() + 0.001:
			return {"ok": false, "reason": "O carrinho não aguenta: %.0f/%.0f kg." % [w, c.carry_capacity()]}

	# --- a partir daqui, todas as validações passaram ---
	if b.is_player():
		MarketEvents.note_bought(c, supplier_id, product_id, packs)   # REF-05: compra grande
	var units := p.pack * packs
	var shelf := p.shelf_life_minutes
	shelf = int(shelf * shelf_modifier(c, b, p))
	var quality: float = float(it["quality"]) * c.rng.randf_range(0.95, 1.05)
	var loc := "carrinho" if mode == "carry" else "transito"
	if mode == "carry" and not b.is_player():
		loc = "banca"
	var lot := InventoryLot.create(c.new_id("lot"), product_id, units, supplier_id, c.now, shelf, clampf(quality, 0.05, 1.0), loc)
	if loc == "transito":
		lot.arrives_at = c.now + s.delivery_minutes
	b.inventory.add_lot(lot, goods)
	b.ledger.post(c.now, "Compra %d cx %s — %s" % [packs, p.name, s.name], [
		{"account": "estoque", "debit": goods},
		{"account": "caixa", "credit": goods},
	], "compra")
	if freight > 0:
		b.ledger.post(c.now, "Frete %s" % s.name, [
			{"account": "fretes", "debit": freight},
			{"account": "caixa", "credit": freight},
		], "frete")
	it["stock"] = int(it["stock"]) - packs
	it["sold_today"] = int(it["sold_today"]) + packs
	s.relationship[business_id] = int(s.relationship.get(business_id, 0)) + goods
	c.emit("PURCHASE_COMPLETED", {"business_id": business_id, "supplier_id": supplier_id, "product_id": product_id, "packs": packs, "units": units, "total": goods, "freight": freight, "mode": mode})
	c.emit("STOCK_UPDATED", {"business_id": business_id})
	return {"ok": true, "total": goods, "freight": freight, "units": units, "lot_id": lot.id}


## Validade efetiva: caixa térmica conserva perecíveis frescos; sem ela, refrigerados duram metade; calor acelera.
static func shelf_modifier(c: Campaign, b: Business, p: ProductDef) -> float:
	var m := 1.0
	if p.cold_benefit:
		if b.has_upgrade("isopor"):
			m *= 1.6
		elif p.temperature == "refrigerado":
			m *= 0.5
	m /= float(c.weather.get("decay_mult", 1.0)) if p.perishability > 0.4 else 1.0
	return m


## Negociação presencial (uma tentativa por fornecedor por dia). Sucesso depende da habilidade e do relacionamento.
static func negotiate(c: Campaign, business_id: String, supplier_id: String) -> Dictionary:
	var s := c.get_supplier(supplier_id)
	if s == null:
		return {"ok": false, "reason": "Fornecedor inválido."}
	var n: Dictionary = s.negotiated.get(business_id, {})
	if int(n.get("day", -1)) == c.day():
		return {"ok": false, "reason": "Você já negociou hoje com %s." % s.npc}
	var skill := float(c.player.get("negotiation", 0.3))
	var chance := 0.35 + skill * 0.5 + s.relationship_discount(business_id) * 3.0
	var success := c.rng.randf() < chance
	var discount := 0.0
	if success:
		discount = snappedf(0.04 + skill * 0.08 + c.rng.randf() * 0.03, 0.01)
	s.negotiated[business_id] = {"day": c.day(), "discount": discount}
	c.player["negotiation"] = minf(1.0, skill + (0.02 if success else 0.01))
	return {"ok": true, "success": success, "discount": discount}
