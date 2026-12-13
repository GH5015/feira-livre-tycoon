extends GameWindow
## Compra de mercadorias num fornecedor (presencial na CEASA ou por telefone/frete).

var qty: Dictionary = {}
var last_msg := ""


func refresh() -> void:
	var s := c().get_supplier(str(context.get("supplier_id", "tonhao")))
	var in_person := bool(context.get("in_person", false))
	var pb := c().player_business()
	title_label.text = s.name
	clear_content()
	content.add_child(UIKit.wrap_label(s.description, 16, UIKit.MUTED, 900))
	var info := UIKit.hbox(24)
	info.add_child(UIKit.label("Caixa: %s" % Money.fmt(pb.cash()), 18, UIKit.GREEN, true))
	if in_person:
		var w := pb.inventory.weight_in("carrinho", c().catalog)
		info.add_child(UIKit.label("Carrinho: %.0f / %.0f kg" % [w, c().carry_capacity()], 18, UIKit.INK))
	info.add_child(UIKit.label("Frete: %s (chega na banca em %s)" % [Money.fmt(s.delivery_fee), Clock.duration(s.delivery_minutes)], 16, UIKit.MUTED))
	var open_now := s.is_open_at(c().minute_of_day())
	info.add_child(UIKit.label("Aberto" if open_now else "FECHADO (%s–%s)" % [Clock.hhmm(s.open_from), Clock.hhmm(s.open_to)], 16, UIKit.GREEN if open_now else UIKit.RED, true))
	content.add_child(info)
	var nd := s.negotiated_discount(pb.id, c().day())
	var rd := s.relationship_discount(pb.id)
	var deals := UIKit.hbox(16)
	if in_person:
		var neg: Dictionary = s.negotiated.get(pb.id, {})
		var tried_today := int(neg.get("day", -1)) == c().day()
		var nb := UIKit.icon_button("haggle", "Pechinchar com %s" % s.npc, _negotiate)
		nb.disabled = tried_today or not open_now
		deals.add_child(nb)
	if nd > 0.0:
		deals.add_child(UIKit.label("Desconto negociado hoje: %s" % Money.pct(nd, 0), 16, UIKit.GREEN, true))
	if rd >= 0.005:
		deals.add_child(UIKit.label("Freguês antigo: -%s" % Money.pct(rd, 1), 16, UIKit.BLUE))
	if last_msg != "":
		deals.add_child(UIKit.label(last_msg, 16, UIKit.WOOD_DARK))
	content.add_child(deals)
	var plan := PurchaseService.restock_plan(c(), pb.id, s.id)
	if not plan.is_empty():
		var tot := 0
		var packs := 0
		var lines: Array = []
		for it in plan:
			tot += int(it["total"])
			packs += int(it["packs"])
			lines.append("%d cx de %s" % [int(it["packs"]), c().catalog.get_product(str(it["product_id"])).name])
		var rh := UIKit.hbox(12)
		var mode := "carry" if in_person else "frete"
		var rb := UIKit.icon_button("crate", "Repor as vendas de ontem: %d cx, %s" % [packs, Money.fmt(tot)], func() -> void: _buy_plan(plan, mode))
		rb.disabled = not open_now
		rb.tooltip_text = "Compra de uma vez o que a banca vendeu ontem (+15%), descontado o que ainda tem:\n" + "\n".join(lines) + ("\nVai no carrinho; o que não couber, peça por frete." if in_person else "\nEntrega por frete na banca.")
		rh.add_child(rb)
		rh.add_child(UIKit.label("Shift + / − muda de 5 em 5", 14, UIKit.MUTED))
		content.add_child(rh)
	content.add_child(UIKit.separator())

	var g := UIKit.grid(10, 12, 6)
	for h in ["", "Produto", "Qualidade", "Caixa", "Preço/un", "Ref. varejo", "Estoque", "Qtd", "Total", ""]:
		g.add_child(UIKit.label(h, 15, UIKit.MUTED, true))
	for pid in c().catalog.order:
		if not s.sells(pid):
			continue
		var p := c().catalog.get_product(pid)
		var it: Dictionary = s.items[pid]
		var pack_price := s.pack_price(p, c().month(), pb.id, c().day())
		var n := int(qty.get(pid, 1))
		g.add_child(UIKit.product_icon(pid, 2))
		var name_l := UIKit.label(p.name, 17)
		name_l.tooltip_text = "Origem: %s\nValidade: %s\nPeso por %s: %.2f kg" % [p.origin, Clock.duration(p.shelf_life_minutes), p.unit, p.weight]
		name_l.mouse_filter = Control.MOUSE_FILTER_STOP
		g.add_child(name_l)
		g.add_child(UIKit.bar(float(it["quality"]), Color("#43a047").lerp(Color("#fdd835"), 1.0 - float(it["quality"])), 70, 10))
		g.add_child(UIKit.label("%s (%d %s)" % [Money.fmt(pack_price), p.pack, p.unit], 16))
		g.add_child(UIKit.label(Money.fmt(pack_price / p.pack), 16))
		g.add_child(UIKit.label(Money.fmt(c().reference_price(pid)), 15, UIKit.MUTED))
		var stock := int(it["stock"])
		g.add_child(UIKit.label("%d cx" % stock, 16, UIKit.RED if stock < 3 else UIKit.INK))
		var qb := UIKit.hbox(2)
		qb.add_child(UIKit.button("-", func() -> void: qty[pid] = maxi(1, n - (5 if Input.is_key_pressed(KEY_SHIFT) else 1)); rebuild()))
		var ql := UIKit.label(str(n), 17)
		ql.custom_minimum_size.x = 26
		ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		qb.add_child(ql)
		qb.add_child(UIKit.button("+", func() -> void: qty[pid] = maxi(1, mini(stock, n + (5 if Input.is_key_pressed(KEY_SHIFT) else 1))); rebuild()))
		g.add_child(qb)
		g.add_child(UIKit.label(Money.fmt(pack_price * n), 16, UIKit.INK, true))
		var bb := UIKit.hbox(4)
		if in_person:
			var b1 := UIKit.button("Carregar", func() -> void: _buy(pid, n, "carry"))
			b1.disabled = stock <= 0 or not open_now
			bb.add_child(b1)
		var b2 := UIKit.button("Frete", func() -> void: _buy(pid, n, "frete"))
		b2.disabled = stock <= 0 or not open_now
		b2.tooltip_text = "Entrega na banca. Frete de %s por pedido." % Money.fmt(s.delivery_fee)
		bb.add_child(b2)
		g.add_child(bb)
	var sc := scroll_area("principal", 460)
	sc.add_child(g)
	content.add_child(sc)
	content.add_child(UIKit.label("Dica: passe o mouse no nome do produto para ver validade e origem. Verduras vencem em 2 dias!", 14, UIKit.MUTED))


