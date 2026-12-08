extends Node2D
## Desenho estático do mapa em pixel art: São Bento do Cerrado — Av. dos Tropeiros, CEASA e Rua das Palmeiras.
## Árvores e palmeiras viram sprites no y-sort (ver world.gd); aqui ficam pisos, casas, galpão e placas.

const WORLD := Rect2(0, 0, 3500, 1750)
const AVENUE := Rect2(0, 560, 3500, 130)
const FEIRA := Rect2(1280, 760, 1960, 520)
const CEASA := Rect2(120, 110, 820, 400)
const PX := 3

var houses: Array = []
var crates: Array = []


func _ready() -> void:
	z_index = -10
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var cols := [Color("#f6d26b"), Color("#f08a8a"), Color("#7fc8e8"), Color("#a6d97a"), Color("#f2a65a"), Color("#c9a0e0"), Color("#fff1c9")]
	for i in range(10):
		houses.append({"r": Rect2(1350 + i * 200, 165, 156, 135), "c": cols[i % cols.size()], "door": i % 3})
	for i in range(6):
		houses.append({"r": Rect2(180 + i * 190, 1410, 156, 135), "c": cols[(i + 3) % cols.size()], "door": (i + 1) % 3})
	var pids := ["tomate", "banana", "alface", "batata", "cebola", "laranja", "cenoura", "couve", "maca", "mamao", "abacaxi", "mandioca", "cheiro_verde", "rucula", "alho", "tomate", "banana", "laranja"]
	for i in range(pids.size()):
		var row := i / 9
		var col := i % 9
		if row == 1 and col >= 7:
			continue
		crates.append({"r": Rect2(170 + col * 82, 150 if row == 0 else 400, 66, 48), "pid": pids[i]})


func _tiled(kind: String, r: Rect2) -> void:
	draw_texture_rect(Art.tile(kind), r, true)


func _box(r: Rect2, fill: Color, edge: Color = SpriteBook.OUTLINE, t: float = PX) -> void:
	draw_rect(r, edge)
	draw_rect(r.grow(-t), fill)


func _draw() -> void:
	_tiled("grass", WORLD)
	# avenida com calçada portuguesa
	_tiled("calcada", Rect2(AVENUE.position.x, AVENUE.position.y - 21, AVENUE.size.x, 21))
	_tiled("calcada", Rect2(AVENUE.position.x, AVENUE.end.y, AVENUE.size.x, 21))
	draw_rect(Rect2(AVENUE.position.x, AVENUE.position.y - 3, AVENUE.size.x, 3), Color("#8a8072"))
	draw_rect(Rect2(AVENUE.position.x, AVENUE.end.y, AVENUE.size.x, 3), Color("#8a8072"))
	_tiled("asphalt", AVENUE)
	for x in range(0, 3500, 84):
		draw_rect(Rect2(x, AVENUE.get_center().y - 3, 45, 6), Color("#f2c230"))
	_tiled("asphalt", Rect2(460, 510, 120, 50))
	_tiled("asphalt", Rect2(1180, 690, 100, 1060))
	for i in range(6):
		draw_rect(Rect2(1300 + i * 21, 566, 12, 118), Color("#f4efe2"))
	# Rua das Palmeiras — paralelepípedo da feira
	draw_rect(FEIRA.grow(15), SpriteBook.OUTLINE)
	_tiled("calcada", FEIRA.grow(12))
	_tiled("cobble", FEIRA)
	_draw_ceasa()
	_draw_houses()
	_draw_signs()


func _draw_ceasa() -> void:
	draw_rect(Rect2(CEASA.position + Vector2(9, 12), CEASA.size), Color(0, 0, 0, 0.25))
	_tiled("concrete", CEASA)
	var wall := Color("#8a4a2a")
	var segs := [
		Rect2(CEASA.position.x, CEASA.position.y, CEASA.size.x, 18),
		Rect2(CEASA.position.x, CEASA.position.y, 18, CEASA.size.y),
		Rect2(CEASA.end.x - 18, CEASA.position.y, 18, CEASA.size.y),
		Rect2(CEASA.position.x, CEASA.end.y - 18, 330, 18),
		Rect2(CEASA.position.x + 480, CEASA.end.y - 18, CEASA.size.x - 480, 18),
	]
	for r in segs:
		_box(r, wall)
		for x in range(int(r.position.x) + 6, int(r.end.x) - 6, 18):
			draw_rect(Rect2(x, r.position.y + 6, 3, r.size.y - 12), wall.darkened(0.25))
	# faixas amarelas de carga e descarga
	for i in range(8):
		draw_rect(Rect2(CEASA.position.x + 340 + i * 18, CEASA.end.y - 42, 9, 21), Color("#f2c230") if i % 2 == 0 else Color("#2b1b17"))
	# balcão do Seu Tonhão
	_box(Rect2(400, 260, 260, 36), Color("#a8743e"))
	draw_texture_rect(Art.tile("wood"), Rect2(403, 263, 254, 20), true)
	draw_rect(Rect2(403, 283, 254, 10), Color("#6b4426"))
	# balança e caixa registradora no balcão
	_box(Rect2(420, 248, 36, 18), Color("#c9c2b8"))
	_box(Rect2(600, 244, 42, 24), Color("#d63c2f"))
	draw_rect(Rect2(606, 249, 30, 6), Color("#2b1b17"))
	# pilhas de caixotes com mercadoria de verdade
	for c in crates:
		var r: Rect2 = c["r"]
		_box(r, Color("#b07a40"))
		draw_rect(Rect2(r.position.x + PX, r.position.y + r.size.y * 0.5, r.size.x - 2 * PX, PX), Color("#7a4a26"))
		var tex := Art.product(c["pid"])
		draw_texture_rect(tex, Rect2(r.position.x + 4, r.position.y - 6, 30, 30), false)
		draw_texture_rect(tex, Rect2(r.position.x + 30, r.position.y - 3, 30, 30), false)
		draw_texture_rect(tex, Rect2(r.position.x + 17, r.position.y + 8, 30, 30), false)
	Art.draw_sprite(self, Art.sprite("kombi"), Vector2(830, 426), false, 4)


