extends GameWindow
## Concorrência e mercado (M) — e conversa com um feirante concorrente.
## Só mostra informação pública: preços expostos, movimento e reputação percebida.

const JORGE_LINES := [
	"Ô, vizinho! Freguês aqui gosta é de preço. Mas verdura murcha ninguém leva, nem de graça.",
	"Ouvi dizer que o tomate vai subir. Seca lá em Paty do Alferes...",
	"A Chef Renata só compra coisa boa e paga bem. Chega cedinho!",
	"Esse pessoal do Vértice tem dinheiro que não acaba. Mas freguês de feira é fiel a quem trata bem.",
	"Depois do meio-dia aparece o Tião caçando xepa. Se sobrou verdura, é hora de baixar o preço.",
]
const FATIMA_LINES := [
	"Queijo frescal sem caixa térmica? Estraga em dois dias, querida.",
	"Ovo caipira vende todo dia. Doce de leite é pra quem tem paciência.",
	"A Serra Azul entrega direitinho, mas o frete pesa no começo.",
]
const VERTICE_LINES := [
	"Augusto Valença manda lembranças. Nossa proposta continua de pé... por enquanto.",
	"Escala, eficiência, preço baixo. É assim que se ganha uma feira.",
]


var tab := 0          ## 0 = visão geral, 1 = por que compram (REF-02)
var why_pid := ""
var why_profile := 0


func _init() -> void:
	super._init()
	listen_all_businesses = true   ## mostra preços e movimento dos concorrentes


func refresh() -> void:
	clear_content()
	var focus_id := str(context.get("business_id", ""))
	if focus_id != "":
		var fb := c().get_business(focus_id)
		title_label.text = fb.name
		var lines: Array = JORGE_LINES if focus_id == "seu_jorge" else (FATIMA_LINES if focus_id == "emporio_fatima" else VERTICE_LINES)
		var line: String = lines[(c().day() * 7 + c().minute_of_day() / 60) % lines.size()]
		content.add_child(UIKit.wrap_label("%s: \"%s\"" % [fb.owner_name.split(" (")[0], line], 18, UIKit.WOOD_DARK, 820))
		content.add_child(UIKit.separator())
	else:
		title_label.text = "Concorrência na Feira da Vila Esperança"
	var tabs := UIKit.hbox(6)
	for i in range(2):
		var names := ["Preços e participação", "Por que compram"]
		var tb := UIKit.button(("▶ " if i == tab else "") + names[i], func() -> void:
			tab = i
			rebuild())
		tb.set_meta("tut_target", "market_why" if i == 1 else "")
		tabs.add_child(tb)
	content.add_child(tabs)
	if tab == 1:
		_build_why()
		return
	var pb := c().player_business()
	var shares := c().market_share_today()
	var g := UIKit.grid(5, 18, 6)
	for h in ["Banca", "Dono", "Reputação", "Vendas hoje (share)", "Atendidos/perdidos"]:
		g.add_child(UIKit.label(h, 15, UIKit.MUTED, true))
	for b in c().active_businesses():
		var row_color := UIKit.BLUE if b.is_player() else UIKit.INK
		var nl := UIKit.hbox(6)
		nl.add_child(UIKit.swatch(b.color))
		nl.add_child(UIKit.label(b.name, 17, row_color, true))
		g.add_child(nl)
		var war := str(b.ai.get("mode", "")) == "guerra de preços"
		var stance := str(b.ai.get("stance", ""))
		var tag := "  ⚔ guerra de preços" if war else ("  · postura: %s" % stance if stance != "" else "")
		if not b.is_open and not b.is_player():
			tag += "  (em outra feira hoje)"
		var ol := UIKit.label(b.owner_name + tag, 15, UIKit.RED if war else UIKit.MUTED, war)
		var log: Array = b.ai.get("stance_log", [])
		if not log.is_empty():
			var lines := PackedStringArray()
			for e in log:
				lines.append("Dia %d: %s" % [int(e["day"]), e["text"]])
			ol.tooltip_text = "\n".join(lines)
			ol.mouse_filter = Control.MOUSE_FILTER_STOP
		g.add_child(ol)
		g.add_child(UIKit.bar(b.reputation / 100.0, Color("#f9a825"), 100))
		var sh := float(shares.get(b.id, 0.0))
		var sb := UIKit.hbox(6)
		sb.add_child(UIKit.bar(sh, b.color, 140))
		sb.add_child(UIKit.label(Money.pct(sh), 15, row_color))
		g.add_child(sb)
		g.add_child(UIKit.label("%d / %d" % [int(b.day_stats.get("served", 0)), int(b.day_stats.get("lost", 0))], 15))
	content.add_child(g)
	content.add_child(UIKit.separator())
	content.add_child(UIKit.label("Preços nas plaquinhas (hoje)", 19, UIKit.WOOD_DARK, true))
	var bs := c().active_businesses()
	var pg := UIKit.grid(bs.size() + 2, 16, 3)
	pg.add_child(UIKit.label("Produto", 15, UIKit.MUTED, true))
	pg.add_child(UIKit.label("Ref.", 15, UIKit.MUTED, true))
	for b in bs:
		pg.add_child(UIKit.label(b.name.replace("Banca do ", "").replace("Banca da ", ""), 15, UIKit.BLUE if b.is_player() else UIKit.MUTED, true))
	for pid in c().catalog.order:
		var shown := false
		for b in bs:
			if b.display.has(pid) and b.inventory.qty(pid, "banca") > 0:
				shown = true
		if not shown:
			continue
		var ph := UIKit.hbox(6)
		ph.add_child(UIKit.product_icon(pid, 2))
		ph.add_child(UIKit.label(c().catalog.get_product(pid).name, 15))
		pg.add_child(ph)
		pg.add_child(UIKit.label(Money.fmt(c().reference_price(pid)), 14, UIKit.MUTED))
		var low := 0
		for b in bs:
			if b.display.has(pid) and b.inventory.qty(pid, "banca") > 0:
				var p := b.price_of(pid, c().xepa_discount())
				if low == 0 or p < low:
					low = p
		for b in bs:
			if b.display.has(pid) and b.inventory.qty(pid, "banca") > 0:
				var p := b.price_of(pid, c().xepa_discount())
				pg.add_child(UIKit.label(Money.fmt(p), 15, UIKit.GREEN if p == low else UIKit.INK, p == low))
			else:
				pg.add_child(UIKit.label("—", 15, UIKit.MUTED))
	var sc := scroll_area("principal", 300)
	sc.add_child(pg)
	content.add_child(sc)
	if not c().market_history.is_empty():
		content.add_child(UIKit.separator())
		var hist := "Sua participação nos últimos dias: "
		for h in c().market_history.slice(maxi(0, c().market_history.size() - 7)):
			var tot := int(h["total"])
			var mine := int((h["sales"] as Dictionary).get(pb.id, 0))
			hist += "D%d %s   " % [int(h["day"]), Money.pct(float(mine) / maxf(1.0, tot), 0)]
		content.add_child(UIKit.label(hist, 15, UIKit.BLUE))
	_build_radio()


