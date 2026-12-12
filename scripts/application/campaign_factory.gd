class_name CampaignFactory
extends RefCounted
## Cria uma nova campanha: Feira da Vila Esperança, em São Bento do Cerrado (cidade fictícia).


## Fornecedores como estão nos dados do jogo (antes de qualquer estado de campanha).
static func load_suppliers() -> Dictionary:
	var out := {}
	var sdata: Variant = DataLoader.load_json("res://data/suppliers/suppliers.json")
	for sd in (sdata if sdata is Array else []):
		var s := Supplier.from_dict(sd)
		out[s.id] = s
	return out


static func load_employees() -> Dictionary:
	var out := {}
	var edata: Variant = DataLoader.load_json("res://data/employees/candidates.json")
	for ed in (edata if edata is Array else []):
		var e := Employee.from_dict(ed)
		out[e.id] = e
	return out


static func load_config() -> Dictionary:
	var d: Variant = DataLoader.load_json("res://data/balancing/balancing.json")
	return d if d is Dictionary else {}


static func create(catalog: ProductCatalog, config: Dictionary, profiles: Array[CustomerProfile], seed_value: int = 0, difficulty: String = "normal") -> Campaign:
	var c := Campaign.new()
	c.catalog = catalog
	c.config = config
	c.profiles = profiles
	c.flags["difficulty"] = difficulty if Difficulty.all().has(difficulty) else "normal"
	c.seed_value = seed_value if seed_value != 0 else int(Time.get_unix_time_from_system())
	c.rng.seed = c.seed_value
	c.now = int(config.get("start_day_minute", 300))

	c.suppliers = load_suppliers()
	c.employees = load_employees()

	# --- Banca do jogador: herança da Dona Cida ---
	var pb := Business.new()
	pb.id = "banca_cida"
	pb.name = "Banca da Cida"
	pb.owner = "player"
	pb.owner_name = "Você"
	pb.color = Color("#2d7dd2")
	pb.display_slots = int(config.get("base_display_slots", 6))
	pb.reputation = 52.0
	_add_business(c, pb)
	# Sobras deixadas pela Dona Cida
	var leftovers := {"cebola": 8, "alho": 20, "feijao": 5}
	var stock_value := 0
	for pid in leftovers:
		var p := catalog.get_product(pid)
		var unit_cost := int(p.base_price * 0.5)
		var lot := InventoryLot.create(c.new_id("lot"), pid, leftovers[pid], "tonhao", c.now, p.shelf_life_minutes, p.base_quality * 0.9, "banca")
		pb.inventory.add_lot(lot, unit_cost * int(leftovers[pid]))
		stock_value += unit_cost * int(leftovers[pid])
		pb.display.append(pid)
		pb.prices[pid] = Money.round_to(p.base_price, 10)
	var cash := int(c.cfg("starting_cash", 40000))
	var equip := int(c.cfg("starting_equipment", 160000))
	var debt := int(c.cfg("starting_debt", 200000))
	pb.ledger.post(c.now, "Abertura: herança da Banca da Cida e empréstimo da enchente", [
		{"account": "caixa", "debit": cash},
		{"account": "estoque", "debit": stock_value},
		{"account": "equipamentos", "debit": equip},
		{"account": "emprestimos", "credit": debt},
		# Dívida maior que os bens (dificuldades altas): o capital começa negativo.
		{"account": "capital", "credit": maxi(0, cash + stock_value + equip - debt), "debit": maxi(0, debt - cash - stock_value - equip)},
	], "abertura")

	# --- Concorrentes independentes ---
	var jorge := Business.new()
	jorge.id = "seu_jorge"
	jorge.name = "Banca do Seu Jorge"
	jorge.owner_name = "Seu Jorge"
	jorge.color = Color("#d9822b")
	jorge.reputation = 58.0
	jorge.ai = {"markup": 1.55, "focus": ["frutas", "legumes", "verduras"], "suppliers": ["tonhao"], "aggressiveness": 0.35, "quality": "media", "budget_share": 0.6, "last_sold": {}, "markups": {}}
	_add_business(c, jorge)
	_open_ai_books(c, jorge, 70000)

	var fatima := Business.new()
	fatima.id = "emporio_fatima"
	fatima.name = "Empório da Fátima"
	fatima.owner_name = "Dona Fátima"
	fatima.color = Color("#8e44ad")
	fatima.reputation = 55.0
	fatima.ai = {"markup": 1.6, "focus": ["graos", "laticinios"], "suppliers": ["serra_azul", "tonhao"], "aggressiveness": 0.2, "quality": "alta", "budget_share": 0.6, "last_sold": {}, "markups": {}}
	_add_business(c, fatima)
	_open_ai_books(c, fatima, 60000)

	for p in profiles:
		c.loyalty[p.id] = {"seu_jorge": 0.1, "emporio_fatima": 0.05}
	QuestService.start(c)
	DayService.start_day(c)
	c.outbox.clear()
	return c


static func _add_business(c: Campaign, b: Business) -> void:
	b.opened_day = c.day()
	if not b.is_player() and b.ai.has("markup"):
		b.ai["markup"] = float(b.ai["markup"]) * float(c.cfg("ai_markup_mult", 1.0))
	c.businesses[b.id] = b
	c.business_order.append(b.id)


static func _open_ai_books(c: Campaign, b: Business, cash: int) -> void:
	b.ledger.post(c.now, "Capital inicial", [
		{"account": "caixa", "debit": cash},
		{"account": "capital", "credit": cash},
	], "abertura")


## Grupo Vértice entra na feira com capital alto, qualidade alta e preços agressivos.
static func add_vertice(c: Campaign) -> void:
	var v := Business.new()
	v.id = "vertice"
	v.name = "Hortifruti Vértice Express"
	v.owner_name = "Grupo Vértice (Augusto Valença)"
	v.color = Color("#1b1b2f")
	v.reputation = 50.0
	v.upgrades.append_array(["toldo", "balanca", "isopor"])
	v.ai = {"markup": 1.4, "focus": ["frutas", "legumes", "verduras", "laticinios"], "suppliers": ["raizes", "tonhao", "serra_azul"], "aggressiveness": 0.75, "quality": "alta", "budget_share": 0.35, "last_sold": {}, "markups": {}}
	_add_business(c, v)
	_open_ai_books(c, v, 600000)
	for pid in c.loyalty:
		(c.loyalty[pid] as Dictionary)["vertice"] = 0.0
	c.emit("BUSINESS_CREATED", {"business_id": v.id, "name": v.name})
	CompetitorAI.morning(c, v)
