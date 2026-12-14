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
	if m == CompetitorAI.SECOND_PASS_MINUTE:
		for b in c.active_businesses():
			CompetitorAI.second_pass(c, b)
	if m == 600 or m == int(c.cfg("xepa_from", 720)) + 5:
		for b in c.active_businesses():
			CompetitorAI.midday(c, b)
	_story_triggers(c, m)


static func _story_triggers(c: Campaign, m: int) -> void:
	if c.day() == int(c.cfg("augusto_visit_day", 3)) and m == 500 and not c.flags.has("augusto_choice"):
		c.emit("STORY", {"id": "augusto_offer"})
	if c.flags.get("augusto_choice", "") == "recusou" and not c.businesses.has("vertice") and c.day() >= int(c.cfg("vertice_arrival_day", 5)) and m >= 300:
		CampaignFactory.add_vertice(c)
		MarketEvents.radio(c, "Abriu na Vila Esperança o Hortifruti Vértice Express, do Grupo Vértice.")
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
	MarketEvents.start_day(c)     # REF-05
	StaffService.weekly(c)
	_vertice_return(c)
	StaffService.poach_check(c)   # REF-24
	for b in c.active_businesses():
		ExpansionService.deliver_contracts(c, b)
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
			c.emit("ECONOMIC_EVENT_ENDED", ev)
	var ended: Array = []
	for ev in c.economic_events:
		if not still.has(ev):
			ended.append(ev)
	c.economic_events = still
	for ev in ended:   # REF-05: uma compra grande ainda ativa segura o preço daquele fornecedor
		for sid in c.suppliers:
			if (c.suppliers[sid] as Supplier).sells(ev["product_id"]):
				MarketEvents.recompute_supplier(c, sid, ev["product_id"])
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
	StaffService.poach_expire(c)   # REF-24: proposta do Vértice sem resposta
	ReputationAxes.fold(pb)          # REF-01: eixos da reputação do dia
	# Despesas diárias de todas as empresas
	for b in c.active_businesses():
		ExpansionService.run_branch_day(c, b)
		ExpansionService.branch_costs(c, b)
		BusinessService.remember_prices(c, b)
		FinanceService.settle_payables(c, b)
		_pay_salaries(c, b)
		if b.is_open:   # quem não veio à feira de hoje não paga taxa
			var fee := int(MarketCircuit.today(c).get("fee", c.cfg("market_fee_per_day", 1500)))
			var r := FinanceService.charge(c, b, fee, "taxas", "Taxa de ocupação da feira (%s)" % MarketCircuit.today(c).get("name", "prefeitura"), "taxa")
			if int(r["deferred"]) > 0:
				b.reputation = clampf(b.reputation - 2.0, 0.0, 100.0)
		# Custos financeiros e patrimoniais do dia (ECO-05)
		FinanceService.accrue_interest(c, b)
		CreditService.collect(c, b)
		CreditService.micro_day(c, b)
		CreditService.savings_day(c, b)
		FinanceService.depreciate(c, b)
		FinanceService.installment(c, b, day)
	# Participação de mercado (vendas efetivas)
	var shares := c.market_share_today()
	var sales: Dictionary = {}
	var total := 0
	for b in c.active_businesses():
		sales[b.id] = int(b.day_stats.get("revenue", 0))
		total += int(b.day_stats.get("revenue", 0))
	c.market_history.append({"day": day, "sales": sales, "total": total})
	var my_share := float(shares.get(pb.id, 0.0))
	# GD-11: feiras do circuito em que o jogador já vendeu
	if int(pb.day_stats.get("revenue", 0)) > 0:
		var ms: Dictionary = c.flags.get("markets_sold", {})
		ms[str(MarketCircuit.today(c).get("id", ""))] = true
		c.flags["markets_sold"] = ms
	if total > 0:
		c.flags["best_share"] = maxf(float(c.flags.get("best_share", 0.0)), my_share)
		# GD-04: a meta do capítulo só conta dias fechados com a missão ativa e dentro do prazo
		if QuestService.is_active(c, "q_share") and day <= int(c.cfg("debt_due_day", 20)):
			c.flags["goal_share"] = maxf(float(c.flags.get("goal_share", 0.0)), my_share)
	c.emit("MARKET_SHARE_UPDATED", {"shares": shares, "total": total})
	_vertice_pressure(c, shares, my_share)
	VerticeDefense.close_day(c)   # REF-06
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
		"sold_revenue": (pb.day_stats.get("sold_revenue", {}) as Dictionary).duplicate(),
		"missed": (pb.day_stats.get("missed", {}) as Dictionary).duplicate(true),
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
	MarketEvents.close_day(c)   # REF-05: gatilhos antes da reposição (compra grande deixa escasso)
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


