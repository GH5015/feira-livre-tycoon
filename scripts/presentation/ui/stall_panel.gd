extends GameWindow
## Gestão da banca: organizar estoque, expor produtos, definir preços, xepa e melhorias.
## Quantidades, frescor, custo, preço e margem mudam no lugar (`update_live`); a tela só é
## remontada quando muda o que define linhas e botões (`structure_key`).

const FRESH := Color("#43a047")
const ROTTEN := Color("#e53935")

var tab := 0
var world: Node = null
var _rows: Dictionary = {}          ## product_id -> {cart, stall, transit, bar, left, cost, price, ref, margin}
var _cash_label: Label = null


func _init() -> void:
	super._init()
	refresh_on_tick = true


func _title(pb: Business) -> String:
	return "%s — reputação %.0f/100" % [pb.name, pb.reputation]


func structure_key() -> String:
	var pb := c().player_business()
	var parts := PackedStringArray([str(tab)])
	if tab == 1:
		for u in c().cfg("upgrades", []):
			parts.append("%s:%s:%s" % [u["id"], pb.has_upgrade(u["id"]), pb.cash() >= int(u["price"])])
		return "|".join(parts)
	parts.append_array([str(_near()), str(pb.xepa), str(pb.display.size()), str(pb.effective_slots()), str(pb.inventory.products_in("carrinho").size())])
	for e in c().hired_by(pb.id):
		parts.append("%s:%s" % [e.id, e.present_today])
	for pid in _visible_products(pb):
		parts.append("%s:%s" % [pid, pb.display.has(pid)])
	return "|".join(parts)


func refresh() -> void:
	var pb := c().player_business()
	title_label.text = _title(pb)
	clear_content()
	_rows.clear()
	_cash_label = null
	var tabs := UIKit.hbox(6)
	for i in range(2):
		var names := ["Estoque, exposição e preços", "Melhorias da banca"]
		var b := UIKit.button(("▶ " if i == tab else "") + names[i], func() -> void:
			tab = i
			if i == 1:
				Tutorial.note_panel(c(), "upgrades")
			rebuild())
		tabs.add_child(b)
	content.add_child(tabs)
	if tab == 0:
		_build_stock(pb)
	else:
		_build_upgrades(pb)


func update_live() -> void:
	var pb := c().player_business()
	title_label.text = _title(pb)
	if _cash_label:
		_cash_label.text = "Caixa: %s" % Money.fmt(pb.cash())
	for pid in _rows:
		_fill_row(pb, pid, _rows[pid])


func _near() -> bool:
	return world != null and world.player_stall().player_attending()


func _visible_products(pb: Business) -> Array:
	var out: Array = []
	for pid in c().catalog.order:
		if pb.inventory.total_qty(pid) > 0 or pb.display.has(pid):
			out.append(pid)
	return out


func _build_stock(pb: Business) -> void:
	var top := UIKit.hbox(14)
	var cart_items := pb.inventory.products_in("carrinho")
	var ub := UIKit.icon_button("crate", "Descarregar carrinho na banca (%d itens)" % cart_items.size(), _unload)
	ub.disabled = cart_items.is_empty() or not _near()
	if not _near():
		ub.tooltip_text = "Você precisa estar na banca."
	top.add_child(ub)
	var xb := UIKit.button("Xepa: %s" % ("LIGADA" if pb.xepa else "desligada"), func() -> void:
		Game.act(BusinessService.set_xepa(c(), pb.id, not pb.xepa)); rebuild())
	xb.tooltip_text = "Depois das %s: todos os preços com %s de desconto. Atrai caçadores de xepa e desova o perecível." % [Clock.hhmm(int(c().cfg("xepa_from", 720))), Money.pct(c().xepa_discount(), 0)]
	top.add_child(xb)
	top.add_child(UIKit.label("Exposição: %d/%d espaços" % [pb.display.size(), pb.effective_slots()], 17, UIKit.INK, true))
	content.add_child(top)
	var emps := c().hired_by(pb.id)
	var att := "Atendimento: " + ("você" if _near() else "você está longe")
	for e in emps:
		att += ", %s%s" % [e.name, "" if e.present_today else " (faltou hoje)"]
	content.add_child(UIKit.label(att, 15, UIKit.MUTED))
	content.add_child(UIKit.separator())

	var g := UIKit.grid(11, 10, 5)
	for h in ["", "Produto", "Carrinho", "Banca", "Chegando", "Frescor", "Custo méd.", "Seu preço", "Ref.", "Margem", "Exposto"]:
		g.add_child(UIKit.label(h, 15, UIKit.MUTED, true))
	var shown := _visible_products(pb)
	for pid in shown:
		var p := c().catalog.get_product(pid)
		var row := {}
		g.add_child(UIKit.product_icon(pid, 2))
		g.add_child(UIKit.label("%s (%s)" % [p.name, p.unit], 16))
		row["cart"] = UIKit.label("", 16)
		g.add_child(row["cart"])
		row["stall"] = UIKit.label("", 16, UIKit.INK, true)
		g.add_child(row["stall"])
		row["transit"] = UIKit.label("", 16, UIKit.BLUE)
		g.add_child(row["transit"])
		var fresh_box := UIKit.hbox(4)
		row["bar"] = UIKit.bar(0.0, FRESH, 50, 10)
		fresh_box.add_child(row["bar"])
		row["left"] = UIKit.label("", 13, UIKit.MUTED)
		fresh_box.add_child(row["left"])
		g.add_child(fresh_box)
		row["cost"] = UIKit.label("", 15)
		g.add_child(row["cost"])
		var pr := UIKit.hbox(2)
		pr.add_child(UIKit.button("-50", func() -> void: _bump_price(pid, -50)))
		pr.add_child(UIKit.button("-10", func() -> void: _bump_price(pid, -10)))
		var pl := UIKit.label("", 16, UIKit.INK, true)
		pl.custom_minimum_size.x = 86
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row["price"] = pl
		pr.add_child(pl)
		pr.add_child(UIKit.button("+10", func() -> void: _bump_price(pid, 10)))
		pr.add_child(UIKit.button("+50", func() -> void: _bump_price(pid, 50)))
		g.add_child(pr)
		var ref_l := UIKit.label("", 14, UIKit.MUTED)
		ref_l.tooltip_text = "Preço de referência na região. Freguês sensível a preço compara com ele."
		ref_l.mouse_filter = Control.MOUSE_FILTER_STOP
		row["ref"] = ref_l
		g.add_child(ref_l)
		row["margin"] = UIKit.label("", 15)
		g.add_child(row["margin"])
		var on := pb.display.has(pid)
		g.add_child(UIKit.button("✔ Sim" if on else "Não", func() -> void:
			Game.act(BusinessService.toggle_display(c(), pb.id, pid)); rebuild()))
		_rows[pid] = row
		_fill_row(pb, pid, row)
	if shown.is_empty():
		content.add_child(UIKit.wrap_label("A banca está vazia. Vá à CEASA (oeste) comprar mercadorias ou peça por frete no orelhão (P).", 18, UIKit.MUTED, 700))
	var sc := scroll_area("estoque", 430)
	sc.add_child(g)
	content.add_child(sc)
	content.add_child(UIKit.label("Atalhos: G = pregão · F = finanças · M = concorrência · Os preços já aparecem nas plaquinhas da banca.", 14, UIKit.MUTED))


