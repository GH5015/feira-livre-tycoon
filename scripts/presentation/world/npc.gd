class_name NPCActor
extends Node2D
## Personagem não jogável parado (feirantes, fornecedores, personagens da história).

var display_name := ""
var look: Dictionary = {}
var facing := Vector2.DOWN
var bubble_text := ""
var bubble_until := 0.0
var show_name := true
var draw_body := true          ## barracas desenham o corpo do feirante atrás da mesa
var _idle := 0.0


func say(text: String, seconds: float = 3.0) -> void:
	bubble_text = text
	bubble_until = Time.get_ticks_msec() / 1000.0 + seconds
	queue_redraw()


func bob() -> float:
	return -3.0 if int(_idle * 1.6) % 2 == 0 else 0.0


func _process(delta: float) -> void:
	_idle += delta
	queue_redraw()


func _draw() -> void:
	if draw_body:
		PersonDraw.draw_actor(self, Vector2.ZERO, look, facing, 0.0, bob())
		if show_name and display_name != "":
			Art.draw_text(self, Vector2(0, 30), display_name, 16, Color("#fff1c9"))
	if bubble_text != "" and Time.get_ticks_msec() / 1000.0 < bubble_until:
		PersonDraw.bubble(self, Vector2(0, PersonDraw.HEAD_Y), bubble_text)