const VERTICE_TACTICS := [
	{"name": "Vértice Popular", "markup": 1.25, "focus": ["legumes", "frutas", "graos"], "quality": "media", "aggressiveness": 0.9,
		"text": "voltou como \"Vértice Popular\": preço lá embaixo e volume"},
	{"name": "Vértice Gourmet", "markup": 1.8, "focus": ["verduras", "frutas", "laticinios"], "quality": "alta", "aggressiveness": 0.4,
		"text": "voltou como \"Vértice Gourmet\": orgânico, embalagem bonita e preço alto"},
]


## Volta do Vértice com a próxima tática da lista, capital novo e reputação zerada na metade.
static func _vertice_return(c: Campaign) -> void:
	var v := c.get_business("vertice")
	var due := int(c.flags.get("vertice_return_day", -1))
	if v == null or v.active or due < 0 or c.day() < due:
		return
	var n := int(c.flags.get("vertice_returns", 0))
	var t: Dictionary = VERTICE_TACTICS[n]
	c.flags["vertice_returns"] = n + 1
	c.flags.erase("vertice_return_day")
	v.active = true
	v.is_open = true
	v.name = "Hortifruti %s" % t["name"]
	v.reputation = 45.0
	v.ai["markup"] = t["markup"]
	v.ai["markups"] = {}
	v.ai["focus"] = (t["focus"] as Array).duplicate()
	v.ai["quality"] = t["quality"]
	v.ai["aggressiveness"] = t["aggressiveness"]
	v.ai["base_aggressiveness"] = t["aggressiveness"]
	v.ai["history"] = []
	v.ai["reviewed_at"] = 0
	v.ai["stance"] = "retorno"
	var log: Array = v.ai.get("stance_log", [])
	log.append({"day": c.day(), "stance": "retorno", "text": t["text"]})
	v.ai["stance_log"] = log
	v.ledger.post(c.now, "Novo aporte do Grupo Vértice", [
		{"account": "caixa", "debit": 400000},
		{"account": "capital", "credit": 400000},
	], "abertura")
	MarketEvents.radio(c, "O Grupo Vértice voltou à Vila Esperança como %s." % v.name)
	c.emit("COMPETITOR_STRATEGY", {"business_id": v.id, "name": "Grupo Vértice", "stance": "retorno", "text": t["text"]})
	c.emit("STORY", {"id": "vertice_returns", "tactic": t["name"]})


## REF-06: o Vértice desiste por faixa de vitória. Cada dia vendendo mais que ele vale 1 ponto
## com 35% da feira e 2 pontos com 45%; um dia fraco tira 1 ponto e abaixo de 25% zera.
## Desiste ao juntar `vertice_quit_points` (3 no Normal, 4 no Difícil).
static func _vertice_pressure(c: Campaign, shares: Dictionary, my_share: float) -> void:
	var v := c.get_business("vertice")
	if v == null or not v.active:
		return
	var streak := int(c.flags.get("vertice_streak", 0))
	var pts := VerticeDefense.pressure_points(my_share, float(shares.get("vertice", 0.0)))
	if pts > 0:
		streak += pts
	elif my_share < 0.25:
		streak = 0
	else:
		streak = maxi(0, streak - 1)
	c.flags["vertice_streak"] = streak
	if streak >= int(c.cfg("vertice_quit_points", 3)):
		VerticeDefense.note(c, "desistencia")
		MarketEvents.radio(c, "O Grupo Vértice fechou a banca da Vila Esperança.")
		v.active = false
		c.flags["vertice_defeated"] = true
		c.flags["vertice_defeats"] = int(c.flags.get("vertice_defeats", 0)) + 1
		c.flags["vertice_streak"] = 0
		# GD-05: o Vértice não desiste de vez — volta com outra tática depois de um tempo.
		if int(c.flags.get("vertice_returns", 0)) < VERTICE_TACTICS.size():
			c.flags["vertice_return_day"] = c.day() + int(c.cfg("vertice_return_after", 21))
		c.emit("BUSINESS_CLOSED", {"business_id": v.id, "name": v.name, "reason": "o Grupo Vértice desistiu da Vila Esperança"})
		c.emit("STORY", {"id": "vertice_leaves"})


static func _pay_salaries(c: Campaign, b: Business) -> void:
	for e in c.hired_by(b.id):
		if not e.present_today:
			continue
		# A diária é sempre devida (ECO-04): sem caixa, vira conta a pagar com multa.
		var r := FinanceService.charge(c, b, e.salary, "salarios", "Diária — %s" % e.name, "salario")
		e.days_worked += 1
		if int(r["deferred"]) <= 0:
			e.satisfaction = clampf(e.satisfaction + 0.02, 0.0, 1.0)
		else:
			e.satisfaction = clampf(e.satisfaction - 0.25, 0.0, 1.0)
			if e.satisfaction < 0.3:
				e.employer_id = ""
				e.assignment = ""
				c.emit("EMPLOYEE_DISMISSED", {"business_id": b.id, "employee_id": e.id, "name": e.name, "reason": "pediu as contas por falta de pagamento"})
