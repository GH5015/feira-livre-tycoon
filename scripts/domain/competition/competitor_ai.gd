class_name CompetitorAI
extends RefCounted
## IA empresarial baseada em regras e avaliação econômica (TDD §19).
## Usa exatamente os mesmos serviços que o jogador (compra, venda, contabilidade).
## Não tem acesso a dados privados do jogador: só enxerga preços expostos na feira.
##
## ai = {markup, markups:{pid}, focus:[categorias], suppliers:[ids], aggressiveness, last_sold:{pid}, budget_share}


const FIRST_PASS_SHARE := 0.4   ## fração do estoque do fornecedor que a IA leva às 05:00 (GD-05)
const SECOND_PASS_MINUTE := 360 ## 06:00: a IA completa o pedido com o que sobrou


## 06:00: completa o pedido da madrugada com o que ainda houver no fornecedor (chega mais tarde).
static func second_pass(c: Campaign, b: Business) -> void:
	if not b.active or b.is_player() or not b.is_open:
		return
	var pending: Array = b.ai.get("pending_buy", [])
	b.ai["pending_buy"] = []
	if pending.is_empty():
		return
	var budget := int(b.cash() * float(b.ai.get("budget_share", 0.7)))
	var freight_paid: Dictionary = {}
	var bought := false
	for item in pending:
		var sid := str(item["supplier"])
		var s := c.get_supplier(sid)
		var pid := str(item["product_id"])
		if s == null or not s.sells(pid):
			continue
		var packs := mini(int(item["packs"]), int(s.items[pid]["stock"]))
		if packs <= 0:
			continue
		var q := PurchaseService.quote(c, b.id, sid, pid, packs)
		if not q["ok"] or int(q["total"]) + (0 if freight_paid.has(sid) else s.delivery_fee) > budget:
			continue
		var r := PurchaseService.buy(c, b.id, sid, pid, packs, "frete", not freight_paid.has(sid))
		if r["ok"]:
			budget -= int(r["total"]) + int(r["freight"])
			freight_paid[sid] = true
			bought = true
	if bought:
		reprice(c, b)
		_choose_display(c, b)


static func morning(c: Campaign, b: Business) -> void:
	if not b.active or b.is_player():
		return
	if not MarketCircuit.attends(c, b):
		b.is_open = false   # hoje está em outra feira do circuito
		return
	var focus: Array = b.ai.get("focus", [])
	var supplier_ids: Array = b.ai.get("suppliers", ["tonhao"])
	var last_sold: Dictionary = b.ai.get("last_sold", {})
	var budget := int(b.cash() * float(b.ai.get("budget_share", 0.7)))
	# 1. Gera ações possíveis: repor cada produto do foco
	var plans: Array = []
	for p in c.catalog.all():
		var pd: ProductDef = p
		if not focus.has(pd.category) and MarketEffects.vertice_cut(c, b, pd.id) <= 0.0:
			continue
		var sup := _best_supplier(c, b, pd, supplier_ids)
		if sup == null:
			continue
		var expected := float(last_sold.get(pd.id, pd.pack * 0.8 * pd.demand))
		var target := int(ceil(expected * 1.15))
		var have := b.inventory.total_qty(pd.id)
		var need := target - have
		if need <= pd.pack * 0.3:
			continue
		var packs := maxi(1, int(round(float(need) / pd.pack)))
		var q := PurchaseService.quote(c, b.id, sup.id, pd.id, packs)
		if not q["ok"]:
			continue
		# 2. Avalia benefício: margem esperada sobre a venda
		var markup := float((b.ai.get("markups", {}) as Dictionary).get(pd.id, b.ai.get("markup", 1.5)))
		var unit_cost := float(q["pack_price"]) / pd.pack
		var score: float = (unit_cost * markup - unit_cost) * minf(expected, float(pd.pack * packs)) * pd.demand
		plans.append({"product": pd, "supplier": sup.id, "packs": packs, "score": score, "total": q["total"]})
	plans.sort_custom(func(a: Dictionary, x: Dictionary) -> bool: return float(a["score"]) > float(x["score"]))
	# 3. Executa as melhores ações viáveis dentro do orçamento (um frete por fornecedor).
	# GD-05: às 05:00 cada concorrente leva no máximo FIRST_PASS_SHARE do que o fornecedor tem
	# de cada produto; o resto do pedido fica para as 06:00. Quem chega cedo à CEASA (o
	# jogador) ainda encontra mercadoria em dia de quebra de safra.
	var freight_paid: Dictionary = {}
	var pending: Array = []
	for plan in plans:
		var sid: String = plan["supplier"]
		var s := c.get_supplier(sid)
		var pid := (plan["product"] as ProductDef).id
		var freight := 0 if freight_paid.has(sid) else s.delivery_fee
		if int(plan["total"]) + freight > budget:
			continue
		var packs: int = plan["packs"]
		var cap := int(floor(int(s.items[pid]["stock"]) * FIRST_PASS_SHARE))
		var now_packs := mini(packs, maxi(cap, 0))
		if packs - now_packs > 0:
			pending.append({"supplier": sid, "product_id": pid, "packs": packs - now_packs})
		if now_packs <= 0:
			continue
		var r := PurchaseService.buy(c, b.id, sid, pid, now_packs, "frete", not freight_paid.has(sid))
		if r["ok"]:
			budget -= int(r["total"]) + int(r["freight"])
			freight_paid[sid] = true
	b.ai["pending_buy"] = pending
	reprice(c, b)
	_choose_display(c, b)
	b.xepa = false
	b.is_open = true


