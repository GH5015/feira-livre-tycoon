extends GameWindow
## Gestão da banca: organizar estoque, expor produtos, definir preços, xepa e melhorias.
## Quantidades, frescor, custo, preço e margem mudam no lugar (`update_live`); a tela só é
## remontada quando muda o que define linhas e botões (`structure_key`).

const FRESH := Color("#43a047")
const ROTTEN := Color("#e53935")

var tab := 0
var world: Node = null
var _rows: Dictionary = {}          ## product_id -> {cart, stall, transit, bar, left, cost, price, ref, margin}
var _cash_label: Label = null


func _init() -> void:
	super._init()
	refresh_on_tick = true


func _title(pb: Business) -> String:
	return "%s — reputação %.0f/100" % [pb.name, pb.reputation]


func structure_key() -> String:
	var pb := c().player_business()
	var parts := PackedStringArray([str(tab)])
	if tab == 1:
		for u in c().cfg("upgrades", []):
			parts.append("%s:%s:%s" % [u["id"], pb.has_upgrade(u["id"]), pb.cash() >= int(u["price"])])
		return "|".join(parts)
	if tab == 2:
		parts.append_array([str(pb.cash()), str(pb.stats.get("ad_until_day", -1)), JSON.stringify(pb.stats.get("branch", {})), JSON.stringify(pb.stats.get("contracts", [])), str(pb.inventory.products_in("banca2")), str(ExpansionService.has_kombi(pb))])
		for e in c().hired_by(pb.id):
			parts.append("%s:%s" % [e.id, e.assignment])
		return "|".join(parts)
	parts.append_array([str(_near()), str(pb.xepa), str(pb.display.size()), str(pb.effective_slots()), str(pb.inventory.products_in("carrinho").size())])
	for e in c().hired_by(pb.id):
		parts.append("%s:%s" % [e.id, e.present_today])
	for pid in _visible_products(pb):
		parts.append("%s:%s" % [pid, pb.display.has(pid)])
	return "|".join(parts)


func refresh() -> void:
	var pb := c().player_business()
	title_label.text = _title(pb)
	clear_content()
	_rows.clear()
	_cash_label = null
	var tabs := UIKit.hbox(6)
	for i in range(3):
		var names := ["Estoque, exposição e preços", "Melhorias da banca", "Expansão"]
		var b := UIKit.button(("▶ " if i == tab else "") + names[i], func() -> void:
			tab = i
			if i == 1:
				Tutorial.note_panel(c(), "upgrades")
			rebuild())
		tabs.add_child(b)
	content.add_child(tabs)
	if tab == 0:
		_build_stock(pb)
	elif tab == 1:
		_build_upgrades(pb)
	else:
		_build_expansion(pb)


func update_live() -> void:
	var pb := c().player_business()
	title_label.text = _title(pb)
	if _cash_label:
		_cash_label.text = "Caixa: %s" % Money.fmt(pb.cash())
	for pid in _rows:
		_fill_row(pb, pid, _rows[pid])


func _near() -> bool:
	return world != null and world.player_stall().player_attending()


func _visible_products(pb: Business) -> Array:
	var out: Array = []
	for pid in c().catalog.order:
		if pb.inventory.total_qty(pid) > 0 or pb.display.has(pid):
			out.append(pid)
	return out