## Preenche as células variáveis de uma linha (usado na montagem e nas atualizações).
func _fill_row(pb: Business, pid: String, row: Dictionary) -> void:
	var now := c().now
	(row["cart"] as Label).text = str(pb.inventory.qty(pid, "carrinho"))
	(row["stall"] as Label).text = str(pb.inventory.qty(pid, "banca"))
	var tq := pb.inventory.qty(pid, "transito")
	(row["transit"] as Label).text = str(tq) if tq > 0 else "-"
	var expiry := pb.inventory.next_expiry(pid, "banca")
	if expiry < 0:
		expiry = pb.inventory.next_expiry(pid, "carrinho")
	var q := pb.inventory.next_quality(pid, "banca", now)
	if q <= 0.0:
		q = pb.inventory.next_quality(pid, "carrinho", now)
	UIKit.set_bar(row["bar"], q, FRESH.lerp(ROTTEN, 1.0 - q))
	(row["left"] as Label).text = Clock.duration(expiry - now) if expiry >= 0 else ""
	var cost := pb.inventory.avg_cost(pid)
	(row["cost"] as Label).text = Money.fmt(cost) if cost > 0 else "-"
	var price := int(pb.prices.get(pid, 0))
	(row["price"] as Label).text = Money.fmt(price)
	(row["ref"] as Label).text = Money.fmt(c().reference_price(pid))
	var margin := (float(price - cost) / float(price)) if price > 0 and cost > 0 else 0.0
	var ml: Label = row["margin"]
	ml.text = Money.pct(margin, 0) if cost > 0 else "-"
	UIKit.set_color(ml, UIKit.GREEN if margin > 0.2 else (UIKit.RED if margin < 0.05 else UIKit.INK))


## Ajusta o preço a partir do valor atual (não do valor da última montagem).
func _bump_price(pid: String, delta: int) -> void:
	_set_price(pid, int(c().player_business().prices.get(pid, 0)) + delta)


func _set_price(pid: String, price: int) -> void:
	Game.act(BusinessService.set_price(c(), c().player_business_id, pid, maxi(10, price)))
	update_live()


func _unload() -> void:
	var moved := BusinessService.unload_cart(c(), c().player_business_id)
	Game.flush()
	EventBus.notify("Você arrumou %d unidades na banca." % moved, "ok")
	rebuild()


func _build_upgrades(pb: Business) -> void:
	_cash_label = UIKit.label("Caixa: %s" % Money.fmt(pb.cash()), 18, UIKit.GREEN, true)
	content.add_child(_cash_label)
	var g := UIKit.grid(4, 16, 10)
	for u in c().cfg("upgrades", []):
		var owned := pb.has_upgrade(u["id"])
		g.add_child(UIKit.label(str(u["name"]), 18, UIKit.INK, true))
		g.add_child(UIKit.wrap_label(str(u["description"]), 15, UIKit.MUTED, 420))
		g.add_child(UIKit.label(Money.fmt(int(u["price"])), 17))
		var b := UIKit.button("Instalado ✔" if owned else "Comprar", func() -> void:
			var r := Game.act(BusinessService.buy_upgrade(c(), pb.id, u["id"]))
			if r.get("ok", false):
				EventBus.notify("Nova melhoria: %s" % u["name"], "ok")
			rebuild())
		b.disabled = owned or pb.cash() < int(u["price"])
		g.add_child(b)
	content.add_child(g)
	content.add_child(UIKit.label("Melhorias entram no balanço como equipamentos (ativo), não como despesa.", 14, UIKit.MUTED))
