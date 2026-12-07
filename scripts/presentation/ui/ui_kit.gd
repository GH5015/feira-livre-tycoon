class_name UIKit
extends RefCounted
## Fábrica de componentes de interface com a identidade visual do jogo (madeira, lona, papel de caderno).

const PAPER := Color("#fbf3dc")
const WOOD := Color("#6d4c41")
const WOOD_DARK := Color("#4e342e")
const INK := Color("#2b2118")
const GREEN := Color("#2e7d32")
const RED := Color("#c0392b")
const BLUE := Color("#1f5f99")
const MUTED := Color("#7a6a58")


static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	var panel := StyleBoxFlat.new()
	panel.bg_color = PAPER
	panel.border_color = WOOD
	panel.set_border_width_all(4)
	panel.set_corner_radius_all(10)
	panel.shadow_color = Color(0, 0, 0, 0.35)
	panel.shadow_size = 10
	panel.content_margin_left = 16
	panel.content_margin_right = 16
	panel.content_margin_top = 12
	panel.content_margin_bottom = 14
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_color("font_color", "Label", INK)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 5
		sb.content_margin_bottom = 5
		match state:
			"normal":
				sb.bg_color = Color("#d9822b")
			"hover":
				sb.bg_color = Color("#e8963e")
			"pressed":
				sb.bg_color = Color("#b8691f")
			"disabled":
				sb.bg_color = Color("#c9bba5")
			"focus":
				sb.bg_color = Color(0, 0, 0, 0)
				sb.border_color = Color("#ffffff")
				sb.set_border_width_all(2)
		t.set_stylebox(state, "Button", sb)
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("#8a7a66"))
	var tab_sel := StyleBoxFlat.new()
	tab_sel.bg_color = PAPER
	tab_sel.border_color = WOOD
	tab_sel.set_border_width_all(2)
	tab_sel.content_margin_left = 14
	tab_sel.content_margin_right = 14
	tab_sel.content_margin_top = 4
	tab_sel.content_margin_bottom = 4
	var tab_un := tab_sel.duplicate()
	tab_un.bg_color = Color("#e6d5b0")
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_un)
	t.set_stylebox("tab_hovered", "TabContainer", tab_un)
	var tc_panel := StyleBoxFlat.new()
	tc_panel.bg_color = PAPER
	tc_panel.content_margin_top = 8
	t.set_stylebox("panel", "TabContainer", tc_panel)
	t.set_color("font_selected_color", "TabContainer", INK)
	t.set_color("font_unselected_color", "TabContainer", MUTED)
	t.set_color("font_hovered_color", "TabContainer", INK)
	var line := StyleBoxFlat.new()
	line.bg_color = Color.WHITE
	line.border_color = MUTED
	line.set_border_width_all(1)
	line.content_margin_left = 6
	t.set_stylebox("normal", "LineEdit", line)
	t.set_color("font_color", "LineEdit", INK)
	return t


static func label(text: String, size: int = 18, color: Color = INK, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_constant_override("outline_size", 1)
		l.add_theme_color_override("font_outline_color", color)
	return l


static func wrap_label(text: String, size: int = 18, color: Color = INK, min_width: float = 400.0) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = min_width
	return l


static func button(text: String, cb: Callable, min_w: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if min_w > 0:
		b.custom_minimum_size.x = min_w
	b.pressed.connect(_click_sound)
	b.pressed.connect(cb)
	return b


static func _click_sound() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var sfx := tree.root.get_node_or_null("Sfx") if tree else null
	if sfx:
		sfx.play("click")


static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func grid(cols: int, hsep: int = 14, vsep: int = 4) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", hsep)
	g.add_theme_constant_override("v_separation", vsep)
	return g


static func swatch(color: Color, size: float = 16.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(size, size)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


static func separator() -> HSeparator:
	var s := HSeparator.new()
	s.add_theme_constant_override("separation", 10)
	return s


static func scroll(min_h: float) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size.y = min_h
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return s


static func bar(value: float, color: Color, w: float = 120.0, h: float = 12.0) -> Control:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.18)
	bg.custom_minimum_size = Vector2(w, h)
	bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fg := ColorRect.new()
	fg.color = color
	fg.size = Vector2(w * clampf(value, 0.0, 1.0), h)
	bg.add_child(fg)
	return bg


static func clear(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


static func money_color(v: int) -> Color:
	return GREEN if v >= 0 else RED
