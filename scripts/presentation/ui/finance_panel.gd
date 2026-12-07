extends GameWindow
## Painel financeiro (F): DRE, balanço, indicadores, dívida e lançamentos rastreáveis.

var period := 0   ## 0 hoje, 1 ontem, 2 acumulado


func refresh() -> void:
	var pb := c().player_business()
	title_label.text = "Finanças — %s" % pb.name
	UIKit.clear(content)
	var sel := UIKit.hbox(6)
	var names := ["Hoje", "Ontem", "Desde o início"]
	for i in range(3):
		sel.add_child(UIKit.button(("▶ " if i == period else "") + names[i], func() -> void: period = i; refresh()))
	content.add_child(sel)
	var day := c().day()
	var from_at := Clock.day_start(day)
	var to_at := c().now + 1
	if period == 1:
		from_at = Clock.day_start(day - 1)
		to_at = Clock.day_start(day)
	elif period == 2:
		from_at = 0
	var dre := pb.ledger.income_statement(from_at, to_at)
	var cols := UIKit.hbox(40)
	content.add_child(cols)

	var left := UIKit.vbox(4)
	left.add_child(UIKit.label("Demonstração de resultado", 20, UIKit.WOOD_DARK, true))
	var g := UIKit.grid(2, 30, 3)
	_row(g, "Faturamento", dre["faturamento"])
	_row(g, "(-) CMV", -int(dre["cmv"]))
	_row(g, "= Lucro bruto", dre["lucro_bruto"], true)
	for k in dre["despesas"]:
		_row(g, "(-) %s" % Ledger.ACCOUNTS[k]["name"], -int(dre["despesas"][k]))
	_row(g, "= Resultado líquido", dre["resultado"], true)
	left.add_child(g)
	left.add_child(UIKit.label("Margem bruta: %s" % Money.pct(dre["margem_bruta"]), 16, UIKit.MUTED))
	cols.add_child(left)

	var mid := UIKit.vbox(4)
	var bs := pb.ledger.balance_sheet()
	mid.add_child(UIKit.label("Balanço patrimonial", 20, UIKit.WOOD_DARK, true))
	var g2 := UIKit.grid(2, 30, 3)
	_row(g2, "Caixa", bs["caixa"])
	_row(g2, "Estoque (a custo)", bs["estoque"])
	_row(g2, "Equipamentos", bs["equipamentos"])
	_row(g2, "Ativo total", bs["ativo_total"], true)
	_row(g2, "Empréstimos", -int(bs["emprestimos"]))
	_row(g2, "Patrimônio líquido", bs["patrimonio_liquido"], true)
	mid.add_child(g2)
	cols.add_child(mid)

	var right := UIKit.vbox(6)
	right.add_child(UIKit.label("Dívida da enchente", 20, UIKit.WOOD_DARK, true))
	var debt := pb.ledger.balance("emprestimos")
	var due := int(c().cfg("debt_due_day", 20))
	if debt > 0:
		right.add_child(UIKit.label("Saldo devedor: %s" % Money.fmt(debt), 18, UIKit.RED, true))
		right.add_child(UIKit.label("Vence no fim do dia %d (faltam %d dias)" % [due, maxi(0, due - c().day())], 16, UIKit.INK))
		var pay := UIKit.hbox(6)
		for amt in [5000, 10000, 50000]:
			var b := UIKit.button("Pagar %s" % Money.fmt(amt), func() -> void: _pay(amt))
			b.disabled = pb.cash() < mini(amt, debt)
			pay.add_child(b)
		var all := UIKit.button("Quitar tudo", func() -> void: _pay(debt))
		all.disabled = pb.cash() < debt
		pay.add_child(all)
		right.add_child(pay)
		right.add_child(UIKit.wrap_label("Cuidado: pagar demais pode deixar você sem capital de giro para comprar mercadoria amanhã.", 14, UIKit.MUTED, 380))
	else:
		right.add_child(UIKit.label("QUITADA! A banca é sua de verdade.", 18, UIKit.GREEN, true))
	right.add_child(UIKit.separator())
	right.add_child(UIKit.label("Indicadores de hoje", 18, UIKit.WOOD_DARK, true))
	var ds := pb.day_stats
	var sales := int(ds.get("sales", 0))
	var served := int(ds.get("served", 0))
	var lost := int(ds.get("lost", 0))
	right.add_child(UIKit.label("Clientes atendidos: %d · perdidos: %d" % [served, lost], 16))
	right.add_child(UIKit.label("Ticket médio: %s" % (Money.fmt(int(ds.get("revenue", 0)) / maxi(served, 1)) if served > 0 else "-"), 16))
	var share := float(c().market_share_today().get(pb.id, 0.0))
	right.add_child(UIKit.label("Participação na feira hoje: %s" % Money.pct(share), 16, UIKit.BLUE, true))
	right.add_child(UIKit.label("Itens vendidos: %d" % sales, 16))
	cols.add_child(right)

	content.add_child(UIKit.separator())
	content.add_child(UIKit.label("Últimos lançamentos (partidas dobradas)", 18, UIKit.WOOD_DARK, true))
	var jg := UIKit.grid(4, 18, 2)
	var entries := pb.ledger.recent(14)
	entries.reverse()
	for e in entries:
		jg.add_child(UIKit.label("Dia %d %s" % [Clock.day_of(e["at"]), Clock.hhmm(Clock.minute_of_day(e["at"]))], 14, UIKit.MUTED))
		jg.add_child(UIKit.label(str(e["memo"]).left(60), 14))
		var d_txt := ""
		var c_txt := ""
		for line in e["lines"]:
			if int(line["debit"]) > 0:
				d_txt += "D %s %s  " % [Ledger.ACCOUNTS[line["account"]]["name"], Money.fmt(line["debit"])]
			if int(line["credit"]) > 0:
				c_txt += "C %s %s  " % [Ledger.ACCOUNTS[line["account"]]["name"], Money.fmt(line["credit"])]
		jg.add_child(UIKit.label(d_txt, 13, UIKit.GREEN))
		jg.add_child(UIKit.label(c_txt, 13, UIKit.RED))
	var sc := UIKit.scroll(220)
	sc.add_child(jg)
	content.add_child(sc)


func _row(g: GridContainer, name: String, value: int, bold: bool = false) -> void:
	g.add_child(UIKit.label(name, 17, UIKit.INK, bold))
	var l := UIKit.label(Money.fmt(value), 17, UIKit.money_color(value), bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	g.add_child(l)


func _pay(amount: int) -> void:
	var r := Game.act(BusinessService.pay_debt(c(), c().player_business_id, amount))
	if r.get("ok", false):
		EventBus.notify("Pagou %s à Cooperativa. Restam %s." % [Money.fmt(r["paid"]), Money.fmt(r["remaining"])], "ok")
	refresh()