func _build_stock(pb: Business) -> void:
	var top := UIKit.hbox(14)
	var cart_items := pb.inventory.products_in("carrinho")
	var ub := UIKit.icon_button("crate", "Descarregar carrinho na banca (%d itens)" % cart_items.size(), _unload)
	ub.disabled = cart_items.is_empty() or not _near()
	ub.set_meta("tut_target", "unload")   # REF-21
	if not _near():
		ub.tooltip_text = "Você precisa estar na banca."
	top.add_child(ub)
	var xb := UIKit.button("Xepa: %s" % ("LIGADA" if pb.xepa else "desligada"), func() -> void:
		Game.act(BusinessService.set_xepa(c(), pb.id, not pb.xepa)); rebuild())
	xb.set_meta("tut_target", "xepa")
	xb.tooltip_text = "Depois das %s: todos os preços com %s de desconto. Atrai caçadores de xepa e desova o perecível." % [Clock.hhmm(int(c().cfg("xepa_from", 720))), Money.pct(c().xepa_discount(), 0)]
	top.add_child(xb)
	if Lessons.auto_haggle_unlocked(c()) or pb.auto_haggle > 0:
		var steps := [0, 5, 10, 15]
		var hb := UIKit.button("Pechincha: " + ("pergunta" if pb.auto_haggle <= 0 else "até %d%%" % pb.auto_haggle), func() -> void:
			var i := steps.find(pb.auto_haggle)
			pb.auto_haggle = steps[(i + 1) % steps.size()]
			rebuild())
		hb.tooltip_text = "Regra de pechincha quando você está na banca: aceita sozinho descontos até o limite e propõe meio a meio acima dele. \"Pergunta\" mostra cada pedido para você decidir. A Chef Renata sempre fala com você."
		top.add_child(hb)
	var sb := UIKit.button("Usar preços sugeridos", func() -> void:
		for pid in pb.display:
			BusinessService.set_price(c(), pb.id, pid, BusinessService.suggested_price(c(), pb, pid))
		Game.flush()
		EventBus.notify("Preços sugeridos aplicados aos produtos expostos.", "ok")
		rebuild())
	sb.tooltip_text = "A sugestão aprende com o último dia: o que esgotou sobe um pouco, o que encalhou desce."
	top.add_child(sb)
	top.add_child(UIKit.label("Exposição: %d/%d espaços" % [pb.display.size(), pb.effective_slots()], 17, UIKit.INK, true))
	content.add_child(top)
	var emps := c().hired_by(pb.id)
	var att := "Atendimento: " + ("você" if _near() else "você está longe")
	for e in emps:
		att += ", %s%s" % [e.name, "" if e.present_today else " (faltou hoje)"]
	content.add_child(UIKit.label(att, 15, UIKit.MUTED))
	_build_rep_axes(pb)
	content.add_child(UIKit.separator())

	var g := UIKit.grid(12, 10, 5)
	for h in ["", "Produto", "Carrinho", "Banca", "Chegando", "Frescor", "Custo méd.", "Seu preço", "Menor na feira", "Ref.", "Margem", "Exposto"]:
		g.add_child(UIKit.label(h, 15, UIKit.MUTED, true))
	var shown := _visible_products(pb)
	for pid in shown:
		var p := c().catalog.get_product(pid)
		var row := {}
		g.add_child(UIKit.product_icon(pid, 2))
		g.add_child(UIKit.label("%s (%s)" % [p.name, p.unit], 16))
		row["cart"] = UIKit.label("", 16)
		g.add_child(row["cart"])
		row["stall"] = UIKit.label("", 16, UIKit.INK, true)
		g.add_child(row["stall"])
		row["transit"] = UIKit.label("", 16, UIKit.BLUE)
		g.add_child(row["transit"])
		var fresh_box := UIKit.hbox(4)
		row["bar"] = UIKit.bar(0.0, FRESH, 50, 10)
		fresh_box.add_child(row["bar"])
		row["left"] = UIKit.label("", 13, UIKit.MUTED)
		fresh_box.add_child(row["left"])
		g.add_child(fresh_box)
		row["cost"] = UIKit.label("", 15)
		g.add_child(row["cost"])
		# REF-19: um controle por linha. Clique e digite; roda do mouse ±10 centavos (Shift ±50);
		# os botões − e + fazem o mesmo para quem não tem roda.
		var pr := UIKit.hbox(2)
		pr.add_child(_step_button("-", pid, -1))
		var pe := LineEdit.new()
		pe.custom_minimum_size.x = 104
		pe.alignment = HORIZONTAL_ALIGNMENT_CENTER
		pe.add_theme_font_size_override("font_size", 16)
		pe.select_all_on_focus = true
		pe.tooltip_text = "Clique e digite o preço (ex.: 8,50) e Enter.\nRoda do mouse: ±10 centavos · Shift + roda: ±50."
		pe.text_submitted.connect(func(t: String) -> void: _commit_price(pid, pe, t))
		pe.focus_exited.connect(func() -> void: _commit_price(pid, pe, pe.text))
		pe.gui_input.connect(func(ev: InputEvent) -> void: _price_wheel(pid, pe, ev))
		row["price"] = pe
		pr.add_child(pe)
		pr.add_child(_step_button("+", pid, 1))
		g.add_child(pr)
		var low_l := UIKit.label("", 15)
		low_l.mouse_filter = Control.MOUSE_FILTER_STOP
		row["low"] = low_l
		g.add_child(low_l)
		var ref_l := UIKit.label("", 14, UIKit.MUTED)
		ref_l.tooltip_text = "Preço de referência na região (o freguês sensível a preço compara com ele) e o preço sugerido, que aprende com as vendas do último dia."
		ref_l.mouse_filter = Control.MOUSE_FILTER_STOP
		row["ref"] = ref_l
		g.add_child(ref_l)
		row["margin"] = UIKit.label("", 15)
		g.add_child(row["margin"])
		var on := pb.display.has(pid)
		g.add_child(UIKit.button("✔ Sim" if on else "Não", func() -> void:
			Game.act(BusinessService.toggle_display(c(), pb.id, pid)); rebuild()))
		_rows[pid] = row
		_fill_row(pb, pid, row)
	if shown.is_empty():
		content.add_child(UIKit.wrap_label("A banca está vazia. Vá à CEASA (oeste) comprar mercadorias ou peça por frete no orelhão (P).", 18, UIKit.MUTED, 700))
	var sc := scroll_area("estoque", 430)
	sc.add_child(g)
	content.add_child(sc)
	content.add_child(UIKit.label("Preço: clique e digite (ex.: 8,50) ou use a roda do mouse (Shift = ±50). Os preços já aparecem nas plaquinhas da banca.", 14, UIKit.MUTED))


