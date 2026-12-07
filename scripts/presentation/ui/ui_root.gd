extends CanvasLayer
## Interface: HUD operacional, painéis administrativos, diálogos, pechincha, menus e notificações.

signal request_new_game()
signal request_continue()
signal request_main_menu()

const SupplierPanel := preload("res://scripts/presentation/ui/supplier_panel.gd")
const StallPanel := preload("res://scripts/presentation/ui/stall_panel.gd")
const FinancePanel := preload("res://scripts/presentation/ui/finance_panel.gd")
const EmployeesPanel := preload("res://scripts/presentation/ui/employees_panel.gd")
const MarketPanel := preload("res://scripts/presentation/ui/market_panel.gd")
const SuppliersPanel := preload("res://scripts/presentation/ui/suppliers_panel.gd")
const InventoryPanel := preload("res://scripts/presentation/ui/inventory_panel.gd")
const InfoPanels := preload("res://scripts/presentation/ui/info_panels.gd")

var world: Node = null
var root: Control
var hud: Control
var top_labels: Dictionary = {}
var speed_buttons: Array = []
var close_day_btn: Button
var energy_bar: ColorRect
var prompt_label: Label
var status_label: Label
var tracker: VBoxContainer
var toasts: VBoxContainer
var panel_layer: Control
var current_panel: GameWindow = null
var dialogue_box: PanelContainer
var dialogue_queue: Array = []
var dialogue_current: Dictionary = {}
var dialogue_page := 0
var haggle_box: PanelContainer
var haggle_queue: Array = []
var haggle_current: Dictionary = {}
var haggle_deadline := 0.0
var menu_layer: Control
var in_menu := true
var paused_menu := false


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.build_theme()
	add_child(root)
	_build_hud()
	panel_layer = Control.new()
	panel_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel_layer)
	_build_dialogue()
	_build_haggle()
	menu_layer = Control.new()
	menu_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu_layer)
	EventBus.notification.connect(_toast)
	EventBus.open_panel.connect(open_panel)
	EventBus.dialogue_requested.connect(func(d: Dictionary) -> void: show_dialogue(d))
	EventBus.haggle_requested.connect(_on_haggle)
	EventBus.game_event.connect(_on_game_event)
	show_main_menu()


# ================================================================== HUD

func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	var bar := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.12, 0.08, 0.92)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	bar.add_theme_stylebox_override("panel", sb)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud.add_child(bar)
	var row := UIKit.hbox(22)
	bar.add_child(row)
	for key in ["cash", "debt", "date", "weather"]:
		var l := UIKit.label("", 19, Color("#fff3c4"), true)
		row.add_child(l)
		top_labels[key] = l
	var eb := UIKit.hbox(6)
	eb.add_child(UIKit.label("Energia", 15, Color("#d7ccc8")))
	var ebg := ColorRect.new()
	ebg.color = Color(1, 1, 1, 0.15)
	ebg.custom_minimum_size = Vector2(90, 12)
	ebg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	energy_bar = ColorRect.new()
	energy_bar.color = Color("#7cb342")
	energy_bar.size = Vector2(90, 12)
	ebg.add_child(energy_bar)
	eb.add_child(ebg)
	row.add_child(eb)
	for key in ["cart", "rep", "share"]:
		var l := UIKit.label("", 17, Color("#ffe0b2"))
		row.add_child(l)
		top_labels[key] = l
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	for i in range(Game.SPEEDS.size()):
		var b := UIKit.button(Game.SPEED_LABELS[i], func() -> void: Game.set_speed(i))
		b.toggle_mode = true
		b.custom_minimum_size.x = 46
		row.add_child(b)
		speed_buttons.append(b)
	close_day_btn = UIKit.button("Encerrar dia", _close_day)
	row.add_child(close_day_btn)
	row.add_child(UIKit.button("☰", func() -> void: _toggle_pause_menu()))

	prompt_label = UIKit.label("", 22, Color.WHITE, true)
	prompt_label.add_theme_constant_override("outline_size", 6)
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.position = Vector2(-300, -150)
	prompt_label.custom_minimum_size = Vector2(600, 30)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(prompt_label)

	status_label = UIKit.label("", 18, Color.WHITE, true)
	status_label.add_theme_constant_override("outline_size", 5)
	status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	status_label.position = Vector2(16, 56)
	hud.add_child(status_label)

	var hints := UIKit.label("E interagir · G pregão · F finanças · I estoque · H funcionários · P fornecedores · M concorrência · B melhorias · J missões · F1 ajuda", 15, Color.WHITE)
	hints.add_theme_constant_override("outline_size", 4)
	hints.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	hints.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hints.position = Vector2(16, -34)
	hud.add_child(hints)

	var tp := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.98, 0.95, 0.86, 0.88)
	tsb.set_corner_radius_all(8)
	tsb.content_margin_left = 12
	tsb.content_margin_right = 12
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 8
	tp.add_theme_stylebox_override("panel", tsb)
	tp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tp.position = Vector2(-420, 64)
	tp.custom_minimum_size = Vector2(400, 0)
	tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(tp)
	tracker = UIKit.vbox(2)
	tp.add_child(tracker)

	toasts = UIKit.vbox(6)
	toasts.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	toasts.position = Vector2(-520, -360)
	toasts.custom_minimum_size = Vector2(500, 300)
	toasts.alignment = BoxContainer.ALIGNMENT_END
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(toasts)
	hud.visible = false


