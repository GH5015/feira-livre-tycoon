class_name CustomerMind
extends RefCounted
## Decisões de um freguês na feira (QA-01): qual banca procurar, quanto esperar na fila,
## o que comprar, quando pechinchar e quando desistir. Fica no domínio para que o freguês
## visível (CustomerAgent) e a simulação sem tela (FeiraSim) decidam exatamente igual.
##
## Determinismo (TEC-05): cada freguês tem o próprio gerador, semeado pelo fluxo "clientes"
## da campanha na chegada. Sorteios que mudam o resultado usam só esse gerador.

var shopper: Dictionary
var profile: CustomerProfile
var rng := RandomNumberGenerator.new()
var seed_value := 0
var tried: Dictionary = {}       ## product_id -> [business_id]
var wait := 0                    ## minutos na fila atual
var business_id := ""            ## banca procurada / onde está
var serving_by := ""
var serving_emp: Employee = null ## ajudante que está atendendo (GD-02)
var bought_here := false
var haggled := false
var pending: Dictionary = {}     ## pechincha esperando resposta do jogador
var entry_left := true           ## entrou pela ponta oeste
var exit_left := true
var entry_dy := 0.0
var exit_dy := 0.0
var _items_here: Array = []

const CHOICE_TEMPERATURE := 0.12   ## quanto menor, mais o freguês vai só na "melhor" banca


## Um freguês chegando à feira. Consome o fluxo "clientes" sempre na mesma ordem.
static func arrive(c: Campaign, stream: RandomNumberGenerator) -> CustomerMind:
	var m := CustomerMind.new()
	m.profile = DemandModel.pick_profile(c, stream)
	m.shopper = DemandModel.make_shopper(c, m.profile, stream)
	m.entry_left = stream.randf() < 0.5
	m.entry_dy = stream.randf_range(-60, 60)
	m.exit_left = stream.randf() < 0.5
	m.exit_dy = stream.randf_range(-60, 60)
	m.seed_value = stream.randi()
	m.rng.seed = m.seed_value
	return m


# ------------------------------------------------------------ caminho (pontos no mapa)

func spawn_pos() -> Vector2:
	return Vector2(FeiraLayout.ENTRANCES[0] if entry_left else FeiraLayout.ENTRANCES[1], FeiraLayout.LANE_Y + entry_dy)


func exit_pos() -> Vector2:
	return Vector2(FeiraLayout.ENTRANCES[0] if exit_left else FeiraLayout.ENTRANCES[1], FeiraLayout.LANE_Y + exit_dy)


## Primeiro trecho: entra um pouco na rua antes de escolher.
func entry_path() -> Array[Vector2]:
	var s := spawn_pos()
	return [Vector2(s.x + (FeiraLayout.ENTRY_STEP if entry_left else -FeiraLayout.ENTRY_STEP), FeiraLayout.LANE_Y + rng.randf_range(-40, 40))]


func approach_path(front: Vector2) -> Array[Vector2]:
	return [Vector2(front.x + rng.randf_range(-30, 30), FeiraLayout.LANE_Y + rng.randf_range(-35, 35)), front + Vector2(rng.randf_range(-50, 50), 0)]


func leave_path(from: Vector2) -> Array[Vector2]:
	return [Vector2(from.x, FeiraLayout.LANE_Y + rng.randf_range(-40, 40)), exit_pos()]


## Depois de comprar, volta um pouco para o corredor.
func step_back_path(from: Vector2) -> Array[Vector2]:
	return [from + Vector2(rng.randf_range(-20, 20), (FeiraLayout.LANE_Y - from.y) * 0.6)]


# ------------------------------------------------------------ escolha da banca

func wanted() -> Array:
	var out: Array = []
	for pid in shopper["list"]:
		if not (shopper["done"] as Array).has(pid):
			out.append(pid)
	return out


func mark_tried(pid: String, bid: String) -> void:
	var arr: Array = tried.get(pid, [])
	if not arr.has(bid):
		arr.append(bid)
	tried[pid] = arr


## Próximo destino. `stalls`: [{business: Business, queue: int}] na ordem da rua.
## Retorna {business_id, product_id} ou {} (vai embora).
func choose(c: Campaign, stalls: Array) -> Dictionary:
	business_id = ""
	if c == null or not c.is_feira_open():
		return {}
	if int(shopper["spent"]) >= int(shopper["budget"]) * 0.95:
		return {}
	for pid in wanted():
		var options: Array = []
		var anyone := false   # REF-05: alguma banca da feira tem o produto?
		for st in stalls:
			var b: Business = st["business"]
			if b == null or not b.active or (tried.get(pid, []) as Array).has(b.id):
				continue
			var ev := DemandModel.evaluate(c, shopper, b, pid, int(st["queue"]), rng)
			if not ev.has("utility"):
				if str(ev.get("reason", "")) == "sem oferta":
					_note_missed(c, b, pid, "falta")
				else:
					anyone = true
				continue
			anyone = true
			# Na escolha vale a chance esperada de topar o preço (o sorteio é no balcão).
			var p := float(ev.get("p_buy", 1.0))
			if p < 0.01 and int(ev["haggle_price"]) < 0:
				mark_tried(pid, b.id)
				continue
			options.append({"u": float(ev["utility"]) - (1.0 - p) * 0.15, "bid": b.id})
		if options.is_empty():
			if not anyone and tried.get(pid, []).is_empty():
				MarketEvents.note_unmet(c, pid)
			(shopper["done"] as Array).append(pid)   # desistiu deste item
			continue
		business_id = _pick(options)
		return {"business_id": business_id, "product_id": pid}
	return {}


