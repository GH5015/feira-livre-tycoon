extends GameWindow
## Estoque detalhado por lote (I): rastreabilidade de fornecedor, local, qualidade e validade.

const LOC_NAMES := {"carrinho": "Carrinho", "banca": "Banca", "transito": "A caminho"}


func _init() -> void:
	super._init()
	refresh_on_tick = true


func refresh() -> void:
	var pb := c().player_business()
	title_label.text = "Estoque por lote"
	UIKit.clear(content)
	var w := pb.inventory.weight_in("carrinho", c().catalog)
	content.add_child(UIKit.label("Valor do estoque (custo médio): %s   ·   Carrinho: %.0f / %.0f kg" % [Money.fmt(pb.inventory.total_value()), w, c().carry_capacity()], 17, UIKit.INK, true))
	var g := UIKit.grid(8, 14, 3)
	for h in ["", "Produto", "Qtd", "Local", "Fornecedor", "Qualidade", "Vence em", "Lote"]:
		g.add_child(UIKit.label(h, 15, UIKit.MUTED, true))
	var lots := pb.inventory.lots.duplicate()
	lots.sort_custom(func(a: InventoryLot, b: InventoryLot) -> bool: return a.expires_at < b.expires_at)
	for l in lots:
		var lot: InventoryLot = l
		var p := c().catalog.get_product(lot.product_id)
		var s := c().get_supplier(lot.supplier_id)
		g.add_child(UIKit.product_icon(lot.product_id, 2))
		g.add_child(UIKit.label(p.name, 15))
		g.add_child(UIKit.label("%d %s" % [lot.qty, p.unit], 15))
		var loc := str(LOC_NAMES.get(lot.location, lot.location))
		if lot.location == "transito":
			loc += " (%s)" % Clock.hhmm(Clock.minute_of_day(lot.arrives_at))
		g.add_child(UIKit.label(loc, 15, UIKit.BLUE if lot.location == "transito" else UIKit.INK))
		g.add_child(UIKit.label(s.name.split(" (")[0] if s else "-", 14, UIKit.MUTED))
		var q := lot.quality(c().now)
		g.add_child(UIKit.bar(q, Color("#43a047").lerp(Color("#e53935"), 1.0 - q), 70, 10))
		var left := lot.expires_at - c().now
		g.add_child(UIKit.label(Clock.duration(left), 15, UIKit.RED if left < 720 else UIKit.INK))
		g.add_child(UIKit.label(lot.id, 12, UIKit.MUTED))
	if lots.is_empty():
		content.add_child(UIKit.label("Nenhuma mercadoria em estoque.", 17, UIKit.MUTED))
	var sc := UIKit.scroll(480)
	sc.add_child(g)
	content.add_child(sc)
	content.add_child(UIKit.label("A venda sempre baixa primeiro o lote que vence antes (FEFO). O custo é médio ponderado.", 14, UIKit.MUTED))