func _process(_delta: float) -> void:
	if in_menu or Game.campaign == null:
		Sfx.set_crowd(0.0)
		return
	_update_hud()
	if world:
		var crowd := 0.0
		if Game.campaign.is_feira_open() and Game.time_scale() > 0.0:
			crowd = 0.25 + float(world.customers.size()) / 28.0
		Sfx.set_crowd(crowd)
	if not haggle_current.is_empty():
		var left := haggle_deadline - Time.get_ticks_msec() / 1000.0
		(haggle_box.get_meta("timer") as ProgressBar).value = clampf(left / 9.0, 0.0, 1.0) * 100.0
		if left <= 0.0:
			_answer_haggle(false)
	if world and world.player:
		world.player.input_enabled = current_panel == null and dialogue_current.is_empty() and not paused_menu


func _update_hud() -> void:
	var c := Game.campaign
	var pb := c.player_business()
	top_labels["cash"].text = "💰 " + Money.fmt(pb.cash())
	var debt := pb.ledger.balance("emprestimos")
	top_labels["debt"].text = ("Dívida %s (dia %d)" % [Money.fmt(debt), int(c.cfg("debt_due_day", 20))]) if debt > 0 else "Dívida quitada ✔"
	top_labels["debt"].add_theme_color_override("font_color", Color("#ff8a80") if debt > 0 else Color("#b9f6ca"))
	top_labels["date"].text = "Dia %d · %s · %s" % [c.day(), c.date_label(), Clock.hhmm(c.minute_of_day())]
	var icons := {"sol": "☀", "nublado": "☁", "calor": "🔥", "chuva": "🌧"}
	top_labels["weather"].text = "%s %s" % [icons.get(c.weather.get("id", ""), ""), c.weather.get("name", "")]
	energy_bar.size.x = 90.0 * clampf(float(c.player["energy"]) / 100.0, 0.0, 1.0)
	energy_bar.color = Color("#7cb342") if float(c.player["energy"]) > 30 else Color("#e53935")
	top_labels["cart"].text = "🛒 %.0f/%.0f kg" % [pb.inventory.weight_in("carrinho", c.catalog), c.carry_capacity()]
	top_labels["rep"].text = "⭐ %.0f" % pb.reputation
	top_labels["share"].text = "Feira hoje: %s" % Money.pct(float(c.market_share_today().get(pb.id, 0.0)), 0)
	for i in range(speed_buttons.size()):
		(speed_buttons[i] as Button).set_pressed_no_signal(i == Game.speed_index)
	close_day_btn.disabled = not Game.can_close_day()
	var m := c.minute_of_day()
	var st := ""
	if m < int(c.cfg("feira_open", 420)):
		st = "Madrugada — a feira abre às 07:00. Hora de ir à CEASA!"
	elif m < int(c.cfg("xepa_from", 720)):
		st = "Feira aberta até as 13:00"
	elif m < int(c.cfg("feira_close", 780)):
		st = "Hora da xepa! (você pode ligar a xepa na banca)"
	else:
		st = "Feira encerrada — clique em \"Encerrar dia\""
	if not c.economic_events.is_empty():
		st += "   ·   ⚠ " + str(c.economic_events[0]["name"])
	if Game.speed_index == 0:
		st = "⏸ PAUSADO  ·  " + st
	status_label.text = st
	if world and world.player and world.player.current_target and is_instance_valid(world.player.current_target):
		prompt_label.text = "[E] " + str(world.player.current_target.get_interact_label())
	else:
		prompt_label.text = ""


