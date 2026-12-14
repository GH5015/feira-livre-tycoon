class_name MarketEvents
extends RefCounted
## REF-05: eventos de mercado causados pelo jogo, cada um com uma decisão para o jogador.
##   procura    — um produto que ninguém vende numa feira, procurado por 3 feiras seguidas,
##                ganha procura extra ali por uma semana. (Decisão: trazer o produto.)
##   compra_grande — levar mais de 40% da capacidade de um fornecedor num dia deixa o produto
##                mais caro e escasso lá no dia seguinte. (Decisão: dividir entre fornecedores.)
##   saturacao  — 4 bancas vendendo o mesmo produto e sobrando metade: o freguês passa a
##                esperar preço menor por uns dias. (Decisão: variar o que expõe.)
## Também guarda a "rádio da feira": notícias curtas de aberturas, fechamentos e eventos.
## Estado em c.flags["mkt"]; os efeitos são lidos por MarketEffects.

const PROCURA_MIN_UNMET := 8     ## fregueses no dia que não acharam em banca nenhuma
const PROCURA_FEIRAS := 3
const PROCURA_DAYS := 7
const PROCURA_MULT := 1.6
const BULK_SHARE := 0.4
const BULK_MIN_PACKS := 4
const BULK_MULT := 1.2
const QUEBRA_MULT := 1.45
const SAT_STALLS := 4
const SAT_LEFT := 0.5
const SAT_DAYS := 7         ## vale na mesma feira pela semana seguinte
const SAT_MULT := 0.92
const COOLDOWN := 10
const PROCURA_GAP := 14          ## uma procura por feira; a próxima só 2 semanas depois do fim
const RADIO_KEEP := 12
const KINDS := ["procura", "compra_grande", "saturacao"]


static func state(c: Campaign) -> Dictionary:
	if not c.flags.has("mkt"):
		c.flags["mkt"] = {"events": [], "unmet": {}, "streak": {}, "bought": {}, "cooldown": {}, "counts": {}}
	return c.flags["mkt"]


static func count(c: Campaign, kind: String) -> int:
	return int((state(c)["counts"] as Dictionary).get(kind, 0))


# ------------------------------------------------------------------ registro durante o dia
## Freguês queria o produto e nenhuma banca da feira tinha.
static func note_unmet(c: Campaign, pid: String) -> void:
	var u: Dictionary = state(c)["unmet"]
	u[pid] = int(u.get(pid, 0)) + 1


## Compra do jogador num fornecedor (para a compra grande).
static func note_bought(c: Campaign, supplier_id: String, pid: String, packs: int) -> void:
	var bo: Dictionary = state(c)["bought"]
	var k := supplier_id + "|" + pid
	bo[k] = int(bo.get(k, 0)) + packs


# ------------------------------------------------------------------ rádio da feira
static func radio(c: Campaign, text: String) -> void:
	var r: Array = c.flags.get("radio", [])
	r.append({"day": c.day(), "text": text})
	if r.size() > RADIO_KEEP:
		r = r.slice(r.size() - RADIO_KEEP)
	c.flags["radio"] = r


static func radio_list(c: Campaign) -> Array:
	return c.flags.get("radio", [])


# ------------------------------------------------------------------ ciclo do dia
## Começo do dia: encerra eventos vencidos (e devolve o preço do fornecedor).
static func start_day(c: Campaign) -> void:
	var st := state(c)
	var still: Array = []
	var ended: Array = []
	for ev in st["events"]:
		if int(ev["until_day"]) >= c.day():
			still.append(ev)
		else:
			ended.append(ev)
	st["events"] = still
	for ev in ended:
		if str(ev["kind"]) == "compra_grande":
			recompute_supplier(c, str(ev["supplier_id"]), str(ev["product_id"]))


## Fechamento do dia: confere os gatilhos. Chamado antes da reposição dos fornecedores.
static func close_day(c: Campaign) -> void:
	var st := state(c)
	var market: Dictionary = MarketCircuit.today(c)
	var mid := str(market.get("id", ""))
	_check_procura(c, st, mid, str(market.get("name", "")))
	_check_saturacao(c, st, mid)
	_check_bulk(c, st)
	st["unmet"] = {}
	st["bought"] = {}


static func _check_procura(c: Campaign, st: Dictionary, mid: String, mname: String) -> void:
	var streaks: Dictionary = (st["streak"] as Dictionary).get(mid, {})
	var unmet: Dictionary = st["unmet"]
	var next := {}
	for pid in unmet:
		if int(unmet[pid]) >= PROCURA_MIN_UNMET:
			next[pid] = int(streaks.get(pid, 0)) + 1
	(st["streak"] as Dictionary)[mid] = next
	if not _ready(c, st, "procura", mid, "*"):
		return
	var best := ""
	for pid in next:
		if int(next[pid]) >= PROCURA_FEIRAS and _ready(c, st, "procura", mid, pid) and (best == "" or int(unmet[pid]) > int(unmet[best])):
			best = pid
	for pid in [best] if best != "" else []:
		next.erase(pid)
		(st["cooldown"] as Dictionary)["procura|%s|*" % mid] = c.day() + PROCURA_DAYS + PROCURA_GAP
		var name := c.catalog.get_product(pid).name
		_start(c, st, {"kind": "procura", "product_id": pid, "market_id": mid, "from_day": c.day() + 1, "until_day": c.day() + PROCURA_DAYS, "mult": PROCURA_MULT},
			"Procura reprimida: ninguém vende %s na %s há %d feiras e tem freguês procurando. Quem trouxer vende mais na próxima semana." % [name.to_lower(), mname, PROCURA_FEIRAS])