## REF-05: eventos de mercado em vigor e as últimas notícias da rádio da feira.
func _build_radio() -> void:
	var evs := MarketEvents.active_list(c())
	var news := MarketEvents.radio_list(c())
	if evs.is_empty() and news.is_empty():
		return
	content.add_child(UIKit.separator())
	content.add_child(UIKit.icon_label("megaphone", "Rádio da feira", 19, UIKit.WOOD_DARK, true, 2))
	for ev in evs:
		var tag := str({"procura": "Procura", "compra_grande": "CEASA", "saturacao": "Saturação"}.get(str(ev["kind"]), ""))
		content.add_child(UIKit.wrap_label("%s (até o dia %d): %s" % [tag, int(ev["until_day"]), ev["text"]], 15, UIKit.RED if str(ev["kind"]) != "procura" else UIKit.GREEN, 860))
	var live := {}
	for ev in evs:
		live[str(ev["text"])] = true
	var shown := news.filter(func(n: Dictionary) -> bool: return not live.has(str(n["text"])))
	shown = shown.slice(maxi(0, shown.size() - 5))
	shown.reverse()
	for n in shown:
		content.add_child(UIKit.label("Dia %d · %s" % [int(n["day"]), n["text"]], 14, UIKit.MUTED))



## REF-02: para um produto e um perfil de freguês típico, por que cada banca atrai ou espanta.
## A barra sai de DemandModel.utility_parts, o mesmo cálculo que o freguês usa para escolher.
func _build_why() -> void:
	var pids: Array = []
	for pid in c().catalog.order:
		for b in c().active_businesses():
			if b.is_open and b.display.has(pid) and b.inventory.qty(pid, "banca") > 0:
				pids.append(pid)
				break
	if pids.is_empty():
		content.add_child(UIKit.wrap_label("Ninguém tem mercadoria exposta agora. Volte quando a feira estiver montada.", 16, UIKit.MUTED, 760))
		return
	if not pids.has(why_pid):
		why_pid = pids[0] if not pids.has("tomate") else "tomate"
	why_profile = clampi(why_profile, 0, c().profiles.size() - 1)
	var prof: CustomerProfile = c().profiles[why_profile]
	var sel := UIKit.hbox(10)
	sel.add_child(UIKit.label("Produto:", 15, UIKit.MUTED))
	sel.add_child(UIKit.button("<", func() -> void: _cycle_pid(pids, -1)))
	var ph := UIKit.hbox(6)
	ph.add_child(UIKit.product_icon(why_pid, 2))
	ph.add_child(UIKit.label(c().catalog.get_product(why_pid).name, 17, UIKit.INK, true))
	sel.add_child(ph)
	sel.add_child(UIKit.button(">", func() -> void: _cycle_pid(pids, 1)))
	sel.add_child(UIKit.label("   Freguês:", 15, UIKit.MUTED))
	sel.add_child(UIKit.button(prof.name + " (trocar)", func() -> void:
		why_profile = (why_profile + 1) % c().profiles.size()
		rebuild()))
	content.add_child(sel)
	var shopper := DemandModel.typical_shopper(prof)
	var rows: Array = []
	var max_abs := 0.1
	for b in c().active_businesses():
		if not b.is_open:
			continue
		var parts := DemandModel.utility_parts(c(), shopper, b, why_pid)
		if parts.is_empty():
			continue
		rows.append([b, parts])
		var pos := 0.0
		var neg := 0.0
		for k in WhyBar.ORDER:
			var v := float(parts[k])
			if v >= 0.0:
				pos += v
			else:
				neg -= v
		max_abs = maxf(max_abs, maxf(pos, neg))
	rows.sort_custom(func(x: Array, y: Array) -> bool: return float(x[1]["total"]) > float(y[1]["total"]))
	var g := UIKit.grid(4, 14, 6)
	for h in ["Banca", "Preço", "", "Saldo"]:
		g.add_child(UIKit.label(h, 15, UIKit.MUTED, true))
	for r in rows:
		var b: Business = r[0]
		var parts: Dictionary = r[1]
		var nl := UIKit.hbox(6)
		nl.add_child(UIKit.swatch(b.color))
		nl.add_child(UIKit.label(b.name, 16, UIKit.BLUE if b.is_player() else UIKit.INK, b.is_player()))
		g.add_child(nl)
		g.add_child(UIKit.label(Money.fmt(int(parts["price"])), 15))
		g.add_child(WhyBar.new(parts, max_abs, b.is_player()))
		var tot := float(parts["total"])
		g.add_child(UIKit.label("%+.2f" % tot, 15, UIKit.GREEN if tot > 0.0 else UIKit.RED, true))
	content.add_child(g)
	var legend := UIKit.hbox(14)
	for k in WhyBar.ORDER:
		var lb := UIKit.hbox(4)
		var sw := ColorRect.new()
		sw.color = WhyBar.COLORS[k]
		sw.custom_minimum_size = Vector2(14, 14)
		lb.add_child(sw)
		lb.add_child(UIKit.label({"preco": "Preço (quanto abaixo do que ele pagaria)", "qualidade": "Qualidade do lote", "freguesia": "Freguesia (reputação, fidelidade, pregão, toldo, fila)"}[k], 14, UIKit.INK))
		legend.add_child(lb)
	content.add_child(legend)
	content.add_child(UIKit.wrap_label(_why_hint(rows), 15, UIKit.BLUE, 820))
	content.add_child(UIKit.wrap_label("O freguês escolhe a banca com o maior saldo (mais um pouco de sorte). À direita do traço, a parcela atrai; à esquerda, espanta.", 14, UIKit.MUTED, 820))


