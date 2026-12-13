class_name Campaign
extends RefCounted
## Estado dinâmico completo da campanha (separado dos dados estáticos, TDD §28).
## Não depende de cenas nem da interface: pode ser simulado e testado em modo headless.

const VERSION := 4   ## 3: razão com totais diários · 4: fornecedores e funcionários só com o estado (dados fixos vêm de res://data)

## Dados estáticos (não salvos — recarregados de res://data)
var catalog: ProductCatalog
var config: Dictionary
var profiles: Array[CustomerProfile] = []

## Estado dinâmico
var now: int = 300
var seed_value: int = 0
var rng := RandomNumberGenerator.new()   ## dia, clima, eventos, IA e fornecedores (consumido por minuto de jogo)
var streams: Dictionary = {}             ## nome -> RandomNumberGenerator derivado da seed (TEC-05)
var businesses: Dictionary = {}          ## id -> Business
var business_order: Array[String] = []
var player_business_id: String = "banca_cida"
var suppliers: Dictionary = {}           ## id -> Supplier
var employees: Dictionary = {}           ## id -> Employee
var loyalty: Dictionary = {}             ## profile_id -> {business_id: float}
var player: Dictionary = {"energy": 100.0, "negotiation": 0.3, "xp": 0, "pos_x": 1500.0, "pos_y": 1010.0, "name": ""}
var quests: Dictionary = {"active": [], "done": []}
var flags: Dictionary = {}
var weather: Dictionary = {"id": "sol", "name": "Ensolarado", "customer_mult": 1.0, "decay_mult": 1.0}
var economic_events: Array = []          ## [{id, name, product_id, until_day}]
var market_history: Array = []           ## [{day, sales:{bid: cents}, total}]
var game_over: Dictionary = {}
var next_ids: Dictionary = {}

## Fila de eventos de domínio a serem publicados no EventBus pela camada de aplicação.
var outbox: Array = []


func cfg(key: String, default: Variant = null) -> Variant:
	var ov := Difficulty.overrides(str(flags.get("difficulty", "normal")))
	if ov.has(key):
		return ov[key]
	return config.get(key, default)


func day() -> int:
	return Clock.day_of(now)


func minute_of_day() -> int:
	return Clock.minute_of_day(now)


func month() -> int:
	return int(Clock.calendar(day(), int(cfg("start_month", 12)), int(cfg("start_year", 2026)))["month"])


func date_label() -> String:
	return Clock.date_label(day(), int(cfg("start_month", 12)), int(cfg("start_year", 2026)))


func emit(type: String, data: Dictionary = {}) -> void:
	outbox.append({"type": type, "data": data})


func new_id(prefix: String) -> String:
	var n := int(next_ids.get(prefix, 0)) + 1
	next_ids[prefix] = n
	return "%s_%d" % [prefix, n]


func player_business() -> Business:
	return businesses.get(player_business_id) as Business


func get_business(id: String) -> Business:
	return businesses.get(id) as Business


func active_businesses() -> Array[Business]:
	var out: Array[Business] = []
	for id in business_order:
		var b: Business = businesses[id]
		if b.active:
			out.append(b)
	return out


func get_supplier(id: String) -> Supplier:
	return suppliers.get(id) as Supplier


func xepa_discount() -> float:
	return float(cfg("xepa_discount", 0.4))


func is_feira_open() -> bool:
	var m := minute_of_day()
	return m >= int(cfg("feira_open", 420)) and m < int(cfg("feira_close", 780))


func carry_capacity() -> float:
	var base := float(cfg("base_carry_capacity", 80.0))
	var cap := base * 2.0 if player_business().has_upgrade("carrinho") else base
	# ECO-07: com a Kombi, a compra da madrugada vai no carro (cabe bem mais que no carrinho).
	if ExpansionService.has_kombi(player_business()):
		cap += float(cfg("kombi_capacity", 300.0))
	return cap


func hired_by(business_id: String) -> Array[Employee]:
	var out: Array[Employee] = []
	for id in employees:
		var e: Employee = employees[id]
		if e.employer_id == business_id:
			out.append(e)
	return out


## Índice de preço de mercado do produto, derivado dos fornecedores (atacado → varejo).
func market_index(product_id: String) -> float:
	var p := catalog.get_product(product_id)
	if p == null:
		return 1.0
	var total := 0.0
	var n := 0
	for sid in suppliers:
		var s: Supplier = suppliers[sid]
		if s.sells(product_id):
			var it: Dictionary = s.items[product_id]
			total += float(it["price_index"]) * float(it["event_mult"]) * p.season_price_factor(month())
			n += 1
	if n == 0:
		return 1.0
	return pow(total / n, 0.7)


