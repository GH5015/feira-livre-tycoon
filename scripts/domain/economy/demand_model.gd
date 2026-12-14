class_name DemandModel
extends RefCounted
## Modelo de demanda e decisão de compra dos consumidores (TDD §13).
## Funções puras sobre o estado da campanha — usadas tanto pelos clientes visíveis
## quanto pela simulação agregada.


## Fluxo relativo de clientes por horário: pico às 8h–10h e um repique na hora da xepa.
static func flow_factor(minute: int, open_at: int, close_at: int) -> float:
	if minute < open_at or minute >= close_at - 10:
		return 0.0
	var h := float(minute - open_at) / float(close_at - open_at)
	return 0.45 + 1.0 * exp(-pow((h - 0.3) / 0.22, 2.0)) + 0.45 * exp(-pow((h - 0.9) / 0.07, 2.0))


## Dinheiro que o freguês ainda pode gastar nesta ida à feira (centavos).
static func budget_left(shopper: Dictionary) -> int:
	return int(shopper.get("budget", 0)) - int(shopper.get("spent", 0))


static func loyalty_of(c: Campaign, profile_id: String, business_id: String) -> float:
	var l: Dictionary = c.loyalty.get(profile_id, {})
	return float(l.get(business_id, 0.0))


## Disposição a pagar (centavos, float) por uma unidade de uma oferta.
static func willingness_to_pay(shopper: Dictionary, ref_price: int, quality: float, reputation: float, loyalty: float) -> float:
	return float(wtp_parts(shopper, ref_price, quality, reputation, loyalty)["full"])


## REF-02: a disposição a pagar em etapas — neutra (só o perfil), com a qualidade do lote e
## com a reputação e a fidelidade. `full` é o valor que a decisão usa.
static func wtp_parts(shopper: Dictionary, ref_price: int, quality: float, reputation: float, loyalty: float) -> Dictionary:
	var sens: float = shopper["sens"]
	var qd: float = shopper["qd"]
	var qf := 0.7 + 0.6 * quality
	var w := float(ref_price) * (1.0 + (1.0 - sens) * 0.55)
	var neutral := w
	w *= lerpf(1.0, qf, qd)
	var with_quality := w
	w *= 1.0 + (reputation - 50.0) / 300.0 + loyalty * 0.12
	return {"neutral": neutral, "quality": with_quality, "full": w}


## REF-02: termos somados à utilidade além do preço (fidelidade, pregão, toldo, rádio, fila).
static func utility_bonus(c: Campaign, b: Business, loyalty: float, queue_len: int) -> float:
	var u := loyalty * 0.3
	if b.attraction_until > c.now:
		u += 0.2 if not b.has_upgrade("megafone") else 0.3
	if b.has_upgrade("toldo"):
		u += 0.1
	# ECO-07: quem ouviu o anúncio na rádio procura a banca anunciada (não só traz gente à feira).
	if b.is_player() and ExpansionService.ad_active(c, b):
		u += float(ExpansionService.ADS["radio"]["pull"])
	u -= queue_len * 0.04
	return u


## REF-02: "por que compraram" — a utilidade de uma oferta para um freguês, sem o ruído
## individual, em três parcelas que somam o total: preço, qualidade e freguesia.
## Usa as mesmas funções da decisão (`wtp_parts`, `utility_bonus`). {} sem oferta.
static func utility_parts(c: Campaign, shopper: Dictionary, b: Business, product_id: String, queue_len: int = 0) -> Dictionary:
	var offer := b.offer_for(product_id, c.now, c.xepa_discount())
	if offer.is_empty():
		return {}
	var ref := _ref_price(c, product_id)
	var price: int = offer["price"]
	var loyalty := loyalty_of(c, shopper["profile_id"], b.id)
	var w := wtp_parts(shopper, ref, float(offer["quality"]), b.reputation, loyalty)
	var wtp: float = w["full"]
	var capped := wtp
	if bool(shopper.get("xepa_hunter", false)) and price > ref * 0.8:
		capped = minf(wtp, ref * 0.8)
	var r := float(maxi(ref, 1))
	var preco := (float(w["neutral"]) - float(price)) / r + (capped - wtp) / r
	var qualidade := (float(w["quality"]) - float(w["neutral"])) / r
	var freguesia := (wtp - float(w["quality"])) / r + utility_bonus(c, b, loyalty, queue_len)
	return {"preco": preco, "qualidade": qualidade, "freguesia": freguesia, "total": preco + qualidade + freguesia,
		"price": price, "quality": float(offer["quality"]), "wtp": capped}


