class_name PersonDraw
extends RefCounted
## Desenho de pessoas em pixel art (sprites do SpriteBook, com sombra e animação de passos).

const SKINS := [Color("#f3c9a0"), Color("#e0ac79"), Color("#c68650"), Color("#a86b3c"), Color("#7d4a26"), Color("#5c341b")]
const HEAD_Y := -66.0     ## altura aproximada do topo da cabeça (para balões)


## Desenha a pessoa com os pés em `pos`. `walk_phase` > 0 anima os passos.
static func draw_actor(ci: CanvasItem, pos: Vector2, look: Dictionary, facing: Vector2, walk_phase: float = 0.0, bob: float = 0.0) -> void:
	var frames: Dictionary = Art.person(look)
	var dir := 0
	var flip := false
	if absf(facing.x) > absf(facing.y) * 1.05:
		dir = 2
		flip = facing.x < 0.0
	elif facing.y < -0.1:
		dir = 1
	var f := 0
	if walk_phase > 0.0:
		f = 1 + (int(walk_phase / 2.2) % 2)
	ci.draw_set_transform(pos + Vector2(0, -3), 0.0, Vector2(1.0, 0.38))
	ci.draw_circle(Vector2.ZERO, 17.0, Color(0, 0, 0, 0.25))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Art.draw_sprite(ci, (frames[dir] as Array)[f], pos + Vector2(0, 3 + bob), flip)


static func bubble(ci: CanvasItem, pos: Vector2, text: String, _font_size: int = 16, icon: Texture2D = null) -> void:
	Art.draw_bubble(ci, pos, text, icon, 16)


static func label(ci: CanvasItem, pos: Vector2, text: String, font_size: int = 16, color: Color = Color.WHITE, _outline: bool = true) -> void:
	Art.draw_text(ci, pos, text, font_size, color)


## Aparência fixa de personagens da história.
static func look_of(who: String) -> Dictionary:
	match who:
		"player":
			return {"skin": Color("#c68650"), "hair": Color("#3b2416"), "hair_style": "short", "shirt": Color("#3d7fd6"), "pants": Color("#3a4660"), "hat": "palha", "hat_color": Color("#e8b04a")}
		"tonhao":
			return {"skin": Color("#7d4a26"), "hair": Color("#1d1210"), "hair_style": "bald", "shirt": Color("#f28c28"), "pants": Color("#3a4660"), "hat": "bone", "hat_color": Color("#2e6b2f"), "apron": true}
		"cida":
			return {"skin": Color("#a86b3c"), "hair": Color("#c9c2b8"), "hair_style": "bun", "shirt": Color("#e84393"), "pants": Color("#6a3a8a"), "skirt": true, "apron": true}
		"augusto":
			return {"skin": Color("#f3c9a0"), "hair": Color("#2b2018"), "hair_style": "short", "shirt": Color("#1b1b2f"), "pants": Color("#1b1b2f"), "shoes": Color("#0d0d14")}
		"seu_jorge":
			return {"skin": Color("#c68650"), "hair": Color("#c9c2b8"), "hair_style": "short", "shirt": Color("#f2a65a"), "pants": Color("#5a4a3a"), "hat": "palha", "hat_color": Color("#e8b04a"), "apron": true}
		"emporio_fatima":
			return {"skin": Color("#e0ac79"), "hair": Color("#3b2416"), "hair_style": "long", "shirt": Color("#7fc8a0"), "pants": Color("#2b3a55"), "hat": "lenco", "hat_color": Color("#f7d046"), "skirt": true, "apron": true}
		"vertice":
			return {"skin": Color("#e0ac79"), "hair": Color("#1d1210"), "hair_style": "short", "shirt": Color("#26498a"), "pants": Color("#1b1b2f"), "hat": "bone", "hat_color": Color("#f2f2f2")}
		"helper":
			return {"skin": Color("#a86b3c"), "hair": Color("#1d1210"), "hair_style": "curly", "shirt": Color("#3d7fd6"), "pants": Color("#3a4660"), "hat": "bone", "hat_color": Color("#f2f2f2"), "apron": true}
	return {}