func reference_price(product_id: String) -> int:
	var p := catalog.get_product(product_id)
	if p == null:
		return 0
	return int(round(p.base_price * market_index(product_id)))


func market_share_today() -> Dictionary:
	var total := 0
	for b in active_businesses():
		total += int(b.day_stats.get("revenue", 0))
	var out: Dictionary = {}
	for b in active_businesses():
		out[b.id] = (float(b.day_stats.get("revenue", 0)) / float(total)) if total > 0 else 0.0
	return out


## Gerador de um subsistema (ex.: "clientes"), derivado da seed da campanha. Cada subsistema
## tem a própria sequência, então sortear num não muda os resultados do outro.
func stream(name: String) -> RandomNumberGenerator:
	if not streams.has(name):
		var r := RandomNumberGenerator.new()
		r.seed = hash("%d:%s" % [seed_value, name])
		streams[name] = r
	return streams[name]


func _stream_states() -> Dictionary:
	var out := {}
	for k in streams:
		out[k] = str((streams[k] as RandomNumberGenerator).state)
	return out


func to_dict() -> Dictionary:
	var bs: Dictionary = {}
	for id in businesses:
		bs[id] = (businesses[id] as Business).to_dict()
	var ss: Dictionary = {}
	for id in suppliers:
		ss[id] = (suppliers[id] as Supplier).to_state()
	var es: Dictionary = {}
	var gen: Dictionary = {}
	for id in employees:
		var emp: Employee = employees[id]
		if emp.generated:
			gen[id] = emp.to_dict()
		else:
			es[id] = emp.to_state()
	return {
		"version": VERSION,
		"now": now,
		"seed": seed_value,
		"rng_state": str(rng.state),
		"streams": _stream_states(),
		"businesses": bs,
		"business_order": Array(business_order),
		"player_business_id": player_business_id,
		"supplier_state": ss,
		"employee_state": es,
		"generated_employees": gen,
		"loyalty": loyalty.duplicate(true),
		"player": player.duplicate(true),
		"quests": quests.duplicate(true),
		"flags": flags.duplicate(true),
		"weather": weather.duplicate(true),
		"economic_events": economic_events.duplicate(true),
		"market_history": market_history.duplicate(true),
		"game_over": game_over.duplicate(true),
		"next_ids": next_ids.duplicate(),
	}


static func from_dict(d: Dictionary, catalog_value: ProductCatalog, config_value: Dictionary, profiles_value: Array[CustomerProfile]) -> Campaign:
	var c := Campaign.new()
	c.catalog = catalog_value
	c.config = config_value
	c.profiles = profiles_value
	c.now = int(d["now"])
	c.seed_value = int(d.get("seed", 0))
	c.rng.seed = c.seed_value
	if d.has("rng_state"):
		c.rng.state = int(str(d["rng_state"]))
	var st: Variant = d.get("streams", {})
	if st is Dictionary:
		for k in st:
			c.stream(str(k)).state = int(str(st[k]))
	var bs: Dictionary = d.get("businesses", {})
	for id in bs:
		c.businesses[id] = Business.from_dict(bs[id])
	for id in d.get("business_order", []):
		c.business_order.append(str(id))
	c.player_business_id = str(d.get("player_business_id", "banca_cida"))
	if d.has("supplier_state"):
		# v4+: dados fixos vêm do jogo, o save só traz o estado (TEC-08)
		c.suppliers = CampaignFactory.load_suppliers()
		c.employees = CampaignFactory.load_employees()
		var sst: Dictionary = d.get("supplier_state", {})
		for id in sst:
			if c.suppliers.has(id):
				(c.suppliers[id] as Supplier).apply_state(sst[id])
		var est: Dictionary = d.get("employee_state", {})
		for id in est:
			if c.employees.has(id):
				(c.employees[id] as Employee).apply_state(est[id])
		var gen: Dictionary = d.get("generated_employees", {})
		for id in gen:
			var ge := Employee.from_dict(gen[id])
			ge.generated = true
			c.employees[id] = ge
	else:
		var ss: Dictionary = d.get("suppliers", {})
		for id in ss:
			c.suppliers[id] = Supplier.from_dict(ss[id])
		var es: Dictionary = d.get("employees", {})
		for id in es:
			c.employees[id] = Employee.from_dict(es[id])
	c.loyalty = d.get("loyalty", {})
	c.player = d.get("player", c.player)
	c.quests = d.get("quests", c.quests)
	c.flags = d.get("flags", {})
	c.weather = d.get("weather", c.weather)
	c.economic_events = d.get("economic_events", [])
	c.market_history = d.get("market_history", [])
	c.game_over = d.get("game_over", {})
	var ni: Dictionary = d.get("next_ids", {})
	for k in ni:
		c.next_ids[k] = int(ni[k])
	return c
