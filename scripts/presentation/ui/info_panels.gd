extends GameWindow
## Painéis de texto: missões (J), controles (F1) e relatório do dia.

var kind := "quests"
var report: Dictionary = {}


func refresh() -> void:
	clear_content()
	match kind:
		"quests":
			_quests()
		"help":
			_help()
		"report":
			_report()


func _quests() -> void:
	if bool(c().flags.get("chapter1_complete", false)):
		title_label.text = "Epílogo — Depois da enchente"
		content.add_child(UIKit.wrap_label("Capítulo 1 concluído! Agora transforme a Banca da Cida na melhor da região e mande o Vértice embora da Vila Esperança." if not bool(c().flags.get("epilogue_complete", false)) else "Todo o conteúdo do protótipo foi concluído. Siga jogando livremente!", 17, UIKit.WOOD_DARK, 820))
	else:
		title_label.text = "Capítulo 1 — A feira resiste"
		var due := int(c().cfg("debt_due_day", 20))
		content.add_child(UIKit.wrap_label("Objetivo do capítulo, até o fim do dia %d: quitar a dívida da enchente e mostrar que a Banca da Cida ainda é a alma da feira (%s das vendas em um dia)." % [due, Money.pct(float(c().cfg("victory_market_share", 0.3)), 0)], 17, UIKit.WOOD_DARK, 820))
		var left := QuestService.days_left(c())
		content.add_child(UIKit.label("Hoje é o último dia do prazo!" if left <= 0 else ("Faltam %d dias, contando hoje." % (left + 1)), 18, UIKit.RED if left <= 3 else UIKit.BLUE, true))
		var debt := c().player_business().ledger.balance("emprestimos")
		var share := float(c().flags.get("goal_share", 0.0))
		var goal := float(c().cfg("victory_market_share", 0.3))
		content.add_child(UIKit.label(("✔ Dívida quitada" if debt <= 0 else "● Dívida: falta %s" % Money.fmt(debt)), 16, UIKit.GREEN if debt <= 0 else UIKit.INK))
		content.add_child(UIKit.label(("✔ " if share >= goal else "● ") + "Melhor dia na feira: %s de %s" % [Money.pct(share, 0), Money.pct(goal, 0)], 16, UIKit.GREEN if share >= goal else UIKit.INK))
		content.add_child(UIKit.wrap_label("Sem a dívida paga no prazo, a banca é perdida. Com a dívida paga mas sem os %s, a banca fica, mas o capítulo termina numa vitória apertada." % Money.pct(goal, 0), 14, UIKit.MUTED, 820))
	content.add_child(UIKit.separator())
	for id in c().quests.get("active", []):
		var q: Dictionary = QuestService.QUESTS[id]
		content.add_child(UIKit.label(("★ " if q.get("main", false) else "● ") + str(q["title"]), 19, UIKit.BLUE, true))
		content.add_child(UIKit.wrap_label(str(q["desc"]), 16, UIKit.INK, 820))
	var done: Array = c().quests.get("done", [])
	var failed: Array = c().quests.get("failed", [])
	if not done.is_empty() or not failed.is_empty():
		content.add_child(UIKit.separator())
		for id in done:
			content.add_child(UIKit.label("✔ " + str(QuestService.QUESTS[id]["title"]), 15, UIKit.GREEN))
		for id in failed:
			content.add_child(UIKit.label("✘ %s (prazo vencido)" % QuestService.QUESTS[id]["title"], 15, UIKit.RED))


func _help() -> void:
	title_label.text = "Como jogar"
	var lines := [
		["WASD / setas", "Andar"], ["E", "Interagir (banca, Seu Tonhão, orelhão, pessoas)"],
		["G", "Pregão: gritar ofertas perto da sua banca (atrai clientes, gasta energia)"],
		["Y / C / N", "Pechincha: aceitar · meio a meio (contraproposta) · recusar"],
		["F", "Finanças (resultado, balanço, dívida)"], ["I", "Estoque por lote"],
		["H", "Funcionários"], ["P", "Fornecedores (pedido por telefone)"],
		["M", "Concorrência e preços da feira"], ["B", "Melhorias da banca"], ["J", "Missões"],
		["Espaço", "Pausar"], ["1 · 2 · 3 · 4", "Velocidade 1x · 2x · 4x · 8x"],
		["Roda do mouse", "Zoom (afaste para ver a feira toda)"], ["F5 / F9", "Salvar / carregar"], ["Esc", "Fechar janela / menu"],
	]
	var g := UIKit.grid(2, 24, 4)
	for l in lines:
		g.add_child(UIKit.label(l[0], 17, UIKit.WOOD_DARK, true))
		g.add_child(UIKit.label(l[1], 17))
	content.add_child(g)
	content.add_child(UIKit.separator())
	content.add_child(UIKit.wrap_label("O dia: CEASA abre às 04:00 e fecha às 11:00. A feira funciona das 07:00 às 13:00; depois das 12:00 é a xepa. Após as 13:00 encerre o dia para ver o relatório (às 20:00 ele fecha sozinho). Cliente só compra se houver alguém atendendo: você perto da banca ou um ajudante.", 16, UIKit.INK, 820))
	content.add_child(UIKit.wrap_label("Clientes comparam preço, qualidade (frescor), reputação e fidelidade. Preço muito alto: vão ao vizinho ou pechincham. Mercadoria velha perde qualidade e vence — vira perda no balanço.", 16, UIKit.INK, 820))
	content.add_child(UIKit.separator())
	content.add_child(UIKit.label("Leia a freguesia pelos balões", 17, UIKit.WOOD_DARK, true))
	var bal := UIKit.grid(2, 18, 6)
	for row in [["heart", "Gostou do preço e comprou"], ["happy", "Comprou satisfeito"], ["pricey", "Achou caro — vai procurar o vizinho"], ["angry", "Mercadoria passada / sem o produto"], ["cash", "Quer pechinchar (Y / C / N)"]]:
		bal.add_child(UIKit.icon(row[0], 3))
		bal.add_child(UIKit.label(row[1], 16))
	content.add_child(bal)
	content.add_child(UIKit.wrap_label("O Caderno da Cida (tutorial) ensina tudo passo a passo; dá para desligar ou refazer no menu de pausa (Esc).", 16, UIKit.INK, 820))
	content.add_child(UIKit.wrap_label("A seta amarela aponta para o próximo objetivo da missão. Na fila, a barrinha sobre o freguês mostra a paciência: quando acaba, ele vai embora.", 16, UIKit.INK, 820))


