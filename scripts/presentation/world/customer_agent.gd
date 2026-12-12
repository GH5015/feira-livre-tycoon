class_name CustomerAgent
extends Node2D
## Cliente individual visível (nível de detalhe 1, TDD §23.1).
## Decide para onde ir com o DemandModel e compra pelo ShoppingService.

enum S { WALK, TO_STALL, QUEUE, SERVING, HAGGLE, LEAVING }

const WALK_SPEED := 95.0     ## px por segundo real em 1x
const LANE_Y := 1000.0

var shopper: Dictionary
var world: Node
var state: S = S.WALK
var path: Array[Vector2] = []
var stall: StallView = null
var tried: Dictionary = {}     ## product_id -> [business_id]
var wait := 0
var exit_pos := Vector2.ZERO
var look: Dictionary = {}
var facing := Vector2.RIGHT
var thought_icon: Texture2D = null
var thought_icon2: Texture2D = null
var thought_until := 0.0
var walk_phase := 0.0
var bubble_text := ""
var bubble_until := 0.0
var bought_here := false
var haggled := false
var _pending: Dictionary = {}
var _serving_by := ""
var _items_here: Array = []


func setup(w: Node, s: Dictionary, profile: CustomerProfile, spawn: Vector2, exit_point: Vector2, rng: RandomNumberGenerator) -> void:
	world = w
	shopper = s
	position = spawn
	exit_pos = exit_point
	look = SpriteBook.random_look(rng, profile.color.lightened(rng.randf_range(-0.12, 0.12)))
	path = [Vector2(spawn.x + (140 if spawn.x < 2000 else -140), LANE_Y + rng.randf_range(-40, 40))]


func say(text: String, seconds: float = 2.2) -> void:
	bubble_text = text
	bubble_until = Time.get_ticks_msec() / 1000.0 + seconds
	thought_until = 0.0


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
			wait = 0
			stall.enqueue(self)
		S.LEAVING:
			world.customer_left(self)
			queue_free()


## Chamado pelo mundo a cada minuto simulado.
func on_tick() -> void:
	if state == S.QUEUE:
		wait += 1
		var unattended := stall.attendants() == 0
		var patience := 5 if unattended else 14
		if unattended and wait == 2:
			say(["Ô de casa?!", "Cadê o feirante?", "Tem alguém aí?"][randi() % 3])
		if wait > patience:
			stall.remove_agent(self)
			_give_up_stall("sem_atendimento" if unattended else "fila")


func _give_up_stall(reason: String) -> void:
	if stall and is_instance_valid(stall) and stall.business_id != "":
		ShoppingService.lost_customer(Game.campaign, stall.business_id, reason)
		Game.flush()
		for pid in _current_wanted():
			_mark_tried(pid, stall.business_id)
	stall = null
	state = S.WALK
	choose_next()


func _mark_tried(pid: String, bid: String) -> void:
	var arr: Array = tried.get(pid, [])
	if not arr.has(bid):
		arr.append(bid)
	tried[pid] = arr


func _current_wanted() -> Array:
	var out: Array = []
	for pid in shopper["list"]:
		if not (shopper["done"] as Array).has(pid):
			out.append(pid)
	return out


## Escolhe o próximo item e a melhor banca para ele.
func choose_next() -> void:
	var c := Game.campaign
	if c == null or not c.is_feira_open():
		leave()
		return
	if int(shopper["spent"]) >= int(shopper["budget"]) * 0.95:
		leave()
		return
	for pid in _current_wanted():
		var best: Dictionary = {}
		for sv in world.economic_stalls():
			var view: StallView = sv
			var b := view.business()
			if b == null or not b.active or (tried.get(pid, []) as Array).has(b.id):
				continue
			var ev := DemandModel.evaluate(c, shopper, b, pid, view.queue_length())
			if not ev.has("utility"):
				continue
			if not ev["ok"] and int(ev["haggle_price"]) < 0:
				_mark_tried(pid, b.id)
				continue
			var u: float = float(ev["utility"]) - (0.0 if ev["ok"] else 0.15)
			if best.is_empty() or u > float(best["u"]):
				best = {"u": u, "view": view}
		if best.is_empty():
			(shopper["done"] as Array).append(pid)   # desistiu deste item
			continue
		stall = best["view"]
		state = S.TO_STALL
		if randf() < 0.5:
			think(pid, "", 1.8)
		var front := stall.front_pos()
		path = [Vector2(front.x + randf_range(-30, 30), LANE_Y + randf_range(-35, 35)), front + Vector2(randf_range(-50, 50), 0)]
		return
	leave()


