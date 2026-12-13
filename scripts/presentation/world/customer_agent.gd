class_name CustomerAgent
extends Node2D
## Cliente individual visível (nível de detalhe 1, TDD §23.1). Só anda, fala e se desenha:
## todas as decisões ficam na CustomerMind (domínio), as mesmas da simulação sem tela.

enum S { WALK, TO_STALL, QUEUE, SERVING, HAGGLE, LEAVING }

const WALK_SPEED := FeiraLayout.WALK_SPEED
const LANE_Y := FeiraLayout.LANE_Y

var mind: CustomerMind
var shopper: Dictionary          ## atalho para mind.shopper
var world: Node
var state: S = S.WALK
var path: Array[Vector2] = []
var stall: StallView = null
var exit_pos := Vector2.ZERO
var look: Dictionary = {}
var facing := Vector2.RIGHT
var thought_icon: Texture2D = null
var thought_icon2: Texture2D = null
var thought_until := 0.0
var walk_phase := 0.0
var bubble_text := ""
var bubble_until := 0.0
var _fx := RandomNumberGenerator.new()   ## só para falas e balões (não muda a economia)


func setup(w: Node, m: CustomerMind) -> void:
	world = w
	mind = m
	shopper = m.shopper
	position = m.spawn_pos()
	exit_pos = m.exit_pos()
	_fx.seed = m.seed_value ^ 0x5f3759df
	look = SpriteBook.random_look(_fx, m.profile.color.lightened(_fx.randf_range(-0.12, 0.12)))
	path = m.entry_path()


func say(text: String, seconds: float = 2.2) -> void:
	bubble_text = text
	bubble_until = Time.get_ticks_msec() / 1000.0 + seconds
	thought_until = 0.0


func _say_one(options: Array) -> void:
	say(str(options[_fx.randi() % options.size()]))


## Balão de pensamento com ícones: o que quer comprar e como reagiu (preço, frescor, satisfação).
func think(pid: String, reaction: String = "", seconds: float = 2.2) -> void:
	thought_icon = Art.product(pid) if pid != "" else null
	thought_icon2 = Art.icon(reaction) if reaction != "" else null
	thought_until = Time.get_ticks_msec() / 1000.0 + seconds
	bubble_until = 0.0


func _process(delta: float) -> void:
	var scale_t := Game.time_scale()
	if not path.is_empty() and scale_t > 0.0:
		var target: Vector2 = path[0]
		var step := WALK_SPEED * scale_t * delta
		var to := target - position
		if to.length() <= step:
			position = target
			path.pop_front()
			if path.is_empty():
				_arrived()
		else:
			facing = to.normalized()
			position += facing * step
			walk_phase += delta * 10.0 * minf(scale_t, 3.0)
	else:
		walk_phase = 0.0
	queue_redraw()


func set_queue_target(p: Vector2) -> void:
	if state == S.QUEUE or state == S.SERVING or state == S.HAGGLE:
		path = [p]


func _arrived() -> void:
	match state:
		S.WALK:
			choose_next()
		S.TO_STALL:
			if stall == null or not is_instance_valid(stall) or not stall.can_enqueue():
				_give_up_stall("fila")
				return
			state = S.QUEUE
			mind.joined_queue()
			stall.enqueue(self)
		S.LEAVING:
			world.customer_left(self)
			queue_free()


## Chamado pelo mundo a cada minuto simulado.
func on_tick() -> void:
	if state == S.QUEUE:
		var unattended := stall.attendants() == 0
		var gave_up := mind.queue_tick(unattended)
		if unattended and mind.wait == 2:
			_say_one(["Ô de casa?!", "Cadê o feirante?", "Tem alguém aí?"])
		if gave_up:
			stall.remove_agent(self)
			_give_up_stall("sem_atendimento" if unattended else "fila")


func _give_up_stall(reason: String) -> void:
	mind.give_up(Game.campaign, reason)
	Game.flush()
	stall = null
	state = S.WALK
	choose_next()
	# REF-22: diz por que desistiu (depois de escolher, para o balão não ser trocado pelo pensamento).
	if _fx.randf() < 0.7:
		_say_one(CustomerLines.NOBODY_GIVE_UP if reason == "sem_atendimento" else CustomerLines.QUEUE_GIVE_UP)


## Escolhe o próximo item e a melhor banca para ele (decisão na CustomerMind).
func choose_next() -> void:
	var options: Array = []
	var by_id := {}
	for sv in world.economic_stalls():
		var view: StallView = sv
		options.append({"business": view.business(), "queue": view.queue_length()})
		by_id[view.business_id] = view
	var pick := mind.choose(Game.campaign, options)
	var missed := mind.missed_here
	mind.missed_here = ""
	if missed != "" and _fx.randf() < 0.5:
		say(CustomerLines.missing(Game.campaign, missed, Game.campaign.player_business()), 2.6)
	if pick.is_empty():
		leave()
		return
	stall = by_id[pick["business_id"]]
	state = S.TO_STALL
	if bubble_text != "" and Time.get_ticks_msec() / 1000.0 < bubble_until:
		pass   # já está falando (REF-22): não troca o balão pelo pensamento
	elif _fx.randf() < 0.5:
		think(str(pick["product_id"]), "", 1.8)
	path = mind.approach_path(stall.front_pos())