func _refresh_tracker() -> void:
	UIKit.clear(tracker)
	tracker.add_child(UIKit.label("Missões (J)", 16, UIKit.WOOD_DARK, true))
	for id in Game.campaign.quests.get("active", []):
		var q: Dictionary = QuestService.QUESTS[id]
		tracker.add_child(UIKit.label(("★ " if q.get("main", false) else "● ") + str(q["title"]), 16, UIKit.BLUE, true))
		var d := UIKit.wrap_label(str(q["desc"]), 14, UIKit.INK, 370)
		tracker.add_child(d)


func _toast(text: String, kind: String) -> void:
	if not hud.visible:
		return
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = {"ok": Color("#2e7d32"), "error": Color("#c62828"), "story": Color("#6a1b9a"), "warn": Color("#ef6c00")}.get(kind, Color("#37474f"))
	sb.bg_color.a = 0.93
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UIKit.wrap_label(text, 16, Color.WHITE, 470)
	p.add_child(l)
	toasts.add_child(p)
	while toasts.get_child_count() > 6:
		toasts.get_child(0).queue_free()
		toasts.remove_child(toasts.get_child(0))
	var tw := create_tween()
	tw.tween_interval(4.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


# ================================================================== painéis

func open_panel(name: String, ctx: Dictionary = {}) -> void:
	if in_menu or not dialogue_current.is_empty():
		return
	close_panel()
	var p: GameWindow
	match name:
		"supplier":
			p = SupplierPanel.new()
		"stall":
			p = StallPanel.new()
			p.world = world
			if ctx.get("tab", -1) == 1:
				p.tab = 1
		"finance":
			p = FinancePanel.new()
		"employees":
			p = EmployeesPanel.new()
		"competitor", "market":
			p = MarketPanel.new()
		"suppliers":
			p = SuppliersPanel.new()
		"inventory":
			p = InventoryPanel.new()
		"quests", "help":
			p = InfoPanels.new()
			p.kind = name
		"report":
			p = InfoPanels.new()
			p.kind = "report"
			p.report = ctx
		_:
			return
	panel_layer.add_child(p)
	p.closed.connect(close_panel)
	p.open(ctx)
	current_panel = p


func close_panel() -> void:
	if current_panel and is_instance_valid(current_panel):
		current_panel.queue_free()
	current_panel = null


func _toggle(name: String, ctx: Dictionary = {}) -> void:
	if current_panel != null and current_panel.has_meta("panel_name") and current_panel.get_meta("panel_name") == name:
		close_panel()
		return
	open_panel(name, ctx)
	if current_panel:
		current_panel.set_meta("panel_name", name)


func _close_day() -> void:
	if not Game.can_close_day():
		return
	close_panel()
	Game.close_day()


# ================================================================== diálogos

func _build_dialogue() -> void:
	dialogue_box = PanelContainer.new()
	dialogue_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_box.custom_minimum_size = Vector2(1000, 200)
	dialogue_box.position = Vector2(-500, -260)
	dialogue_box.visible = false
	root.add_child(dialogue_box)
	var v := UIKit.vbox(10)
	dialogue_box.add_child(v)
	var speaker := UIKit.label("", 24, UIKit.WOOD_DARK, true)
	var text := UIKit.wrap_label("", 20, UIKit.INK, 960)
	var choices := UIKit.hbox(12)
	v.add_child(speaker)
	v.add_child(text)
	v.add_child(choices)
	dialogue_box.set_meta("speaker", speaker)
	dialogue_box.set_meta("text", text)
	dialogue_box.set_meta("choices", choices)


## d = {speaker, pages:[...], choices:[{label, id}], story, then_panel, then_context}
func show_dialogue(d: Dictionary) -> void:
	if not dialogue_current.is_empty():
		dialogue_queue.append(d)
		return
	close_panel()
	dialogue_current = d
	dialogue_page = 0
	Game.modal_lock += 1
	dialogue_box.visible = true
	_render_dialogue()


func _render_dialogue() -> void:
	var pages: Array = dialogue_current.get("pages", [""])
	(dialogue_box.get_meta("speaker") as Label).text = str(dialogue_current.get("speaker", ""))
	(dialogue_box.get_meta("text") as Label).text = str(pages[dialogue_page])
	var choices: HBoxContainer = dialogue_box.get_meta("choices")
	UIKit.clear(choices)
	var last := dialogue_page >= pages.size() - 1
	if last and dialogue_current.has("choices"):
		for ch in dialogue_current["choices"]:
			var id: String = ch["id"]
			choices.add_child(UIKit.button(str(ch["label"]), func() -> void: _end_dialogue(id)))
	else:
		choices.add_child(UIKit.button("Continuar (E)" if not last else "Fechar (E)", _advance_dialogue))
		choices.add_child(UIKit.label("  %d/%d" % [dialogue_page + 1, pages.size()], 15, UIKit.MUTED))


func _advance_dialogue() -> void:
	var pages: Array = dialogue_current.get("pages", [""])
	if dialogue_page < pages.size() - 1:
		dialogue_page += 1
		_render_dialogue()
	elif not dialogue_current.has("choices"):
		_end_dialogue("")


func _end_dialogue(choice: String) -> void:
	var d := dialogue_current
	dialogue_current = {}
	dialogue_box.visible = false
	Game.modal_lock = maxi(0, Game.modal_lock - 1)
	if d.has("story"):
		Game.resolve_story(str(d["story"]), choice)
	if d.has("on_choice"):
		(d["on_choice"] as Callable).call(choice)
	if d.has("then_panel"):
		open_panel(str(d["then_panel"]), d.get("then_context", {}))
	if not dialogue_queue.is_empty():
		show_dialogue(dialogue_queue.pop_front())


# ================================================================== pechincha

func _build_haggle() -> void:
	haggle_box = PanelContainer.new()
	haggle_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	haggle_box.position = Vector2(-330, -330)
	haggle_box.custom_minimum_size = Vector2(660, 0)
	haggle_box.visible = false
	root.add_child(haggle_box)
	var v := UIKit.vbox(8)
	haggle_box.add_child(v)
	var l := UIKit.wrap_label("", 20, UIKit.INK, 620)
	v.add_child(l)
	var h := UIKit.hbox(12)
	h.add_child(UIKit.button("Aceitar (Y)", func() -> void: _answer_haggle(true)))
	h.add_child(UIKit.button("Recusar (N)", func() -> void: _answer_haggle(false)))
	var pbar := ProgressBar.new()
	pbar.custom_minimum_size = Vector2(240, 14)
	pbar.show_percentage = false
	pbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pbar)
	v.add_child(h)
	haggle_box.set_meta("text", l)
	haggle_box.set_meta("timer", pbar)