## REF-01: de onde vem a reputação (média dos últimos dias) e o que mais pesou no último.
func _build_rep_axes(pb: Business) -> void:
	var sc := ReputationAxes.scores(c(), pb)
	var tips := {
		"preco": "Quanto o freguês achou o preço justo, comparado ao que ele estava disposto a pagar.",
		"frescor": "Qualidade do lote vendido comparada à exigência de cada freguês.",
		"atendimento": "Espera na fila, ajudante, pechincha e fiado. Quem desiste da fila ou da banca vazia pesa aqui.",
		"banca": "Melhorias da banca (informativo: ainda não entra na conta da reputação).",
	}
	var row := UIKit.hbox(14)
	row.add_child(UIKit.label("Reputação vem de:", 15, UIKit.INK, true))
	for k in ["preco", "frescor", "atendimento", "banca"]:
		var v := float(sc[k])
		var box := UIKit.hbox(4)
		box.tooltip_text = tips[k]
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.add_child(UIKit.label(str(ReputationAxes.NAMES[k]), 14, UIKit.MUTED))
		var col := Color("#43a047") if v >= 55.0 else (Color("#e53935") if v < 45.0 else Color("#f9a825"))
		box.add_child(UIKit.bar(v / 100.0, col if k != "banca" else Color("#8d6e63"), 60, 10))
		row.add_child(box)
	content.add_child(row)
	var pesou := str(pb.stats.get("rep_pesou", ""))
	if pesou != "":
		content.add_child(UIKit.label(pesou, 15, UIKit.BLUE))