static func _best_supplier(c: Campaign, b: Business, p: ProductDef, ids: Array) -> Supplier:
	var best: Supplier = null
	var best_score := INF
	var prefer_quality := str(b.ai.get("quality", "media")) == "alta"
	for sid in ids:
		var s := c.get_supplier(sid)
		if s == null or not s.sells(p.id) or int(s.items[p.id]["stock"]) <= 0:
			continue
		var unit := float(s.pack_price(p, c.month(), b.id, c.day()))
		if prefer_quality:
			unit /= float(s.items[p.id]["quality"]) * 1.5
		if unit < best_score:
			best_score = unit
			best = s
	return best


## Precificação: custo médio × markup aprendido; reage aos preços visíveis dos concorrentes.
static func reprice(c: Campaign, b: Business) -> void:
	var markups: Dictionary = b.ai.get("markups", {})
	var aggr := float(b.ai.get("aggressiveness", 0.5))
	for pid in b.inventory.all_products():
		var cost := b.inventory.avg_cost(pid)
		if cost <= 0:
			continue
		var mk := float(markups.get(pid, b.ai.get("markup", 1.5)))
		var price := Money.round_to(int(cost * mk), 10)
		# Observa o menor preço público dos rivais
		var rival := _lowest_rival_price(c, b, pid)
		if rival > 0 and rival < price and c.rng.randf() < aggr:
			price = maxi(Money.round_to(int(cost * 1.15), 10), rival - 10)
		# REF-06: corte do Vértice nos produtos que o jogador domina (até o custo, não abaixo)
		var floor_mk := 1.08
		var depth := MarketEffects.vertice_cut(c, b, pid)
		if depth > 0.0:
			price = Money.round_to(int(price * (1.0 - depth)), 10)
			floor_mk = 1.0
		b.prices[pid] = maxi(price, Money.round_to(int(cost * floor_mk), 10))


static func _lowest_rival_price(c: Campaign, b: Business, pid: String) -> int:
	var low := 0
	for o in c.active_businesses():
		if o.id == b.id or not o.display.has(pid):
			continue
		var p := int(o.prices.get(pid, 0))
		if p > 0 and (low == 0 or p < low):
			low = p
	return low


static func _choose_display(c: Campaign, b: Business) -> void:
	var items: Array = []
	for pid in b.inventory.all_products():
		var p := c.catalog.get_product(pid)
		items.append({"id": pid, "score": p.demand * float(b.inventory.total_qty(pid))})
	items.sort_custom(func(a: Dictionary, x: Dictionary) -> bool: return float(a["score"]) > float(x["score"]))
	b.display.clear()
	for i in range(mini(b.effective_slots(), items.size())):
		b.display.append(items[i]["id"])


## Ajuste no meio do dia: ativa xepa quando há muito perecível sobrando perto do fim.
static func midday(c: Campaign, b: Business) -> void:
	if not b.active or b.is_player():
		return
	reprice(c, b)
	_choose_display(c, b)
	if c.minute_of_day() >= int(c.cfg("xepa_from", 720)):
		var perishable_left := 0
		var perishable_total := 0
		for pid in b.inventory.products_in("banca"):
			var p := c.catalog.get_product(pid)
			if p.perishability >= 0.5:
				perishable_left += b.inventory.qty(pid, "banca")
				perishable_total += int((b.day_stats.get("sold_units", {}) as Dictionary).get(pid, 0)) + b.inventory.qty(pid, "banca")
		if perishable_total > 0 and float(perishable_left) / perishable_total > 0.35:
			b.xepa = true