func _on_haggle(req: Dictionary) -> void:
	haggle_queue.append(req)
	if haggle_current.is_empty():
		_next_haggle()


func _next_haggle() -> void:
	while not haggle_queue.is_empty():
		var r: Dictionary = haggle_queue.pop_front()
		if is_instance_valid(r["agent"]):
			haggle_current = r
			haggle_deadline = Time.get_ticks_msec() / 1000.0 + 9.0
			var pct := 1.0 - float(r["price"]) / float(r["list_price"])
			(haggle_box.get_meta("text") as Label).text = "%s quer %d %s de %s.\n\"Faz por %s o %s?\" (preço: %s, desconto de %s)" % [
				r["name"], int(r["qty"]), r["unit"], str(r["product"]).to_lower(), Money.fmt(int(r["price"])), r["unit"], Money.fmt(int(r["list_price"])), Money.pct(pct, 0)]
			haggle_box.visible = true
			return
	haggle_current = {}
	haggle_box.visible = false


func _answer_haggle(accepted: bool) -> void:
	if haggle_current.is_empty():
		return
	var a: Node = haggle_current["agent"]
	haggle_current = {}
	haggle_box.visible = false
	if is_instance_valid(a):
		a.resolve_haggle(accepted)
	_next_haggle()


# ================================================================== eventos do jogo

