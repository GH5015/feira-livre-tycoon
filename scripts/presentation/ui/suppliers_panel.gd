extends GameWindow
## Lista de fornecedores (P). Pedidos por telefone são entregues por frete na banca.


func refresh() -> void:
	title_label.text = "Fornecedores — pedidos por telefone"
	clear_content()
	var pb := c().player_business()
	# REF-23: do orelhão também se liga para a Cida e se aprende um capítulo do caderno
	var cida := UIKit.hbox(10)
	cida.add_child(UIKit.icon_button("heart", "Ligar para a Dona Cida (aprender um capítulo)", func() -> void:
		EventBus.open_panel.emit("chapters", {})))
	var pend := 0
	for ch in Tutorial.CHAPTERS:
		if not Tutorial.chapter_done(c(), str(ch["id"])):
			pend += 1
	cida.add_child(UIKit.label("%d capítulo%s ainda não aprendido%s" % [pend, "" if pend == 1 else "s", "" if pend == 1 else "s"] if pend > 0 else "Todos os capítulos aprendidos", 14, UIKit.MUTED))
	content.add_child(cida)
	content.add_child(UIKit.separator())
	for sid in c().suppliers:
		var s: Supplier = c().suppliers[sid]
		var box := UIKit.vbox(2)
		var head := UIKit.hbox(14)
		head.add_child(UIKit.label(s.name, 20, UIKit.WOOD_DARK, true))
		head.add_child(UIKit.label("Contato: %s" % s.npc, 15, UIKit.MUTED))
		var open_now := s.is_open_at(c().minute_of_day())
		head.add_child(UIKit.label("Atende %s–%s%s" % [Clock.hhmm(s.open_from), Clock.hhmm(s.open_to), "" if open_now else " (fechado agora)"], 15, UIKit.GREEN if open_now else UIKit.RED))
		box.add_child(head)
		box.add_child(UIKit.wrap_label(s.description, 15, UIKit.INK, 860))
		var names: Array = []
		for pid in c().catalog.order:
			if s.sells(pid):
				names.append(c().catalog.get_product(pid).name)
		box.add_child(UIKit.wrap_label("Produtos: " + ", ".join(names), 14, UIKit.MUTED, 860))
		var actions := UIKit.hbox(10)
		actions.add_child(UIKit.icon_button("phone", "Fazer pedido (frete %s, %s)" % [Money.fmt(s.delivery_fee), Clock.duration(s.delivery_minutes)], func() -> void:
			EventBus.open_panel.emit("supplier", {"supplier_id": s.id, "in_person": false})))
		if s.visitable:
			actions.add_child(UIKit.label("Também dá para comprar pessoalmente (mais barato, sem frete) — fica a oeste.", 14, UIKit.BLUE))
		var vol := int(s.relationship.get(pb.id, 0))
		if vol > 0:
			actions.add_child(UIKit.label("Você já comprou %s aqui." % Money.fmt(vol), 14, UIKit.MUTED))
		box.add_child(actions)
		content.add_child(box)
		content.add_child(UIKit.separator())