## Freguês "típico" de um perfil: sensibilidade e exigência médias, sem ruído nem limite de dinheiro.
static func typical_shopper(profile: CustomerProfile) -> Dictionary:
	return {"profile_id": profile.id, "name": profile.name, "sens": profile.price_sensitivity, "qd": profile.quality_demand,
		"budget": 1 << 30, "spent": 0, "xepa_hunter": false, "noise": 0.0, "qty_mult": profile.qty_mult}


## Avalia uma oferta de uma banca para um item da lista do cliente.
## Retorna {ok, utility, wtp, price, quality, qty, haggle_price}.
## `rng`: o do próprio freguês (determinístico); sem ele, o da campanha.
## Preço de referência do freguês; a saturação (REF-05) baixa a expectativa.
static func _ref_price(c: Campaign, product_id: String) -> int:
	var ref := c.reference_price(product_id)
	var m := MarketEffects.ref_mult(c, product_id)
	return ref if m == 1.0 else int(round(ref * m))


static func evaluate(c: Campaign, shopper: Dictionary, b: Business, product_id: String, queue_len: int = 0, rng: RandomNumberGenerator = null) -> Dictionary:
	var offer := b.offer_for(product_id, c.now, c.xepa_discount())
	if offer.is_empty():
		return {"ok": false, "reason": "sem oferta"}
	var p := c.catalog.get_product(product_id)
	var ref := _ref_price(c, product_id)
	var quality: float = offer["quality"]
	var price: int = offer["price"]
	# Quem não tem dinheiro nem para uma unidade não considera a oferta (evita voltar à banca em loop).
	if price > budget_left(shopper):
		return {"ok": false, "reason": "sem orçamento", "price": price, "quality": quality}
	var qd: float = shopper["qd"]
	# Exigência mínima de qualidade
	if quality < qd * 0.62:
		return {"ok": false, "reason": "qualidade baixa", "price": price, "quality": quality}
	var loyalty := loyalty_of(c, shopper["profile_id"], b.id)
	var wtp := willingness_to_pay(shopper, ref, quality, b.reputation, loyalty)
	# Caçador de xepa só compra muito barato
	if bool(shopper.get("xepa_hunter", false)) and price > ref * 0.8:
		wtp = minf(wtp, ref * 0.8)
	var utility := (wtp - float(price)) / float(maxi(ref, 1))
	utility += utility_bonus(c, b, loyalty, queue_len)
	utility += float(shopper.get("noise", 0.0))
	# ECO-03: aceitar o preço é uma probabilidade que cai suavemente em volta da disposição
	# a pagar (sem "precipício"): ~77% a 85% do wtp, 56% no wtp, ~34% a 115%, ~18% a 130%.
	var r := rng if rng else c.rng
	var p_buy := buy_probability(float(price) / maxf(wtp, 1.0))
	var ok := r.randf() < p_buy
	var ratio := wtp / float(maxi(price, 1))
	var base_qty := float(shopper.get("qty_mult", 1.0)) * (1.0 + r.randf() * 0.8)
	var qty := int(round(base_qty * clampf(pow(ratio, p.elasticity), 0.5, 1.8)))
	qty = clampi(qty, 1, offer["qty"])
	var haggle_price := -1
	if not ok and float(price) <= wtp * 1.35:
		haggle_price = maxi(10, int(floor(wtp / 10.0)) * 10)
	return {"ok": ok, "utility": utility, "wtp": wtp, "price": price, "quality": quality, "qty": qty, "haggle_price": haggle_price, "ref": ref, "p_buy": p_buy}


const BUY_SPREAD := 0.17   ## largura da transição "compro / não compro" em volta do wtp
const BUY_CENTER := 1.04   ## razão preço/wtp em que metade dos fregueses ainda compra


## Chance de aceitar o preço da plaquinha, pela razão preço / disposição a pagar.
static func buy_probability(price_ratio: float) -> float:
	return 1.0 / (1.0 + exp((price_ratio - BUY_CENTER) / BUY_SPREAD))