var _noted: Dictionary = {}   ## UX-06: cada freguês conta uma vez por produto e banca
var missed_here := ""          ## REF-22: último produto que faltou na banca do jogador (para o balão)


func _note_missed(c: Campaign, b: Business, pid: String, why: String) -> void:
	if b == null or not b.is_player():
		return
	var key := b.id + ":" + pid
	if _noted.has(key):
		return
	_noted[key] = true
	ShoppingService.note_missed(c, b.id, pid, why)
	missed_here = pid


## Escolha logit (ECO-03): a banca com mais utilidade atrai mais, mas não todo mundo —
## o freguês também segue hábito, caminho e gosto. Evita que um centavo vire toda a freguesia.
func _pick(options: Array) -> String:
	var best := -INF
	for o in options:
		best = maxf(best, float(o["u"]))
	var weights: Array = []
	var total := 0.0
	for o in options:
		var w := exp((float(o["u"]) - best) / CHOICE_TEMPERATURE)
		weights.append(w)
		total += w
	var r := rng.randf() * total
	for i in range(options.size()):
		r -= float(weights[i])
		if r <= 0.0:
			return str(options[i]["bid"])
	return str(options[-1]["bid"])


# ------------------------------------------------------------ fila

func joined_queue() -> void:
	wait = 0


## Um minuto na fila. Retorna true se desistiu.
func queue_tick(unattended: bool) -> bool:
	wait += 1
	return wait > StallQueue.patience(unattended)


## Desiste da banca atual (fila cheia, demora, ninguém atendendo).
func give_up(c: Campaign, reason: String) -> void:
	if business_id != "":
		ShoppingService.lost_customer(c, business_id, reason)
		for pid in wanted():
			mark_tried(pid, business_id)
	business_id = ""


# ------------------------------------------------------------ compra na banca

func begin_shopping(c: Campaign, by: String, emp_id: String = "") -> void:
	serving_by = by
	serving_emp = c.employees.get(emp_id) if c and emp_id != "" else null
	# GD-02: um ajudante caprichoso no atendimento deixa o freguês mais satisfeito (e fiel).
	shopper["service_bonus"] = (serving_emp.atendimento - 0.5) * 0.2 if serving_emp else 0.0
	bought_here = false
	haggled = false
	_items_here = wanted()


## Próximo acontecimento no balcão. `player_here`: o jogador atende pessoalmente
## (a pechincha vira pergunta para ele). Tipos devolvidos:
##   bought {product_id, qty, price, haggled, ev} · failed {product_id}
##   reject_quality {product_id} · reject_price {product_id}
##   haggle {product_id, price, list_price, qty, ev}  (espera `resolve_haggle`)
##   done (acabou nesta banca: chame `finish_stall`)
func step(c: Campaign, player_here: bool) -> Dictionary:
	var b := c.get_business(business_id) if c else null
	if b == null:
		return {"kind": "done"}
	while not _items_here.is_empty():
		var pid: String = _items_here.pop_front()
		var ev := DemandModel.evaluate(c, shopper, b, pid, 0, rng)
		if not ev.has("utility"):
			var reason := str(ev.get("reason", ""))
			if reason == "sem orçamento":
				mark_tried(pid, b.id)
			elif reason == "qualidade baixa":
				mark_tried(pid, b.id)
				_note_missed(c, b, pid, "qualidade")
				return {"kind": "reject_quality", "product_id": pid}
			continue
		if ev["ok"]:
			return buy(c, pid, int(ev["qty"]), int(ev["price"]), ev, false)
		var hp := int(ev["haggle_price"])
		if hp > 0 and not haggled and rng.randf() < float(shopper["haggle_chance"]) + 0.25:
			haggled = true
			if b.is_player() and serving_by == "player" and player_here:
				pending = {"product_id": pid, "ev": ev, "price": hp, "list_price": int(ev["price"]), "qty": int(ev["qty"])}
				# GD-13: regra automática combinada pelo jogador (freguês especial sempre fala com ele)
				var auto := auto_choice(b.auto_haggle, hp, int(ev["price"]), str(shopper.get("profile_id", "")))
				if auto != "":
					var r := resolve_haggle(c, auto)
					r["auto"] = true
					return r
				return {"kind": "haggle", "product_id": pid, "price": hp, "list_price": int(ev["price"]), "qty": int(ev["qty"]), "ev": ev, "counter": counter_price()}
			var accept_ratio := 0.9 if b.is_player() else 0.92
			if hp >= int(ev["price"]) * accept_ratio:
				return buy(c, pid, int(ev["qty"]), hp, ev, true)
			# GD-02: ajudante bom de conversa tenta contrapropor em vez de perder a venda.
			if serving_emp and rng.randf() < serving_emp.atendimento:
				var cp := Money.round_to((int(ev["price"]) + hp) / 2, 10)
				var tolerance := float(ev.get("wtp", hp)) * (1.0 + rng.randf_range(0.0, 0.12) + serving_emp.atendimento * 0.05)
				if float(cp) <= tolerance:
					var r := buy(c, pid, int(ev["qty"]), cp, ev, true)
					r["counter"] = true
					return r
		mark_tried(pid, b.id)
		_note_missed(c, b, pid, "caro")
		return {"kind": "reject_price", "product_id": pid}
	return {"kind": "done"}