func _on_game_event(type: String, data: Dictionary) -> void:
	if in_menu:
		return
	var c := Game.campaign
	match type:
		"QUEST_UPDATED":
			_toast("Missão concluída: %s" % data.get("title", ""), "ok")
			_refresh_tracker()
		"DAY_ENDED":
			open_panel("report", data)
		"DAY_STARTED":
			_refresh_tracker()
			_toast("Dia %d começou · %s · %s" % [int(data["day"]), c.date_label(), str((data["weather"] as Dictionary).get("name", ""))], "info")
			var debt := c.player_business().ledger.balance("emprestimos")
			var due := int(c.cfg("debt_due_day", 20))
			var left := due - int(data["day"])
			if debt > 0 and left in [5, 2, 0]:
				var when := "HOJE é o último dia" if left == 0 else "Faltam %d dias" % left
				_toast("%s para quitar a dívida com a Cooperativa (%s em aberto). Pague no painel F." % [when, Money.fmt(debt)], "warn")
		"DELIVERY_ARRIVED":
			_toast("Entrega na banca: %s" % data.get("text", ""), "ok")
		"PRODUCT_EXPIRED":
			if data.get("business_id", "") == c.player_business_id:
				_toast("Estragou: %d %s (perda de %s)" % [int(data["qty"]), c.catalog.get_product(data["product_id"]).name, Money.fmt(int(data["cost"]))], "warn")
		"EMPLOYEE_ABSENT":
			_toast("%s faltou hoje!" % data.get("name", ""), "warn")
		"EMPLOYEE_DISMISSED":
			if data.has("reason"):
				_toast("%s %s." % [data["name"], data["reason"]], "error")
		"ECONOMIC_EVENT_STARTED":
			_toast("Notícia da CEASA: %s! Preço no atacado disparou." % data.get("name", ""), "warn")
		"ECONOMIC_EVENT_ENDED":
			_toast("A oferta de %s normalizou." % c.catalog.get_product(data["product_id"]).name, "info")
		"FEIRA_OPENED":
			_toast("A feira abriu! Fique na banca para atender.", "info")
		"XEPA_STARTED":
			_toast("Meio-dia: começou a xepa. Os caçadores de pechincha chegaram.", "info")
		"FEIRA_CLOSED":
			_toast("A feira acabou. Encerre o dia para ver o resultado.", "info")
		"BUSINESS_CLOSED":
			_toast("%s fechou as portas (%s)." % [data.get("name", ""), data.get("reason", "")], "story")
		"STORY":
			_story(str(data.get("id", "")))
			_refresh_tracker()
		"GAME_OVER":
			_game_over(data)


func _story(id: String) -> void:
	match id:
		"augusto_offer":
			show_dialogue({
				"speaker": "Augusto Valença — presidente do Grupo Vértice",
				"pages": [
					"Bom dia. Augusto Valença, Grupo Vértice. Soube que você assumiu a banca da senhora Aparecida. Meus pêsames pela enchente.",
					"Vou ser direto: o Grupo vai construir o Vértice Mega Atacarejo nesta quadra. Feira livre é coisa do passado — perecível, informal, ineficiente.",
					"Ofereço R$ 3.000,00 pelo seu ponto. À vista. Paga a dívida e ainda sobra. Pense bem: com ou sem você, o Vértice vem.",
				],
				"choices": [{"label": "Aceitar R$ 3.000 (encerra a campanha)", "id": "aceitou"}, {"label": "\"A banca da Cida não está à venda.\"", "id": "recusou"}],
				"story": "augusto_offer",
				"on_choice": _on_augusto_choice,
			})
		"vertice_opens":
			show_dialogue({
				"speaker": "Seu Jorge",
				"pages": [
					"Ô, vizinho! Viu só? O Vértice abriu uma banca bem ali embaixo: \"Hortifruti Vértice Express\". Toldo novo, balança digital, mercadoria da cooperativa...",
					"Eles têm dinheiro pra vender no prejuízo por um tempo. Mas freguês de feira é fiel a quem trata bem. Bora mostrar pra eles!",
				],
			})
		"victory":
			show_dialogue({
				"speaker": "Dona Cida",
				"pages": [
					"Meu bem... você conseguiu! Dívida paga e a freguesia de volta. A Cooperativa mandou até um bolo!",
					"O Augusto Valença saiu daqui bufando. Mas ele não desiste fácil — dizem que o Vértice vai atrás das outras feiras da região.",
					"CAPÍTULO 1 CONCLUÍDO: A FEIRA RESISTE. Continue jogando: há novos objetivos no quadro de missões (J).",
				],
				"on_choice": func(_ch: String) -> void: _show_summary("Capítulo 1 concluído — A feira resiste", "A dívida da enchente está paga e a Banca da Cida voltou a ser a alma da Vila Esperança."),
			})
		"vertice_leaves":
			show_dialogue({
				"speaker": "Seu Jorge",
				"pages": [
					"Vizinho, corre aqui! Os caminhões do Vértice vieram buscar o toldo e a balança digital. O Augusto mandou fechar a Vértice Express!",
					"Disseram que \"a operação não atingiu as metas\". Metas! Freguês de feira não é meta, é vizinho. Hoje o café é por minha conta.",
				],
			})
		"epilogue":
			show_dialogue({
				"speaker": "Dona Cida",
				"pages": [
					"Olha só pra essa banca... toldo, balança, freguesia fiel, dinheiro guardado. E o Vértice longe daqui. Seu avô ia ficar orgulhoso.",
					"Mas escuta: o Augusto não desistiu do interior. Dizem que ele está comprando os pontos da Feira do Jardim Primavera, do outro lado do rio.",
					"Quem sabe um dia você não monta a segunda banca por lá? Mas isso... isso é outra história.",
				],
				"on_choice": func(_ch: String) -> void: _show_summary("Epílogo concluído — Obrigado por jogar!", "Você completou todo o conteúdo do protótipo 0.1. A campanha continua aberta para jogo livre."),
			})