func _buy(pid: String, n: int, mode: String) -> void:
	var r := Game.buy(str(context.get("supplier_id")), pid, n, mode)
	if r["ok"]:
		var p := c().catalog.get_product(pid)
		last_msg = "Comprou %d %s de %s por %s%s." % [r["units"], p.unit, p.name, Money.fmt(r["total"]), (" + frete" if int(r["freight"]) > 0 else "")]
		EventBus.notify(last_msg, "ok")
		qty[pid] = 1
	else:
		last_msg = str(r["reason"])
		EventBus.notify(last_msg, "error")
	rebuild()


## Compra o plano de reposição item a item; para no primeiro erro (caixa, peso) e avisa.
func _buy_plan(plan: Array, mode: String) -> void:
	var sid := str(context.get("supplier_id"))
	var bought := 0
	var spent := 0
	var fail := ""
	for it in plan:
		var r := Game.buy(sid, str(it["product_id"]), int(it["packs"]), mode, bought == 0)  # um frete por pedido
		if not r["ok"]:
			fail = "%s: %s" % [c().catalog.get_product(str(it["product_id"])).name, str(r["reason"])]
			break
		bought += int(it["packs"])
		spent += int(r["total"]) + int(r.get("freight", 0))
	last_msg = "Reposição: %d caixas por %s." % [bought, Money.fmt(spent)] + ("" if fail == "" else " Parou em %s" % fail)
	EventBus.notify(last_msg, "ok" if fail == "" else "warn")
	rebuild()


func _negotiate() -> void:
	var s := c().get_supplier(str(context.get("supplier_id")))
	var r := Game.negotiate(s.id)
	if not r["ok"]:
		last_msg = str(r["reason"])
	elif r["success"]:
		last_msg = "%s: \"Tá bom, tá bom... %s de desconto hoje, só pra você!\"" % [s.npc, Money.pct(r["discount"], 0)]
	else:
		last_msg = "%s: \"Ih, hoje não dá, o frete subiu!\"" % s.npc
	rebuild()
