class_name SaveValidator
extends RefCounted
## Confere a forma de um save antes de montar a campanha. GDScript não tem try/catch:
## um campo com tipo errado viraria erro de script no meio do carregamento. Aqui ele vira
## uma mensagem, e o repositório tenta o backup ou outro espaço.


const SUPPLIER_NUMS := ["open_from", "open_to", "delivery_fee", "delivery_minutes", "reputation", "reliability"]
const ITEM_NUMS := ["price_mult", "quality", "capacity", "stock", "price_index", "sold_today", "sold_yesterday", "event_mult"]
const EMPLOYEE_NUMS := ["age", "atendimento", "velocidade", "confiabilidade", "salary", "satisfaction", "days_worked", "hired_day"]


## "" se a campanha salva tem a forma esperada; senão, o primeiro problema encontrado.
static func check(camp: Variant, catalog: ProductCatalog) -> String:
	if not (camp is Dictionary):
		return "campanha ausente"
	var d: Dictionary = camp
	if not _num(d.get("now")):
		return "relógio inválido"
	for k in ["businesses", "suppliers", "employees", "supplier_state", "employee_state", "loyalty", "player", "quests", "flags", "weather", "game_over", "next_ids"]:
		if d.has(k) and not (d[k] is Dictionary):
			return "campo '%s' inválido" % k
	for k in ["business_order", "economic_events", "market_history"]:
		if d.has(k) and not (d[k] is Array):
			return "campo '%s' inválido" % k
	if d.has("rng_state") and not (_num(d["rng_state"]) or d["rng_state"] is String):
		return "estado aleatório inválido"
	if d.has("streams"):
		if not (d["streams"] is Dictionary):
			return "geradores aleatórios inválidos"
		for k in d["streams"]:
			var v: Variant = d["streams"][k]
			if not (_num(v) or (v is String and str(v).is_valid_int())):
				return "geradores aleatórios inválidos"
	var bs: Dictionary = d.get("businesses", {})
	if not bs.has(str(d.get("player_business_id", "banca_cida"))):
		return "banca do jogador ausente"
	for id in bs:
		var err := _business(bs[id], catalog)
		if err != "":
			return "banca '%s': %s" % [id, err]
	var ss: Dictionary = d.get("suppliers", {})
	for id in ss:
		var s: Variant = ss[id]
		if not _has(s, ["id", "name"]):
			return "fornecedor '%s' inválido" % id
		for k in ["items", "relationship", "negotiated"]:
			if (s as Dictionary).has(k) and not (s[k] is Dictionary):
				return "fornecedor '%s': campo '%s' inválido" % [id, k]
		if not _nums(s, SUPPLIER_NUMS) or not _flags(s, ["visitable"]):
			return "fornecedor '%s': número inválido" % id
		for pid in (s as Dictionary).get("items", {}):
			if not (s["items"][pid] is Dictionary) or not _nums(s["items"][pid], ITEM_NUMS):
				return "fornecedor '%s': item '%s' inválido" % [id, pid]
		for k in (s as Dictionary).get("relationship", {}):
			if not _num(s["relationship"][k]):
				return "fornecedor '%s': relacionamento inválido" % id
		if not _negotiated(s):
			return "fornecedor '%s': negociação inválida" % id
	var sst: Dictionary = d.get("supplier_state", {})
	for id in sst:
		var s: Variant = sst[id]
		if not (s is Dictionary):
			return "estado do fornecedor '%s' inválido" % id
		for k in ["items", "relationship", "negotiated"]:
			if (s as Dictionary).has(k) and not (s[k] is Dictionary):
				return "estado do fornecedor '%s' inválido" % id
		for pid in (s as Dictionary).get("items", {}):
			if not (s["items"][pid] is Dictionary) or not _nums(s["items"][pid], ITEM_NUMS):
				return "estado do fornecedor '%s' inválido" % id
		for k in (s as Dictionary).get("relationship", {}):
			if not _num(s["relationship"][k]):
				return "estado do fornecedor '%s' inválido" % id
		if not _negotiated(s):
			return "estado do fornecedor '%s' inválido" % id
	var est: Dictionary = d.get("employee_state", {})
	for id in est:
		if not (est[id] is Dictionary) or not _nums(est[id], EMPLOYEE_NUMS) or not _flags(est[id], ["present_today"]):
			return "estado do funcionário '%s' inválido" % id
	var gen: Variant = d.get("generated_employees", {})
	if not (gen is Dictionary):
		return "candidatos inválidos"
	for id in gen:
		if not _has(gen[id], ["id", "name"]) or not _nums(gen[id], EMPLOYEE_NUMS) or not _flags(gen[id], ["present_today"]):
			return "candidato '%s' inválido" % id
	var es: Dictionary = d.get("employees", {})
	for id in es:
		if not _has(es[id], ["id", "name"]) or not _nums(es[id], EMPLOYEE_NUMS) or not _flags(es[id], ["present_today"]):
			return "funcionário '%s' inválido" % id
	for k in d.get("next_ids", {}):
		if not _num(d["next_ids"][k]):
			return "contadores inválidos"
	var player: Variant = d.get("player", {})
	for k in ["energy", "pos_x", "pos_y", "xp"]:
		if (player as Dictionary).has(k) and not _num(player[k]):
			return "dados do jogador inválidos"
	return ""


