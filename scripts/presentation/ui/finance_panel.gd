extends GameWindow
## Painel financeiro (F): DRE, balanço, indicadores, dívida e lançamentos rastreáveis.

var period := 0   ## 0 hoje, 1 ontem, 2 acumulado, 3 histórico (gráfico)


func refresh() -> void:
	var pb := c().player_business()
	title_label.text = "Finanças — %s" % pb.name
	clear_content()
	var sel := UIKit.hbox(6)
	var names := ["Hoje", "Ontem", "Desde o início", "Histórico"]
	for i in range(4):
		sel.add_child(UIKit.button(("▶ " if i == period else "") + names[i], func() -> void: period = i; rebuild()))
	content.add_child(sel)
	if period == 3:
		_history(pb)
		return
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
	if int(dre.get("outras_receitas", 0)) > 0:
		_row(g, "(+) Rendimentos da aplicação", dre["outras_receitas"])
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
	if int(bs["fiado"]) > 0:
		_row(g2, "Fiado a receber", bs["fiado"])
	if int(bs["aplicacao"]) > 0:
		_row(g2, "Aplicação", bs["aplicacao"])
	_row(g2, "Ativo total", bs["ativo_total"], true)
	_row(g2, "Empréstimos", -int(bs["emprestimos"]))
	if int(bs["contas_pagar"]) > 0:
		_row(g2, "Contas a pagar", -int(bs["contas_pagar"]))
	if int(bs["microcredito"]) > 0:
		_row(g2, "Microcrédito", -int(bs["microcredito"]))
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
		var every := int(c().cfg("loan_installment_every", 5))
		var next_due := (c().day() / every + (0 if c().day() % every == 0 else 1)) * every
		var minimum := mini(int(c().cfg("loan_installment", 30000)), debt)
		var paid_w := int(c().flags.get("loan_paid_window", 0))
		right.add_child(UIKit.label("Juros: %.1f%% ao dia (%s hoje)" % [FinanceService.daily_rate(c()) * 100.0, Money.fmt(int(round(debt * FinanceService.daily_rate(c()))))], 15, UIKit.INK))
		right.add_child(UIKit.label(("Parcela mínima de %s no dia %d: já pago %s" % [Money.fmt(minimum), next_due, Money.fmt(mini(paid_w, minimum))]) if paid_w < minimum else "Parcela mínima do dia %d já está paga." % next_due, 15, UIKit.INK if paid_w < minimum else UIKit.GREEN))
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
	_build_credit(right, pb)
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
	var sc := scroll_area("principal", 220)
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
	rebuild()


## Histórico diário (últimos 14 dias fechados): faturamento, resultado e participação na feira.
func _history(pb: Business) -> void:
	var days: Array = []
	for h in c().market_history:
		days.append(h)
	days = days.slice(maxi(0, days.size() - 14))
	if days.is_empty():
		content.add_child(UIKit.label("Feche o primeiro dia para ver o histórico.", 18, UIKit.MUTED))
		return
	var rows: Array = []
	var top := 1
	for h in days:
		var d := int(h["day"])
		var dre := pb.ledger.income_statement(Clock.day_start(d), Clock.day_start(d + 1))
		var rev := int(dre["faturamento"])
		var res := int(dre["resultado"])
		var total := int(h["total"])
		var share := float(int((h["sales"] as Dictionary).get(pb.id, 0))) / float(total) if total > 0 else 0.0
		rows.append({"day": d, "rev": rev, "res": res, "share": share})
		top = maxi(top, maxi(rev, absi(res)))
	content.add_child(UIKit.label("Faturamento (laranja) e resultado (verde/vermelho) por dia · linha azul = participação na feira", 16, UIKit.MUTED))
	var chart := Control.new()
	chart.custom_minimum_size = Vector2(1100, 300)
	chart.draw.connect(func() -> void: _draw_chart(chart, rows, top))
	content.add_child(chart)
	var g := UIKit.grid(5, 30, 2)
	for t in ["Dia", "Faturamento", "Resultado", "Participação", "Margem"]:
		g.add_child(UIKit.label(t, 15, UIKit.WOOD_DARK, true))
	var rev_rows := rows.duplicate()
	rev_rows.reverse()
	for r in rev_rows.slice(0, 7):
		g.add_child(UIKit.label("Dia %d" % r["day"], 15))
		g.add_child(UIKit.label(Money.fmt(r["rev"]), 15))
		g.add_child(UIKit.label(Money.fmt(r["res"]), 15, UIKit.money_color(r["res"])))
		g.add_child(UIKit.label(Money.pct(r["share"], 0), 15, UIKit.BLUE))
		g.add_child(UIKit.label(Money.pct(float(r["res"]) / float(r["rev"]), 0) if int(r["rev"]) > 0 else "-", 15, UIKit.MUTED))
	content.add_child(g)


