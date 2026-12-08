class_name Bandeirinhas
extends Node2D
## Varais de bandeirinhas de chita atravessando a Rua das Palmeiras, balançando com o vento.

const COLORS := [Color("#d63c2f"), Color("#f7d046"), Color("#3d7fd6"), Color("#4a9a3a"), Color("#e84393"), Color("#f28c28"), Color("#fff1c9")]
const INK := Color("#2b1b17")

var lines: Array = []   ## [{a, b, sag}]
var _t := 0.0


func _ready() -> void:
	var xs := [1290.0, 1600.0, 1900.0, 2200.0, 2500.0, 2800.0, 3100.0, 3230.0]
	for y in [1000.0]:
		for i in range(xs.size() - 1):
			lines.append({"a": Vector2(xs[i], y), "b": Vector2(xs[i + 1], y + (8.0 if i % 2 == 0 else -8.0)), "sag": 30.0})


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _point(l: Dictionary, t: float) -> Vector2:
	var a: Vector2 = l["a"]
	var b: Vector2 = l["b"]
	return a.lerp(b, t) + Vector2(0, float(l["sag"]) * 4.0 * t * (1.0 - t))


func _draw() -> void:
	var idx := 0
	for l in lines:
		var prev := _point(l, 0.0)
		for k in range(1, 21):
			var p := _point(l, k / 20.0)
			draw_line(prev, p, Color(0.17, 0.11, 0.09, 0.8), 2.0)
			prev = p
		var n := 11
		for k in range(1, n):
			var t := float(k) / n
			var p := _point(l, t).round()
			var sway := sin(_t * 2.2 + idx * 0.7) * 3.0
			var c: Color = COLORS[idx % COLORS.size()]
			var tip := p + Vector2(sway, 24)
			var poly := PackedVector2Array([p + Vector2(-10, 0), p + Vector2(10, 0), tip])
			draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -2), p + Vector2(12, -2), tip + Vector2(0, 3)]), INK)
			draw_colored_polygon(poly, c)
			draw_rect(Rect2(p + Vector2(-9, 0), Vector2(18, 3)), c.lightened(0.25))
			idx += 1