func _on_augusto_choice(choice: String) -> void:
	if world:
		world.augusto.visible = false
	if choice == "recusou":
		show_dialogue({"speaker": "Augusto Valença", "pages": ["Como quiser. Nos vemos na feira — do outro lado do balcão."]})


## Tela de resumo da campanha (vitória do capítulo / epílogo). A campanha continua.
func _show_summary(title: String, subtitle: String) -> void:
	var c := Game.campaign
	var b := c.player_business()
	close_panel()
	Game.modal_lock += 1
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	menu_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(720, 0)
	center.add_child(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	v.add_child(UIKit.label(title, 30, UIKit.GREEN, true))
	v.add_child(UIKit.wrap_label(subtitle, 18, UIKit.INK, 680))
	v.add_child(UIKit.separator())
	var bs := b.ledger.balance_sheet()
	var rows := [
		["Dias de feira", str(int(c.flags.get("days_closed", 0)))],
		["Faturamento acumulado", Money.fmt(b.ledger.balance("receita_vendas"))],
		["Clientes atendidos", str(int(b.stats.get("served", 0)))],
		["Melhor participação na feira", Money.pct(float(c.flags.get("best_share", 0.0)), 0)],
		["Patrimônio líquido", Money.fmt(int(bs["patrimonio_liquido"]))],
		["Reputação", "%.0f / 100" % b.reputation],
		["Melhorias compradas", "%d" % b.upgrades.size()],
	]
	var g := UIKit.grid(2, 40, 6)
	for r in rows:
		g.add_child(UIKit.label(r[0], 18, UIKit.WOOD_DARK, true))
		g.add_child(UIKit.label(r[1], 18))
	v.add_child(g)
	var h := UIKit.hbox(12)
	h.add_child(UIKit.button("Continuar jogando", func() -> void:
		UIKit.clear(menu_layer)
		Game.modal_lock = maxi(0, Game.modal_lock - 1)
		Game.save_campaign(true), 260))
	h.add_child(UIKit.button("Salvar e voltar ao menu", func() -> void:
		UIKit.clear(menu_layer)
		Game.modal_lock = maxi(0, Game.modal_lock - 1)
		Game.save_campaign(true)
		request_main_menu.emit(), 260))
	v.add_child(h)


func _game_over(data: Dictionary) -> void:
	close_panel()
	Game.modal_lock += 1
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(760, 0)
	p.position = Vector2(-380, -180)
	var v := UIKit.vbox(14)
	p.add_child(v)
	v.add_child(UIKit.label("Fim da linha", 32, UIKit.RED, true))
	v.add_child(UIKit.wrap_label(str(data.get("reason", "")), 20, UIKit.INK, 720))
	var h := UIKit.hbox(12)
	h.add_child(UIKit.button("Carregar último salvamento", func() -> void:
		p.queue_free()
		request_continue.emit()))
	h.add_child(UIKit.button("Menu principal", func() -> void:
		p.queue_free()
		request_main_menu.emit()))
	v.add_child(h)
	menu_layer.add_child(p)


# ================================================================== menus

func show_main_menu() -> void:
	in_menu = true
	hud.visible = false
	close_panel()
	dialogue_box.visible = false
	dialogue_current = {}
	dialogue_queue.clear()
	haggle_box.visible = false
	haggle_current = {}
	haggle_queue.clear()
	UIKit.clear(menu_layer)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#2b1d14")
	menu_layer.add_child(bg)
	var stripes := Control.new()
	stripes.set_anchors_preset(Control.PRESET_TOP_WIDE)
	stripes.custom_minimum_size.y = 120
	stripes.draw.connect(func() -> void:
		for i in range(40):
			stripes.draw_rect(Rect2(i * 60, 0, 60, 110), Color("#c0392b") if i % 2 == 0 else Color("#f5ecd7"))
		for i in range(80):
			stripes.draw_circle(Vector2(i * 30 + 15, 110), 15, Color("#c0392b") if (i / 2) % 2 == 0 else Color("#f5ecd7")))
	menu_layer.add_child(stripes)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)
	var v := UIKit.vbox(16)
	center.add_child(v)
	var t := UIKit.label("FEIRA LIVRE TYCOON", 72, Color("#ffcc80"), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := UIKit.label("Da primeira barraca ao maior conglomerado de feiras do Brasil.", 22, Color("#efe3c8"))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var ch := UIKit.label("Capítulo 1 — A feira resiste  ·  protótipo 0.1", 18, Color("#bcaaa4"))
	ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ch)
	v.add_child(Control.new())
	var bb := UIKit.vbox(10)
	bb.alignment = BoxContainer.ALIGNMENT_CENTER
	var nb := UIKit.button("Nova campanha", func() -> void: request_new_game.emit(), 360)
	nb.add_theme_font_size_override("font_size", 24)
	bb.add_child(nb)
	var cb := UIKit.button("Continuar", func() -> void: request_continue.emit(), 360)
	cb.add_theme_font_size_override("font_size", 24)
	cb.disabled = not Game.has_save()
	bb.add_child(cb)
	var ob := UIKit.button("Opções", func() -> void: _show_options(show_main_menu), 360)
	ob.add_theme_font_size_override("font_size", 24)
	bb.add_child(ob)
	var qb := UIKit.button("Sair", func() -> void: get_tree().quit(), 360)
	qb.add_theme_font_size_override("font_size", 24)
	bb.add_child(qb)
	var cc := CenterContainer.new()
	cc.add_child(bb)
	v.add_child(cc)
	var foot := UIKit.label("São Bento do Cerrado, dezembro de 2026. Uma enchente, uma dívida e uma banca de feira.", 16, Color("#a1887f"))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(foot)


