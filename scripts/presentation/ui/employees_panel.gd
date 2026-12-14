extends GameWindow
## Contratação e gestão de funcionários (H).


func refresh() -> void:
	var pb := c().player_business()
	title_label.text = "Funcionários"
	clear_content()
	content.add_child(UIKit.wrap_label("Ajudantes atendem a banca quando você não está nela (e em paralelo quando está). Recebem diária no fechamento do dia. Máximo: 2. Toda semana chegam candidatos novos; quem não for contratado vai embora.", 16, UIKit.MUTED, 900))
	# REF-24: proposta do Vértice esperando resposta (até o fim do dia)
	var poach: Dictionary = c().flags.get("poach", {})
	if not poach.is_empty() and c().employees.has(str(poach["employee_id"])):
		var pe: Employee = c().employees[str(poach["employee_id"])]
		var box := UIKit.hbox(10)
		box.add_child(UIKit.icon("person", 2))
		box.add_child(UIKit.wrap_label("%s recebeu proposta do Vértice: %s por dia (hoje ganha %s). Sem resposta até o fim do dia, vai embora." % [pe.name, Money.fmt(int(poach["offer"])), Money.fmt(pe.salary)], 16, UIKit.RED, 560))
		box.add_child(UIKit.button("Cobrir (%s)" % Money.fmt(int(poach["offer"])), func() -> void:
			StaffService.answer_poach(c(), "cobrir"); Game.flush(); rebuild()))
		box.add_child(UIKit.button("Não cubro", func() -> void:
			StaffService.answer_poach(c(), "recusar"); Game.flush(); rebuild()))
		content.add_child(box)
	var g := UIKit.grid(8, 14, 8)
	var tips := {
		"Atendimento": "Freguês atendido sai mais satisfeito (reputação e fidelidade) e, na pechincha, o ajudante tenta contrapropor em vez de perder a venda.",
		"Velocidade": "Tempo de cada atendimento: fila anda mais rápido e menos gente desiste.",
		"Confiabilidade": "Chance de vir trabalhar. Ajudante pouco confiável (ou insatisfeito) falta mais.",
	}
	for h in ["Nome", "Perfil", "Atendimento", "Velocidade", "Confiabilidade", "Diária", "Situação", ""]:
		var hl := UIKit.label(h, 15, UIKit.MUTED, true)
		if tips.has(h):
			hl.tooltip_text = tips[h]
			hl.mouse_filter = Control.MOUSE_FILTER_STOP
		g.add_child(hl)
	for id in c().employees:
		var e: Employee = c().employees[id]
		if e.is_hired() and e.employer_id != pb.id:
			continue
		g.add_child(UIKit.label("%s, %d" % [e.name, e.age], 17, UIKit.INK, true))
		g.add_child(UIKit.wrap_label(e.bio, 14, UIKit.MUTED, 300))
		g.add_child(UIKit.bar(e.atendimento, Color("#43a047"), 80))
		g.add_child(UIKit.bar(e.velocidade, Color("#1e88e5"), 80))
		g.add_child(UIKit.bar(e.confiabilidade, Color("#8e24aa"), 80))
		g.add_child(UIKit.label(Money.fmt(e.salary), 16))
		if e.is_hired():
			g.add_child(UIKit.label(("Na banca hoje" if e.present_today else "Faltou hoje") + " · satisfação %s" % Money.pct(e.satisfaction, 0), 14, UIKit.GREEN if e.present_today else UIKit.RED))
			g.add_child(UIKit.button("Dispensar", func() -> void: Game.act(BusinessService.dismiss(c(), pb.id, e.id)); rebuild()))
		else:
			g.add_child(UIKit.label("Disponível", 14, UIKit.MUTED))
			var hb := UIKit.button("Contratar", func() -> void:
				var r := Game.act(BusinessService.hire(c(), pb.id, e.id))
				if r.get("ok", false):
					EventBus.notify("%s começa a trabalhar na sua banca!" % e.name, "ok")
				rebuild())
			g.add_child(hb)
	content.add_child(g)
