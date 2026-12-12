class_name DayService
extends RefCounted
## Ciclos de simulação (TDD §6.3): minuto a minuto, abertura e fechamento diário.

const LEDGER_DETAIL_DAYS := 7   ## dias com lançamentos detalhados no razão (o resto vira total diário)
const WEATHERS := [
	{"id": "sol", "name": "Ensolarado", "customer_mult": 1.0, "decay_mult": 1.0, "w": 5.0},
	{"id": "nublado", "name": "Nublado", "customer_mult": 0.92, "decay_mult": 0.9, "w": 3.0},
	{"id": "calor", "name": "Calorão", "customer_mult": 1.05, "decay_mult": 1.4, "w": 2.0},
	{"id": "chuva", "name": "Chuva forte", "customer_mult": 0.65, "decay_mult": 1.1, "w": 1.5},
]


## Processamento por minuto simulado.
static func on_minute(c: Campaign) -> void:
	var m := c.minute_of_day()
	for b in c.active_businesses():
		var arrived := b.inventory.arrive(c.now)
		if not arrived.is_empty():
			if b.is_player():
				var names: Array = []
				for l in arrived:
					names.append("%d %s" % [l.qty, c.catalog.get_product(l.product_id).name])
				c.emit("DELIVERY_ARRIVED", {"business_id": b.id, "text": ", ".join(names)})
			c.emit("STOCK_UPDATED", {"business_id": b.id})
	if c.now % 10 == 0:
		process_expiry(c)
	if m == int(c.cfg("feira_open", 420)):
		c.emit("FEIRA_OPENED", {})
	if m == int(c.cfg("xepa_from", 720)):
		c.emit("XEPA_STARTED", {})
	if m == int(c.cfg("feira_close", 780)):
		c.emit("FEIRA_CLOSED", {})
	if m == 600 or m == int(c.cfg("xepa_from", 720)) + 5:
		for b in c.active_businesses():
			CompetitorAI.midday(c, b)
	_story_triggers(c, m)


static func _story_triggers(c: Campaign, m: int) -> void:
	if c.day() == int(c.cfg("augusto_visit_day", 3)) and m == 500 and not c.flags.has("augusto_choice"):
		c.emit("STORY", {"id": "augusto_offer"})
	if c.flags.get("augusto_choice", "") == "recusou" and not c.businesses.has("vertice") and c.day() >= int(c.cfg("vertice_arrival_day", 5)) and m >= 300:
		CampaignFactory.add_vertice(c)
		c.emit("STORY", {"id": "vertice_opens"})


static func process_expiry(c: Campaign) -> void:
	for b in c.active_businesses():
		var losses := b.inventory.expire(c.now)
		for loss in losses:
			var cost: int = loss["cost"]
			if cost > 0:
				b.ledger.post(c.now, "Perda por vencimento: %d %s" % [loss["qty"], c.catalog.get_product(loss["product_id"]).name], [
					{"account": "perdas", "debit": cost},
					{"account": "estoque", "credit": cost},
				], "perda")
			c.emit("PRODUCT_EXPIRED", {"business_id": b.id, "product_id": loss["product_id"], "qty": loss["qty"], "cost": cost})
		if not losses.is_empty():
			c.emit("STOCK_UPDATED", {"business_id": b.id})


## Abertura do dia (05:00).
static func start_day(c: Campaign) -> void:
	_roll_weather(c)
	_roll_economic_events(c)
	for id in c.employees:
		var e: Employee = c.employees[id]
		if e.is_hired():
			e.present_today = c.rng.randf() >= e.absence_chance()
	for b in c.active_businesses():
		b.reset_day_stats()
		b.attraction_until = -1
		if b.is_player():
			b.xepa = false
	c.player["energy"] = 100.0
	for b in c.active_businesses():
		CompetitorAI.morning(c, b)
	c.emit("DAY_STARTED", {"day": c.day(), "weather": c.weather.duplicate()})
	for id in c.employees:
		var e: Employee = c.employees[id]
		if e.is_hired() and e.employer_id == c.player_business_id and not e.present_today:
			c.emit("EMPLOYEE_ABSENT", {"name": e.name})


static func _roll_weather(c: Campaign) -> void:
	var total := 0.0
	for w in WEATHERS:
		total += float(w["w"])
	var r := c.rng.randf() * total
	for w in WEATHERS:
		r -= float(w["w"])
		if r <= 0.0:
			c.weather = (w as Dictionary).duplicate()
			c.weather.erase("w")
			return


## Eventos econômicos regionais coerentes: quebra de safra reduz oferta e encarece o atacado.
static func _roll_economic_events(c: Campaign) -> void:
	var still: Array = []
	for ev in c.economic_events:
		if int(ev["until_day"]) >= c.day():
			still.append(ev)
		else:
			for sid in c.suppliers:
				var s: Supplier = c.suppliers[sid]
				if s.sells(ev["product_id"]):
					s.items[ev["product_id"]]["event_mult"] = 1.0
			c.emit("ECONOMIC_EVENT_ENDED", ev)
	c.economic_events = still
	if c.day() >= 4 and c.economic_events.is_empty() and c.rng.randf() < 0.18:
		var options := ["tomate", "alface", "banana", "cebola", "batata", "laranja"]
		var pid: String = options[c.rng.randi_range(0, options.size() - 1)]
		var ev := {"id": "quebra_safra", "name": "Quebra de safra: %s" % c.catalog.get_product(pid).name, "product_id": pid, "until_day": c.day() + 2}
		for sid in c.suppliers:
			var s: Supplier = c.suppliers[sid]
			if s.sells(pid):
				s.items[pid]["event_mult"] = 1.45
				s.items[pid]["stock"] = maxi(1, int(s.items[pid]["stock"] * 0.5))
		c.economic_events.append(ev)
		c.emit("ECONOMIC_EVENT_STARTED", ev)