func enter_game(w: Node) -> void:
	world = w
	in_menu = false
	paused_menu = false
	UIKit.clear(menu_layer)
	hud.visible = true
	world.player.interactable_changed.connect(func(_t: Node) -> void: pass)
	_refresh_tracker()


func _toggle_pause_menu() -> void:
	if paused_menu:
		_close_pause_menu()
		return
	close_panel()
	paused_menu = true
	Game.modal_lock += 1
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.5)
	menu_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)
	var p := PanelContainer.new()
	center.add_child(p)
	var v := UIKit.vbox(10)
	p.add_child(v)
	v.add_child(UIKit.label("Jogo pausado", 30, UIKit.WOOD_DARK, true))
	v.add_child(UIKit.button("Continuar", _close_pause_menu, 320))
	v.add_child(UIKit.button("Salvar (F5)", func() -> void: Game.save_campaign(), 320))
	v.add_child(UIKit.button("Carregar último salvamento (F9)", func() -> void:
		_close_pause_menu()
		request_continue.emit(), 320))
	v.add_child(UIKit.button("Como jogar (F1)", func() -> void:
		_close_pause_menu()
		open_panel("help"), 320))
	v.add_child(UIKit.button("Opções", func() -> void:
		_close_pause_menu()
		paused_menu = true
		Game.modal_lock += 1
		_show_options(func() -> void:
			paused_menu = false
			Game.modal_lock = maxi(0, Game.modal_lock - 1)
			_toggle_pause_menu()), 320))
	v.add_child(UIKit.button("Menu principal", func() -> void:
		_close_pause_menu()
		Game.save_campaign(true)
		request_main_menu.emit(), 320))
	v.add_child(UIKit.label("Ao voltar ao menu o jogo é salvo.", 14, UIKit.MUTED))


