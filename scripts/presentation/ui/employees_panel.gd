extends GameWindow
## Contratação e gestão de funcionários (H).


func refresh() -> void:
	var pb := c().player_business()
	title_label.text = "Funcionários"
	UIKit.clear(content)
	content.add_child(UIKit.wrap_label("Ajudantes atendem a banca quando você não está nela (e em paralelo quando está). Recebem diária no fechamento do dia, apenas se vierem trabalhar. Máximo: 2.", 16, UIKit.MUTED, 900))
	var g := UIKit.grid(8, 14, 8)
	for h in ["Nome", "Perfil", "Atendimento", "Velocidade", "Confiabilidade", "Diária", "Situação", ""]:
		g.add_child(UIKit.label(h, 15, UIKit.MUTED, true))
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
			g.add_child(UIKit.button("Dispensar", func() -> void: Game.act(BusinessService.dismiss(c(), pb.id, e.id)); refresh()))
		else:
			g.add_child(UIKit.label("Disponível", 14, UIKit.MUTED))
			var hb := UIKit.button("Contratar", func() -> void:
				var r := Game.act(BusinessService.hire(c(), pb.id, e.id))
				if r.get("ok", false):
					EventBus.notify("%s começa a trabalhar na sua banca!" % e.name, "ok")
				refresh())
			g.add_child(hb)
	content.add_child(g)
