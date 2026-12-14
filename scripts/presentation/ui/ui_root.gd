extends CanvasLayer
## Interface: HUD operacional, painéis administrativos, diálogos, pechincha, menus e notificações.

signal request_new_game()
signal request_continue()
signal request_load(slot: String)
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
var top_icons: Dictionary = {}
var prompt_box: PanelContainer
const CHALK := Color("#f4f0e0")
var speed_buttons: Array = []
var close_day_btn: Button
var ui_targets: Dictionary = {}       ## REF-21: id -> botão do HUD que o tutorial pode apontar
var ui_pointer: UIPointer
var energy_bar: ColorRect
var prompt_label: Label
var status_label: Label
var tutorial_panel: TutorialPanel
var tracker: VBoxContainer
var tracker_panel: PanelContainer
var pending_panel: PanelContainer      ## REF-04: caderno de pendências (abaixo do caderno da Cida)
var pending_box: VBoxContainer
var pending_open := true
var _pending_key := ""
var _pending_t := 0.0
var tracker_open := false          ## REF-20: missões com descrição (aberto) ou só títulos
var dock: HBoxContainer
var dock_buttons: Dictionary = {}  ## id -> Button (REF-18)

## REF-18: [id, ícone, nome, tecla]. O id é o painel (ou "pregao"/"upgrades").
const DOCK := [
	["pregao", "megaphone", "Pregão", "G"],
	["finance", "cash", "Finanças", "F"],
	["inventory", "crate", "Estoque", "I"],
	["employees", "person", "Ajudantes", "H"],
	["suppliers", "truck", "Fornecedores", "P"],
	["market", "share", "Concorrência", "M"],
	["upgrades", "hammer", "Melhorias", "B"],
	["quests", "pin", "Missões", "J"],
	["help", "help", "Ajuda", "F1"],
]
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
var haggle_left := 0.0                 ## segundos restantes para responder; só corre com o tempo do jogo andando
const HAGGLE_SECONDS := 9.0             ## padrão; o jogador muda em Opções (Sfx.prefs.haggle_time, 0 = sem limite)
var _lesson_t := 0.0
var menu_layer: Control
var in_menu := true
var paused_menu := false
var ended := false                     ## tela de fim de campanha aberta: bloqueia atalhos e movimento
var confirm_layer: Control = null      ## pergunta de confirmação aberta (por cima de tudo)
var _confirm_locked := false


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.build_theme()
	add_child(root)
	get_viewport().size_changed.connect(apply_ui_scale)
	_build_hud()
	panel_layer = Control.new()
	panel_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel_layer)
	_build_dialogue()
	_build_haggle()
	ui_pointer = UIPointer.new()   # REF-21: acima dos painéis, abaixo dos menus
	ui_pointer.ui = self
	root.add_child(ui_pointer)
	menu_layer = Control.new()
	menu_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE   ## vazia durante o jogo: não pode engolir cliques
	root.add_child(menu_layer)
	EventBus.notification.connect(_toast)
	EventBus.open_panel.connect(open_panel)
	EventBus.dialogue_requested.connect(func(d: Dictionary) -> void: show_dialogue(d))
	EventBus.haggle_requested.connect(_on_haggle)
	EventBus.game_event.connect(_on_game_event)
	apply_ui_scale()
	show_main_menu()


# ================================================================== HUD

func _plaque(icon_id: String, key: String, min_w: float = 0.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit._sbt(Art.ui("board"), 6, 10, 5, 12, 6))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UIKit.hbox(6)
	p.add_child(h)
	var ic := UIKit.icon(icon_id, 2)
	h.add_child(ic)
	top_icons[key] = ic
	var l := UIKit.label("", 16, CHALK, false)
	l.custom_minimum_size.x = min_w
	h.add_child(l)
	top_labels[key] = l
	return p


func _build_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	# viga de madeira com as plaquinhas + sanefa de toldo listrado
	var beam := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#5a3820")
	sb.border_color = Color("#2b1b17")
	sb.border_width_bottom = 3
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	beam.add_theme_stylebox_override("panel", sb)
	beam.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud.add_child(beam)
	var valance := TextureRect.new()
	valance.texture = Art.ui("toldo", Color("#d63c2f"))
	valance.stretch_mode = TextureRect.STRETCH_TILE
	valance.set_anchors_preset(Control.PRESET_TOP_WIDE)
	valance.offset_top = 58
	valance.offset_bottom = 85
	valance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(valance)
	var row := UIKit.hbox(8)
	beam.add_child(row)
	row.add_child(_plaque("cash", "cash", 130))
	row.add_child(_plaque("debt", "debt"))
	row.add_child(_plaque("calendar", "date"))
	row.add_child(_plaque("sun", "weather"))
	var ep := _plaque("energy", "energy")
	var ebg := ColorRect.new()
	ebg.color = Color(1, 1, 1, 0.15)
	ebg.custom_minimum_size = Vector2(72, 12)
	ebg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	energy_bar = ColorRect.new()
	energy_bar.color = Color("#a6d94a")
	energy_bar.size = Vector2(72, 12)
	ebg.add_child(energy_bar)
	(top_labels["energy"] as Label).get_parent().add_child(ebg)
	(top_labels["energy"] as Label).visible = false
	row.add_child(ep)
	row.add_child(_plaque("cart", "cart"))
	row.add_child(_plaque("star", "rep"))
	row.add_child(_plaque("share", "share"))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	for i in range(Game.SPEEDS.size()):
		var b := UIKit.button("" if i == 0 else Game.SPEED_LABELS[i], func() -> void: Game.set_speed(i))
		if i == 0:
			b.icon = Art.icon_x("pause", 2)
		b.toggle_mode = true
		b.custom_minimum_size.x = 50
		row.add_child(b)
		speed_buttons.append(b)
	close_day_btn = UIKit.button("Encerrar dia", _close_day)
	close_day_btn.icon = Art.icon_x("check", 2)
	ui_targets["close_day"] = close_day_btn
	ui_targets["speed"] = speed_buttons[mini(2, speed_buttons.size() - 1)]
	row.add_child(close_day_btn)
	var mb := UIKit.button("", func() -> void: _toggle_pause_menu())
	mb.icon = Art.icon_x("menu", 2)
	row.add_child(mb)

	prompt_box = PanelContainer.new()
	prompt_box.add_theme_stylebox_override("panel", UIKit._sbt(Art.ui("cardboard"), 9, 14, 8, 16, 10))
	prompt_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ph := UIKit.hbox(10)
	prompt_box.add_child(ph)
	var keycap := PanelContainer.new()
	var ks := StyleBoxTexture.new()
	ks.texture = Art.icon_x("key", 3)
	ks.texture_margin_left = 9
	ks.texture_margin_right = 9
	ks.texture_margin_top = 9
	ks.texture_margin_bottom = 9
	ks.content_margin_left = 10
	ks.content_margin_right = 10
	ks.content_margin_top = 2
	ks.content_margin_bottom = 8
	keycap.add_theme_stylebox_override("panel", ks)
	keycap.add_child(UIKit.label("E", 16, UIKit.INK, true))
	ph.add_child(keycap)
	prompt_label = UIKit.label("", 16, UIKit.INK, true)
	prompt_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(prompt_label)
	prompt_box.visible = false
	hud.add_child(prompt_box)

	status_label = UIKit.shadow(UIKit.label("", 16, Color("#fff6e0"), true))
	status_label.position = Vector2(16, 92)
	hud.add_child(status_label)
	# Coluna da esquerda: caderno da Cida e, embaixo, as pendências (REF-04)
	var left := VBoxContainer.new()
	left.position = Vector2(16, 128)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation", 8)
	hud.add_child(left)
	tutorial_panel = TutorialPanel.new()
	tutorial_panel.ui = self
	left.add_child(tutorial_panel)
	pending_panel = PanelContainer.new()
	pending_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pending_panel.modulate = Color(1, 1, 1, 0.94)
	pending_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pending_panel.visible = false
	left.add_child(pending_panel)
	pending_box = UIKit.vbox(2)
	pending_panel.add_child(pending_box)

	# REF-18: os painéis abrem pelo mouse também (antes a linha de atalhos era só texto).
	dock = UIKit.hbox(6)
	dock.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dock.offset_left = 16
	dock.offset_top = -58
	dock.offset_bottom = -10
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dock)
	for d in DOCK:
		var entry: Array = d
		var cb := func() -> void: _dock_pressed(str(entry[0]))
		var btn := UIKit.icon_button(str(entry[1]), "%s [%s]" % [entry[2], entry[3]], cb)
		btn.tooltip_text = "%s (tecla %s)" % [entry[2], entry[3]]
		dock.add_child(btn)
		dock_buttons[str(entry[0])] = btn
		ui_targets[str(entry[0])] = btn

	var tp := PanelContainer.new()
	tp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tp.position = Vector2(-400, 96)
	tp.custom_minimum_size = Vector2(380, 0)
	tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tp.modulate = Color(1, 1, 1, 0.94)
	hud.add_child(tp)
	tracker_panel = tp
	tracker = UIKit.vbox(2)
	tp.add_child(tracker)

	toasts = UIKit.vbox(6)
	toasts.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	toasts.position = Vector2(-560, -380)
	toasts.custom_minimum_size = Vector2(540, 320)
	toasts.alignment = BoxContainer.ALIGNMENT_END
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(toasts)
	hud.visible = false