func _cycle_pid(pids: Array, d: int) -> void:
	why_pid = pids[(pids.find(why_pid) + d + pids.size()) % pids.size()]
	rebuild()


## Uma frase comparando a sua banca com a melhor concorrente nesse produto.
func _why_hint(rows: Array) -> String:
	var mine: Dictionary = {}
	var best: Array = []
	for r in rows:
		if (r[0] as Business).is_player():
			mine = r[1]
		elif best.is_empty():
			best = r
	if mine.is_empty():
		return "Você não está vendendo esse produto agora."
	if best.is_empty():
		return "Só você vende esse produto hoje."
	var other: Dictionary = best[1]
	var who := (best[0] as Business).owner_name.split(" (")[0]
	var diffs := {}
	for k in WhyBar.ORDER:
		diffs[k] = float(mine[k]) - float(other[k])
	var worst := "preco"
	var top := "preco"
	for k in WhyBar.ORDER:
		if float(diffs[k]) < float(diffs[worst]):
			worst = k
		if float(diffs[k]) > float(diffs[top]):
			top = k
	var names := {"preco": "no preço", "qualidade": "na qualidade", "freguesia": "na freguesia"}
	if float(mine["total"]) >= float(other["total"]):
		return "Você ganha de %s %s." % [who, names[top]]
	return "%s ganha de você %s; a sua ganha %s." % [who, names[worst], names[top]] if float(diffs[top]) > 0.0 else "%s ganha de você %s." % [who, names[worst]]
