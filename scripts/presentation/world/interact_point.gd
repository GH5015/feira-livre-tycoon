class_name InteractPoint
extends Node2D
## Ponto de interação genérico. O jogador aproxima-se e aperta E.

var label_text: String = "Interagir"
var radius: float = 90.0
var action: Callable
var enabled_check: Callable


func _ready() -> void:
	add_to_group("interactable")


func is_enabled() -> bool:
	return enabled_check.is_null() or bool(enabled_check.call())


func get_interact_label() -> String:
	return label_text


func get_interact_position() -> Vector2:
	return global_position


func interact() -> void:
	if action.is_valid():
		action.call()