func _draw_houses() -> void:
	for h in houses:
		var r: Rect2 = h["r"]
		var wall_c: Color = h["c"]
		draw_rect(Rect2(r.position + Vector2(9, 12), r.size), Color(0, 0, 0, 0.22))
		var roof := Rect2(r.position, Vector2(r.size.x, r.size.y * 0.55))
		var front := Rect2(r.position.x, roof.end.y, r.size.x, r.size.y - roof.size.y)
		draw_rect(roof.grow(PX), SpriteBook.OUTLINE)
		draw_texture_rect(Art.tile("roof"), roof, true)
		draw_rect(Rect2(roof.position.x, roof.position.y + roof.size.y * 0.5 - 3, roof.size.x, 6), Color("#7e3016"))
		_box(front, wall_c)
		draw_rect(Rect2(front.position.x + PX, front.end.y - 9, front.size.x - 2 * PX, 6), wall_c.darkened(0.2))
		var door_x: float = front.position.x + 24 + int(h["door"]) * 42
		_box(Rect2(door_x, front.position.y + 12, 27, front.size.y - 12), Color("#7a4a26"))
		draw_rect(Rect2(door_x + 18, front.position.y + 33, 3, 3), Color("#f2c230"))
		for wx in [front.position.x + 12, front.end.x - 42]:
			if absf(wx - door_x) < 36:
				continue
			_box(Rect2(wx, front.position.y + 15, 30, 24), Color("#9ad6f2"))
			draw_rect(Rect2(wx + 13, front.position.y + 15, 3, 24), SpriteBook.OUTLINE)
			draw_rect(Rect2(wx - 3, front.position.y + 39, 36, 4), Color("#fff6e0"))


func _street_sign(pos: Vector2, text: String) -> void:
	var w := Art.text_width(text, 16, true) + 24
	var r := Rect2(pos - Vector2(w / 2.0, 0), Vector2(w, 30))
	draw_rect(Rect2(pos.x - 3, r.end.y, 6, 30), Color("#5d5650"))
	_box(r, Color("#26498a"))
	draw_rect(r.grow(-6), Color("#3d6fc0"), false, 2.0)
	Art.draw_text(self, Vector2(pos.x, r.position.y + 22), text, 16, Color("#fff6e0"), true, true, Color(0, 0, 0, 0))


func _wood_sign(pos: Vector2, text: String, size: int = 24) -> void:
	var w := Art.text_width(text, size, true) + 36
	var h := float(Art.fs(size)) * 1.5 + 12
	var r := Rect2(pos - Vector2(w / 2.0, h), Vector2(w, h))
	_box(r, Color("#8a5a32"))
	draw_rect(Rect2(r.position.x + PX, r.position.y + PX, r.size.x - 2 * PX, PX), Color("#b07a40"))
	for i in [r.position.x + 12, r.end.x - 15]:
		draw_rect(Rect2(i, r.position.y + 9, 3, 3), Color("#2b1b17"))
	Art.draw_text(self, Vector2(pos.x, r.position.y + h * 0.5 + Art.fs(size) * 0.4), text, size, Color("#fff1c9"), true)


func _draw_signs() -> void:
	_wood_sign(Vector2(CEASA.get_center().x, CEASA.position.y - 6), "CEASA — Galpão do Seu Tonhão", 24)
	_wood_sign(Vector2(530, CEASA.end.y + 66), "Abre 04:00 · Fecha 11:00", 16)
	_street_sign(Vector2(1750, AVENUE.position.y - 78), "Av. dos Tropeiros")
	_street_sign(Vector2(1180 + 50, 1460), "R. das Palmeiras")
	_wood_sign(Vector2(2600, AVENUE.position.y - 30), "São Bento do Cerrado", 16)
	# faixa de pano da feira (com barrado de chita)
	var text := "FEIRA LIVRE DA VILA ESPERANÇA"
	var w := Art.text_width(text, 24, true) + 60
	var r := Rect2(FEIRA.get_center().x - w / 2.0, FEIRA.position.y - 60, w, 48)
	draw_rect(Rect2(r.position.x - 30, r.position.y + 6, 6, 60), Color("#6b4426"))
	draw_rect(Rect2(r.end.x + 24, r.position.y + 6, 6, 60), Color("#6b4426"))
	draw_rect(r.grow(PX), SpriteBook.OUTLINE)
	draw_texture_rect(Art.tile("chita"), r, true)
	var inner := r.grow(-9)
	draw_rect(inner, Color("#fff1c9"))
	Art.draw_text(self, Vector2(r.get_center().x, inner.position.y + 24), text, 24, Color("#9e2a24"), true, true, Color(0, 0, 0, 0))