func leave() -> void:
	if stall and is_instance_valid(stall):
		stall.remove_agent(self)
	stall = null
	state = S.LEAVING
	path = [Vector2(position.x, LANE_Y + randf_range(-40, 40)), exit_pos]


func on_service_started(_s: StallView) -> void:
	state = S.SERVING


## Atendimento concluído: compra os itens da lista que esta banca oferece.
func on_served(s: StallView, by: String) -> void:
	_serving_by = by
	bought_here = false
	haggled = false
	_items_here = _current_wanted()
	_shop_step()


func _shop_step() -> void:
	var c := Game.campaign
	var b := stall.business() if stall else null
	if b == null or c == null:
		_finish_stall()
		return
	while not _items_here.is_empty():
		var pid: String = _items_here.pop_front()
		var ev := DemandModel.evaluate(c, shopper, b, pid, 0)
		if not ev.has("utility"):
			if ev.get("reason", "") == "sem orçamento":
				_mark_tried(pid, b.id)
			elif ev.get("reason", "") == "qualidade baixa":
				if randf() < 0.5:
					say(["Tá murcho isso aí...", "Já viu dias melhores, hein?"][randi() % 2])
				else:
					think(pid, "angry")
				_mark_tried(pid, b.id)
			continue
		if ev["ok"]:
			_buy(pid, int(ev["qty"]), int(ev["price"]), ev, false)
			continue
		var hp := int(ev["haggle_price"])
		if hp > 0 and not haggled and randf() < float(shopper["haggle_chance"]) + 0.25:
			haggled = true
			if b.is_player() and _serving_by == "player" and stall.player_attending():
				state = S.HAGGLE
				_pending = {"pid": pid, "ev": ev, "price": hp, "list_price": int(ev["price"])}
				var p := c.catalog.get_product(pid)
				say("Faz por %s?" % Money.fmt(hp))
				EventBus.haggle_requested.emit({"agent": self, "name": shopper["name"], "product": p.name, "product_id": pid, "unit": p.unit, "price": hp, "list_price": int(ev["price"]), "counter": counter_price(), "qty": int(ev["qty"])})
				return
			var accept_ratio := 0.9 if b.is_player() else 0.92
			if hp >= int(ev["price"]) * accept_ratio:
				_buy(pid, int(ev["qty"]), hp, ev, true)
				continue
		if randf() < 0.45:
			say(["Tá caro, hein!", "Vou ver ali do lado.", "Nossa, que preço!"][randi() % 3])
		else:
			think(pid, "pricey")
		_mark_tried(pid, b.id)
	_finish_stall()


## Contraproposta "meio a meio" entre o preço da plaquinha e a oferta do cliente.
func counter_price() -> int:
	if _pending.is_empty():
		return 0
	return Money.round_to((int(_pending["list_price"]) + int(_pending["price"])) / 2, 10)


