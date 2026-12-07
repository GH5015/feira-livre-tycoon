class_name Campaign
extends RefCounted
## Estado dinâmico completo da campanha (separado dos dados estáticos, TDD §28).
## Não depende de cenas nem da interface: pode ser simulado e testado em modo headless.

const VERSION := 2

## Dados estáticos (não salvos — recarregados de res://data)
var catalog: ProductCatalog
var config: Dictionary
var profiles: Array[CustomerProfile] = []

## Estado dinâmico
var now: int = 300
var seed_value: int = 0
var rng := RandomNumberGenerator.new()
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
	return base * 2.0 if player_business().has_upgrade("carrinho") else base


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


func to_dict() -> Dictionary:
	var bs: Dictionary = {}
	for id in businesses:
		bs[id] = (businesses[id] as Business).to_dict()
	var ss: Dictionary = {}
	for id in suppliers:
		ss[id] = (suppliers[id] as Supplier).to_dict()
	var es: Dictionary = {}
	for id in employees:
		es[id] = (employees[id] as Employee).to_dict()
	return {
		"version": VERSION,
		"now": now,
		"seed": seed_value,
		"rng_state": str(rng.state),
		"businesses": bs,
		"business_order": Array(business_order),
		"player_business_id": player_business_id,
		"suppliers": ss,
		"employees": es,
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
	var bs: Dictionary = d.get("businesses", {})
	for id in bs:
		c.businesses[id] = Business.from_dict(bs[id])
	for id in d.get("business_order", []):
		c.business_order.append(str(id))
	c.player_business_id = str(d.get("player_business_id", "banca_cida"))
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
