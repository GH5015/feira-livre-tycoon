extends Node2D
## Desenho estático do mapa: São Bento do Cerrado — Av. dos Tropeiros, CEASA e Rua das Palmeiras (feira).

const WORLD := Rect2(0, 0, 3500, 1750)
const AVENUE := Rect2(0, 560, 3500, 130)
const FEIRA := Rect2(1280, 760, 1960, 520)
const CEASA := Rect2(120, 110, 820, 400)

var trees: Array = []
var houses: Array = []


func _ready() -> void:
	z_index = -10
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in range(70):
		var p := Vector2(rng.randf_range(40, 3460), rng.randf_range(40, 1710))
		if AVENUE.grow(40).has_point(p) or FEIRA.grow(60).has_point(p) or CEASA.grow(80).has_point(p) or Rect2(1180, 690, 120, 1060).has_point(p) or Rect2(940, 300, 400, 90).has_point(p):
			continue
		trees.append({"p": p, "r": rng.randf_range(22, 40), "c": Color("#2e7d32").lerp(Color("#558b2f"), rng.randf())})
	var cols := [Color("#f6e3b4"), Color("#f4a7a7"), Color("#a7d8f4"), Color("#c9f4a7"), Color("#f4d0a7"), Color("#e0c3f4")]
	for i in range(10):
		houses.append({"r": Rect2(1350 + i * 200, 180, 150, 120), "c": cols[i % cols.size()]})
	for i in range(6):
		houses.append({"r": Rect2(180 + i * 190, 1420, 150, 120), "c": cols[(i + 2) % cols.size()]})


func _draw() -> void:
	# grama
	draw_rect(WORLD, Color("#7cb342"))
	# calçadas e avenida
	draw_rect(AVENUE.grow(18), Color("#bdb6a6"))
	draw_rect(AVENUE, Color("#4a4a4a"))
	for x in range(0, 3500, 80):
		draw_rect(Rect2(x, AVENUE.get_center().y - 3, 44, 6), Color("#f1c40f"))
	# rua de acesso à CEASA
	draw_rect(Rect2(460, 510, 120, 60), Color("#5a5a5a"))
	# rua lateral (acesso sul)
	draw_rect(Rect2(1180, 690, 100, 1060), Color("#4a4a4a"))
	# faixa de pedestres
	for i in range(6):
		draw_rect(Rect2(1300 + i * 22, 566, 12, 118), Color(1, 1, 1, 0.85))
	# Rua das Palmeiras — piso de paralelepípedo da feira
	draw_rect(FEIRA.grow(14), Color("#bdb6a6"))
	draw_rect(FEIRA, Color("#9e9a90"))
	for y in range(int(FEIRA.position.y), int(FEIRA.end.y), 22):
		for x in range(int(FEIRA.position.x) + (11 if (y / 22) % 2 == 0 else 0), int(FEIRA.end.x), 22):
			draw_rect(Rect2(x + 1, y + 1, 20, 20), Color("#a8a397"))
	# CEASA
	draw_rect(CEASA.grow(16), Color(0, 0, 0, 0.25))
	draw_rect(CEASA, Color("#d7ccc8"))
	for x in range(int(CEASA.position.x), int(CEASA.end.x), 40):
		draw_line(Vector2(x, CEASA.position.y), Vector2(x, CEASA.end.y), Color(0, 0, 0, 0.05), 2.0)
	# paredes (as colisões ficam no world.gd)
	var wall := Color("#6d4c41")
	draw_rect(Rect2(CEASA.position.x, CEASA.position.y, CEASA.size.x, 16), wall)
	draw_rect(Rect2(CEASA.position.x, CEASA.position.y, 16, CEASA.size.y), wall)
	draw_rect(Rect2(CEASA.end.x - 16, CEASA.position.y, 16, CEASA.size.y), wall)
	draw_rect(Rect2(CEASA.position.x, CEASA.end.y - 16, 330, 16), wall)
	draw_rect(Rect2(CEASA.position.x + 480, CEASA.end.y - 16, CEASA.size.x - 480, 16), wall)
	# balcão do Seu Tonhão
	draw_rect(Rect2(400, 260, 260, 34), Color("#795548"))
	draw_rect(Rect2(404, 264, 252, 26), Color("#a1887f"))
	# pilhas de caixas de hortifruti no galpão
	var crate_colors := [Color("#e2412f"), Color("#f2d34b"), Color("#7ccf48"), Color("#c9a46a"), Color("#f39a1d"), Color("#d9b38c"), Color("#ef7f1a"), Color("#2f8f3a")]
	var k := 0
	for row in range(2):
		for col in range(9):
			var r := Rect2(170 + col * 82, 150 + row * 60 if row == 0 else 400, 64, 44)
			draw_rect(r, Color("#8d6e63"))
			draw_rect(r.grow(-5), crate_colors[k % crate_colors.size()].darkened(0.1))
			k += 1
	# caminhão estacionado na CEASA
	draw_rect(Rect2(700, 330, 200, 70), Color("#1565c0"))
	draw_rect(Rect2(870, 335, 50, 60), Color("#0d47a1"))
	PersonDraw.label(self, Vector2(CEASA.get_center().x, CEASA.position.y - 14), "CEASA — Galpão do Seu Tonhão", 26, Color("#fff3c4"))
	PersonDraw.label(self, Vector2(530, CEASA.end.y + 40), "Abre 04:00 · Fecha 11:00", 16, Color.WHITE)
	PersonDraw.label(self, Vector2(FEIRA.get_center().x, FEIRA.position.y - 22), "Feira Livre da Vila Esperança — Rua das Palmeiras", 26, Color("#fff3c4"))
	PersonDraw.label(self, Vector2(1750, AVENUE.position.y - 26), "Av. dos Tropeiros", 18, Color.WHITE)
	PersonDraw.label(self, Vector2(2600, AVENUE.position.y - 26), "São Bento do Cerrado", 18, Color.WHITE)
	# casas do bairro
	for h in houses:
		var r: Rect2 = h["r"]
		draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.2))
		draw_rect(r, h["c"])
		draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)), (h["c"] as Color).darkened(0.25))
		draw_line(Vector2(r.position.x, r.position.y + r.size.y * 0.5), Vector2(r.end.x, r.position.y + r.size.y * 0.5), Color(0, 0, 0, 0.3), 2.0)
	# árvores
	for t in trees:
		draw_circle(t["p"] + Vector2(8, 10), t["r"], Color(0, 0, 0, 0.18))
		draw_circle(t["p"], t["r"], t["c"])
		draw_circle(t["p"] - Vector2(t["r"] * 0.3, t["r"] * 0.3), t["r"] * 0.5, (t["c"] as Color).lightened(0.15))
	# palmeiras na rua da feira
	for x in [1300, 3220]:
		for y in [780, 1260]:
			draw_circle(Vector2(x, y), 26, Color("#33691e"))
			for a in range(8):
				var ang := a * TAU / 8.0
				draw_line(Vector2(x, y), Vector2(x, y) + Vector2(cos(ang), sin(ang)) * 34, Color("#558b2f"), 5.0)