## Resposta do jogador à pechincha: "accept", "refuse" ou "counter".
func resolve_haggle(choice: Variant) -> void:
	if state != S.HAGGLE or _pending.is_empty():
		return
	if choice is bool:
		choice = "accept" if choice else "refuse"
	state = S.SERVING
	var pid: String = _pending["pid"]
	match str(choice):
		"accept":
			_buy(pid, int(_pending["ev"]["qty"]), int(_pending["price"]), _pending["ev"], true)
			say("Deus lhe pague!")
		"counter":
			var cp := counter_price()
			var wtp := float(_pending["ev"].get("wtp", _pending["price"]))
			var loyal := DemandModel.loyalty_of(Game.campaign, shopper["profile_id"], stall.business_id) if Game.campaign else 0.0
			var tolerance := wtp * (1.0 + randf_range(0.0, 0.12) + maxf(loyal, 0.0) * 0.08)
			if float(cp) <= tolerance:
				_buy(pid, int(_pending["ev"]["qty"]), cp, _pending["ev"], true)
				say(["Fechado, meio a meio!", "Tá bom, vai...", "Negócio fechado!"][randi() % 3])
				if Game.campaign:
					Game.campaign.player["xp"] = int(Game.campaign.player.get("xp", 0)) + 2
			else:
				say(["Aí não dá, freguês.", "Deixa pra próxima.", "Muito salgado!"][randi() % 3])
				_mark_tried(pid, stall.business_id)
		_:
			say("Então vou ver em outra banca.")
			_mark_tried(pid, stall.business_id)
			if Game.campaign:
				Game.campaign.player["xp"] = int(Game.campaign.player.get("xp", 0)) + 1
	_pending = {}
	_shop_step()


func _buy(pid: String, qty: int, price: int, ev: Dictionary, was_haggled: bool) -> void:
	var r := ShoppingService.purchase(Game.campaign, shopper, stall.business_id, pid, qty, price, ev, was_haggled, float(wait))
	if not r.get("ok", false):
		# Nunca volta para tentar de novo o mesmo item na mesma banca (antes: loop de atendimentos).
		if r.get("reason", "") == "sem orçamento":
			(shopper["done"] as Array).append(pid)
		else:
			_mark_tried(pid, stall.business_id)
	else:
		(shopper["done"] as Array).append(pid)
		bought_here = true
		var p := Game.catalog.get_product(pid)
		if was_haggled or randf() < 0.4:
			say(["Vou levar!", "Que beleza!", "Me vê %d %s de %s" % [qty, p.unit, p.name.to_lower()], "Tá fresquinho!"][randi() % 4])
		else:
			think(pid, "heart" if price <= int(ev.get("ref", price)) else "happy")
	Game.flush()


func _finish_stall() -> void:
	if stall and is_instance_valid(stall):
		if bought_here:
			ShoppingService.served(Game.campaign, stall.business_id)
		else:
			ShoppingService.lost_customer(Game.campaign, stall.business_id, "preco")
		stall.remove_agent(self)
		Game.flush()
	stall = null
	state = S.WALK
	path = [position + Vector2(randf_range(-20, 20), (LANE_Y - position.y) * 0.6)]


func _draw() -> void:
	PersonDraw.draw_actor(self, Vector2.ZERO, look, facing, walk_phase)
	var now := Time.get_ticks_msec() / 1000.0
	var head := PersonDraw.HEAD_Y
	# paciência na fila: barrinha que esvazia (verde → vermelho)
	if state == S.QUEUE and stall and is_instance_valid(stall):
		var patience := 5.0 if stall.attendants() == 0 else 14.0
		var left := clampf(1.0 - wait / patience, 0.0, 1.0)
		var r := Rect2(-18, head - 12, 36, 9)
		draw_rect(r, SpriteBook.OUTLINE)
		draw_rect(Rect2(r.position + Vector2(3, 3), Vector2((r.size.x - 6) * left, 3)), Color("#a6d94a").lerp(Color("#e04a35"), 1.0 - left))
	if state == S.HAGGLE:
		draw_texture_rect(Art.icon("cash"), Rect2(-18, head - 42, 36, 36), false)
	elif bubble_text != "" and now < bubble_until:
		PersonDraw.bubble(self, Vector2(0, head), bubble_text)
	elif thought_icon and now < thought_until:
		Art.draw_bubble(self, Vector2(0, head), "", thought_icon, 16, thought_icon2)
