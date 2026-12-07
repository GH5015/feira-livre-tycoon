extends Node2D
## WorldManager (TDD §5.2): monta o mapa, entidades físicas, clientes visíveis e ciclo de luz.

const GroundScript := preload("res://scripts/presentation/world/ground.gd")

## Pontos de barraca na Rua das Palmeiras. Fileira de cima (freguês embaixo) e de baixo.
const SPOTS := {
	"top_1": Vector2(1450, 850), "top_2": Vector2(1750, 850), "top_3": Vector2(2050, 850),
	"top_4": Vector2(2350, 850), "top_5": Vector2(2650, 850), "top_6": Vector2(2950, 850),
	"bot_1": Vector2(1600, 1190), "bot_2": Vector2(1900, 1190), "bot_3": Vector2(2200, 1190),
	"bot_4": Vector2(2500, 1190), "bot_5": Vector2(2800, 1190),
}
const BUSINESS_SPOTS := {"seu_jorge": "top_2", "banca_cida": "top_3", "emporio_fatima": "top_4", "vertice": "bot_3"}
const DECO := {
	"top_1": ["pastel", "Pastel do Japa"], "top_5": ["caldo", "Caldo de Cana Gelado"],
	"top_6": ["temperos", "Temperos da Bahia"], "bot_1": ["flores", "Flores da Lú"],
	"bot_2": ["utilidades", "Utilidades R$ 10"], "bot_4": ["pastel", "Pastel & Garapa"],
	"bot_5": ["flores", "Mudas e Flores"],
}

var player: PlayerCharacter
var camera: Camera2D
var entities: Node2D
var stall_views: Dictionary = {}     ## spot -> StallView
var tonhao: NPCActor
var cida: NPCActor
var augusto: NPCActor
var modulate_node: CanvasModulate
var rng := RandomNumberGenerator.new()
var customers: Array = []


func _ready() -> void:
	rng.randomize()
	add_child(GroundScript.new())
	modulate_node = CanvasModulate.new()
	add_child(modulate_node)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	_build_walls()
	_build_stalls()
	_build_npcs()
	_build_player()
	EventBus.time_tick.connect(_on_tick)
	EventBus.game_event.connect(_on_game_event)
	_refresh_story_npcs()
	_update_light()


func _build_walls() -> void:
	var c := GroundScript.CEASA
	_wall(Rect2(c.position.x, c.position.y, c.size.x, 16))
	_wall(Rect2(c.position.x, c.position.y, 16, c.size.y))
	_wall(Rect2(c.end.x - 16, c.position.y, 16, c.size.y))
	_wall(Rect2(c.position.x, c.end.y - 16, 330, 16))
	_wall(Rect2(c.position.x + 480, c.end.y - 16, c.size.x - 480, 16))
	_wall(Rect2(400, 260, 260, 34))           # balcão
	_wall(Rect2(700, 330, 220, 70))           # caminhão
	# limites do mundo
	var w := GroundScript.WORLD
	_wall(Rect2(-40, -40, w.size.x + 80, 40))
	_wall(Rect2(-40, w.size.y, w.size.x + 80, 40))
	_wall(Rect2(-40, 0, 40, w.size.y))
	_wall(Rect2(w.size.x, 0, 40, w.size.y))


