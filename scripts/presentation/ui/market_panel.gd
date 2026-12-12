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
