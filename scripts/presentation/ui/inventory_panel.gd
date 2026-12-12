extends GameWindow
## Estoque detalhado por lote (I): rastreabilidade de fornecedor, local, qualidade e validade.
## Quantidade, qualidade e prazo mudam no lugar a cada minuto; a lista só é remontada quando
## um lote entra, sai ou muda de local.

const LOC_NAMES := {"carrinho": "Carrinho", "banca": "Banca", "transito": "A caminho"}
const FRESH := Color("#43a047")
const ROTTEN := Color("#e53935")

var _header: Label = null
var _rows: Dictionary = {}          ## lot_id -> {qty, bar, left}


func _init() -> void:
	super._init()
	refresh_on_tick = true


func _sorted_lots() -> Array:
	var lots := c().player_business().inventory.lots.duplicate()
	lots.sort_custom(func(a: InventoryLot, b: InventoryLot) -> bool:
		return a.expires_at < b.expires_at or (a.expires_at == b.expires_at and a.id < b.id))
	return lots


func structure_key() -> String:
	var parts := PackedStringArray()
	for l in _sorted_lots():
		var lot: InventoryLot = l
		parts.append("%s@%s" % [lot.id, lot.location])
	return "lotes|" + "|".join(parts)


func _header_text() -> String:
	var pb := c().player_business()
	var w := pb.inventory.weight_in("carrinho", c().catalog)
	return "Valor do estoque (custo médio): %s   ·   Carrinho: %.0f / %.0f kg" % [Money.fmt(pb.inventory.total_value()), w, c().carry_capacity()]


func refresh() -> void:
	title_label.text = "Estoque por lote"
	clear_content()
	_rows.clear()
	_header = UIKit.label(_header_text(), 17, UIKit.INK, true)
	content.add_child(_header)
	var g := UIKit.grid(8, 14, 3)
	for h in ["", "Produto", "Qtd", "Local", "Fornecedor", "Qualidade", "Vence em", "Lote"]:
		g.add_child(UIKit.label(h, 15, UIKit.MUTED, true))
	var lots := _sorted_lots()
	for l in lots:
		var lot: InventoryLot = l
		var p := c().catalog.get_product(lot.product_id)
		var s := c().get_supplier(lot.supplier_id)
		var row := {}
		g.add_child(UIKit.product_icon(lot.product_id, 2))
		g.add_child(UIKit.label(p.name, 15))
		row["qty"] = UIKit.label("", 15)
		g.add_child(row["qty"])
		var loc := str(LOC_NAMES.get(lot.location, lot.location))
		if lot.location == "transito":
			loc += " (%s)" % Clock.hhmm(Clock.minute_of_day(lot.arrives_at))
		g.add_child(UIKit.label(loc, 15, UIKit.BLUE if lot.location == "transito" else UIKit.INK))
		g.add_child(UIKit.label(s.name.split(" (")[0] if s else "-", 14, UIKit.MUTED))
		row["bar"] = UIKit.bar(0.0, FRESH, 70, 10)
		g.add_child(row["bar"])
		row["left"] = UIKit.label("", 15)
		g.add_child(row["left"])
		g.add_child(UIKit.label(lot.id, 12, UIKit.MUTED))
		_rows[lot.id] = row
		_fill_row(lot, row)
	if lots.is_empty():
		content.add_child(UIKit.label("Nenhuma mercadoria em estoque.", 17, UIKit.MUTED))
	var sc := scroll_area("lotes", 480)
	sc.add_child(g)
	content.add_child(sc)
	content.add_child(UIKit.label("A venda sempre baixa primeiro o lote que vence antes (FEFO). O custo é médio ponderado.", 14, UIKit.MUTED))


func update_live() -> void:
	if _header:
		_header.text = _header_text()
	for l in c().player_business().inventory.lots:
		var lot: InventoryLot = l
		if _rows.has(lot.id):
			_fill_row(lot, _rows[lot.id])


func _fill_row(lot: InventoryLot, row: Dictionary) -> void:
	var p := c().catalog.get_product(lot.product_id)
	(row["qty"] as Label).text = "%d %s" % [lot.qty, p.unit]
	var q := lot.quality(c().now)
	UIKit.set_bar(row["bar"], q, FRESH.lerp(ROTTEN, 1.0 - q))
	var left := lot.expires_at - c().now
	var ll: Label = row["left"]
	ll.text = Clock.duration(left)
	UIKit.set_color(ll, UIKit.RED if left < 720 else UIKit.INK)
