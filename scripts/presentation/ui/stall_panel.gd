extends GameWindow
## Gestão da banca: organizar estoque, expor produtos, definir preços, xepa e melhorias.

var tab := 0
var world: Node = null


func _init() -> void:
	super._init()
	refresh_on_tick = true


func refresh() -> void:
	var pb := c().player_business()
	title_label.text = "%s — reputação %.0f/100" % [pb.name, pb.reputation]
	UIKit.clear(content)
	var tabs := UIKit.hbox(6)
	for i in range(2):
		var names := ["Estoque, exposição e preços", "Melhorias da banca"]
		var b := UIKit.button(("▶ " if i == tab else "") + names[i], func() -> void:
			tab = i
			if i == 1:
				Tutorial.note_panel(c(), "upgrades")
			refresh())
		tabs.add_child(b)
	content.add_child(tabs)
	if tab == 0:
		_build_stock(pb)
	else:
		_build_upgrades(pb)


func _near() -> bool:
	return world != null and world.player_stall().player_attending()


func _build_stock(pb: Business) -> void:
	var top := UIKit.hbox(14)
	var cart_items := pb.inventory.products_in("carrinho")
	var ub := UIKit.icon_button("crate", "Descarregar carrinho na banca (%d itens)" % cart_items.size(), _unload)
	ub.disabled = cart_items.is_empty() or not _near()
	if not _near():
		ub.tooltip_text = "Você precisa estar na banca."
	top.add_child(ub)
	var xb := UIKit.button("Xepa: %s" % ("LIGADA" if pb.xepa else "desligada"), func() -> void:
		Game.act(BusinessService.set_xepa(c(), pb.id, not pb.xepa)); refresh())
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
	var any := false
	for pid in c().catalog.order:
		var total := pb.inventory.total_qty(pid)
		if total <= 0 and not pb.display.has(pid):
			continue
		any = true
		var p := c().catalog.get_product(pid)
		g.add_child(UIKit.product_icon(pid, 2))
		g.add_child(UIKit.label("%s (%s)" % [p.name, p.unit], 16))
		g.add_child(UIKit.label(str(pb.inventory.qty(pid, "carrinho")), 16))
		g.add_child(UIKit.label(str(pb.inventory.qty(pid, "banca")), 16, UIKit.INK, true))
		var tq := pb.inventory.qty(pid, "transito")
		g.add_child(UIKit.label(str(tq) if tq > 0 else "-", 16, UIKit.BLUE))
		var expiry := pb.inventory.next_expiry(pid, "banca")
		if expiry < 0:
			expiry = pb.inventory.next_expiry(pid, "carrinho")
		var fresh_box := UIKit.hbox(4)
		var q := pb.inventory.next_quality(pid, "banca", c().now)
		if q <= 0.0:
			q = pb.inventory.next_quality(pid, "carrinho", c().now)
		fresh_box.add_child(UIKit.bar(q, Color("#43a047").lerp(Color("#e53935"), 1.0 - q), 50, 10))
		fresh_box.add_child(UIKit.label(Clock.duration(expiry - c().now) if expiry >= 0 else "", 13, UIKit.MUTED))
		g.add_child(fresh_box)
		var cost := pb.inventory.avg_cost(pid)
		g.add_child(UIKit.label(Money.fmt(cost) if cost > 0 else "-", 15))
		var price := int(pb.prices.get(pid, 0))
		var pr := UIKit.hbox(2)
		pr.add_child(UIKit.button("-50", func() -> void: _set_price(pid, price - 50)))
		pr.add_child(UIKit.button("-10", func() -> void: _set_price(pid, price - 10)))
		var pl := UIKit.label(Money.fmt(price), 16, UIKit.INK, true)
		pl.custom_minimum_size.x = 86
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pr.add_child(pl)
		pr.add_child(UIKit.button("+10", func() -> void: _set_price(pid, price + 10)))
		pr.add_child(UIKit.button("+50", func() -> void: _set_price(pid, price + 50)))
		g.add_child(pr)
		var ref := c().reference_price(pid)
		var ref_l := UIKit.label(Money.fmt(ref), 14, UIKit.MUTED)
		ref_l.tooltip_text = "Preço de referência na região. Freguês sensível a preço compara com ele."
		ref_l.mouse_filter = Control.MOUSE_FILTER_STOP
		g.add_child(ref_l)
		var margin := (float(price - cost) / float(price)) if price > 0 and cost > 0 else 0.0
		g.add_child(UIKit.label(Money.pct(margin, 0) if cost > 0 else "-", 15, UIKit.GREEN if margin > 0.2 else (UIKit.RED if margin < 0.05 else UIKit.INK)))
		var on := pb.display.has(pid)
		g.add_child(UIKit.button("✔ Sim" if on else "Não", func() -> void:
			Game.act(BusinessService.toggle_display(c(), pb.id, pid)); refresh()))
	if not any:
		content.add_child(UIKit.wrap_label("A banca está vazia. Vá à CEASA (oeste) comprar mercadorias ou peça por frete no orelhão (P).", 18, UIKit.MUTED, 700))
	var sc := UIKit.scroll(430)
	sc.add_child(g)
	content.add_child(sc)
	content.add_child(UIKit.label("Atalhos: G = pregão · F = finanças · M = concorrência · Os preços já aparecem nas plaquinhas da banca.", 14, UIKit.MUTED))


func _set_price(pid: String, price: int) -> void:
	Game.act(BusinessService.set_price(c(), c().player_business_id, pid, maxi(10, price)))
	refresh()


func _unload() -> void:
	var moved := BusinessService.unload_cart(c(), c().player_business_id)
	Game.flush()
	EventBus.notify("Você arrumou %d unidades na banca." % moved, "ok")
	refresh()


func _build_upgrades(pb: Business) -> void:
	content.add_child(UIKit.label("Caixa: %s" % Money.fmt(pb.cash()), 18, UIKit.GREEN, true))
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
			refresh())
		b.disabled = owned or pb.cash() < int(u["price"])
		g.add_child(b)
	content.add_child(g)
	content.add_child(UIKit.label("Melhorias entram no balanço como equipamentos (ativo), não como despesa.", 14, UIKit.MUTED))