## Preenche as células variáveis de uma linha (usado na montagem e nas atualizações).
func _fill_row(pb: Business, pid: String, row: Dictionary) -> void:
	var now := c().now
	(row["cart"] as Label).text = str(pb.inventory.qty(pid, "carrinho"))
	(row["stall"] as Label).text = str(pb.inventory.qty(pid, "banca"))
	var tq := pb.inventory.qty(pid, "transito")
	(row["transit"] as Label).text = str(tq) if tq > 0 else "-"
	var expiry := pb.inventory.next_expiry(pid, "banca")
	if expiry < 0:
		expiry = pb.inventory.next_expiry(pid, "carrinho")
	var q := pb.inventory.next_quality(pid, "banca", now)
	if q <= 0.0:
		q = pb.inventory.next_quality(pid, "carrinho", now)
	UIKit.set_bar(row["bar"], q, FRESH.lerp(ROTTEN, 1.0 - q))
	(row["left"] as Label).text = Clock.duration(expiry - now) if expiry >= 0 else ""
	var cost := pb.inventory.avg_cost(pid)
	(row["cost"] as Label).text = Money.fmt(cost) if cost > 0 else "-"
	var price := int(pb.prices.get(pid, 0))
	var pe: LineEdit = row["price"]
	if not pe.has_focus():   # não atropela quem está digitando
		pe.text = Money.fmt(price)
	var low := CustomerLines.lowest_rival(c(), pid, pb)
	var ll: Label = row["low"]
	if low.is_empty():
		ll.text = "—"
		ll.tooltip_text = "Nenhuma outra banca vende isso hoje."
		UIKit.set_color(ll, UIKit.MUTED)
	else:
		var lp := int(low["price"])
		var who := (low["business"] as Business).owner_name.split(" (")[0]
		ll.text = "%s · %s" % [Money.fmt(lp), who]
		ll.tooltip_text = "Mais barato que o seu: o freguês sensível a preço vai lá." if lp < price else "Seu preço é o menor (ou empata) na feira."
		UIKit.set_color(ll, UIKit.RED if lp < price else UIKit.GREEN)
	(row["ref"] as Label).text = "%s · sug. %s" % [Money.fmt(c().reference_price(pid)), Money.fmt(BusinessService.suggested_price(c(), c().player_business(), pid))]
	var margin := (float(price - cost) / float(price)) if price > 0 and cost > 0 else 0.0
	var ml: Label = row["margin"]
	ml.text = Money.pct(margin, 0) if cost > 0 else "-"
	UIKit.set_color(ml, UIKit.GREEN if margin > 0.2 else (UIKit.RED if margin < 0.05 else UIKit.INK))


func _step_button(text: String, pid: String, dir: int) -> Button:
	var b := UIKit.button(text, func() -> void:
		_bump_price(pid, dir * (50 if Input.is_key_pressed(KEY_SHIFT) else 10)))
	b.custom_minimum_size.x = 30
	b.tooltip_text = "%s10 centavos (Shift: %s50)" % ["−" if dir < 0 else "+", "−" if dir < 0 else "+"]
	return b


func _commit_price(pid: String, pe: LineEdit, text: String) -> void:
	var v := Money.parse(text)
	if v < 0:
		EventBus.notify("Preço inválido: use reais e centavos, como 8,50.", "error")
	elif v != int(c().player_business().prices.get(pid, 0)):
		_set_price(pid, Money.round_to(v, 10))
	pe.release_focus()
	pe.text = Money.fmt(int(c().player_business().prices.get(pid, 0)))


