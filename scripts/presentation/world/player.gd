class_name PlayerCharacter
extends CharacterBody2D
## Personagem controlável (TDD §8.1). O deslocamento é medido em minutos de jogo: a velocidade
## acompanha a da simulação (como a dos clientes), então ir à CEASA custa o mesmo tempo de feira
## em 1x ou 8x. Com o jogo pausado (II ou diálogo) fica parado, senão a pausa viraria atalho.

signal interactable_changed(target: Node)

const SPEED := 240.0          ## px por segundo real na velocidade 1x
const CAMERA_SMOOTHING := 8.0

var facing := Vector2.DOWN
var walk_phase := 0.0
var input_enabled := true
var current_target: Node = null
var bubble_text := ""
var bubble_until := 0.0
var look: Dictionary = PersonDraw.look_of("player")
var _t := 0.0
var _pause_hint_at := -10.0


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	shape.shape = circle
	shape.position = Vector2(0, -4)
	add_child(shape)
	collision_layer = 1
	collision_mask = 1


func _process(delta: float) -> void:
	_t += delta


func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if input_enabled:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if dir != Vector2.ZERO and Game.time_scale() <= 0.0:
			_hint_paused()
			dir = Vector2.ZERO
	var scale_t := maxf(Game.time_scale(), 0.0)
	var speed := SPEED * scale_t
	if Game.campaign and float(Game.campaign.player.get("energy", 100.0)) < 15.0:
		speed *= 0.7
	velocity = dir * speed
	move_and_slide()   # movimento varrido: a 8x (~32 px por quadro) não atravessa paredes
	var cam := get_viewport().get_camera_2d()
	if cam and cam.get_parent() == self:
		cam.position_smoothing_speed = CAMERA_SMOOTHING * maxf(scale_t, 1.0)
	if dir.length() > 0.05:
		facing = dir.normalized()
		walk_phase += delta * 12.0 * clampf(scale_t, 1.0, 3.0)
	else:
		walk_phase = 0.0
	if Game.campaign:
		Game.campaign.player["pos_x"] = global_position.x
		Game.campaign.player["pos_y"] = global_position.y
	_update_target()
	queue_redraw()


## Avisa (no máximo a cada 4 s) por que o personagem não anda.
func _hint_paused() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _pause_hint_at < 4.0:
		return
	_pause_hint_at = now
	EventBus.notify("Jogo pausado: aperte Espaço (ou 1–4) para voltar a andar.", "info")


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
	PersonDraw.draw_actor(self, Vector2.ZERO, look, facing, walk_phase)
	# marcador do jogador: setinha amarela pulando sobre a cabeça
	if bubble_text == "" or Time.get_ticks_msec() / 1000.0 >= bubble_until:
		var y := PersonDraw.HEAD_Y - 6.0 - (3.0 if int(_t * 3.0) % 2 == 0 else 0.0)
		for i in range(3):
			draw_rect(Rect2(-9 + i * 3, y + i * 3, 18 - i * 6, 3), Color("#2b1b17"))
		for i in range(2):
			draw_rect(Rect2(-6 + i * 3, y + i * 3 - 3, 12 - i * 6, 3), Color("#f7d046"))
	if bubble_text != "" and Time.get_ticks_msec() / 1000.0 < bubble_until:
		PersonDraw.bubble(self, Vector2(0, PersonDraw.HEAD_Y), bubble_text)
