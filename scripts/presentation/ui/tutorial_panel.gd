class_name TutorialPanel
extends PanelContainer
## "Caderno da Cida": cartão do tutorial no HUD. Mostra o passo atual, os atalhos e o progresso;
## verifica a conclusão a cada 0,25 s e avança com um "✔" e um som.

var ui: Node = null
var _check_t := 0.0
var _celebrate := 0.0
var _shown_step := ""
var _icon: TextureRect
var _head: Label
var _title: Label
var _text: Label
var _keys: Label
var _bar: ProgressBar
var _ok_btn: Button
var _skip_btn: Button
var _fold_btn: Button
var _off_btn: Button
var _body: Array[Control] = []   ## some quando recolhido (REF-20)
var collapsed := false


func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit._sbt(Art.ui("panel"), 12, 16, 12, 16, 14))
	custom_minimum_size.x = 470
	var v := UIKit.vbox(6)
	add_child(v)
	var top := UIKit.hbox(8)
	v.add_child(top)
	top.add_child(UIKit.icon("booklet", 2))
	_head = UIKit.label("", 16, UIKit.WOOD_DARK, true)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_head)
	_fold_btn = UIKit.button("-", toggle_collapsed)
	_fold_btn.custom_minimum_size.x = 34
	top.add_child(_fold_btn)
	_off_btn = UIKit.button("Desligar", _turn_off)
	top.add_child(_off_btn)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 9)
	_bar.max_value = Tutorial.STEPS.size()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#c9a86a")
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color("#4a9a3a")
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fg)
	v.add_child(_bar)
	var row := UIKit.hbox(10)
	v.add_child(row)
	_body.append(_bar)
	_body.append(row)
	_icon = UIKit.icon("star", 4)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_icon)
	var tv := UIKit.vbox(4)
	row.add_child(tv)
	_title = UIKit.label("", 16, UIKit.BLUE, true)
	tv.add_child(_title)
	_text = UIKit.wrap_label("", 16, UIKit.INK, 390)
	tv.add_child(_text)
	var foot := UIKit.hbox(8)
	v.add_child(foot)
	_body.append(foot)
	_keys = UIKit.label("", 16, Color("#7a3a06"), true)
	_keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_keys)
	_skip_btn = UIKit.button("Pular passo", _skip)
	foot.add_child(_skip_btn)
	_ok_btn = UIKit.icon_button("check", "Entendi", _skip)
	foot.add_child(_ok_btn)
	_refresh()


## Identifica o passo mostrado (primeiro dia ou objetivo de capítulo).
func _step_key(c: Campaign) -> String:
	return "%d|%s|%d" % [Tutorial.step_index(c), Tutorial.chapter_id(c), Tutorial.goal_index(c) if Tutorial.chapter_id(c) != "" else 0]


func _c() -> Campaign:
	return Game.campaign


func _migrate(c: Campaign) -> void:
	# Saves antigos (sem tutorial): só liga em campanhas que ainda estão no primeiro dia.
	if not c.flags.has("tut_step"):
		if int(c.flags.get("days_closed", 0)) > 0 or c.day() > 1:
			Tutorial.turn_off(c)
		c.flags["tut_step"] = 0
		c.flags["tut_v"] = 2
	Tutorial.migrate(c)   # REF-23: roteiro antigo de 18 passos


func _process(delta: float) -> void:
	var c := _c()
	if c == null or ui == null or ui.in_menu:
		visible = false
		return
	_migrate(c)
	if _celebrate > 0.0:
		_celebrate -= delta
		if _celebrate <= 0.0:
			Tutorial.advance(c)
			_refresh()
		return
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 0.25
		if Tutorial.active(c) and Tutorial.is_done(c, ui.world):
			_complete()
		elif _step_key(c) != _shown_step or visible != Tutorial.active(c):
			_refresh()


func _complete() -> void:
	var c := _c()
	_title.text = "✔ " + str(Tutorial.current(c)["title"])
	_title.add_theme_color_override("font_color", UIKit.GREEN)
	_icon.texture = Art.icon("check")
	_skip_btn.visible = false
	_ok_btn.visible = false
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("ok")
	_celebrate = 1.4
	pivot_offset = size / 2.0
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.04, 1.04), 0.08)
	tw.tween_property(self, "scale", Vector2.ONE, 0.12)


func _refresh() -> void:
	var c := _c()
	visible = c != null and Tutorial.active(c)
	if not visible:
		return
	var key := _step_key(c)
	if key != _shown_step:
		collapsed = false   # passo novo sempre aparece inteiro
	_shown_step = key
	var st := Tutorial.current(c)
	var pr := Tutorial.progress(c)
	_bar.max_value = int(pr[1])
	var chap := Tutorial.get_chapter(str(st.get("chapter", "")))
	if collapsed:
		_head.text = "Cida %d/%d: %s" % [int(pr[0]), int(pr[1]), str(st["title"])]
	elif not chap.is_empty():
		_head.text = "%s · %d de %d" % [str(chap["title"]), int(pr[0]), int(pr[1])]
	else:
		_head.text = "Caderno da Cida · passo %d de %d" % [int(pr[0]), int(pr[1])]
	for n in _body:
		n.visible = not collapsed
	_fold_btn.text = "+" if collapsed else "-"
	_fold_btn.tooltip_text = "Mostrar o passo inteiro" if collapsed else "Recolher o caderno numa linha"
	custom_minimum_size.x = 0.0 if collapsed else 470.0
	_bar.value = int(pr[0]) - 1
	_icon.texture = Art.icon(str(st["icon"]))
	_title.text = str(st["title"])
	_title.add_theme_color_override("font_color", UIKit.BLUE)
	_text.text = str(st["text"])
	_keys.text = str(st.get("keys", ""))
	var info: bool = st["kind"] == "info"
	_ok_btn.visible = info
	_skip_btn.visible = not info
	_skip_btn.text = "Pular" if not chap.is_empty() else "Pular passo"
	_off_btn.text = "Depois" if not chap.is_empty() else "Desligar"
	_off_btn.tooltip_text = "Guarda o capítulo para depois: é só ligar para a Cida no orelhão." if not chap.is_empty() else "Desliga o tutorial (pode religar no menu de pausa)."
	reset_size()


## REF-20: recolhe o caderno numa linha (ou abre de novo).
func toggle_collapsed() -> void:
	collapsed = not collapsed
	_refresh()


func _skip() -> void:
	var c := _c()
	if c == null or not Tutorial.active(c):
		return
	Tutorial.advance(c)
	_refresh()


func _turn_off() -> void:
	var c := _c()
	if Tutorial.chapter_id(c) != "":
		c.flags["chap_active"] = ""
		EventBus.notify("Capítulo guardado. Para continuar, ligue para a Cida no orelhão (P).", "info")
		_refresh()
		return
	Tutorial.turn_off(c)
	EventBus.notify("Tutorial desligado. Dá para religar no menu de pausa (Esc).", "info")
	_refresh()