## Fechamento: aprende com o resultado do dia (histórico de decisões) e verifica solvência.
static func evening(c: Campaign, b: Business) -> void:
	if not b.active or b.is_player():
		return
	if not b.is_open:
		return   # dia noutra feira do circuito: nada a aprender aqui
	var sold: Dictionary = b.day_stats.get("sold_units", {})
	var last: Dictionary = b.ai.get("last_sold", {})
	var markups: Dictionary = b.ai.get("markups", {})
	for p in c.catalog.all():
		var pd: ProductDef = p
		if not (b.ai.get("focus", []) as Array).has(pd.category):
			continue
		var s := int(sold.get(pd.id, 0))
		var left := b.inventory.total_qty(pd.id)
		# média móvel da demanda observada
		last[pd.id] = lerpf(float(last.get(pd.id, s)), float(s), 0.5)
		var mk := float(markups.get(pd.id, b.ai.get("markup", 1.5)))
		if s > 0 and left == 0:
			# Esgotou: houve demanda não atendida. Compra mais amanhã e sobe um pouco a margem.
			last[pd.id] = minf(maxf(float(last[pd.id]), float(s) * 1.12), float(pd.pack) * float(b.ai.get("max_packs", 2.5)))
			mk += 0.03
		elif s + left > 0 and float(left) / float(s + left) > 0.5:
			mk -= 0.04
		markups[pd.id] = clampf(mk, 1.15, 2.2)
	b.ai["last_sold"] = last
	b.ai["markups"] = markups
	var history: Array = b.ai.get("history", [])
	history.append({"day": c.day(), "revenue": int(b.day_stats.get("revenue", 0)), "cash": b.cash()})
	if history.size() > 30:
		history = history.slice(history.size() - 30)
	b.ai["history"] = history
	_react_to_share(c, b, history)
	_invest(c, b, history)
	_ambition(c, b, history)
	# Falência: sem caixa nem estoque para continuar
	if b.cash() < 3000 and b.inventory.total_value() < 3000:
		b.active = false
		MarketEvents.radio(c, "%s fechou as portas por falência." % b.name)
		c.emit("BUSINESS_CLOSED", {"business_id": b.id, "name": b.name, "reason": "falência"})


## Reação competitiva: perdendo vendas por vários dias, a IA corta margens e fica mais agressiva;
## recuperando, volta aos poucos ao perfil original.
static func _react_to_share(c: Campaign, b: Business, history: Array) -> void:
	if history.size() < 4:
		return
	var recent := (int(history[-1]["revenue"]) + int(history[-2]["revenue"])) / 2
	var before := (int(history[-3]["revenue"]) + int(history[-4]["revenue"])) / 2
	var base_aggr := float(b.ai.get("base_aggressiveness", b.ai.get("aggressiveness", 0.5)))
	b.ai["base_aggressiveness"] = base_aggr
	var markups: Dictionary = b.ai.get("markups", {})
	if before > 0 and recent < before * 0.85:
		for pid in markups:
			markups[pid] = clampf(float(markups[pid]) - 0.06, 1.15, 2.2)
		b.ai["aggressiveness"] = minf(0.95, float(b.ai.get("aggressiveness", base_aggr)) + 0.15)
		if str(b.ai.get("mode", "")) != "guerra de preços":
			b.ai["war_since"] = c.day()   # REF-24: o HUD mostra há quantos dias dura
			c.emit("COMPETITOR_PRICE_WAR", {"business_id": b.id, "name": b.name})
		b.ai["mode"] = "guerra de preços"
	else:
		b.ai["aggressiveness"] = lerpf(float(b.ai.get("aggressiveness", base_aggr)), base_aggr, 0.3)
		if str(b.ai.get("mode", "")) == "guerra de preços":
			c.emit("COMPETITOR_TRUCE", {"business_id": b.id, "name": b.name, "days": c.day() - int(b.ai.get("war_since", c.day())) + 1})
		b.ai["mode"] = ""
		b.ai.erase("war_since")
	b.ai["markups"] = markups


## Investimento: com caixa sobrando (acima de uma reserva de giro), compra melhorias como o jogador.
const AI_UPGRADE_ORDER := ["toldo", "expositor", "balanca", "isopor"]