func _report() -> void:
	var dre: Dictionary = report["dre"]
	title_label.text = "Fechamento do dia %d — %s" % [int(report["day"]), str(report["date"])]
	var cols := UIKit.hbox(50)
	var g := UIKit.grid(2, 30, 3)
	_row(g, "Faturamento", dre["faturamento"])
	_row(g, "(-) Custo da mercadoria", -int(dre["cmv"]))
	_row(g, "= Lucro bruto", dre["lucro_bruto"], true)
	for k in dre["despesas"]:
		if int(dre["despesas"][k]) != 0:
			_row(g, "(-) %s" % Ledger.ACCOUNTS[k]["name"], -int(dre["despesas"][k]))
	_row(g, "= Resultado do dia", dre["resultado"], true)
	cols.add_child(g)
	var right := UIKit.vbox(4)
	right.add_child(UIKit.label("Clientes atendidos: %d" % int(report["served"]), 17))
	right.add_child(UIKit.label("Clientes perdidos: %d" % int(report["lost"]), 17, UIKit.RED if int(report["lost"]) > int(report["served"]) else UIKit.INK))
	right.add_child(UIKit.label("Participação na feira: %s" % Money.pct(float(report["share"])), 18, UIKit.BLUE, true))
	right.add_child(UIKit.label("Vendas totais da feira: %s" % Money.fmt(int(report["feira_total"])), 16, UIKit.MUTED))
	right.add_child(UIKit.label("Reputação: %.0f/100 · Clima: %s" % [float(report["reputation"]), str(report["weather"])], 16, UIKit.MUTED))
	right.add_child(UIKit.label("Caixa agora: %s" % Money.fmt(int(report["balance"]["caixa"])), 18, UIKit.GREEN, true))
	right.add_child(UIKit.label("Dívida: %s" % Money.fmt(int(report["balance"]["emprestimos"])), 17, UIKit.RED))
	cols.add_child(right)
	content.add_child(cols)
	var sold: Dictionary = report["sold_units"]
	if not sold.is_empty():
		var parts: Array = []
		for pid in sold:
			var p := c().catalog.get_product(pid)
			parts.append("%s: %d %s" % [p.name, int(sold[pid]), p.unit])
		content.add_child(UIKit.separator())
		content.add_child(UIKit.wrap_label("Mais vendidos: " + ", ".join(parts), 15, UIKit.INK, 820))
	content.add_child(UIKit.separator())
	content.add_child(UIKit.wrap_label(_tip(report), 16, UIKit.WOOD_DARK, 820))
	content.add_child(UIKit.label("Jogo salvo automaticamente. Um novo dia começa às 05:00.", 14, UIKit.MUTED))


func _tip(r: Dictionary) -> String:
	var dre: Dictionary = r["dre"]
	if int(dre["faturamento"]) == 0:
		return "Dica da Cida: banca vazia não vende, meu bem. Cedo na CEASA, depois fique na banca para atender!"
	if int(r["lost"]) > int(r["served"]):
		return "Dica da Cida: muita gente foi embora sem comprar. Preço alto, fila ou banca sem ninguém? Um ajudante (H) resolve a última."
	if int(dre["despesas"].get("perdas", 0)) > int(dre["lucro_bruto"]) * 0.3:
		return "Dica da Cida: jogou muita coisa fora! Compre menos perecível ou use a xepa depois do meio-dia."
	if float(dre["margem_bruta"]) < 0.2:
		return "Dica da Cida: margem apertada. Preço baixo atrai, mas tem que sobrar pra pagar a dívida."
	return "Dica da Cida: bom dia de trabalho! Guarde um pouco para a dívida, mas não fique sem capital de giro."


func _row(g: GridContainer, name: String, value: int, bold: bool = false) -> void:
	g.add_child(UIKit.label(name, 18, UIKit.INK, bold))
	var l := UIKit.label(Money.fmt(value), 18, UIKit.money_color(value), bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	g.add_child(l)