func _price_wheel(pid: String, pe: LineEdit, ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		var step := 50 if mb.shift_pressed else 10
		_bump_price(pid, step if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -step)
		pe.accept_event()   # a roda não rola a lista enquanto o mouse está no preço


## Ajusta o preço a partir do valor atual (não do valor da última montagem).
func _bump_price(pid: String, delta: int) -> void:
	_set_price(pid, int(c().player_business().prices.get(pid, 0)) + delta)


func _set_price(pid: String, price: int) -> void:
	Game.act(BusinessService.set_price(c(), c().player_business_id, pid, maxi(10, price)))
	update_live()


func _unload() -> void:
	var moved := BusinessService.unload_cart(c(), c().player_business_id)
	Game.flush()
	EventBus.notify("Você arrumou %d unidades na banca." % moved, "ok")
	rebuild()


func _build_upgrades(pb: Business) -> void:
	_cash_label = UIKit.label("Caixa: %s" % Money.fmt(pb.cash()), 18, UIKit.GREEN, true)
	content.add_child(_cash_label)
	var g := UIKit.grid(4, 16, 10)
	for u in c().cfg("upgrades", []):
		var owned := pb.has_upgrade(u["id"])
		g.add_child(UIKit.label(str(u["name"]), 18, UIKit.INK, true))
		g.add_child(UIKit.wrap_label(str(u["description"]), 15, UIKit.MUTED, 420))
		g.add_child(UIKit.label(Money.fmt(int(u["price"])), 17))
		if owned:
			var resale := FinanceService.resale_value(c(), pb, u["id"])
			var s := UIKit.button("Vender por %s" % Money.fmt(resale), func() -> void:
				var r := Game.act(FinanceService.sell_upgrade(c(), pb.id, u["id"]))
				if r.get("ok", false):
					EventBus.notify("Vendeu %s por %s." % [u["name"], Money.fmt(int(r["price"]))], "ok")
				rebuild())
			g.add_child(s)
		else:
			var b := UIKit.button("Comprar", func() -> void:
				var r := Game.act(BusinessService.buy_upgrade(c(), pb.id, u["id"]))
				if r.get("ok", false):
					EventBus.notify("Nova melhoria: %s" % u["name"], "ok")
				rebuild())
			b.disabled = pb.cash() < int(u["price"])
			g.add_child(b)
	content.add_child(g)
	content.add_child(UIKit.wrap_label("Melhorias entram no balanço como equipamentos e perdem valor todo dia (depreciação em %d dias). Revendidas, rendem %d%% do valor que ainda têm." % [int(c().cfg("upgrade_life_days", 120)), int(float(c().cfg("resale_ratio", 0.6)) * 100)], 14, UIKit.MUTED, 900))

## GD-01b: Kombi, segunda banca e contratos de fornecimento.
var _kombi_armed := false


func _build_expansion(pb: Business) -> void:
	content.add_child(UIKit.label("Caixa: %s" % Money.fmt(pb.cash()), 18, UIKit.GREEN, true))
	# Kombi
	if ExpansionService.has_kombi(pb):
		var krow := UIKit.hbox(8)
		krow.add_child(UIKit.label("Kombi na garagem: +%.0f kg na compra e frete só no combustível (%d%% do frete)." % [float(c().cfg("kombi_capacity", 300.0)), int(float(c().cfg("kombi_freight_share", 0.35)) * 100)], 16, UIKit.INK))
		# Dois cliques: o primeiro só arma a venda (a segunda banca fecha junto).
		var sk := UIKit.button(("Confirmar: vender por %s e fechar a banca 2?" if _kombi_armed else "Vender a Kombi — %s") % Money.fmt(ExpansionService.kombi_resale(c(), pb)), func() -> void:
			if not _kombi_armed:
				_kombi_armed = true
			else:
				_kombi_armed = false
				if Game.act(ExpansionService.sell_kombi(c(), pb.id)).get("ok", false):
					EventBus.notify("Kombi vendida. A mercadoria da segunda banca voltou para a principal.", "ok")
			rebuild())
		sk.tooltip_text = "Saída para quem ficou sem caixa: vende pelo valor contábil com deságio. A segunda banca fecha."
		krow.add_child(sk)
		content.add_child(krow)
	else:
		var kb := UIKit.button("Comprar Kombi usada — %s" % Money.fmt(ExpansionService.KOMBI_PRICE), func() -> void:
			if Game.act(ExpansionService.buy_kombi(c(), pb.id)).get("ok", false):
				EventBus.notify("A Kombi é sua! Cabe muito mais mercadoria na compra, o frete fica mais barato e dá pra abrir uma segunda banca.", "ok")
			rebuild())
		kb.disabled = pb.cash() < ExpansionService.KOMBI_PRICE
		kb.tooltip_text = "+%.0f kg na compra da madrugada, frete por %d%% do preço e caminho para a segunda banca. Combustível: %s por dia de segunda banca." % [float(c().cfg("kombi_capacity", 300.0)), int(float(c().cfg("kombi_freight_share", 0.35)) * 100), Money.fmt(int(c().cfg("kombi_fuel_per_day", 800)))]
		content.add_child(kb)
	content.add_child(UIKit.separator())
	# Segunda banca
	var br := ExpansionService.branch(pb)
	if br.is_empty():
		var ob := UIKit.button("Abrir segunda banca — licença %s" % Money.fmt(ExpansionService.BRANCH_LICENSE), func() -> void:
			if Game.act(ExpansionService.open_branch(c(), pb.id)).get("ok", false):
				EventBus.notify("Segunda banca aberta. Escale um ajudante e mande mercadoria.", "ok")
			rebuild())
		ob.disabled = not ExpansionService.has_kombi(pb) or pb.cash() < ExpansionService.BRANCH_LICENSE
		ob.tooltip_text = "Um ponto noutra feira do circuito, tocado por ajudantes. Precisa de Kombi."
		content.add_child(ob)
	else:
		var m := ExpansionService.branch_market(c())
		content.add_child(UIKit.label("Segunda banca — hoje na %s" % m["name"], 18, UIKit.WOOD_DARK, true))
		var last: Dictionary = br.get("last", {})
		if not last.is_empty():
			content.add_child(UIKit.label("Último dia: %d fregueses, %s vendidos%s" % [int(last.get("customers", 0)), Money.fmt(int(last.get("revenue", 0))), (" — " + str(last["note"])) if last.has("note") else ""], 15, UIKit.INK))
			if last.has("result"):
				var res := int(last["result"])
				var rl := UIKit.label("Resultado da banca 2: %s%s (venda − mercadoria − taxa, combustível e salário de %s)" % ["+" if res >= 0 else "", Money.fmt(res), Money.fmt(int(last.get("costs", 0)))], 15, UIKit.GREEN if res >= 0 else UIKit.RED)
				rl.tooltip_text = "Produto sem preço na banca principal sai pelo preço sugerido. Mercadoria que encalha lá também estraga."
				content.add_child(rl)
		var staff := UIKit.hbox(8)
		for e in c().hired_by(pb.id):
			var to_branch := e.assignment != "banca2"
			staff.add_child(UIKit.button("%s: %s" % [e.name, "na banca 2 (trazer)" if not to_branch else "na principal (mandar)"], func() -> void:
				Game.act(ExpansionService.assign(c(), pb.id, e.id, to_branch)); rebuild()))
		if c().hired_by(pb.id).is_empty():
			staff.add_child(UIKit.label("Contrate um ajudante (H) para tocar a segunda banca.", 15, UIKit.MUTED))
		content.add_child(staff)
		var g := UIKit.grid(4, 14, 6)
		for pid in pb.inventory.all_products():
			var here := pb.inventory.qty(pid, "banca")
			var there := pb.inventory.qty(pid, "banca2")
			if here + there <= 0:
				continue
			g.add_child(UIKit.label("%s: banca %d · banca 2 %d" % [c().catalog.get_product(pid).name, here, there], 15))
			for step in [5, 20]:
				var sb := UIKit.button("Mandar %d" % step, func() -> void:
					Game.act(ExpansionService.send_stock(c(), pb.id, pid, step)); rebuild())
				sb.disabled = here <= 0
				g.add_child(sb)
			var back := UIKit.button("Trazer tudo", func() -> void:
				Game.act(ExpansionService.send_stock(c(), pb.id, pid, there, true)); rebuild())
			back.disabled = there <= 0
			g.add_child(back)
		content.add_child(g)
	content.add_child(UIKit.separator())
	# Propaganda
	var ads := UIKit.hbox(8)
	ads.add_child(UIKit.label("Propaganda:", 17, UIKit.WOOD_DARK, true))
	for kind in ExpansionService.ADS:
		var ad: Dictionary = ExpansionService.ADS[kind]
		var on: bool = kind == "radio" and ExpansionService.ad_active(c(), pb)
		var abtn := UIKit.button(("%s — no ar até o dia %d" % [ad["name"], int(pb.stats.get("ad_until_day", 0))]) if on else "%s — %s" % [ad["name"], Money.fmt(int(ad["price"]))], func() -> void:
			if Game.act(ExpansionService.advertise(c(), pb.id, kind)).get("ok", false):
				EventBus.notify("%s contratado." % ad["name"], "ok")
			rebuild())
		abtn.disabled = on or pb.cash() < int(ad["price"])
		abtn.tooltip_text = ("Por %d dias: %d%% mais gente na feira, e quem ouviu o anúncio procura a sua banca primeiro. Só compensa se a banca dá conta de atender: com fila e sem ajudante, o freguês extra desiste." % [int(ad["days"]), int(float(ad["crowd"]) * 100)]) if kind == "radio" else "+%.1f de reputação (uma vez por dia)." % float(ad["reputation"])
		ads.add_child(abtn)
	content.add_child(ads)
	content.add_child(UIKit.separator())
	# Contratos
	content.add_child(UIKit.label("Contratos de fornecimento", 18, UIKit.WOOD_DARK, true))
	content.add_child(UIKit.wrap_label("Entrega diária às 6h com preço travado %d%% abaixo do balcão, por 14 dias. Sem caixa, a entrega vira conta a pagar com multa; romper custa dois dias de entrega." % int(float(c().cfg("contract_discount", 0.1)) * 100), 14, UIKit.MUTED, 900))
	var list := ExpansionService.contracts(pb)
	for i in range(list.size()):
		var k: Dictionary = list[i]
		var row := UIKit.hbox(8)
		row.add_child(UIKit.label("%d cx/dia de %s — %s, %s a caixa, até o dia %d" % [int(k["packs"]), c().catalog.get_product(str(k["product_id"])).name, c().get_supplier(str(k["supplier_id"])).name, Money.fmt(int(k["pack_price"])), int(k["until"])], 15))
		row.add_child(UIKit.button("Romper", func() -> void:
			Game.act(ExpansionService.cancel_contract(c(), pb.id, i)); rebuild()))
		content.add_child(row)
	var offer := UIKit.grid(3, 10, 4)
	for pid in pb.display:
		for sid in c().suppliers:
			var s: Supplier = c().suppliers[sid]
			if not s.sells(pid):
				continue
			offer.add_child(UIKit.label("%s — %s" % [c().catalog.get_product(pid).name, s.name], 14))
			offer.add_child(UIKit.label(Money.fmt(s.pack_price(c().catalog.get_product(pid), c().month(), pb.id, c().day())) + " a caixa", 14, UIKit.MUTED))
			offer.add_child(UIKit.button("Contratar 1 cx/dia", func() -> void:
				var r := Game.act(ExpansionService.sign_contract(c(), pb.id, sid, pid, 1))
				if r.get("ok", false):
					EventBus.notify("Contrato assinado: %s a caixa." % Money.fmt(int(r["pack_price"])), "ok")
				rebuild()))
			break
	content.add_child(offer)