func _process(delta: float) -> void:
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
		# Pausado (II, menu, diálogo) o freguês espera: o prazo não corre.
		var limit := _haggle_seconds()
		var bar := haggle_box.get_meta("timer") as ProgressBar
		bar.visible = limit > 0.0
		if limit > 0.0:
			if Game.time_scale() > 0.0:
				haggle_left -= delta
			bar.value = clampf(haggle_left / limit, 0.0, 1.0) * 100.0
			if haggle_left <= 0.0:
				_answer_haggle(false)
	_lesson_t -= delta
	if _lesson_t <= 0.0:
		_lesson_t = 1.0
		_check_lessons()
	if world and world.player:
		world.player.input_enabled = current_panel == null and dialogue_current.is_empty() and not paused_menu and not ended


func _update_hud() -> void:
	var c := Game.campaign
	var pb := c.player_business()
	top_labels["cash"].text = Money.fmt(pb.cash())
	var debt := pb.ledger.balance("emprestimos")
	top_labels["debt"].text = ("%s · dia %d" % [Money.fmt(debt), int(c.cfg("debt_due_day", 20))]) if debt > 0 else "Quitada!"
	top_labels["debt"].add_theme_color_override("font_color", Color("#ffb3a8") if debt > 0 else Color("#c8f0a0"))
	top_labels["date"].text = "Dia %d · %s · %s · %s" % [c.day(), c.date_label(), MarketCircuit.today(c).get("name", ""), Clock.hhmm(c.minute_of_day())]
	var wicons := {"sol": "sun", "nublado": "cloud", "calor": "heat", "chuva": "rain"}
	var wid: String = wicons.get(c.weather.get("id", ""), "sun")
	if top_icons["weather"].get_meta("id", "") != wid:
		top_icons["weather"].texture = Art.icon(wid)
		top_icons["weather"].set_meta("id", wid)
	top_labels["weather"].text = str(c.weather.get("name", ""))
	energy_bar.size.x = 72.0 * clampf(float(c.player["energy"]) / 100.0, 0.0, 1.0)
	energy_bar.color = Color("#a6d94a") if float(c.player["energy"]) > 30 else Color("#ff7a5c")
	top_labels["cart"].text = "%.0f/%.0f kg" % [pb.inventory.weight_in("carrinho", c.catalog), c.carry_capacity()]
	top_labels["rep"].text = "%.0f" % pb.reputation
	top_labels["share"].text = "Feira %s" % Money.pct(float(c.market_share_today().get(pb.id, 0.0)), 0)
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
	var busy := current_panel != null or not dialogue_current.is_empty() or paused_menu
	tracker_panel.visible = current_panel == null   # REF-20: o painel aberto fica com a tela
	_pending_t -= get_process_delta_time()
	if _pending_t <= 0.0:
		_pending_t = 1.0
		_refresh_pending()
	pending_panel.visible = current_panel == null and pending_box.get_child_count() > 0
	if not busy and world and world.player and world.player.current_target and is_instance_valid(world.player.current_target):
		var txt := str(world.player.current_target.get_interact_label())
		if prompt_label.text != txt:
			prompt_label.text = txt
			prompt_box.reset_size()
		prompt_box.visible = true
		var vs := get_viewport().get_visible_rect().size
		prompt_box.position = Vector2(roundf((vs.x - prompt_box.size.x) / 2.0), vs.y - 190)
	else:
		prompt_box.visible = false


