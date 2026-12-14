class_name WhyBar
extends Control
## REF-02: barra divergente da utilidade de uma oferta. Parcelas positivas vão para a direita
## do zero, negativas para a esquerda, empilhadas: preço (verde), qualidade (azul), freguesia (laranja).

const COLORS := {"preco": Color("#43a047"), "qualidade": Color("#1e88e5"), "freguesia": Color("#fb8c00")}
const ORDER := ["preco", "qualidade", "freguesia"]

var parts: Dictionary = {}
var span := 1.0          ## valor absoluto que ocupa meia barra
var highlight := false


func _init(p: Dictionary = {}, max_abs: float = 1.0, mine: bool = false) -> void:
	parts = p
	span = maxf(max_abs, 0.05)
	highlight = mine
	custom_minimum_size = Vector2(360, 18)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Preço %+.2f · Qualidade %+.2f · Freguesia %+.2f · Total %+.2f" % [float(p.get("preco", 0.0)), float(p.get("qualidade", 0.0)), float(p.get("freguesia", 0.0)), float(p.get("total", 0.0))]


func _draw() -> void:
	var w := size.x
	var h := size.y
	var mid := w / 2.0
	var half := w / 2.0 - 2.0
	draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.12))
	var pos := mid
	var neg := mid
	for k in ORDER:
		var v := float(parts.get(k, 0.0))
		var len := absf(v) / span * half
		if v >= 0.0:
			draw_rect(Rect2(pos, 2, len, h - 4), COLORS[k])
			pos += len
		else:
			neg -= len
			draw_rect(Rect2(neg, 2, len, h - 4), COLORS[k].darkened(0.25))
	draw_line(Vector2(mid, 0), Vector2(mid, h), Color("#3b2410"), 2.0)
	var tx := mid + float(parts.get("total", 0.0)) / span * half
	draw_line(Vector2(tx, 0), Vector2(tx, h), Color.BLACK, 3.0)
	if highlight:
		draw_rect(Rect2(0, 0, w, h), Color("#1e5bb8"), false, 2.0)