func _wall(r: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	body.position = r.get_center()
	body.add_child(shape)
	add_child(body)


func _build_stalls() -> void:
	for spot in SPOTS:
		var sv := StallView.new()
		sv.world = self
		sv.facing_down = spot.begins_with("top")
		sv.position = SPOTS[spot]
		if DECO.has(spot):
			sv.deco_kind = DECO[spot][0]
			sv.deco_name = DECO[spot][1]
		entities.add_child(sv)
		stall_views[spot] = sv
	_assign_businesses()


func _assign_businesses() -> void:
	for bid in BUSINESS_SPOTS:
		var sv: StallView = stall_views[BUSINESS_SPOTS[bid]]
		if Game.campaign.businesses.has(bid):
			sv.business_id = bid
			sv.deco_kind = ""
			_setup_stall_interaction(sv)
		elif bid == "vertice":
			sv.deco_kind = "vago"
			sv.deco_name = "Ponto vago"
			sv.interact.label_text = "Ponto vago"
			sv.interact.action = func() -> void:
				EventBus.dialogue_requested.emit({"speaker": "Placa da prefeitura", "pages": ["PONTO VAGO — Informações na Secretaria de Abastecimento.", "Seu Jorge comenta: \"Uns engravatados do Grupo Vértice andaram medindo esse ponto aí...\""]})


func _setup_stall_interaction(sv: StallView) -> void:
	var b := sv.business()
	if b.is_player():
		sv.interact.label_text = "Cuidar da banca"
		sv.interact.action = func() -> void: EventBus.open_panel.emit("stall", {})
	else:
		sv.interact.label_text = "Conversar com %s / ver preços" % b.owner_name
		sv.interact.action = func() -> void: EventBus.open_panel.emit("competitor", {"business_id": b.id})
		if sv.owner_npc == null:
			var n := NPCActor.new()
			n.display_name = b.owner_name.split(" (")[0]
			n.shirt = b.color.lightened(0.2)
			n.hat = Color("#f5f5f5") if b.id != "vertice" else Color("#1b1b2f")
			n.has_hat = b.id != "vertice"
			n.skin = PersonDraw.SKINS[hash(b.id) % PersonDraw.SKINS.size()]
			n.facing = Vector2(0, 1 if sv.facing_down else -1)
			n.position = Vector2(-70, -30 if sv.facing_down else 30)
			n.show_name = false
			sv.add_child(n)
			sv.owner_npc = n


func _build_npcs() -> void:
	tonhao = NPCActor.new()
	tonhao.display_name = "Seu Tonhão"
	tonhao.shirt = Color("#e67e22")
	tonhao.hat = Color("#3e2723")
	tonhao.skin = Color("#8d5524")
	tonhao.position = Vector2(530, 240)
	entities.add_child(tonhao)
	var counter := InteractPoint.new()
	counter.position = Vector2(530, 335)
	counter.radius = 100.0
	counter.label_text = "Comprar com Seu Tonhão"
	counter.action = _talk_tonhao
	entities.add_child(counter)

	cida = NPCActor.new()
	cida.display_name = "Dona Cida"
	cida.shirt = Color("#e84393")
	cida.hat = Color("#dfe6e9")
	cida.skin = Color("#c68642")
	cida.position = SPOTS["top_3"] + Vector2(150, 70)
	entities.add_child(cida)
	var ci := InteractPoint.new()
	ci.radius = 80.0
	ci.label_text = "Conversar com Dona Cida"
	ci.action = _talk_cida
	ci.enabled_check = func() -> bool: return cida.visible
	cida.add_child(ci)

	augusto = NPCActor.new()
	augusto.display_name = "Augusto Valença"
	augusto.shirt = Color("#1b1b2f")
	augusto.has_hat = false
	augusto.skin = Color("#ffdbac")
	augusto.position = SPOTS["top_3"] + Vector2(-120, 90)
	augusto.visible = false
	entities.add_child(augusto)

	# Orelhão: pedidos por telefone aos fornecedores
	var phone := InteractPoint.new()
	phone.position = Vector2(1330, 730)
	phone.radius = 80.0
	phone.label_text = "Orelhão: ligar para fornecedores"
	phone.action = func() -> void: EventBus.open_panel.emit("suppliers", {})
	entities.add_child(phone)
	var phone_draw := Node2D.new()
	phone_draw.position = phone.position
	phone_draw.draw.connect(func() -> void:
		phone_draw.draw_rect(Rect2(-14, -40, 28, 40), Color("#f39c12"))
		phone_draw.draw_circle(Vector2(0, -40), 18, Color("#e67e22"))
		phone_draw.draw_rect(Rect2(-3, -6, 6, 10), Color("#555555"))
		PersonDraw.label(phone_draw, Vector2(0, 20), "Orelhão", 13, Color.WHITE))
	entities.add_child(phone_draw)


func _build_player() -> void:
	player = PlayerCharacter.new()
	player.position = Vector2(float(Game.campaign.player.get("pos_x", 2050.0)), float(Game.campaign.player.get("pos_y", 990.0)))
	if not GroundScript.WORLD.has_point(player.position):
		player.position = Vector2(2050, 990)
	entities.add_child(player)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(GroundScript.WORLD.size.x)
	camera.limit_bottom = int(GroundScript.WORLD.size.y)
	camera.zoom = Vector2(1.0, 1.0)
	player.add_child(camera)


func economic_stalls() -> Array:
	var out: Array = []
	for spot in stall_views:
		var sv: StallView = stall_views[spot]
		if sv.business_id != "":
			out.append(sv)
	return out


func player_stall() -> StallView:
	return stall_views[BUSINESS_SPOTS["banca_cida"]]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var z := camera.zoom.x
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			z = minf(z * 1.1, 1.8)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			z = maxf(z / 1.1, 0.45)
		camera.zoom = Vector2(z, z)


# ------------------------------------------------------------ simulação visível

func _on_tick(_now: int) -> void:
	for sv in economic_stalls():
		(sv as StallView).on_tick()
		(sv as StallView).sync_helpers()
	for a in customers.duplicate():
		if is_instance_valid(a):
			a.on_tick()
	_spawn_customers()
	_update_light()


func _spawn_customers() -> void:
	var c := Game.campaign
	if not c.is_feira_open() or customers.size() >= int(Game.config.get("max_customers", 32)):
		return
	var m := c.minute_of_day()
	var rate := float(Game.config.get("customer_spawn_per_minute", 0.55))
	rate *= DemandModel.flow_factor(m, int(Game.config.get("feira_open", 420)), int(Game.config.get("feira_close", 780)))
	rate *= float(c.weather.get("customer_mult", 1.0))
	var avg_rep := 0.0
	var bs := c.active_businesses()
	for b in bs:
		avg_rep += b.reputation
	avg_rep /= maxf(1.0, bs.size())
	rate *= 0.75 + avg_rep / 200.0
	rate *= 1.0 + 0.12 * (bs.size() - 3)  # mais bancas atraem mais gente para a feira
	if c.player_business().attraction_until > c.now:
		rate *= 1.25
	while rate > 0.0:
		if rng.randf() < minf(rate, 1.0):
			_spawn_one()
		rate -= 1.0


func _spawn_one() -> void:
	var c := Game.campaign
	var profile := DemandModel.pick_profile(c, rng)
	var shopper := DemandModel.make_shopper(c, profile, rng)
	var left := rng.randf() < 0.5
	var spawn := Vector2(1250 if left else 3260, 1000 + rng.randf_range(-60, 60))
	var exit_p := Vector2(1250 if rng.randf() < 0.5 else 3260, 1000 + rng.randf_range(-60, 60))
	var a := CustomerAgent.new()
	a.setup(self, shopper, profile, spawn, exit_p, rng)
	entities.add_child(a)
	customers.append(a)


func customer_left(a: Node) -> void:
	customers.erase(a)


func _on_game_event(type: String, data: Dictionary) -> void:
	match type:
		"BUSINESS_CREATED":
			_assign_businesses()
		"STORY":
			_refresh_story_npcs()
			if data.get("id", "") == "augusto_offer":
				augusto.visible = true
				augusto.say("Bom dia! Podemos conversar?", 4.0)
		"DAY_STARTED":
			for a in customers:
				if is_instance_valid(a):
					a.queue_free()
			customers.clear()
			for sv in economic_stalls():
				(sv as StallView).queue.clear()
				(sv as StallView).serving.clear()
			_refresh_story_npcs()


func _refresh_story_npcs() -> void:
	var c := Game.campaign
	cida.visible = not bool(c.flags.get("talked_cida", false)) or (c.day() == 1)
	augusto.visible = c.day() == int(Game.config.get("augusto_visit_day", 3)) and not c.flags.has("augusto_choice") and c.minute_of_day() >= 500


## Ciclo de luz do dia (madrugada azulada, tarde alaranjada).
func _update_light() -> void:
	var m := float(Game.campaign.minute_of_day())
	var col := Color.WHITE
	if m < 360:
		col = Color(0.55, 0.6, 0.85).lerp(Color(0.85, 0.85, 0.95), clampf((m - 240) / 120.0, 0.0, 1.0))
	elif m < 420:
		col = Color(0.85, 0.85, 0.95).lerp(Color.WHITE, (m - 360) / 60.0)
	elif m > 1020:
		col = Color.WHITE.lerp(Color(1.0, 0.78, 0.6), clampf((m - 1020) / 180.0, 0.0, 1.0))
	if Game.campaign.weather.get("id", "") == "chuva":
		col = col.darkened(0.15)
	modulate_node.color = col


# ------------------------------------------------------------ conversas

func _talk_tonhao() -> void:
	var c := Game.campaign
	var s := c.get_supplier("tonhao")
	if not s.is_open_at(c.minute_of_day()):
		tonhao.say("Fechado, freguês! Volta amanhã às 4h.")
		EventBus.notify("O galpão do Seu Tonhão funciona das 04:00 às 11:00. Você ainda pode pedir por frete pelo orelhão (P).", "info")
		return
	if not c.flags.get("met_tonhao", false):
		c.flags["met_tonhao"] = true
		EventBus.dialogue_requested.emit({
			"speaker": "Seu Tonhão",
			"pages": [
				"Ora, ora! Você é o neto... ou neta... da Cida? Ela falou que você vinha! A Cida comprava comigo fazia trinta anos.",
				"Aqui é atacado: vendo por CAIXA. Você pode carregar no seu carrinho — cuidado com o peso — ou pagar o frete que meu sobrinho leva até a banca.",
				"E fica a dica: verdura murcha em dois dias. Compra o que vende, viu? E se quiser chorar um desconto, chora logo cedo que eu tô de bom humor!",
			],
			"then_panel": "supplier", "then_context": {"supplier_id": "tonhao", "in_person": true},
		})
		return
	tonhao.say(["Bom dia! O tomate hoje tá uma beleza.", "Chegou caminhão do Sul!", "Vai levar o quê, freguês?"][rng.randi_range(0, 2)])
	EventBus.open_panel.emit("supplier", {"supplier_id": "tonhao", "in_person": true})


func _talk_cida() -> void:
	var c := Game.campaign
	if not c.flags.get("talked_cida", false):
		EventBus.dialogue_requested.emit({
			"speaker": "Dona Cida",
			"pages": [
				"Ah, meu bem, que bom que você veio! Quarenta anos nessa banca... mas o joelho não aguenta mais a madrugada na CEASA.",
				"Você sabe da enchente do verão passado. Perdi tudo. Peguei R$ 2.000 com a Cooperativa de Crédito pra reconstruir a banca. O prazo vence no dia 20.",
				"E tem mais: tem um tal de Augusto Valença, do Grupo Vértice, comprando os pontos da feira. Querem fazer um atacarejo aqui. Se a dívida não for paga, a Cooperativa vende ela pra eles... e lá se vai a banca.",
				"Deixei umas cebolas, alho e feijão aí. O resto é com você: vá cedo ao Galpão do Seu Tonhão, a oeste, compre mercadoria boa, ponha preço justo e grite o pregão!",
				"Dica de velha: fique na banca pra atender — freguês não espera. Na hora da xepa, depois do meio-dia, baixe o preço do que vai estragar. Vai com Deus!",
			],
			"story": "talk_cida",
		})
	else:
		cida.say(["Preço justo e mercadoria fresca, meu bem!", "Não esquece da dívida, hein?", "O Jorge é gente boa, mas é danado no preço."][rng.randi_range(0, 2)])