static func _invest(c: Campaign, b: Business, history: Array) -> void:
	var avg_rev := 0
	var n := mini(5, history.size())
	for i in range(n):
		avg_rev += int(history[history.size() - 1 - i]["revenue"])
	avg_rev = avg_rev / maxi(n, 1)
	var reserve := maxi(40000, avg_rev * 2)
	for uid in AI_UPGRADE_ORDER:
		if b.has_upgrade(uid):
			continue
		var r := BusinessService.buy_upgrade_if_affordable(c, b.id, uid, reserve)
		if r.get("ok", false):
			c.emit("COMPETITOR_UPGRADE", {"business_id": b.id, "name": b.name, "upgrade": r["name"]})
		return


## Ambição (GD-05): a cada 6 dias de feira, o dono revê a estratégia olhando faturamento e caixa,
## e muda de postura de forma visível — amplia o mix, aposta em qualidade, enxuga ou parte para
## o preço. Cada mudança vai para `ai.stance_log` e aparece para o jogador.
const CATEGORIES := ["frutas", "legumes", "verduras", "graos", "laticinios"]
const CATEGORY_NAMES := {"frutas": "frutas", "legumes": "legumes", "verduras": "verduras", "graos": "grãos", "laticinios": "laticínios"}


static func _ambition(c: Campaign, b: Business, history: Array) -> void:
	var reviewed := int(b.ai.get("reviewed_at", 0))
	if history.size() - reviewed < 6 or history.size() < 6:
		return
	b.ai["reviewed_at"] = history.size()
	var recent := 0
	var before := 0
	var n := mini(3, history.size() / 2)
	for i in range(n):
		recent += int(history[history.size() - 1 - i]["revenue"])
		before += int(history[history.size() - 1 - n - i]["revenue"])
	var avg_mk := 0.0
	var markups: Dictionary = b.ai.get("markups", {})
	for pid in markups:
		avg_mk += float(markups[pid])
	avg_mk = avg_mk / maxf(1.0, markups.size()) if not markups.is_empty() else float(b.ai.get("markup", 1.5))
	var focus: Array = (b.ai.get("focus", []) as Array).duplicate()
	var stance := ""
	var text := ""
	if b.cash() < 15000:
		stance = "enxugar"
		b.ai["budget_share"] = maxf(0.3, float(b.ai.get("budget_share", 0.6)) - 0.15)
		if focus.size() > 1:
			var dropped: String = focus.pop_back()
			text = "está sem caixa: cortou compras e largou %s" % CATEGORY_NAMES.get(dropped, dropped)
		else:
			text = "está sem caixa e cortou as compras"
	elif before > 0 and recent < before * 0.9 and avg_mk < 1.35:
		stance = "qualidade"
		b.ai["quality"] = "alta"
		for pid in markups:
			markups[pid] = clampf(float(markups[pid]) + 0.12, 1.15, 2.2)
		text = "cansou da guerra de preços: agora compra mercadoria de primeira e cobra mais"
	elif before > 0 and recent < before * 0.9:
		stance = "preço"
		for pid in markups:
			markups[pid] = clampf(float(markups[pid]) - 0.1, 1.15, 2.2)
		b.ai["aggressiveness"] = minf(0.95, float(b.ai.get("aggressiveness", 0.5)) + 0.1)
		text = "perdeu freguesia e decidiu brigar no preço"
	elif b.cash() > 120000 and recent >= before:
		var options: Array = []
		for cat in CATEGORIES:
			if not focus.has(cat):
				options.append(cat)
		if options.is_empty():
			return
		stance = "expansão"
		var cat: String = options[c.stream("ia_" + b.id).randi() % options.size()]
		focus.append(cat)
		b.ai["budget_share"] = minf(0.85, float(b.ai.get("budget_share", 0.6)) + 0.1)
		b.ai["max_packs"] = float(b.ai.get("max_packs", 2.5)) + 0.5
		text = "está com dinheiro sobrando e passou a vender %s" % CATEGORY_NAMES.get(cat, cat)
	else:
		return
	b.ai["focus"] = focus
	b.ai["markups"] = markups
	if str(b.ai.get("stance", "")) == stance and stance != "expansão":
		return
	b.ai["stance"] = stance
	var log: Array = b.ai.get("stance_log", [])
	log.append({"day": c.day(), "stance": stance, "text": text})
	b.ai["stance_log"] = log.slice(maxi(0, log.size() - 10))
	c.emit("COMPETITOR_STRATEGY", {"business_id": b.id, "name": b.name, "stance": stance, "text": text})
