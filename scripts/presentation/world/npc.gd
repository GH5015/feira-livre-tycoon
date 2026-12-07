class_name NPCActor
extends Node2D
## Personagem não jogável parado (feirantes, fornecedores, personagens da história).

var display_name := ""
var shirt := Color("#888888")
var skin := Color("#e0ac69")
var hat := Color("#c0392b")
var has_hat := true
var facing := Vector2.DOWN
var bubble_text := ""
var bubble_until := 0.0
var show_name := true
var _idle := 0.0


func say(text: String, seconds: float = 3.0) -> void:
	bubble_text = text
	bubble_until = Time.get_ticks_msec() / 1000.0 + seconds
	queue_redraw()


func _process(delta: float) -> void:
	_idle += delta
	if bubble_text != "" or int(_idle * 2) % 2 == 0:
		queue_redraw()


func _draw() -> void:
	PersonDraw.draw_person(self, Vector2(0, sin(_idle * 2.0) * 0.8), shirt, skin, hat, facing, 1.0, 0.0, has_hat)
	if show_name and display_name != "":
		PersonDraw.label(self, Vector2(0, 22), display_name, 13, Color(1, 0.95, 0.8))
	if bubble_text != "" and Time.get_ticks_msec() / 1000.0 < bubble_until:
		PersonDraw.bubble(self, Vector2(0, -40), bubble_text, 15)