static func _check_saturacao(c: Campaign, st: Dictionary, mid: String) -> void:
	var stalls := {}
	var left := {}
	var sold := {}
	for b in c.active_businesses():
		if not b.is_open:
			continue
		for pid in b.display:
			stalls[pid] = int(stalls.get(pid, 0)) + 1
			left[pid] = int(left.get(pid, 0)) + b.inventory.qty(pid, "banca")
			sold[pid] = int(sold.get(pid, 0)) + int((b.day_stats.get("sold_units", {}) as Dictionary).get(pid, 0))
	for pid in stalls:
		var tot := int(left[pid]) + int(sold[pid])
		if int(stalls[pid]) < SAT_STALLS or tot <= 0 or float(left[pid]) / tot < SAT_LEFT:
			continue
		if not _ready(c, st, "saturacao", mid, pid):
			continue
		var name := c.catalog.get_product(pid).name
		_start(c, st, {"kind": "saturacao", "product_id": pid, "market_id": mid, "from_day": c.day() + 1, "until_day": c.day() + SAT_DAYS, "mult": SAT_MULT},
			"Guerra do %s: %d bancas vendendo e sobrou mais da metade. Freguês vai esperar %s mais barato nesta feira na próxima semana." % [name.to_lower(), int(stalls[pid]), name.to_lower()])


static func _check_bulk(c: Campaign, st: Dictionary) -> void:
	var bo: Dictionary = st["bought"]
	for k in bo:
		var parts := str(k).split("|")
		var s := c.get_supplier(parts[0])
		var pid := parts[1]
		if s == null or not s.sells(pid):
			continue
		var cap := int(s.items[pid]["capacity"])
		var packs := int(bo[k])
		if packs < BULK_MIN_PACKS or float(packs) <= cap * BULK_SHARE:
			continue
		if not _ready(c, st, "compra_grande", s.id, pid):
			continue
		var name := c.catalog.get_product(pid).name
		_start(c, st, {"kind": "compra_grande", "product_id": pid, "supplier_id": s.id, "market_id": "", "from_day": c.day() + 1, "until_day": c.day() + 1, "mult": BULK_MULT},
			"Você levou %d das %d caixas de %s do %s. Amanhã lá fica mais caro e com menos caixas." % [packs, cap, name.to_lower(), s.name])
		recompute_supplier(c, s.id, pid)


static func _ready(c: Campaign, st: Dictionary, kind: String, where: String, pid: String) -> bool:
	return c.day() >= int((st["cooldown"] as Dictionary).get("%s|%s|%s" % [kind, where, pid], -999))


static func _start(c: Campaign, st: Dictionary, ev: Dictionary, text: String) -> void:
	ev["text"] = text
	(st["events"] as Array).append(ev)
	var where := str(ev.get("supplier_id", ev.get("market_id", "")))
	(st["cooldown"] as Dictionary)["%s|%s|%s" % [ev["kind"], where, ev["product_id"]]] = int(ev["until_day"]) + COOLDOWN
	var counts: Dictionary = st["counts"]
	counts[ev["kind"]] = int(counts.get(ev["kind"], 0)) + 1
	radio(c, text)
	c.emit("MARKET_EVENT", {"kind": ev["kind"], "product_id": ev["product_id"], "text": text})


## Multiplicador de preço do fornecedor: o maior entre quebra de safra e compra grande ativas.
static func recompute_supplier(c: Campaign, sid: String, pid: String) -> void:
	var s := c.get_supplier(sid)
	if s == null or not s.sells(pid):
		return
	var m := 1.0
	for ev in c.economic_events:
		if str(ev["product_id"]) == pid and int(ev["until_day"]) >= c.day():
			m = maxf(m, QUEBRA_MULT)
	for ev in state(c)["events"]:
		if str(ev["kind"]) == "compra_grande" and str(ev["supplier_id"]) == sid and str(ev["product_id"]) == pid and int(ev["until_day"]) >= c.day():
			m = maxf(m, BULK_MULT)
	s.items[pid]["event_mult"] = m


## Eventos ativos hoje, para a interface: [{kind, text, until_day}].
static func active_list(c: Campaign) -> Array:
	var out: Array = []
	for ev in state(c)["events"]:
		if int(ev["until_day"]) >= c.day() and int(ev.get("from_day", 0)) <= c.day() + 1:
			out.append(ev)
	return out