## REF-04: pendências com prioridade; cada linha abre o painel que resolve. Só remonta quando
## a lista muda. Recolhido, mostra só o cabeçalho com a contagem.
func _refresh_pending(force: bool = false) -> void:
	var items := PendingService.list(Game.campaign)
	var key := "%s|" % pending_open
	for it in items:
		key += str(it["id"]) + ":" + str(it["text"]) + ";"
	if key == _pending_key and not force:
		return
	_pending_key = key
	UIKit.clear(pending_box)
	if items.is_empty():
		return
	var head := UIKit.hbox(8)
	var urgent := 0
	for it in items:
		if int(it["priority"]) >= 3:
			urgent += 1
	var title := UIKit.icon_label("pin", "Pendências (%d%s)" % [items.size(), ", %d urgente%s" % [urgent, "" if urgent == 1 else "s"] if urgent > 0 else ""], 16, UIKit.WOOD_DARK, true, 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var tb := UIKit.button("-" if pending_open else "+", func() -> void:
		pending_open = not pending_open
		_refresh_pending(true))
	tb.custom_minimum_size.x = 34
	head.add_child(tb)
	pending_box.add_child(head)
	if not pending_open:
		pending_panel.reset_size()
		return
	var shown := 0
	for it in items:
		if shown >= 5:
			pending_box.add_child(UIKit.label("+ %d outras" % (items.size() - shown), 14, UIKit.MUTED))
			break
		var col: Color = UIKit.RED if int(it["priority"]) >= 3 else (Color("#7a3a06") if int(it["priority"]) == 2 else UIKit.INK)
		var panel := str(it["panel"])
		var row := UIKit.icon_button(str(it["icon"]), str(it["text"]), func() -> void: _open_pending(panel))
		row.flat = true
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_theme_color_override("font_color", col)
		row.add_theme_font_size_override("font_size", 15)
		row.tooltip_text = "Clique para abrir onde se resolve."
		pending_box.add_child(row)
		shown += 1
	pending_panel.reset_size()


func _open_pending(panel: String) -> void:
	if in_menu or ended or paused_menu or not dialogue_current.is_empty() or not haggle_current.is_empty() or confirm_layer != null:
		return
	open_panel(panel, {})


## REF-20: recolhido mostra só os títulos; aberto mostra o que fazer em cada missão.
## `open_now`: missão nova ou concluída abre a lista para o jogador ver a mudança.
func _refresh_tracker(open_now: bool = false) -> void:
	if open_now:
		tracker_open = true
	UIKit.clear(tracker)
	var head := UIKit.hbox(8)
	var title := UIKit.icon_label("pin", "Missões (J)", 16, UIKit.WOOD_DARK, true, 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var tb := UIKit.button("-" if tracker_open else "+", func() -> void:
		tracker_open = not tracker_open
		_refresh_tracker())
	tb.custom_minimum_size.x = 34
	tb.tooltip_text = "Recolher as descrições" if tracker_open else "Mostrar o que fazer em cada missão"
	head.add_child(tb)
	tracker.add_child(head)
	for id in Game.campaign.quests.get("active", []):
		var q: Dictionary = QuestService.QUESTS[id]
		tracker.add_child(UIKit.label(("★ " if q.get("main", false) else "● ") + str(q["title"]), 16, UIKit.BLUE, true))
		if tracker_open:
			tracker.add_child(UIKit.wrap_label(str(q["desc"]), 16, UIKit.INK, 350))
	# REF-24: táticas dos rivais em andamento, com os dias
	var tactics := RivalLines.active_tactics(Game.campaign)
	if not tactics.is_empty():
		tracker.add_child(UIKit.icon_label("share", "Concorrência", 16, UIKit.WOOD_DARK, true, 2))
		for t in tactics:
			var row := UIKit.hbox(6)
			row.add_child(UIKit.icon(str(t["icon"]), 2))
			row.add_child(UIKit.wrap_label(str(t["text"]), 15, UIKit.RED, 320))
			tracker.add_child(row)
	if tracker_panel:
		tracker_panel.reset_size()


const TOAST_ICONS := {"ok": "check", "error": "cross", "warn": "alert", "story": "booklet", "info": "pin"}


func _toast(text: String, kind: String) -> void:
	if not hud.visible:
		return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit._sbt(Art.ui("cardboard"), 9, 12, 8, 14, 10))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UIKit.hbox(8)
	p.add_child(h)
	h.add_child(UIKit.icon(TOAST_ICONS.get(kind, "pin"), 3))
	var col: Color = {"ok": Color("#1f5a1f"), "error": Color("#8f1d16"), "story": Color("#4a1f6a"), "warn": Color("#7a3a06")}.get(kind, UIKit.INK)
	var l := UIKit.wrap_label(text, 16, col, 450)
	h.add_child(l)
	toasts.add_child(p)
	while toasts.get_child_count() > 5:
		toasts.get_child(0).queue_free()
		toasts.remove_child(toasts.get_child(0))
	p.pivot_offset = Vector2(270, 20)
	p.scale = Vector2(0.9, 0.9)
	var tw := create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.12)
	tw.tween_interval(4.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


# ================================================================== painéis

func open_panel(name: String, ctx: Dictionary = {}) -> void:
	if in_menu or not dialogue_current.is_empty():
		return
	close_panel()
	Tutorial.note_panel(Game.campaign, "upgrades" if (name == "stall" and ctx.get("tab", -1) == 1) else name)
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
		"chapters":
			p = ChaptersPanel.new()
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
	var hb := UIKit.hbox(18)
	dialogue_box.add_child(hb)
	var pframe := PanelContainer.new()
	pframe.add_theme_stylebox_override("panel", UIKit._sbt(Art.ui("board"), 9, 9, 9, 9, 9))
	pframe.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var portrait := TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(14 * 6, 21 * 6)
	pframe.add_child(portrait)
	hb.add_child(pframe)
	dialogue_box.set_meta("portrait", portrait)
	dialogue_box.set_meta("pframe", pframe)
	var v := UIKit.vbox(10)
	hb.add_child(v)
	var speaker := UIKit.label("", 24, UIKit.WOOD_DARK, true)
	var text := UIKit.wrap_label("", 20, UIKit.INK, 860)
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
	var who := _speaker_look(str(dialogue_current.get("speaker", "")))
	(dialogue_box.get_meta("pframe") as Control).visible = who != ""
	if who != "":
		(dialogue_box.get_meta("portrait") as TextureRect).texture = (Art.person(PersonDraw.look_of(who))[0] as Array)[0]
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


## Retrato do personagem que fala (vazio = narração/placas).
func _speaker_look(speaker: String) -> String:
	for k in [["Cida", "cida"], ["Tonhão", "tonhao"], ["Augusto", "augusto"], ["Jorge", "seu_jorge"], ["Fátima", "emporio_fatima"]]:
		if speaker.contains(k[0]):
			return k[1]
	return ""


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

func _haggle_seconds() -> float:
	return float(Sfx.prefs.get("haggle_time", HAGGLE_SECONDS))


## UX-04: tamanho das janelas e menus (painéis, opções, pausa). O HUD e o mundo não mudam:
## a barra do topo já ocupa a largura toda (UX-03). Reaplicado quando a janela muda de tamanho.
func apply_ui_scale() -> void:
	if root == null or panel_layer == null or menu_layer == null:
		return
	var s := clampf(float(Sfx.prefs.get("ui_scale", 1.0)), 0.8, 1.5)
	var vp := get_viewport().get_visible_rect().size
	for layer_ctl: Control in [panel_layer, menu_layer]:
		layer_ctl.set_anchors_preset(Control.PRESET_TOP_LEFT)
		layer_ctl.position = Vector2.ZERO
		layer_ctl.scale = Vector2(s, s)
		layer_ctl.size = vp / s
	if current_panel and is_instance_valid(current_panel):
		current_panel.rebuild()
		current_panel._center.call_deferred()


# ================================================================== lições da Cida (GD-10)

func _check_lessons() -> void:
	var c := Game.campaign
	if c == null or in_menu or ended or paused_menu or current_panel != null or not dialogue_current.is_empty() \
			or not haggle_current.is_empty() or confirm_layer != null or not bool(Sfx.prefs.get("lessons", true)):
		return
	# REF-23: a Cida liga oferecendo o próximo capítulo do caderno (uma vez por capítulo)
	var chap := Tutorial.chapter_due(c)
	if chap != "":
		c.flags["chap_called_" + chap] = true
		var ch := Tutorial.get_chapter(chap)
		var pages: Array = (ch["intro"] as Array).duplicate()
		show_dialogue({"speaker": "Dona Cida (ao telefone) — %s" % str(ch["title"]), "pages": pages,
			"choices": [{"label": "Vamos lá!", "id": "sim"}, {"label": "Agora não (ligo do orelhão depois)", "id": "nao"}],
			"on_choice": func(choice: String) -> void:
				if choice == "sim":
					Tutorial.start_chapter(Game.campaign, chap)
				else:
					_toast("Quando quiser, ligue para a Cida no orelhão (P).", "info")})
		return
	var id := Lessons.due(c)
	if id != "":
		Lessons.mark(c, id)
		show_lesson(id)


func show_lesson(id: String) -> void:
	var l := Lessons.get_lesson(id)
	if l.is_empty():
		return
	var pages: Array = (l["pages"] as Array).duplicate()
	pages.append("Para fazer agora: %s" % str(l["action"]))
	show_dialogue({"speaker": "Dona Cida — %s" % str(l["title"]), "pages": pages})


func _build_haggle() -> void:
	haggle_box = PanelContainer.new()
	haggle_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	haggle_box.position = Vector2(-390, -360)
	haggle_box.custom_minimum_size = Vector2(780, 0)
	haggle_box.visible = false
	root.add_child(haggle_box)
	var v := UIKit.vbox(8)
	haggle_box.add_child(v)
	var top := UIKit.hbox(12)
	var pic := UIKit.icon("haggle", 4)
	top.add_child(pic)
	var l := UIKit.wrap_label("", 16, UIKit.INK, 660)
	top.add_child(l)
	v.add_child(top)
	var h := UIKit.hbox(10)
	var yes := UIKit.button("Aceitar (Y)", func() -> void: _answer_haggle("accept"))
	yes.icon = Art.icon_x("check", 2)
	h.add_child(yes)
	var counter := UIKit.button("Meio a meio (C)", func() -> void: _answer_haggle("counter"))
	counter.icon = Art.icon_x("haggle", 2)
	h.add_child(counter)
	var no := UIKit.button("Recusar (N)", func() -> void: _answer_haggle("refuse"))
	no.icon = Art.icon_x("cross", 2)
	h.add_child(no)
	var pbar := ProgressBar.new()
	pbar.custom_minimum_size = Vector2(150, 15)
	pbar.show_percentage = false
	pbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#d8642a")
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#e3cc98")
	bg.border_color = Color("#2b1b17")
	bg.set_border_width_all(3)
	pbar.add_theme_stylebox_override("fill", fill)
	pbar.add_theme_stylebox_override("background", bg)
	h.add_child(pbar)
	v.add_child(h)
	haggle_box.set_meta("text", l)
	haggle_box.set_meta("timer", pbar)
	haggle_box.set_meta("pic", pic)
	haggle_box.set_meta("counter", counter)


func _on_haggle(req: Dictionary) -> void:
	haggle_queue.append(req)
	if haggle_current.is_empty():
		_next_haggle()


func _next_haggle() -> void:
	while not haggle_queue.is_empty():
		var r: Dictionary = haggle_queue.pop_front()
		if is_instance_valid(r["agent"]):
			haggle_current = r
			haggle_left = _haggle_seconds()
			var pct := 1.0 - float(r["price"]) / float(r["list_price"])
			(haggle_box.get_meta("text") as Label).text = "%s quer %d %s de %s.
\"Faz por %s o %s?\" (plaquinha: %s, desconto de %s)" % [
				r["name"], int(r["qty"]), r["unit"], str(r["product"]).to_lower(), Money.fmt(int(r["price"])), r["unit"], Money.fmt(int(r["list_price"])), Money.pct(pct, 0)]
			(haggle_box.get_meta("pic") as TextureRect).texture = Art.product(str(r.get("product_id", "")))
			(haggle_box.get_meta("counter") as Button).text = "Meio a meio: %s (C)" % Money.fmt(int(r.get("counter", r["price"])))
			haggle_box.visible = true
			return
	haggle_current = {}
	haggle_box.visible = false


## choice: "accept", "refuse" ou "counter" (bool aceito por compatibilidade).
func _answer_haggle(choice: Variant) -> void:
	if haggle_current.is_empty():
		return
	if Game.campaign:
		Game.campaign.flags["tut_haggle"] = true
		Game.campaign.flags["haggles_answered"] = int(Game.campaign.flags.get("haggles_answered", 0)) + 1
	if choice is bool:
		choice = "accept" if choice else "refuse"
	var a: Node = haggle_current["agent"]
	haggle_current = {}
	haggle_box.visible = false
	if is_instance_valid(a):
		a.resolve_haggle(choice)
	_next_haggle()


# ================================================================== eventos do jogo

func _on_game_event(type: String, data: Dictionary) -> void:
	if in_menu:
		return
	var c := Game.campaign
	match type:
		"QUEST_UPDATED":
			_toast("Missão concluída: %s" % data.get("title", ""), "ok")
			_refresh_tracker(true)
		"DAY_ENDED":
			if bool(Sfx.prefs.get("playtest_log", false)):
				PlaytestLog.append(c, "dia", data)
			open_panel("report", data)
		"DAY_STARTED":
			_refresh_tracker()
			_toast("Dia %d começou · %s · %s · %s" % [int(data["day"]), c.date_label(), str(MarketCircuit.today(c).get("name", "")), str((data["weather"] as Dictionary).get("name", ""))], "info")
			var debt := c.player_business().ledger.balance("emprestimos")
			var due := int(c.cfg("debt_due_day", 20))
			var left := due - int(data["day"])
			if debt > 0 and left in [5, 2, 0]:
				var when := "HOJE é o último dia" if left == 0 else "Faltam %d dias" % left
				_toast("%s para quitar a dívida com a Cooperativa (%s em aberto). Pague no painel F." % [when, Money.fmt(debt)], "warn")
		"DELIVERY_ARRIVED":
			_toast("Entrega na banca: %s" % data.get("text", ""), "ok")
		"FIADO_SETTLED":
			if data.get("business_id", "") == c.player_business_id:
				if int(data.get("lost", 0)) > 0:
					_toast("Caderninho: recebeu %s, levou calote de %s." % [Money.fmt(int(data.get("received", 0))), Money.fmt(int(data.get("lost", 0)))], "warn")
				else:
					_toast("Caderninho: fregueses pagaram %s do fiado." % Money.fmt(int(data.get("received", 0))), "ok")
		"BRANCH_DAY":
			_toast("Segunda banca (%s): %d fregueses, %s em vendas.%s" % [data.get("market", ""), int(data.get("customers", 0)), Money.fmt(int(data.get("revenue", 0))), (" " + str(data["note"])) if data.has("note") else ""], "info")
		"CANDIDATES_ARRIVED":
			_toast("Chegaram candidatos novos procurando trabalho na feira (H).", "info")
		"PAYABLE_CREATED":
			if data.get("business_id", "") == c.player_business_id:
				_toast("Faltou caixa: %s ficou em aberto (%s, com multa). Será cobrado assim que entrar dinheiro." % [data.get("memo", ""), Money.fmt(int(data.get("amount", 0)))], "warn")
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
		"COMPETITOR_PRICE_WAR":
			_rival_toast(str(data.get("business_id", "")), "guerra", "%s baixou os preços. Confira a concorrência (M)." % data.get("name", ""))
		"COMPETITOR_TRUCE":
			_rival_toast(str(data.get("business_id", "")), "tregua", "%s encerrou a guerra de preços depois de %d dias." % [data.get("name", ""), int(data.get("days", 1))])
		"COMPETITOR_STRATEGY":
			_rival_toast(str(data.get("business_id", "")), str(data.get("stance", "")), "%s %s. Veja a concorrência (M)." % [data.get("name", ""), data.get("text", "")])
		"STAFF_POACH":
			_refresh_tracker()
			show_dialogue({"speaker": str(data.get("name", "")) + " — ajudante",
				"pages": ["Posso falar uma coisa? O pessoal do Vértice veio me procurar. Ofereceram %s por dia (aqui eu ganho %s)." % [Money.fmt(int(data.get("offer", 0))), Money.fmt(int(data.get("salary", 0)))],
					"Eu gosto daqui... mas dinheiro faz falta. Você cobre a proposta?"],
				"choices": [{"label": "Cubro: %s por dia" % Money.fmt(int(data.get("offer", 0))), "id": "cobrir"}, {"label": "Não cubro", "id": "recusar"}, {"label": "Vou pensar (responder até o fim do dia, em H)", "id": "pensar"}],
				"on_choice": func(choice: String) -> void:
					if choice != "pensar":
						StaffService.answer_poach(Game.campaign, choice)
						Game.flush()})
		"VERTICE_DEFENSE":   # REF-06
			_rival_toast("vertice", "defesa_" + str(data.get("kind", "")), str(data.get("text", "")))
		"MARKET_EVENT":   # REF-05
			_toast("Rádio da feira: %s" % data.get("text", ""), "info" if str(data.get("kind", "")) == "procura" else "warn")
		"STAFF_POACH_RESOLVED":
			_toast("%s: \u201c%s\u201d" % [data.get("name", ""), data.get("line", "")], "ok" if data.get("stays", false) else "warn")
			_refresh_tracker()
		"TUTORIAL_CHAPTER_DONE":
			_toast("Capítulo \"%s\" aprendido%s. Dona Cida: \"%s\"" % [data.get("title", ""), " (+1 de reputação)" if data.get("first", false) else "", data.get("reward", "")], "ok")
		"COMPETITOR_UPGRADE":
			_toast("%s investiu: %s." % [data.get("name", ""), data.get("upgrade", "")], "info")
		"BUSINESS_CLOSED":
			var bid := str(data.get("business_id", ""))
			_rival_toast(bid, "rendicao" if bid == "vertice" else "fechou", "%s fechou as portas (%s)." % [data.get("name", ""), data.get("reason", "")], "story")
			_refresh_tracker()
		"STORY":
			if bool(Sfx.prefs.get("playtest_log", false)) and str(data.get("id", "")) in ["victory", "victory_partial", "epilogue", "region_complete"]:
				PlaytestLog.append(c, "capitulo")
			_story(str(data.get("id", "")), data)
			_refresh_tracker(true)
		"GAME_OVER":
			if bool(Sfx.prefs.get("playtest_log", false)):
				PlaytestLog.append(c, "fim")
			_game_over(data)


## REF-24: aviso de rival com a fala do dono na frente ("Seu Jorge: “...”") e o fato depois.
func _rival_toast(business_id: String, event: String, fact: String, kind: String = "warn") -> void:
	var q := RivalLines.quote(Game.campaign, business_id, event)
	_toast((q + "\n" + fact) if q != "" else fact, kind)
	_refresh_tracker()


func _story(id: String, data: Dictionary = {}) -> void:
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
			_rival_toast("vertice", "chegada", "O Hortifruti Vértice Express abriu na feira.", "story")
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
		"victory_partial":
			show_dialogue({
				"speaker": "Dona Cida",
				"pages": [
					"Meu bem, a Cooperativa confirmou: dívida quitada! A banca é nossa, ninguém tira mais.",
					"Mas não vou mentir: o movimento ainda é do Vértice. A freguesia anda dividida, e o Augusto acha que é questão de tempo.",
					"CAPÍTULO 1 CONCLUÍDO — VITÓRIA APERTADA. A banca está salva; agora é reconquistar a feira. Veja os novos objetivos (J).",
				],
				"on_choice": func(_ch: String) -> void: _show_summary("Capítulo 1 concluído — Vitória apertada", "A dívida está paga e a banca continua da família, mas a Banca da Cida ainda não voltou a ser a alma da feira."),
			})
		"vertice_leaves":
			show_dialogue({
				"speaker": "Seu Jorge",
				"pages": [
					"Vizinho, corre aqui! Os caminhões do Vértice vieram buscar o toldo e a balança digital. O Augusto mandou fechar a Vértice Express!",
					"Disseram que \"a operação não atingiu as metas\". Metas! Freguês de feira não é meta, é vizinho. Hoje o café é por minha conta.",
				],
			})
		"vertice_returns":
			show_dialogue({
				"speaker": "Seu Jorge",
				"pages": [
					"Vizinho... adivinha quem montou barraca de novo na esquina? O Augusto. Agora com outro nome: %s." % str(data.get("tactic", "")),
					"Esse povo não larga o osso. Mas a gente já mandou eles embora uma vez, né? Fica de olho nos preços deles (M).",
				],
			})
		"epilogue":
			show_dialogue({
				"speaker": "Dona Cida",
				"pages": [
					"Olha só pra essa banca... toldo, balança, freguesia fiel, dinheiro guardado. E o Vértice longe daqui. Seu avô ia ficar orgulhoso.",
					"Mas escuta: o Augusto não desistiu da região. Feira tem toda semana no Jardim Aurora e no Conjunto Operário, e ele vai querer as duas.",
					"Que tal uma Kombi e uma segunda banca tocada por alguém de confiança? As metas da região estão no caderno (J).",
				],
				"on_choice": func(_ch: String) -> void: _show_summary("Epílogo concluído", "A Banca da Cida está de pé e o Vértice saiu da Vila Esperança. As metas da região continuam abertas no quadro de missões (J)."),
			})
		"region_complete":
			show_dialogue({
				"speaker": "Dona Cida",
				"pages": [
					"Três feiras, duas bancas, fornecedor que confia na sua palavra e freguês que paga o caderninho. E o Vértice? Desistiu de novo.",
					"Quando eu comecei, era uma lona e dois caixotes. Hoje o pessoal fala \"a banca da Cida\" do outro lado da cidade.",
					"Todas as metas da região estão cumpridas. A feira continua — e a banca é sua para fazer crescer do jeito que quiser.",
				],
				"on_choice": func(_ch: String) -> void: _show_summary("Referência na região", "Todas as metas da região foram cumpridas. A campanha continua aberta."),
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


## Fim de campanha. `from_save`: a campanha já estava encerrada no arquivo carregado
## (só existe em saves de versões antigas), então não há "último salvamento" a oferecer.
func _game_over(data: Dictionary, from_save: bool = false) -> void:
	if ended:
		return
	ended = true
	close_panel()
	_close_pause_menu()
	haggle_box.visible = false
	haggle_current = {}
	haggle_queue.clear()
	Game.modal_lock += 1
	# Véu que segura os cliques: com a campanha encerrada, o HUD (velocidade, encerrar dia) não responde.
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_layer.add_child(dim)
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(760, 0)
	p.position = Vector2(-380, -180)
	var v := UIKit.vbox(14)
	p.add_child(v)
	v.add_child(UIKit.label("Fim da linha", 32, UIKit.RED, true))
	v.add_child(UIKit.wrap_label(str(data.get("reason", "")), 20, UIKit.INK, 720))
	if from_save:
		v.add_child(UIKit.wrap_label("Este salvamento é de uma campanha que já terminou. Comece uma nova campanha para voltar à feira.", 16, UIKit.MUTED, 720))
	var h := UIKit.hbox(12)
	# A tela fica até a troca de cena: enter_game/show_main_menu limpam a camada de menus.
	# Se o carregamento falhar, o jogador continua com as opções na tela.
	if from_save:
		h.add_child(UIKit.button("Nova campanha", func() -> void: _pick_difficulty()))
	else:
		var lb := UIKit.button("Carregar último salvamento", func() -> void: request_continue.emit())
		lb.disabled = not Game.has_save()
		h.add_child(lb)
	var pick := UIKit.button("Escolher salvamento...", func() -> void:
		_show_slots(false, func() -> void:
			ended = false
			Game.modal_lock = maxi(0, Game.modal_lock - 1)
			_game_over(data, from_save)))
	pick.disabled = not Game.has_save()
	h.add_child(pick)
	h.add_child(UIKit.button("Menu principal", func() -> void: request_main_menu.emit()))
	v.add_child(h)
	menu_layer.add_child(p)


# ================================================================== menus

func show_main_menu() -> void:
	_close_confirm()
	in_menu = true
	ended = false
	hud.visible = false
	close_panel()
	dialogue_box.visible = false
	dialogue_current = {}
	dialogue_queue.clear()
	haggle_box.visible = false
	haggle_current = {}
	haggle_queue.clear()
	UIKit.clear(menu_layer)
	# fundo: tecido de chita escurecido, toldo no alto e calçada de pedra embaixo
	var bg := TextureRect.new()
	bg.texture = Art.tile("chita")
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(bg)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.12, 0.07, 0.05, 0.62)
	menu_layer.add_child(dim)
	var beam := ColorRect.new()
	beam.set_anchors_preset(Control.PRESET_TOP_WIDE)
	beam.offset_bottom = 18
	beam.color = Color("#5e3a1c")
	menu_layer.add_child(beam)
	var valance := TextureRect.new()
	valance.texture = Art.ui("toldo", Color("#d63c2f"))
	valance.stretch_mode = TextureRect.STRETCH_TILE
	valance.set_anchors_preset(Control.PRESET_TOP_WIDE)
	valance.offset_top = 18
	valance.offset_bottom = 18 + valance.texture.get_height()
	valance.offset_right = -960
	valance.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	valance.scale = Vector2(2, 2)
	menu_layer.add_child(valance)
	var street := TextureRect.new()
	street.texture = Art.tile("cobble")
	street.stretch_mode = TextureRect.STRETCH_TILE
	street.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	street.offset_top = -96
	menu_layer.add_child(street)
	var curb := ColorRect.new()
	curb.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	curb.offset_top = -102
	curb.offset_bottom = -96
	curb.color = Color("#2b1b17")
	menu_layer.add_child(curb)
	# personagens na calçada
	var cast := [["cida", 150, 0], ["player", 290, 0], ["tonhao", -330, 0], ["seu_jorge", -190, 0]]
	for c in cast:
		var frames: Dictionary = Art.person(PersonDraw.look_of(c[0]))
		var tr := TextureRect.new()
		tr.texture = (frames[0] as Array)[0]
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		var sz: Vector2 = tr.texture.get_size() * 7
		var right: bool = int(c[1]) < 0
		tr.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if right else Control.PRESET_BOTTOM_LEFT)
		tr.offset_left = float(c[1])
		tr.offset_right = float(c[1]) + sz.x
		tr.offset_top = -60 - sz.y
		tr.offset_bottom = -60
		menu_layer.add_child(tr)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 40
	center.offset_bottom = -60
	menu_layer.add_child(center)
	var v := UIKit.vbox(14)
	center.add_child(v)
	# letreiro de madeira com o logotipo
	var frame := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color("#2b1b17")
	fsb.set_content_margin_all(6)
	frame.add_theme_stylebox_override("panel", fsb)
	var board := PanelContainer.new()
	var wsb := StyleBoxTexture.new()
	wsb.texture = Art.tile("wood")
	wsb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	wsb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	wsb.content_margin_left = 48
	wsb.content_margin_right = 48
	wsb.content_margin_top = 18
	wsb.content_margin_bottom = 18
	board.add_theme_stylebox_override("panel", wsb)
	frame.add_child(board)
	var lv := UIKit.vbox(2)
	board.add_child(lv)
	var t := UIKit.shadow(UIKit.label("FEIRA LIVRE", 96, Color("#fff1c9"), true), 6)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(t)
	var ribbon := PanelContainer.new()
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color("#d63c2f")
	rsb.border_color = Color("#2b1b17")
	rsb.set_border_width_all(4)
	rsb.content_margin_left = 24
	rsb.content_margin_right = 24
	rsb.content_margin_top = 2
	rsb.content_margin_bottom = 4
	ribbon.add_theme_stylebox_override("panel", rsb)
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var t2 := UIKit.shadow(UIKit.label("·  T Y C O O N  ·", 40, Color("#f7d046"), true), 3)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ribbon.add_child(t2)
	lv.add_child(ribbon)
	var fc := CenterContainer.new()
	fc.add_child(frame)
	v.add_child(fc)
	var prow := UIKit.hbox(6)
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	for pid in ["tomate", "banana", "alface", "abacaxi", "laranja", "cenoura", "ovos", "queijo", "mamao", "cebola", "maca"]:
		prow.add_child(UIKit.product_icon(pid, 4))
	v.add_child(prow)
	var st := UIKit.shadow(UIKit.label("Da primeira barraca ao maior conglomerado de feiras do Brasil.", 24, Color("#fff1c9")))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var ch := UIKit.shadow(UIKit.label("Capítulo 1 — A feira resiste", 16, Color("#f7d046"), true))
	ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ch)
	var bb := UIKit.vbox(10)
	bb.alignment = BoxContainer.ALIGNMENT_CENTER
	var data_ok := Game.data_errors.is_empty()
	if not data_ok:
		var warn := PanelContainer.new()
		var wv := UIKit.vbox(4)
		warn.add_child(wv)
		wv.add_child(UIKit.label("Arquivos do jogo danificados", 20, UIKit.RED, true))
		var shown := Game.data_errors.slice(0, 4)
		var more := Game.data_errors.size() - shown.size()
		wv.add_child(UIKit.wrap_label("Não é possível começar nem continuar uma campanha. Reinstale o jogo ou verifique a integridade dos arquivos.
• " + "
• ".join(shown) + ("
(+%d problemas no log)" % more if more > 0 else ""), 14, UIKit.INK, 640))
		bb.add_child(warn)
	var nb := UIKit.icon_button("stall", "Nova campanha", _ask_new_campaign, 400)
	nb.disabled = not data_ok
	bb.add_child(nb)
	var cb := UIKit.icon_button("play", "Continuar", func() -> void: request_continue.emit(), 400)
	cb.disabled = not data_ok or not Game.has_save()
	bb.add_child(cb)
	var lb := UIKit.icon_button("crate", "Carregar...", func() -> void: _show_slots(false, show_main_menu), 400)
	lb.disabled = not data_ok or not Game.has_save()
	bb.add_child(lb)
	var ob := UIKit.icon_button("menu", "Opções", func() -> void: _show_options(show_main_menu), 400)
	bb.add_child(ob)
	var qb := UIKit.icon_button("cross", "Sair", func() -> void: get_tree().quit(), 400)
	bb.add_child(qb)
	for b in [nb, cb, lb, ob, qb]:
		(b as Button).add_theme_font_size_override("font_size", Art.fs(24))
		(b as Button).custom_minimum_size.y = 54
	var cc := CenterContainer.new()
	cc.add_child(bb)
	v.add_child(cc)
	var foot := UIKit.shadow(UIKit.label("São Bento do Cerrado, dezembro de 2026. Uma enchente, uma dívida e uma banca de feira.", 16, Color("#e8d8b8")))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(foot)


func enter_game(w: Node) -> void:
	_close_confirm()
	world = w
	in_menu = false
	paused_menu = false
	ended = false
	UIKit.clear(menu_layer)
	hud.visible = true
	world.player.interactable_changed.connect(func(_t: Node) -> void: pass)
	_refresh_tracker()
	if Game.campaign and not Game.campaign.game_over.is_empty():
		_game_over(Game.campaign.game_over, true)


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
	v.add_child(UIKit.button("Salvar / carregar...", func() -> void:
		_close_pause_menu()
		paused_menu = true
		Game.modal_lock += 1
		_show_slots(true, func() -> void:
			paused_menu = false
			Game.modal_lock = maxi(0, Game.modal_lock - 1)
			_toggle_pause_menu()), 320))
	v.add_child(UIKit.button("Carregar último salvamento (F9)", _ask_load_latest, 320))
	v.add_child(UIKit.button("Como jogar (F1)", func() -> void:
		_close_pause_menu()
		open_panel("help"), 320))
	var tut_on := Tutorial.active(Game.campaign)
	v.add_child(UIKit.button("Desligar tutorial" if tut_on else "Refazer tutorial", func() -> void:
		if Tutorial.active(Game.campaign):
			Tutorial.turn_off(Game.campaign)
		else:
			Tutorial.restart(Game.campaign)
		_close_pause_menu(), 320))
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
	_option_cycle(v, "Tamanho das janelas", "ui_scale", [[1.0, "100%"], [1.15, "115%"], [1.3, "130%"], [0.9, "90%"]],
		"Aumenta as janelas (banca, finanças, missões...) e os menus, sem mudar o zoom da feira.", apply_ui_scale)
	_option_cycle(v, "Tempo para pechinchar", "haggle_time", [[9.0, "9 segundos"], [15.0, "15 segundos"], [25.0, "25 segundos"], [0.0, "Sem limite"]],
		"Quanto tempo o freguês espera sua resposta (Y/C/N). O tempo só corre com o jogo andando.")
	_option_cycle(v, "Dicas da Cida", "lessons", [[true, "Ligadas"], [false, "Desligadas"]],
		"Lições curtas quando um sistema novo fica importante (juros, circuito, fiado, Kombi...). Dá para reler no F1.")
	_option_cycle(v, "Pausar fora da janela", "pause_unfocused", [[true, "Sim"], [false, "Não"]],
		"Pausa o jogo quando você troca de janela (Alt+Tab).")
	_option_cycle(v, "Sincronia vertical (VSync)", "vsync", [[true, "Ligada"], [false, "Desligada"]],
		"Evita a imagem rasgada. Desligue só se o jogo parecer atrasado.")
	var ph := UIKit.hbox(12)
	_option_cycle(v, "Registro de playtest", "playtest_log", [[false, "Desligado"], [true, "Ligado"]],
		"Grava um resumo de cada dia num arquivo neste computador, para quem está testando o jogo. Nada é enviado pela internet.")
	ph.add_child(UIKit.button("Abrir pasta do registro", func() -> void: PlaytestLog.open_folder(), 300))
	v.add_child(ph)
	v.add_child(UIKit.label("As preferências ficam salvas neste computador e valem na hora.", 14, UIKit.MUTED))
	v.add_child(UIKit.button("Voltar", func() -> void:
		UIKit.clear(menu_layer)
		on_back.call(), 240))


## Linha de opção que alterna entre valores fixos. `choices`: [[valor, rótulo], ...].
func _option_cycle(v: VBoxContainer, label_text: String, key: String, choices: Array, tip: String, after: Callable = Callable()) -> void:
	var h := UIKit.hbox(12)
	var l := UIKit.label(label_text, 18, UIKit.INK)
	l.custom_minimum_size.x = 220
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(l)
	var b := UIKit.button("", func() -> void: pass, 240)
	b.tooltip_text = tip
	var find := func() -> int:
		for i in choices.size():
			if str(choices[i][0]) == str(Sfx.prefs.get(key)):
				return i
		return -1
	var idx: int = find.call()
	b.text = str(choices[maxi(idx, 0)][1]) if idx >= 0 else str(Sfx.prefs.get(key))
	b.pressed.connect(func() -> void:
		var i: int = find.call()
		var nxt: Array = choices[(i + 1) % choices.size()]
		Sfx.set_pref(key, nxt[0])
		b.text = str(nxt[1])
		if after.is_valid():
			after.call())
	h.add_child(b)
	v.add_child(h)


func _close_pause_menu() -> void:
	if not paused_menu:
		return
	paused_menu = false
	Game.modal_lock = maxi(0, Game.modal_lock - 1)
	UIKit.clear(menu_layer)


# ================================================================== salvamentos e confirmações

## Pergunta modal por cima de tudo. `options`: [[texto, Callable], ...]; sempre há "Cancelar".
## Durante a partida o tempo fica parado enquanto ela estiver aberta.
func _confirm(title: String, text: String, options: Array) -> void:
	_close_confirm()
	_confirm_locked = not in_menu
	if _confirm_locked:
		Game.modal_lock += 1
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.5)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(640, 0)
	center.add_child(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	v.add_child(UIKit.label(title, 26, UIKit.WOOD_DARK, true))
	v.add_child(UIKit.wrap_label(text, 17, UIKit.INK, 600))
	var h := UIKit.hbox(10)
	for o in options:
		var cb: Callable = o[1]
		h.add_child(UIKit.button(str(o[0]), func() -> void:
			_close_confirm()
			cb.call()))
	h.add_child(UIKit.button("Cancelar (Esc)", _close_confirm))
	v.add_child(h)
	root.add_child(layer)
	confirm_layer = layer


func _close_confirm() -> void:
	if confirm_layer and is_instance_valid(confirm_layer):
		confirm_layer.queue_free()
		if _confirm_locked:
			Game.modal_lock = maxi(0, Game.modal_lock - 1)
	confirm_layer = null
	_confirm_locked = false


func _ask_new_campaign() -> void:
	if not Game.has_save():
		_pick_difficulty()
		return
	_confirm("Nova campanha", "Começar do zero? Os espaços 1 a 3 continuam guardados. O salvamento rápido e os automáticos passam a ser da nova campanha — para guardar a atual, salve-a num espaço antes.",
		[["Começar nova campanha", func() -> void: _pick_difficulty()]])


## GD-07: escolha da dificuldade antes de começar.
func _pick_difficulty() -> void:
	var lines := PackedStringArray()
	var opts: Array = []
	for id in Difficulty.ORDER:
		var d: Dictionary = Difficulty.all().get(id, {})
		if d.is_empty():
			continue
		lines.append("%s — %s" % [d.get("name", id), d.get("blurb", "")])
		opts.append([str(d.get("name", id)), func() -> void:
			Game.next_difficulty = id
			request_new_game.emit()])
	_confirm("Dificuldade", "

".join(lines), opts)


func _ask_load_latest() -> void:
	var slot := Game.latest_slot()
	if slot == "":
		EventBus.notify("Nenhum salvamento encontrado.", "error")
		return
	_confirm("Carregar salvamento", "Carregar \"%s\"? Tudo o que aconteceu depois dele será perdido." % Game.slot_label(slot),
		[["Carregar", func() -> void:
			_close_pause_menu()
			request_load.emit(slot)]])


## Fechar a janela no meio da partida pergunta antes (chamado pela cena principal).
func ask_quit() -> void:
	if in_menu or ended or Game.campaign == null:
		get_tree().quit()
		return
	_confirm("Sair do jogo", "Quer salvar antes de sair? O salvamento vai para o salvamento rápido (F5).",
		[["Salvar e sair", func() -> void:
			Game.save_campaign(true)
			get_tree().quit()],
		["Sair sem salvar", func() -> void: get_tree().quit()]])


## Tela de espaços de salvamento. `allow_save`: durante a partida, permite gravar nos espaços manuais.
func _show_slots(allow_save: bool, on_back: Callable) -> void:
	UIKit.clear(menu_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color("#2b1d14") if in_menu else Color(0, 0, 0, 0.5)
	menu_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(980, 0)
	center.add_child(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	v.add_child(UIKit.label("Salvar e carregar" if allow_save else "Carregar campanha", 30, UIKit.WOOD_DARK, true))
	var g := UIKit.grid(3, 18, 8)
	for s in Game.all_slots():
		var slot: String = s
		var m := SaveRepository.read_meta(slot)
		g.add_child(UIKit.label(Game.slot_label(slot), 17, UIKit.INK, true))
		g.add_child(UIKit.label(_meta_text(m), 15, UIKit.MUTED if m.is_empty() else UIKit.INK))
		var bh := UIKit.hbox(6)
		if allow_save and Game.is_manual_slot(slot):
			bh.add_child(UIKit.button("Salvar aqui", func() -> void:
				var do_save := func() -> void:
					Game.save_campaign(false, slot)
					_show_slots(allow_save, on_back)
				if m.is_empty():
					do_save.call()
				else:
					_confirm("Substituir salvamento", "Gravar por cima de \"%s\" (%s)?" % [Game.slot_label(slot), _meta_text(m)], [["Substituir", do_save]])))
		var lb := UIKit.button("Carregar", func() -> void:
			if in_menu:
				request_load.emit(slot)
			else:
				_confirm("Carregar salvamento", "Carregar \"%s\"? O progresso não salvo será perdido." % Game.slot_label(slot), [["Carregar", func() -> void: request_load.emit(slot)]]))
		lb.disabled = m.is_empty()
		bh.add_child(lb)
		g.add_child(bh)
	v.add_child(g)
	v.add_child(UIKit.label("O jogo salva sozinho no fim de cada dia e guarda os %d últimos dias." % Game.AUTOSAVES, 14, UIKit.MUTED))
	v.add_child(UIKit.button("Voltar", func() -> void:
		UIKit.clear(menu_layer)
		on_back.call(), 240))


func _meta_text(m: Dictionary) -> String:
	if m.is_empty():
		return "— vazio —"
	var parts: Array[String] = ["Dia %d" % int(m.get("day", 0))]
	if str(m.get("date", "")) != "":
		parts.append("%s %s" % [m["date"], m.get("time", "")])
	if m.has("cash") and not bool(m.get("legacy", false)):
		parts.append("caixa %s" % Money.fmt(int(m["cash"])))
	var saved := str(m.get("saved_at", "")).replace("T", " ")
	if saved != "":
		parts.append("salvo em %s" % saved.substr(0, 16))
	if bool(m.get("ended", false)):
		parts.append("campanha encerrada")
	return " · ".join(parts)


# ================================================================== teclado

## Clique num botão do rodapé: o mesmo que a tecla de atalho.
func _dock_pressed(id: String) -> void:
	if in_menu or ended or paused_menu or not dialogue_current.is_empty() or not haggle_current.is_empty():
		return
	if confirm_layer and is_instance_valid(confirm_layer):
		return
	match id:
		"pregao":
			if current_panel == null:
				_pregao()
		"upgrades":
			_toggle("stall", {"tab": 1})
		_:
			_toggle(id)


func _unhandled_input(event: InputEvent) -> void:
	if confirm_layer and is_instance_valid(confirm_layer) and event is InputEventKey and event.pressed and event.is_action("cancel"):
		_close_confirm()
		get_viewport().set_input_as_handled()
		return
	if in_menu or ended or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if confirm_layer and is_instance_valid(confirm_layer):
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
		if event.is_action("haggle_counter"):
			_answer_haggle("counter")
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
		_ask_load_latest()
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
	elif event.is_action("panel_market"):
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