static func _business(b: Variant, catalog: ProductCatalog) -> String:
	if not _has(b, ["id", "name"]):
		return "sem id/nome"
	var bd: Dictionary = b
	for k in ["inventory", "ledger", "prices", "ai", "stats", "day_stats"]:
		if bd.has(k) and not (bd[k] is Dictionary):
			return "campo '%s' inválido" % k
	for k in ["display", "upgrades"]:
		if bd.has(k) and not (bd[k] is Array):
			return "campo '%s' inválido" % k
	for k in ["display_slots", "reputation", "attraction_until", "opened_day"]:
		if bd.has(k) and not _num(bd[k]):
			return "campo '%s' inválido" % k
	if not _flags(bd, ["is_open", "xepa", "active"]):
		return "campo de sim/não inválido"
	for k in bd.get("prices", {}):
		if not _num(bd["prices"][k]):
			return "preço inválido"
	var inv: Dictionary = bd.get("inventory", {})
	if inv.has("lots") and not (inv["lots"] is Array):
		return "lotes inválidos"
	if inv.has("cost_totals") and not (inv["cost_totals"] is Dictionary):
		return "custos do estoque inválidos"
	for k in inv.get("cost_totals", {}):
		if not _num(inv["cost_totals"][k]):
			return "custo do estoque inválido"
	for l in inv.get("lots", []):
		if not _has(l, ["id", "product_id", "qty", "acquired_at", "expires_at", "base_quality", "location"]):
			return "lote incompleto"
		for k in ["qty", "acquired_at", "expires_at", "base_quality"]:
			if not _num(l[k]):
				return "lote com '%s' inválido" % k
		if (l as Dictionary).has("arrives_at") and not _num(l["arrives_at"]):
			return "lote com chegada inválida"
		if catalog and not catalog.has(str(l["product_id"])):
			return "lote de produto desconhecido '%s'" % str(l["product_id"])
	return _ledger(bd.get("ledger", {}))


static func _ledger(l: Dictionary) -> String:
	if l.has("entries") and not (l["entries"] is Array):
		return "razão inválido"
	for e in l.get("entries", []):
		if not _has(e, ["id", "at", "memo", "lines"]) or not _num(e["id"]) or not _num(e["at"]) or not (e["lines"] is Array):
			return "lançamento inválido"
		for line in e["lines"]:
			if not _has(line, ["account", "debit", "credit"]) or not Ledger.ACCOUNTS.has(str(line["account"])) or not _num(line["debit"]) or not _num(line["credit"]):
				return "linha de lançamento inválida"
	for k in ["balances", "days"]:
		if l.has(k) and not (l[k] is Dictionary):
			return "razão: '%s' inválido" % k
	for acc in l.get("balances", {}):
		if not Ledger.ACCOUNTS.has(str(acc)) or not _num(l["balances"][acc]):
			return "razão: saldo inválido"
	for day in l.get("days", {}):
		var t: Variant = l["days"][day]
		if not str(day).is_valid_int() or not (t is Dictionary):
			return "razão: dia inválido"
		for acc in t:
			if not Ledger.ACCOUNTS.has(str(acc)) or not _num(t[acc]):
				return "razão: total diário inválido"
	if l.has("next_id") and not _num(l["next_id"]):
		return "razão: contador inválido"
	return ""


## Descontos negociados: business_id -> {day, discount}.
static func _negotiated(s: Dictionary) -> bool:
	for bid in s.get("negotiated", {}):
		var n: Variant = s["negotiated"][bid]
		if not (n is Dictionary) or not _nums(n, ["day", "discount"]):
			return false
	return true


## Todas as chaves presentes da lista são números.
static func _nums(d: Dictionary, keys: Array) -> bool:
	for k in keys:
		if d.has(k) and not _num(d[k]):
			return false
	return true


## Chaves de sim/não presentes aceitam bool ou número (bool() não converte o resto).
static func _flags(d: Dictionary, keys: Array) -> bool:
	for k in keys:
		if d.has(k) and not (d[k] is bool or _num(d[k])):
			return false
	return true


static func _num(v: Variant) -> bool:
	return v is int or v is float


static func _has(v: Variant, keys: Array) -> bool:
	if not (v is Dictionary):
		return false
	for k in keys:
		if not (v as Dictionary).has(k):
			return false
	return true