func _draw_chart(ch: Control, rows: Array, top: int) -> void:
	var w := ch.size.x
	var h := ch.size.y
	var pad_l := 70.0
	var base := h * 0.72
	var up := base - 16.0
	var down := h - base - 22.0
	var font := ch.get_theme_default_font()
	ch.draw_line(Vector2(pad_l, base), Vector2(w - 50.0, base), Color(0.3, 0.2, 0.1, 0.6), 2.0)
	ch.draw_string(font, Vector2(0, 20), Money.fmt(top).replace(",00", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.MUTED)
	ch.draw_string(font, Vector2(0, base + 5), "R$ 0", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.MUTED)
	var pad_r := 50.0
	ch.draw_string(font, Vector2(w - pad_r + 6, base - up + 5), "100%", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#1565c0"))
	ch.draw_string(font, Vector2(w - pad_r + 6, base - up * 0.5 + 5), "50%", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#1565c0"))
	ch.draw_dashed_line(Vector2(pad_l, base - up * 0.5), Vector2(w - pad_r, base - up * 0.5), Color(0.08, 0.4, 0.75, 0.25), 1.0, 6.0)
	w -= pad_r
	var slot := (w - pad_l) / float(maxi(rows.size(), 1))
	var bw := minf(28.0, slot * 0.32)
	var pts := PackedVector2Array()
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var x := pad_l + slot * (i + 0.5)
		var rh := float(r["rev"]) / float(top) * up
		ch.draw_rect(Rect2(x - bw - 2, base - rh, bw, rh), Color("#e67e22"))
		var res := float(r["res"]) / float(top)
		if res >= 0.0:
			ch.draw_rect(Rect2(x + 2, base - res * up, bw, res * up), Color("#2e7d32"))
		else:
			ch.draw_rect(Rect2(x + 2, base, bw, minf(-res * up, down)), Color("#c62828"))
		ch.draw_string(font, Vector2(x - 20, h - 4), "D%d" % r["day"], HORIZONTAL_ALIGNMENT_CENTER, 40, 13, UIKit.INK)
		pts.append(Vector2(x, base - float(r["share"]) * up))
	if pts.size() >= 2:
		ch.draw_polyline(pts, Color("#1565c0"), 3.0, true)
	for pt in pts:
		ch.draw_circle(pt, 4.0, Color("#1565c0"))

## GD-03: caderninho do fiado e microcrédito da cooperativa.
func _build_credit(box: VBoxContainer, pb: Business) -> void:
	box.add_child(UIKit.label("Crédito", 18, UIKit.WOOD_DARK, true))
	var fb := UIKit.button("Vender fiado: %s" % ("SIM" if pb.fiado else "não"), func() -> void:
		pb.fiado = not pb.fiado
		Game.flush()
		rebuild())
	fb.tooltip_text = "Freguês sem o dinheiro todo leva e paga em até %d dias (até %s por compra, %s no total). Fica mais fiel — mas alguns dão calote." % [int(c().cfg("fiado_days", 7)), Money.fmt(int(c().cfg("fiado_max_sale", 2500))), Money.fmt(int(c().cfg("fiado_limit", 40000)))]
	box.add_child(fb)
	if not pb.receivables.is_empty():
		box.add_child(UIKit.label("No caderninho: %d fregueses, %s" % [pb.receivables.size(), Money.fmt(CreditService.receivables_total(pb))], 15, UIKit.INK))
	var ap := pb.ledger.balance("aplicacao")
	var arow := UIKit.hbox(6)
	arow.add_child(UIKit.label("Aplicação: %s" % Money.fmt(ap), 15, UIKit.INK))
	for amt in [10000, 50000]:
		var db := UIKit.button("Aplicar %s" % Money.fmt(amt), func() -> void:
			Game.act(CreditService.deposit(c(), pb.id, amt)); rebuild())
		db.disabled = pb.cash() < amt
		db.tooltip_text = "Rende %.2f%% ao dia. Dinheiro aplicado não fica à mão para comprar mercadoria." % (float(c().cfg("savings_daily_rate", 0.0005)) * 100.0)
		arow.add_child(db)
	var wb := UIKit.button("Resgatar tudo", func() -> void:
		Game.act(CreditService.withdraw(c(), pb.id, ap)); rebuild())
	wb.disabled = ap <= 0
	arow.add_child(wb)
	box.add_child(arow)
	var mbal := pb.ledger.balance("microcredito")
	if mbal > 0:
		box.add_child(UIKit.label("Microcrédito: deve %s · parcela de %s no dia %d" % [Money.fmt(mbal), Money.fmt(int(pb.micro.get("installment", 0))), int(pb.micro.get("next_due", 0))], 15, UIKit.RED if int(pb.micro.get("late", 0)) > 0 else UIKit.INK))
		var pm := UIKit.button("Quitar microcrédito", func() -> void:
			Game.act(CreditService.pay_micro(c(), pb.id, mbal)); rebuild())
		pm.disabled = pb.cash() < mbal
		box.add_child(pm)
	else:
		var row := UIKit.hbox(6)
		for amt in CreditService.MICRO_OPTIONS:
			var mb := UIKit.button("Pegar %s" % Money.fmt(amt), func() -> void:
				var r := Game.act(CreditService.take_micro(c(), pb.id, amt))
				if r.get("ok", false):
					EventBus.notify("Microcrédito liberado: %s. Parcela semanal de %s." % [Money.fmt(amt), Money.fmt(int(r["installment"]))], "ok")
				rebuild())
			mb.tooltip_text = "Cooperativa da Vila: %.1f%% ao dia, 4 parcelas semanais. Atrasou, paga multa e perde reputação." % (float(c().cfg("micro_daily_rate", 0.002)) * 100.0)
			row.add_child(mb)
		box.add_child(row)
