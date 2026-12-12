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


static func _art() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Art") if tree else null


static func fs(size: int) -> int:
	var a := _art()
	return a.fs(size) if a else size


static func _sbt(tex: Texture2D, margin: float, cl: float, ct: float, cr: float, cb: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.content_margin_left = cl
	sb.content_margin_top = ct
	sb.content_margin_right = cr
	sb.content_margin_bottom = cb
	return sb


## Tema "feira de chita": papel de caderno com moldura de madeira, botões de tábua pintada, fonte Feirante.
static func build_theme() -> Theme:
	var t := Theme.new()
	var a := _art()
	if a:
		t.default_font = a.font
	t.default_font_size = fs(16)
	if a:
		t.set_stylebox("panel", "PanelContainer", _sbt(a.ui("panel"), 12, 22, 18, 22, 20))
		for state in ["normal", "hover", "pressed", "disabled"]:
			var top := 9.0 if state == "pressed" else 6.0
			var bottom := 7.0 if state == "pressed" else 10.0
			t.set_stylebox(state, "Button", _sbt(a.ui("button", state), 9, 14, top, 14, bottom))
		t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
		t.set_font("font", "Button", a.font_bold)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "Button", Color("#fff6e0"))
	t.set_color("font_hover_color", "Button", Color("#ffffff"))
	t.set_color("font_pressed_color", "Button", Color("#f2deb0"))
	t.set_color("font_disabled_color", "Button", Color("#7a6a58"))
	t.set_font_size("font_size", "Button", fs(16))
	var sep := StyleBoxLine.new()
	sep.color = Color("#c9a86a")
	sep.thickness = 3
	t.set_stylebox("separator", "HSeparator", sep)
	var line := StyleBoxFlat.new()
	line.bg_color = Color("#fff6e0")
	line.border_color = Color("#2b1b17")
	line.set_border_width_all(3)
	line.content_margin_left = 8
	t.set_stylebox("normal", "LineEdit", line)
	t.set_color("font_color", "LineEdit", INK)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color("#8a5a32")
	grab.border_color = Color("#2b1b17")
	grab.set_border_width_all(2)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#e3cc98")
	track.content_margin_left = 6
	track.content_margin_right = 6
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	t.set_stylebox("scroll", "VScrollBar", track)
	var slider := StyleBoxFlat.new()
	slider.bg_color = Color("#8a5a32")
	slider.content_margin_top = 4
	slider.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", slider)
	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = Color("#d8642a")
	slider_fill.content_margin_top = 4
	slider_fill.content_margin_bottom = 4
	t.set_stylebox("grabber_area", "HSlider", slider_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)
	if a:
		t.set_icon("grabber", "HSlider", a.icon("star"))
		t.set_icon("grabber_highlight", "HSlider", a.icon("star"))
	return t


static func label(text: String, size: int = 18, color: Color = INK, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", color)
	var a := _art()
	if bold and a:
		l.add_theme_font_override("font", a.font_bold)
	return l


## Rótulo legível sobre o mapa: sombra de pixel em vez de contorno (fontes bitmap não têm contorno).
static func shadow(l: Label, px: int = 2) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0.1, 0.06, 0.04, 0.9))
	l.add_theme_constant_override("shadow_offset_x", px)
	l.add_theme_constant_override("shadow_offset_y", px)
	l.add_theme_constant_override("shadow_outline_size", 0)
	return l


static func icon(id: String, scale: int = 3) -> TextureRect:
	var r := TextureRect.new()
	var a := _art()
	if a:
		r.texture = a.icon(id)
	r.custom_minimum_size = Vector2(12, 12) * scale
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func product_icon(pid: String, scale: int = 3) -> TextureRect:
	var r := icon("crate", scale)
	var a := _art()
	if a:
		r.texture = a.product(pid)
	return r


## Ícone + texto lado a lado.
static func icon_label(icon_id: String, text: String, size: int = 18, color: Color = INK, bold: bool = false, scale: int = 3) -> HBoxContainer:
	var h := hbox(6)
	h.add_child(icon(icon_id, scale))
	var l := label(text, size, color, bold)
	h.add_child(l)
	h.set_meta("label", l)
	return h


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


## Botão com ícone pixel à esquerda do texto.
static func icon_button(icon_id: String, text: String, cb: Callable, min_w: float = 0.0) -> Button:
	var b := button(text, cb, min_w)
	var a := _art()
	if a:
		b.icon = a.icon_x(icon_id, 2)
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


## Atualiza no lugar uma barra criada por `bar()`.
static func set_bar(b: Control, value: float, color: Color) -> void:
	var fg := b.get_child(0) as ColorRect
	fg.color = color
	fg.size = Vector2(b.custom_minimum_size.x * clampf(value, 0.0, 1.0), b.custom_minimum_size.y)


## Troca a cor de um rótulo criado por `label()`.
static func set_color(l: Label, color: Color) -> void:
	l.add_theme_color_override("font_color", color)


static func clear(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


static func money_color(v: int) -> Color:
	return GREEN if v >= 0 else RED