const SPECIAL_PROFILES := ["chef_renata"]


## Resposta automática à pechincha: "" (pergunta ao jogador), "accept" ou "counter".
## Desconto até `limit_pct` é aceito; acima disso a banca propõe meio a meio.
static func auto_choice(limit_pct: int, offer: int, list_price: int, profile_id: String) -> String:
	if limit_pct <= 0 or list_price <= 0 or SPECIAL_PROFILES.has(profile_id):
		return ""
	var discount := 1.0 - float(offer) / float(list_price)
	return "accept" if discount <= float(limit_pct) / 100.0 + 0.0001 else "counter"


func is_haggling() -> bool:
	return not pending.is_empty()


## Contraproposta "meio a meio" entre o preço da plaquinha e a oferta do cliente.
func counter_price() -> int:
	if pending.is_empty():
		return 0
	return Money.round_to((int(pending["list_price"]) + int(pending["price"])) / 2, 10)


## Resposta do jogador à pechincha: "accept", "refuse" ou "counter".
## Devolve bought / failed / counter_refused / refused.
func resolve_haggle(c: Campaign, choice: String) -> Dictionary:
	if pending.is_empty():
		return {"kind": "none"}
	var p := pending
	pending = {}
	var pid: String = p["product_id"]
	match choice:
		"accept":
			return buy(c, pid, int(p["qty"]), int(p["price"]), p["ev"], true)
		"counter":
			var cp := Money.round_to((int(p["list_price"]) + int(p["price"])) / 2, 10)
			var wtp := float(p["ev"].get("wtp", p["price"]))
			var loyal := DemandModel.loyalty_of(c, shopper["profile_id"], business_id)
			var tolerance := wtp * (1.0 + rng.randf_range(0.0, 0.12) + maxf(loyal, 0.0) * 0.08)
			if float(cp) <= tolerance:
				c.player["xp"] = int(c.player.get("xp", 0)) + 2
				var r := buy(c, pid, int(p["qty"]), cp, p["ev"], true)
				r["counter"] = true
				return r
			mark_tried(pid, business_id)
			_note_missed(c, c.get_business(business_id), pid, "caro")
			return {"kind": "counter_refused", "product_id": pid}
		_:
			mark_tried(pid, business_id)
			_note_missed(c, c.get_business(business_id), pid, "caro")
			c.player["xp"] = int(c.player.get("xp", 0)) + 1
			return {"kind": "refused", "product_id": pid}


func buy(c: Campaign, pid: String, qty: int, price: int, ev: Dictionary, was_haggled: bool) -> Dictionary:
	var r := ShoppingService.purchase(c, shopper, business_id, pid, qty, price, ev, was_haggled, float(wait))
	if not r.get("ok", false):
		# Nunca volta para tentar de novo o mesmo item na mesma banca (antes: loop de atendimentos).
		if r.get("reason", "") == "sem orçamento":
			(shopper["done"] as Array).append(pid)
		else:
			mark_tried(pid, business_id)
		return {"kind": "failed", "product_id": pid}
	(shopper["done"] as Array).append(pid)
	bought_here = true
	return {"kind": "bought", "product_id": pid, "qty": qty, "price": price, "haggled": was_haggled, "ev": ev}


## Saiu do balcão: conta como atendido (comprou algo) ou perdido por preço.
func finish_stall(c: Campaign) -> void:
	if business_id != "":
		if bought_here:
			ShoppingService.served(c, business_id)
		else:
			ShoppingService.lost_customer(c, business_id, "preco")
	business_id = ""