## Fechamento diário: consolida resultados, paga despesas e avança para o dia seguinte.
static func close_day(c: Campaign) -> Dictionary:
	var day := c.day()
	var day_start := Clock.day_start(day)
	var pb := c.player_business()
	# Despesas diárias de todas as empresas
	for b in c.active_businesses():
		_pay_salaries(c, b)
		var fee := int(c.cfg("market_fee_per_day", 1500))
		var charge := mini(fee, maxi(b.cash(), 0))
		if charge > 0:
			b.ledger.post(c.now, "Taxa de ocupação da feira (prefeitura)", [
				{"account": "taxas", "debit": charge},
				{"account": "caixa", "credit": charge},
			], "taxa")
		if charge < fee:
			b.reputation = clampf(b.reputation - 2.0, 0.0, 100.0)
	# Participação de mercado (vendas efetivas)
	var shares := c.market_share_today()
	var sales: Dictionary = {}
	var total := 0
	for b in c.active_businesses():
		sales[b.id] = int(b.day_stats.get("revenue", 0))
		total += int(b.day_stats.get("revenue", 0))
	c.market_history.append({"day": day, "sales": sales, "total": total})
	var my_share := float(shares.get(pb.id, 0.0))
	if total > 0:
		c.flags["best_share"] = maxf(float(c.flags.get("best_share", 0.0)), my_share)
		# GD-04: a meta do capítulo só conta dias fechados com a missão ativa e dentro do prazo
		if QuestService.is_active(c, "q_share") and day <= int(c.cfg("debt_due_day", 20)):
			c.flags["goal_share"] = maxf(float(c.flags.get("goal_share", 0.0)), my_share)
	c.emit("MARKET_SHARE_UPDATED", {"shares": shares, "total": total})
	_vertice_pressure(c, shares, my_share)
	# Relatório do jogador, derivado do razão contábil
	var dre := pb.ledger.income_statement(day_start, c.now + 1)
	var report := {
		"day": day,
		"date": c.date_label(),
		"dre": dre,
		"balance": pb.ledger.balance_sheet(),
		"served": int(pb.day_stats.get("served", 0)),
		"lost": int(pb.day_stats.get("lost", 0)),
		"sales": int(pb.day_stats.get("sales", 0)),
		"sold_units": (pb.day_stats.get("sold_units", {}) as Dictionary).duplicate(),
		"share": my_share,
		"shares": shares,
		"feira_total": total,
		"reputation": pb.reputation,
		"weather": c.weather.get("name", ""),
	}
	# IA aprende e fornecedores repõem; reputação tende lentamente à média (memória do bairro)
	for b in c.active_businesses():
		CompetitorAI.evening(c, b)
		b.reputation = lerpf(b.reputation, 50.0, 0.08)
	for sid in c.suppliers:
		(c.suppliers[sid] as Supplier).daily_restock(c.catalog, c.month(), c.rng)
	c.flags["days_closed"] = int(c.flags.get("days_closed", 0)) + 1
	# Fechamento contábil: lançamentos detalhados só dos últimos dias (os totais diários ficam).
	var keep_from := Clock.day_start(day - LEDGER_DETAIL_DAYS + 1)
	for id in c.businesses:
		(c.businesses[id] as Business).ledger.compact(keep_from)
	c.emit("DAY_ENDED", report)
	# Fim do prazo do Capítulo 1 (GD-04): toda combinação das duas metas tem desfecho.
	QuestService.check(c)
	QuestService.resolve_deadline(c, day)
	# Avança para 05:00 do dia seguinte
	c.now = Clock.day_start(day + 1) + int(c.cfg("start_day_minute", 300))
	start_day(c)
	return report


## O Vértice desiste da feira quando a banca do jogador domina por 3 dias seguidos.
static func _vertice_pressure(c: Campaign, shares: Dictionary, my_share: float) -> void:
	var v := c.get_business("vertice")
	if v == null or not v.active:
		return
	var streak := int(c.flags.get("vertice_streak", 0))
	if my_share >= 0.35 and my_share > float(shares.get("vertice", 0.0)):
		streak += 1
	else:
		streak = 0
	c.flags["vertice_streak"] = streak
	if streak >= 3:
		v.active = false
		c.flags["vertice_defeated"] = true
		c.emit("BUSINESS_CLOSED", {"business_id": v.id, "name": v.name, "reason": "o Grupo Vértice desistiu da Vila Esperança"})
		c.emit("STORY", {"id": "vertice_leaves"})


static func _pay_salaries(c: Campaign, b: Business) -> void:
	for e in c.hired_by(b.id):
		if not e.present_today:
			continue
		if b.cash() >= e.salary:
			b.ledger.post(c.now, "Diária — %s" % e.name, [
				{"account": "salarios", "debit": e.salary},
				{"account": "caixa", "credit": e.salary},
			], "salario")
			e.days_worked += 1
			e.satisfaction = clampf(e.satisfaction + 0.02, 0.0, 1.0)
		else:
			e.satisfaction = clampf(e.satisfaction - 0.25, 0.0, 1.0)
			if e.satisfaction < 0.3:
				e.employer_id = ""
				c.emit("EMPLOYEE_DISMISSED", {"business_id": b.id, "employee_id": e.id, "name": e.name, "reason": "pediu as contas por falta de pagamento"})