func leave() -> void:
	if stall and is_instance_valid(stall):
		stall.remove_agent(self)
	stall = null
	state = S.LEAVING
	path = mind.leave_path(position)


# ------------------------------------------------------------ interface da StallQueue

func is_haggling() -> bool:
	return state == S.HAGGLE


func on_service_started() -> void:
	state = S.SERVING


## Atendimento concluído: compra os itens da lista que esta banca oferece.
func on_served(by: String, emp_id: String = "") -> void:
	mind.begin_shopping(Game.campaign, by, emp_id)
	_shop_step()


func _shop_step() -> void:
	var c := Game.campaign
	if c == null or stall == null:
		_finish_stall()
		return
	while true:
		var act := mind.step(c, stall.player_attending())
		_react(act)
		match str(act["kind"]):
			"haggle":
				state = S.HAGGLE
				var p := c.catalog.get_product(str(act["product_id"]))
				say("Faz por %s?" % Money.fmt(int(act["price"])))
				EventBus.haggle_requested.emit({"agent": self, "name": shopper["name"], "product": p.name, "product_id": act["product_id"], "unit": p.unit, "price": int(act["price"]), "list_price": int(act["list_price"]), "counter": int(act["counter"]), "qty": int(act["qty"])})
				return
			"done":
				break
	_finish_stall()


## Falas e balões para cada acontecimento no balcão (só aparência).
func _react(act: Dictionary) -> void:
	var pid := str(act.get("product_id", ""))
	match str(act["kind"]):
		"reject_quality":
			if _fx.randf() < 0.55:
				say(CustomerLines.quality_complaint(Game.campaign, pid), 2.6)
			else:
				think(pid, "angry")
		"reject_price":
			if _fx.randf() < 0.6 and stall and is_instance_valid(stall):
				# REF-22: diz o preço e, na banca do jogador, quem vende mais barato.
				var here: Business = stall.business()
				var others: Array = []
				for sv in world.economic_stalls():
					others.append((sv as StallView).business())
				var price := here.price_of(pid, Game.campaign.xepa_discount()) if here else 0
				if price > 0:
					say(CustomerLines.price_complaint(Game.campaign, pid, price, here, others), 2.8)
				else:
					think(pid, "pricey")
			else:
				think(pid, "pricey")
		"bought":
			if act.get("counter", false):
				_say_one(["Fechado, meio a meio!", "Tá bom, vai...", "Negócio fechado!"])
			elif bool(act["haggled"]) or _fx.randf() < 0.4:
				var p := Game.catalog.get_product(pid)
				_say_one(["Vou levar!", "Que beleza!", "Me vê %d %s de %s" % [int(act["qty"]), p.unit, p.name.to_lower()], "Tá fresquinho!"])
			else:
				think(pid, "heart" if int(act["price"]) <= int((act["ev"] as Dictionary).get("ref", act["price"])) else "happy")
			Game.flush()
		"failed":
			Game.flush()
		"counter_refused":
			_say_one(["Aí não dá, freguês.", "Deixa pra próxima.", "Muito salgado!"])
		"refused":
			say("Então vou ver em outra banca.")


## Contraproposta "meio a meio" entre o preço da plaquinha e a oferta do cliente.
func counter_price() -> int:
	return mind.counter_price()


## Resposta do jogador à pechincha: "accept", "refuse" ou "counter".
func resolve_haggle(choice: Variant) -> void:
	if state != S.HAGGLE or not mind.is_haggling():
		return
	if choice is bool:
		choice = "accept" if choice else "refuse"
	state = S.SERVING
	var act := mind.resolve_haggle(Game.campaign, str(choice))
	if str(act["kind"]) == "bought" and str(choice) == "accept":
		say("Deus lhe pague!")
		Game.flush()
	else:
		_react(act)
	_shop_step()


func _finish_stall() -> void:
	if stall and is_instance_valid(stall):
		mind.finish_stall(Game.campaign)
		stall.remove_agent(self)
		Game.flush()
	stall = null
	state = S.WALK
	path = mind.step_back_path(position)


func _draw() -> void:
	PersonDraw.draw_actor(self, Vector2.ZERO, look, facing, walk_phase)
	var now := Time.get_ticks_msec() / 1000.0
	var head := PersonDraw.HEAD_Y
	# paciência na fila: barrinha que esvazia (verde → vermelho)
	if state == S.QUEUE and stall and is_instance_valid(stall):
		var patience := float(StallQueue.patience(stall.attendants() == 0))
		var left := clampf(1.0 - mind.wait / patience, 0.0, 1.0)
		var r := Rect2(-18, head - 12, 36, 9)
		draw_rect(r, SpriteBook.OUTLINE)
		draw_rect(Rect2(r.position + Vector2(3, 3), Vector2((r.size.x - 6) * left, 3)), Color("#a6d94a").lerp(Color("#e04a35"), 1.0 - left))
	if state == S.HAGGLE:
		draw_texture_rect(Art.icon("cash"), Rect2(-18, head - 42, 36, 36), false)
	elif bubble_text != "" and now < bubble_until:
		PersonDraw.bubble(self, Vector2(0, head), bubble_text)
	elif thought_icon and now < thought_until:
		Art.draw_bubble(self, Vector2(0, head), "", thought_icon, 16, thought_icon2)