## Fregueses que chegam à feira neste minuto (valor esperado; a parte fracionária é sorteada).
static func spawn_rate(c: Campaign) -> float:
	var m := c.minute_of_day()
	var rate := float(c.cfg("customer_spawn_per_minute", 0.55))
	rate *= flow_factor(m, int(c.cfg("feira_open", 420)), int(c.cfg("feira_close", 780)))
	rate *= float(c.weather.get("customer_mult", 1.0))
	rate *= float(MarketCircuit.today(c).get("crowd", 1.0))
	var avg_rep := 0.0
	var bs: Array[Business] = []
	for ab in c.active_businesses():
		if ab.is_open:
			bs.append(ab)
	for b in bs:
		avg_rep += b.reputation
	avg_rep /= maxf(1.0, bs.size())
	rate *= 0.75 + avg_rep / 200.0
	rate *= 1.0 + 0.12 * (bs.size() - 3)  # mais bancas atraem mais gente para a feira
	if c.player_business().attraction_until > c.now:
		rate *= 1.25
	if ExpansionService.ad_active(c, c.player_business()):
		rate *= 1.0 + float(ExpansionService.ADS["radio"]["crowd"])
	return rate


## Escolhe a melhor banca para um produto. Retorna {} se nenhuma for aceitável.
static func best_stall(c: Campaign, shopper: Dictionary, product_id: String, queue_lengths: Dictionary = {}) -> Dictionary:
	var best: Dictionary = {}
	for b in c.active_businesses():
		var ev := evaluate(c, shopper, b, product_id, int(queue_lengths.get(b.id, 0)))
		if ev.is_empty() or not ev.has("utility"):
			continue
		# Ofertas negociáveis contam como candidatas, com utilidade reduzida
		if not ev["ok"] and int(ev["haggle_price"]) < 0:
			continue
		var u: float = ev["utility"] - (0.0 if ev["ok"] else 0.15)
		if best.is_empty() or u > float(best["utility"]):
			best = ev.duplicate()
			best["utility"] = u
			best["business_id"] = b.id
	return best


## Gera a lista de compras de um indivíduo a partir do perfil.
static func make_shopper(c: Campaign, profile: CustomerProfile, rng: RandomNumberGenerator) -> Dictionary:
	var n := rng.randi_range(profile.items_min, profile.items_max)
	var candidates: Array = []
	var weights: Array = []
	for p in c.catalog.all():
		var pd: ProductDef = p
		var w := float(profile.prefs.get(pd.category, 0.05)) * pd.demand
		if profile.favorites.has(pd.id):
			w *= 2.5
		if c.weather.get("id", "") == "calor" and pd.category == "frutas":
			w *= 1.4
		w *= MarketEffects.demand_mult(c, pd.id)   # REF-05: procura reprimida
		candidates.append(pd.id)
		weights.append(w)
	var shopping_list: Array[String] = []
	for i in range(n):
		var total := 0.0
		for w in weights:
			total += float(w)
		if total <= 0.0:
			break
		var r := rng.randf() * total
		for j in range(candidates.size()):
			r -= float(weights[j])
			if r <= 0.0:
				shopping_list.append(candidates[j])
				weights[j] = 0.0
				break
	return {
		"profile_id": profile.id,
		"name": profile.name,
		"archetype": profile.archetype,
		"sens": clampf(profile.price_sensitivity + rng.randf_range(-0.1, 0.1), 0.0, 1.0),
		"qd": clampf(profile.quality_demand + rng.randf_range(-0.1, 0.1), 0.0, 1.0),
		"budget": rng.randi_range(profile.budget_min, profile.budget_max),
		"spent": 0,
		"list": shopping_list,
		"done": [],
		"qty_mult": profile.qty_mult,
		"haggle_chance": profile.haggle_chance,
		"xepa_hunter": profile.xepa_hunter,
		"noise": rng.randf_range(-0.06, 0.06),
	}


## Sorteia um perfil considerando horário e clima.
static func pick_profile(c: Campaign, rng: RandomNumberGenerator) -> CustomerProfile:
	var m := c.minute_of_day()
	var total := 0.0
	var ws: Array = []
	for p in c.profiles:
		var w := p.weight * MarketCircuit.profile_mult(c, p.id)
		if m < p.hour_from or m > p.hour_to:
			w *= 0.08
		total += w
		ws.append(w)
	var r := rng.randf() * total
	for i in range(c.profiles.size()):
		r -= float(ws[i])
		if r <= 0.0:
			return c.profiles[i]
	return c.profiles[0]
