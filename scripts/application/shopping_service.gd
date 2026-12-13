class_name ShoppingService
extends RefCounted
## Conclusão de compras de um cliente numa banca: aplica a venda, atualiza satisfação,
## reputação e fidelidade (TDD §11.2). Usado por clientes visíveis e pela simulação agregada.


## Compra um item já avaliado. `haggled` indica que o preço foi negociado.
static func purchase(c: Campaign, shopper: Dictionary, business_id: String, product_id: String, qty: int, price: int, ev: Dictionary, haggled: bool, wait_minutes: float) -> Dictionary:
	var budget_left: int = int(shopper["budget"]) - int(shopper["spent"])
	var affordable: int = budget_left / maxi(price, 1)
	var credit := 0
	if affordable < qty:
		# GD-03: banca que vende fiado completa a compra no caderninho, até o limite.
		var room := CreditService.credit_room(c, c.get_business(business_id), shopper)
		var with_credit: int = mini(qty, (budget_left + room) / maxi(price, 1))
		if room > 0 and with_credit > affordable:
			credit = with_credit * price - maxi(budget_left, 0)
			affordable = with_credit
	qty = mini(qty, affordable)
	if qty <= 0:
		# Falta de dinheiro do freguês não é culpa da banca: não mexe em reputação nem fidelidade.
		return {"ok": false, "reason": "sem orçamento"}
	credit = clampi(credit, 0, qty * price)
	var res := SaleService.sell(c, business_id, product_id, qty, price, str(shopper.get("name", "")))
	if not res["ok"]:
		return res
	if credit > 0:
		CreditService.register_fiado(c, c.get_business(business_id), shopper, credit)
		res["fiado"] = credit
	shopper["spent"] = int(shopper["spent"]) + qty * price - credit
	var ref: int = int(ev.get("ref", price))
	var wtp: float = float(ev.get("wtp", price))
	var sat := 0.55 + (wtp - float(price)) / float(maxi(ref, 1)) * 0.6
	sat += (float(res["quality"]) - float(shopper["qd"])) * 0.4
	sat += 0.08 if haggled else 0.0
	sat -= wait_minutes * 0.015
	sat += float(shopper.get("service_bonus", 0.0))
	sat += 0.1 if credit > 0 else 0.0
	register_outcome(c, shopper, business_id, clampf(sat, 0.0, 1.0), true)
	return res


## Atualiza reputação da banca e fidelidade do perfil.
static func register_outcome(c: Campaign, shopper: Dictionary, business_id: String, satisfaction: float, _bought: bool) -> void:
	var b := c.get_business(business_id)
	if b == null:
		return
	# Retornos decrescentes: perto de 100 fica difícil subir; perto de 0, difícil cair mais.
	var delta := (satisfaction - 0.5) * 0.25
	delta *= clampf((100.0 - b.reputation) / 50.0, 0.0, 1.0) if delta > 0.0 else clampf(b.reputation / 50.0, 0.0, 1.0)
	b.reputation = clampf(b.reputation + delta, 0.0, 100.0)
	var pid: String = shopper["profile_id"]
	var l: Dictionary = c.loyalty.get(pid, {})
	l[business_id] = clampf(float(l.get(business_id, 0.0)) + (satisfaction - 0.5) * 0.06, -0.5, 1.0)
	c.loyalty[pid] = l


## Cliente desistiu da banca (sem atendimento, fila longa, preço alto).
static func lost_customer(c: Campaign, business_id: String, reason: String) -> void:
	var b := c.get_business(business_id)
	if b == null:
		return
	b.stats["lost"] = int(b.stats.get("lost", 0)) + 1
	b.day_stats["lost"] = int(b.day_stats.get("lost", 0)) + 1
	if reason == "sem_atendimento" or reason == "fila":
		b.reputation = clampf(b.reputation - 0.25, 0.0, 100.0)


## UX-06: demanda não atendida por produto na banca do jogador.
## why: "falta" (queria e a banca não tinha), "caro" (recusou o preço) ou "qualidade".
static func note_missed(c: Campaign, business_id: String, product_id: String, why: String) -> void:
	var b := c.get_business(business_id)
	if b == null or not b.is_player():
		return
	var m: Dictionary = b.day_stats.get("missed", {})
	var row: Dictionary = m.get(product_id, {})
	row[why] = int(row.get(why, 0)) + 1
	m[product_id] = row
	b.day_stats["missed"] = m


static func served(c: Campaign, business_id: String) -> void:
	var b := c.get_business(business_id)
	if b:
		b.stats["served"] = int(b.stats.get("served", 0)) + 1
		b.day_stats["served"] = int(b.day_stats.get("served", 0)) + 1


## Simulação agregada de um cliente (sem visual, sem pechincha interativa). Nível 2/3 do TDD §23.
static func simulate_shopper(c: Campaign, shopper: Dictionary) -> int:
	var spent_before: int = shopper["spent"]
	for pid in shopper["list"]:
		var best := DemandModel.best_stall(c, shopper, pid)
		if best.is_empty():
			continue
		var b := c.get_business(best["business_id"])
		if not best["ok"]:
			# negociação automática: aceita se o desconto for pequeno
			if int(best["haggle_price"]) >= int(best["price"]) * 0.9:
				purchase(c, shopper, b.id, pid, best["qty"], best["haggle_price"], best, true, 0.0)
			continue
		purchase(c, shopper, b.id, pid, best["qty"], best["price"], best, false, 0.0)
	return int(shopper["spent"]) - spent_before
