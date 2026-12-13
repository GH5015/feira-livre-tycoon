class_name SaleService
extends RefCounted
## Registro de vendas (TDD §12). Uma venda nunca altera o dinheiro sem baixar o estoque
## e gerar os lançamentos correspondentes (receita + CMV).


## `location` "banca2": venda da segunda banca (GD-01b) — sai do estoque de lá e não entra
## na participação de mercado da feira onde o jogador está.
static func sell(c: Campaign, business_id: String, product_id: String, qty: int, unit_price: int, customer: String = "", location: String = "banca") -> Dictionary:
	var b := c.get_business(business_id)
	if b == null or not b.active:
		return {"ok": false, "reason": "Banca inválida."}
	if qty <= 0 or unit_price <= 0:
		return {"ok": false, "reason": "Quantidade/preço inválidos."}
	if location == "banca" and not b.display.has(product_id):
		return {"ok": false, "reason": "Produto não está exposto."}
	if b.inventory.qty(product_id, location) < qty:
		return {"ok": false, "reason": "Estoque insuficiente na banca."}
	var removal := b.inventory.remove(product_id, qty, location, c.now)
	if not removal["ok"]:
		return {"ok": false, "reason": removal.get("reason", "falha na baixa")}
	var revenue := unit_price * qty
	var cost: int = removal["cost"]
	var p := c.catalog.get_product(product_id)
	b.ledger.post(c.now, "Venda %d %s %s%s" % [qty, p.unit, p.name, (" — " + customer) if customer != "" else ""], [
		{"account": "caixa", "debit": revenue},
		{"account": "receita_vendas", "credit": revenue},
	], "venda")
	if cost > 0:
		b.ledger.post(c.now, "CMV %s" % p.name, [
			{"account": "cmv", "debit": cost},
			{"account": "estoque", "credit": cost},
		], "cmv")
	b.stats["sales"] = int(b.stats.get("sales", 0)) + 1
	if location != "banca":
		b.day_stats["branch_revenue"] = int(b.day_stats.get("branch_revenue", 0)) + revenue
		c.emit("STOCK_UPDATED", {"business_id": business_id})
		return {"ok": true, "revenue": revenue, "cost": cost, "quality": removal["avg_quality"]}
	b.day_stats["sales"] = int(b.day_stats.get("sales", 0)) + 1
	b.day_stats["revenue"] = int(b.day_stats.get("revenue", 0)) + revenue
	var su: Dictionary = b.day_stats.get("sold_units", {})
	su[product_id] = int(su.get(product_id, 0)) + qty
	b.day_stats["sold_units"] = su
	var sr: Dictionary = b.day_stats.get("sold_revenue", {})
	sr[product_id] = int(sr.get(product_id, 0)) + revenue
	b.day_stats["sold_revenue"] = sr
	c.emit("SALE_COMPLETED", {"business_id": business_id, "product_id": product_id, "qty": qty, "unit_price": unit_price, "revenue": revenue, "cost": cost, "quality": removal["avg_quality"], "customer": customer})
	c.emit("STOCK_UPDATED", {"business_id": business_id})
	return {"ok": true, "revenue": revenue, "cost": cost, "quality": removal["avg_quality"]}