## Tela de opções: volumes e modo de tela. `on_back` reconstrói a tela anterior.
func _show_options(on_back: Callable) -> void:
	UIKit.clear(menu_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color("#2b1d14") if in_menu else Color(0, 0, 0, 0.5)
	menu_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(560, 0)
	center.add_child(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	v.add_child(UIKit.label("Opções", 30, UIKit.WOOD_DARK, true))
	for row in [["master", "Volume geral"], ["sfx", "Efeitos sonoros"], ["ambient", "Burburinho da feira"]]:
		var key: String = row[0]
		var h := UIKit.hbox(12)
		var l := UIKit.label(row[1], 18, UIKit.INK)
		l.custom_minimum_size.x = 220
		h.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = float(Sfx.prefs[key])
		sl.custom_minimum_size = Vector2(240, 28)
		sl.focus_mode = Control.FOCUS_NONE
		var pct := UIKit.label("%d%%" % int(sl.value * 100.0), 16, UIKit.MUTED)
		sl.value_changed.connect(func(val: float) -> void:
			pct.text = "%d%%" % int(val * 100.0)
			Sfx.set_pref(key, val))
		sl.drag_ended.connect(func(_c: bool) -> void: Sfx.play("coin"))
		h.add_child(sl)
		h.add_child(pct)
		v.add_child(h)
	var fh := UIKit.hbox(12)
	var fl := UIKit.label("Modo de tela", 18, UIKit.INK)
	fl.custom_minimum_size.x = 220
	fh.add_child(fl)
	var fs := UIKit.button("", func() -> void: pass, 240)
	fs.text = "Tela cheia" if bool(Sfx.prefs["fullscreen"]) else "Janela"
	fs.pressed.connect(func() -> void:
		Sfx.set_pref("fullscreen", not bool(Sfx.prefs["fullscreen"]))
		fs.text = "Tela cheia" if bool(Sfx.prefs["fullscreen"]) else "Janela")
	fh.add_child(fs)
	v.add_child(fh)
	v.add_child(UIKit.label("As preferências ficam salvas neste computador.", 14, UIKit.MUTED))
	v.add_child(UIKit.button("Voltar", func() -> void:
		UIKit.clear(menu_layer)
		on_back.call(), 240))


func _close_pause_menu() -> void:
	if not paused_menu:
		return
	paused_menu = false
	Game.modal_lock = maxi(0, Game.modal_lock - 1)
	UIKit.clear(menu_layer)


# ================================================================== teclado

func _unhandled_input(event: InputEvent) -> void:
	if in_menu or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if not haggle_current.is_empty():
		if event.is_action("haggle_yes"):
			_answer_haggle(true)
			get_viewport().set_input_as_handled()
			return
		if event.is_action("haggle_no"):
			_answer_haggle(false)
			get_viewport().set_input_as_handled()
			return
	if not dialogue_current.is_empty():
		if event.is_action("interact") or event.keycode == KEY_ENTER:
			_advance_dialogue()
		get_viewport().set_input_as_handled()
		return
	if event.is_action("cancel"):
		if current_panel:
			close_panel()
		else:
			_toggle_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if paused_menu:
		return
	if event.is_action("pause"):
		Game.toggle_pause()
	elif event.is_action("speed_1"):
		Game.set_speed(1)
	elif event.is_action("speed_2"):
		Game.set_speed(2)
	elif event.is_action("speed_3"):
		Game.set_speed(3)
	elif event.is_action("speed_4"):
		Game.set_speed(4)
	elif event.is_action("quick_save"):
		Game.save_campaign()
	elif event.is_action("quick_load"):
		request_continue.emit()
	elif event.is_action("panel_finance"):
		_toggle("finance")
	elif event.is_action("panel_inventory"):
		_toggle("inventory")
	elif event.is_action("panel_employees"):
		_toggle("employees")
	elif event.is_action("panel_suppliers"):
		_toggle("suppliers")
	elif event.is_action("panel_upgrades"):
		_toggle("stall", {"tab": 1})
	elif event.is_action("panel_quests"):
		_toggle("quests")
	elif event.is_action("panel_help"):
		_toggle("help")
	elif event.keycode == KEY_M:
		_toggle("market")
	elif event.is_action("interact") and current_panel == null:
		world.player.try_interact()
	elif event.is_action("pregao") and current_panel == null:
		_pregao()
	else:
		return
	get_viewport().set_input_as_handled()


const PREGOES := [
	"Olha a banana, freguesa! Tá baratinho!", "Ó o tomate bonito! Vermelhinho!", "Chega mais, freguês! Aqui é tudo fresquinho!",
	"Alface crocante, quem vai querer?", "Promoção, promoção! Leva três, paga menos!", "É da roça pra sua mesa, minha gente!",
]


func _pregao() -> void:
	if not world.player_stall().player_attending():
		EventBus.notify("Grite o pregão perto da sua banca!", "error")
		return
	var r := Game.act(BusinessService.pregao(Game.campaign, Game.campaign.player_business_id))
	if r.get("ok", false):
		world.player.say(PREGOES[randi() % PREGOES.size()], 3.0)
		Sfx.play("pregao")
		EventBus.notify("Pregão! Sua banca atrai mais fregueses por %d min." % int(r["minutes"]), "ok")
