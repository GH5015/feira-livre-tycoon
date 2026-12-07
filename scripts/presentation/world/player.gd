class_name PlayerCharacter
extends CharacterBody2D
## Personagem controlável (TDD §8.1). Move-se em tempo real, independente da velocidade da simulação.

signal interactable_changed(target: Node)

const SPEED := 240.0

var facing := Vector2.DOWN
var walk_phase := 0.0
var input_enabled := true
var current_target: Node = null
var bubble_text := ""
var bubble_until := 0.0
var shirt := Color("#2d7dd2")
var skin := Color("#c68642")
var hat := Color("#e8c872")


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	shape.shape = circle
	shape.position = Vector2(0, -4)
	add_child(shape)
	collision_layer = 1
	collision_mask = 1


func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if input_enabled:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := SPEED
	if Game.campaign and float(Game.campaign.player.get("energy", 100.0)) < 15.0:
		speed *= 0.7
	velocity = dir * speed
	move_and_slide()
	if dir.length() > 0.05:
		facing = dir.normalized()
		walk_phase += delta * 12.0
	else:
		walk_phase = 0.0
	if Game.campaign:
		Game.campaign.player["pos_x"] = global_position.x
		Game.campaign.player["pos_y"] = global_position.y
	_update_target()
	queue_redraw()


func _update_target() -> void:
	var best: Node = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("interactable"):
		if not n.has_method("get_interact_position") or not n.is_enabled():
			continue
		var d: float = global_position.distance_to(n.get_interact_position())
		if d < float(n.radius) and d < best_d:
			best_d = d
			best = n
	if best != current_target:
		current_target = best
		interactable_changed.emit(best)


func try_interact() -> void:
	if current_target and is_instance_valid(current_target):
		current_target.interact()


func say(text: String, seconds: float = 2.5) -> void:
	bubble_text = text
	bubble_until = Time.get_ticks_msec() / 1000.0 + seconds


func _draw() -> void:
	PersonDraw.draw_person(self, Vector2.ZERO, shirt, skin, hat, facing, 1.1, walk_phase)
	# indicador do jogador
	draw_arc(Vector2(0, 4), 19, 0, TAU, 32, Color(1, 0.85, 0.2, 0.8), 2.0)
	if bubble_text != "" and Time.get_ticks_msec() / 1000.0 < bubble_until:
		PersonDraw.bubble(self, Vector2(0, -44), bubble_text, 16)
