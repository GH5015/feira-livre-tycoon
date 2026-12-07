class_name PersonDraw
extends RefCounted
## Desenho procedural de pessoas vistas de cima (sem assets externos).

const SKINS := [Color("#f1c27d"), Color("#e0ac69"), Color("#c68642"), Color("#8d5524"), Color("#ffdbac"), Color("#a86b3c")]


static func draw_person(ci: CanvasItem, pos: Vector2, shirt: Color, skin: Color, hat: Color, facing: Vector2, s: float = 1.0, walk_phase: float = 0.0, has_hat: bool = true) -> void:
	# sombra
	ci.draw_set_transform(pos + Vector2(0, 4 * s), 0.0, Vector2(1.0, 0.5))
	ci.draw_circle(Vector2.ZERO, 15 * s, Color(0, 0, 0, 0.22))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# pernas (balançam ao andar)
	var swing := sin(walk_phase) * 4.0 * s
	var side := Vector2(-facing.y, facing.x) if facing.length() > 0.1 else Vector2.RIGHT
	ci.draw_circle(pos + side * 5 * s + facing * swing, 4 * s, shirt.darkened(0.5))
	ci.draw_circle(pos - side * 5 * s - facing * swing, 4 * s, shirt.darkened(0.5))
	# corpo / ombros
	ci.draw_circle(pos - Vector2(0, 10 * s), 12 * s, shirt)
	ci.draw_circle(pos - Vector2(0, 10 * s) + side * 9 * s, 5 * s, shirt.darkened(0.1))
	ci.draw_circle(pos - Vector2(0, 10 * s) - side * 9 * s, 5 * s, shirt.darkened(0.1))
	# cabeça
	var head := pos - Vector2(0, 24 * s)
	ci.draw_circle(head, 8 * s, skin)
	ci.draw_circle(head + facing * 3 * s, 2 * s, skin.darkened(0.25))
	if has_hat:
		ci.draw_circle(head, 11 * s, Color(hat, 0.95))
		ci.draw_circle(head, 6.5 * s, hat.darkened(0.15))


static func bubble(ci: CanvasItem, pos: Vector2, text: String, font_size: int = 15) -> void:
	var font := ThemeDB.fallback_font
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var rect := Rect2(pos - Vector2(size.x / 2 + 8, size.y + 10), Vector2(size.x + 16, size.y + 8))
	ci.draw_rect(rect, Color(1, 1, 1, 0.95))
	ci.draw_rect(rect, Color(0.2, 0.2, 0.2, 0.9), false, 1.5)
	var tip := PackedVector2Array([pos + Vector2(-5, -2), pos + Vector2(5, -2), pos + Vector2(0, 5)])
	ci.draw_colored_polygon(tip, Color(1, 1, 1, 0.95))
	ci.draw_string(font, Vector2(rect.position.x + 8, rect.position.y + size.y + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.1, 0.1, 0.1))


static func label(ci: CanvasItem, pos: Vector2, text: String, font_size: int = 16, color: Color = Color.WHITE, outline: bool = true) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var p := pos - Vector2(w / 2.0, 0)
	if outline:
		ci.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, 0.75))
	ci.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
