class_name FeiraSim
extends RefCounted
## Simulação fiel da feira sem tela (QA-01): roda minuto a minuto com as mesmas peças do jogo
## visível — CustomerMind (decisões), StallQueue (fila e atendimento), FeiraLayout (distâncias)
## e o fluxo "clientes" da campanha (chegadas). Serve para balanceamento e testes de partida
## inteira; o jogador é controlado por um bot (FeiraBot).

var c: Campaign
var bot: FeiraBot
var queues: Dictionary = {}       ## business_id -> StallQueue
var customers: Array = []         ## SimCustomer
var haggles := 0
var _order: Array[String] = []    ## bancas na ordem da rua (mesma do mundo visível)


func _init(campaign: Campaign, player_bot: FeiraBot = null) -> void:
	c = campaign
	bot = player_bot if player_bot else FeiraBot.new()


## Joga um dia inteiro: manhã do bot, feira minuto a minuto e fechamento até `close_minute`.
## Devolve o relatório de DayService.close_day.
func run_day(close_minute: int = 790) -> Dictionary:
	_reset_day()
	bot.morning(c)
	_drain()
	while c.minute_of_day() < close_minute and c.game_over.is_empty():
		tick()
	var report := DayService.close_day(c)
	_drain()
	if c.game_over.is_empty():
		bot.evening(c, report)
		_drain()
	return report


func run_days(n: int, close_minute: int = 790) -> Array:
	var out: Array = []
	for i in range(n):
		if not c.game_over.is_empty():
			break
		out.append(run_day(close_minute))
	return out


## Um minuto de jogo, na mesma ordem do jogo visível: relógio e serviços (Game._tick_minute),
## depois barracas, fregueses e chegadas (World._on_tick), depois a caminhada até o próximo minuto.
func tick() -> void:
	c.now += 1
	DayService.on_minute(c)
	_drain()
	_refresh_order()
	var attending := bot.player_attending(c)
	for bid in _order:
		var q: StallQueue = queues[bid]
		q.tick(c, attending and bid == c.player_business_id)
	for a in customers.duplicate():
		(a as SimCustomer).on_tick()
	_spawn()
	for a in customers.duplicate():
		(a as SimCustomer).walk(1.0)


func player_attending() -> bool:
	return bot.player_attending(c)


func stall_options() -> Array:
	var out: Array = []
	for bid in _order:
		out.append({"business": c.get_business(bid), "queue": (queues[bid] as StallQueue).length()})
	return out


func remove(a: SimCustomer) -> void:
	customers.erase(a)


func _reset_day() -> void:
	customers.clear()
	for bid in queues:
		(queues[bid] as StallQueue).clear()
	_refresh_order()


## Bancas com ponto na rua, na ordem dos pontos (igual a World.economic_stalls).
func _refresh_order() -> void:
	_order.clear()
	for spot in FeiraLayout.SPOTS:
		for bid in FeiraLayout.BUSINESS_SPOTS:
			if FeiraLayout.BUSINESS_SPOTS[bid] == spot and c.businesses.has(bid):
				_order.append(bid)
				if not queues.has(bid):
					queues[bid] = StallQueue.new(bid)


func _spawn() -> void:
	if not c.is_feira_open() or customers.size() >= int(c.cfg("max_customers", 32)):
		return
	var stream := c.stream("clientes")
	var rate := DemandModel.spawn_rate(c)
	while rate > 0.0:
		if stream.randf() < minf(rate, 1.0):
			var a := SimCustomer.new(self, CustomerMind.arrive(c, stream))
			customers.append(a)
		rate -= 1.0


## Equivalente ao Game.flush sem interface: missões avançam, eventos são descartados.
func _drain() -> void:
	var guard := 0
	while not c.outbox.is_empty() and guard < 8:
		guard += 1
		c.outbox.clear()
		QuestService.check(c)


## Freguês da simulação: mesmos estados e caminhos do CustomerAgent, sem desenho.
class SimCustomer:
	extends RefCounted
	enum S { WALK, TO_STALL, QUEUE, SERVING, HAGGLE, LEAVING }

	var sim: FeiraSim
	var mind: CustomerMind
	var state := S.WALK
	var pos := Vector2.ZERO
	var path: Array[Vector2] = []

	func _init(s: FeiraSim, m: CustomerMind) -> void:
		sim = s
		mind = m
		pos = m.spawn_pos()
		path = m.entry_path()

	## Anda `minutes` minutos de jogo; chegadas disparam a próxima decisão na hora.
	func walk(minutes: float) -> void:
		var budget := minutes * FeiraLayout.walk_px_per_minute()
		var guard := 0
		while budget > 0.0 and not path.is_empty() and guard < 8:
			guard += 1
			var to := path[0] - pos
			if to.length() <= budget:
				budget -= to.length()
				pos = path[0]
				path.pop_front()
				if path.is_empty():
					_arrived()
			else:
				pos += to.normalized() * budget
				budget = 0.0

	func _arrived() -> void:
		match state:
			S.WALK:
				_choose()
			S.TO_STALL:
				var q := _queue()
				if q == null or not q.can_enqueue():
					_give_up("fila")
					return
				state = S.QUEUE
				mind.joined_queue()
				q.enqueue(self)
				pos = FeiraLayout.front_pos(FeiraLayout.spot_of(mind.business_id))
			S.LEAVING:
				sim.remove(self)

	func on_tick() -> void:
		if state != S.QUEUE:
			return
		var c := sim.c
		var unattended := StallQueue.attendants(c, c.get_business(mind.business_id), sim.player_attending() and mind.business_id == c.player_business_id) == 0
		if mind.queue_tick(unattended):
			_queue().remove(self)
			_give_up("sem_atendimento" if unattended else "fila")

	func _queue() -> StallQueue:
		return sim.queues.get(mind.business_id) if mind.business_id != "" else null

	func _give_up(reason: String) -> void:
		mind.give_up(sim.c, reason)
		sim._drain()
		state = S.WALK
		_choose()

	func _choose() -> void:
		var pick := mind.choose(sim.c, sim.stall_options())
		if pick.is_empty():
			_leave()
			return
		state = S.TO_STALL
		path = mind.approach_path(FeiraLayout.front_pos(FeiraLayout.spot_of(str(pick["business_id"]))))

	func _leave() -> void:
		var q := _queue()
		if q:
			q.remove(self)
		mind.business_id = ""
		state = S.LEAVING
		path = mind.leave_path(pos)

	# --- interface da StallQueue
	func is_haggling() -> bool:
		return state == S.HAGGLE

	func on_service_started() -> void:
		state = S.SERVING

	func on_served(by: String, emp_id: String = "") -> void:
		mind.begin_shopping(sim.c, by, emp_id)
		_shop()

	func _shop() -> void:
		var c := sim.c
		var here := sim.player_attending() and mind.business_id == c.player_business_id
		while true:
			var act := mind.step(c, here)
			if str(act["kind"]) == "haggle":
				sim.haggles += 1
				mind.resolve_haggle(c, sim.bot.answer_haggle(c, act))
				continue
			if str(act["kind"]) == "done":
				break
		sim._drain()
		var q := _queue()
		mind.finish_stall(c)
		if q:
			q.remove(self)
		sim._drain()
		state = S.WALK
		path = mind.step_back_path(pos)
