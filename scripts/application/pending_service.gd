class_name PendingService
extends RefCounted
## REF-04: caderno de pendências. Lista o que precisa de atenção agora, com prioridade e prazo,
## calculado do estado do jogo a cada consulta (nada é guardado: resolveu, sumiu).
## Cada item: {id, kind, priority (3 urgente · 2 hoje · 1 aviso), text, icon, panel}.

const KINDS := ["estoque", "validade", "parcela", "contas", "ajudante", "banca2", "contrato", "assedio"]
const RUN_OUT_MINUTES := 60       ## avisa quando a previsão de esgotar fica abaixo disso
const MIN_OBSERVED := 30          ## minutos de feira antes de prever pela velocidade de venda
const LOW_TOTAL := 15             ## caixote baixo: unidades expostas
const VERY_LOW_TOTAL := 5


static func list(c: Campaign) -> Array:
	var out: Array = []
	var b := c.player_business()
	_stock(c, b, out)
	_expiry(c, b, out)
	_debts(c, b, out)
	_staff(c, b, out)
	_branch(c, b, out)
	_contracts(c, b, out)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["priority"]) > int(y["priority"]))
	return out


## Minutos até esgotar `pid` na banca pela velocidade de venda de hoje (-1 sem dado).
static func minutes_left(c: Campaign, b: Business, pid: String) -> int:
	var open_at := int(c.cfg("feira_open", 420))
	var elapsed := c.minute_of_day() - open_at
	var sold := int((b.day_stats.get("sold_units", {}) as Dictionary).get(pid, 0))
	if elapsed < MIN_OBSERVED or sold <= 0:
		return -1
	var rate := float(sold) / float(elapsed)
	return int(round(float(b.inventory.qty(pid, "banca")) / rate))


## Nível do caixote da banca: 0 ok, 1 baixo, 2 muito baixo (vazio também é 2).
static func stock_level(b: Business) -> int:
	var total := 0
	for pid in b.display:
		total += b.inventory.qty(pid, "banca")
	if total <= VERY_LOW_TOTAL:
		return 2
	return 1 if total <= LOW_TOTAL else 0


static func _item(id: String, kind: String, priority: int, text: String, icon: String, panel: String) -> Dictionary:
	return {"id": id, "kind": kind, "priority": priority, "text": text, "icon": icon, "panel": panel}


static func _stock(c: Campaign, b: Business, out: Array) -> void:
	if not c.is_feira_open() or not b.is_open:
		return
	var close_left := int(c.cfg("feira_close", 780)) - c.minute_of_day()
	for pid in b.display:
		var name := c.catalog.get_product(pid).name
		var q := b.inventory.qty(pid, "banca")
		if q <= 0:
			out.append(_item("estoque_" + pid, "estoque", 3, "%s esgotou na banca" % name, "crate", "stall"))
			continue
		var m := minutes_left(c, b, pid)
		if m >= 0 and m < RUN_OUT_MINUTES and m < close_left:
			out.append(_item("estoque_" + pid, "estoque", 2, "%s acaba em ~%d min" % [name, maxi(5, int(round(m / 5.0)) * 5)], "crate", "stall"))


static func _expiry(c: Campaign, b: Business, out: Array) -> void:
	var limit := c.now + 1440
	var by_pid := {}
	for lot in b.inventory.lots:
		if lot.location == "transito" or lot.qty <= 0 or lot.expires_at < 0:
			continue
		if lot.expires_at <= limit:
			var e: Array = by_pid.get(lot.product_id, [0, lot.expires_at])
			e[0] = int(e[0]) + lot.qty
			e[1] = mini(int(e[1]), lot.expires_at)
			by_pid[lot.product_id] = e
	for pid in by_pid:
		var e: Array = by_pid[pid]
		var p := c.catalog.get_product(pid)
		var hours := maxi(0, (int(e[1]) - c.now) / 60)
		var when := "hoje" if Clock.day_of(int(e[1])) == c.day() else "amanhã"
		out.append(_item("validade_" + pid, "validade", 2 if hours < 8 else 1, "%d %s de %s vencem %s (xepa ou baixe o preço)" % [int(e[0]), p.unit, p.name, when], "clock", "inventory"))


static func _debts(c: Campaign, b: Business, out: Array) -> void:
	var debt := b.ledger.balance("emprestimos")
	var every := int(c.cfg("loan_installment_every", 5))
	if debt > 0 and every > 0:
		var next_day := c.day() + ((every - c.day() % every) % every)
		var left := next_day - c.day()
		var due := maxi(0, mini(int(c.cfg("loan_installment", 30000)), debt) - int(c.flags.get("loan_paid_window", 0)))
		if due > 0 and left <= 2:
			out.append(_item("parcela", "parcela", 3 if left == 0 else 2, "Parcela da Cooperativa: falta %s, vence %s" % [Money.fmt(due), "no fim de hoje" if left == 0 else ("amanhã" if left == 1 else "em 2 dias")], "cash", "finance"))
	if not b.micro.is_empty() and b.ledger.balance("microcredito") > 0:
		var left2 := int(b.micro.get("next_due", 0)) - c.day()
		if left2 <= 2:
			out.append(_item("micro", "parcela", 3 if left2 <= 0 else 2, "Parcela do microcrédito (%s) vence %s" % [Money.fmt(mini(int(b.micro.get("installment", 0)), b.ledger.balance("microcredito"))), "hoje" if left2 <= 0 else ("amanhã" if left2 == 1 else "em 2 dias")], "cash", "finance"))
	var late := FinanceService.payables_total(b)
	if late > 0:
		out.append(_item("contas", "contas", 3, "Contas atrasadas: %s (com multa). O caixa paga no fechamento." % Money.fmt(late), "cash", "finance"))


static func _staff(c: Campaign, b: Business, out: Array) -> void:
	for e in c.hired_by(b.id):
		if not e.present_today:
			out.append(_item("falta_" + e.id, "ajudante", 2, "%s faltou hoje" % e.name, "person", "employees"))
		elif e.satisfaction < 0.4:
			out.append(_item("insat_" + e.id, "ajudante", 1, "%s está insatisfeito(a)" % e.name, "person", "employees"))
	var poach: Dictionary = c.flags.get("poach", {})
	if not poach.is_empty() and c.employees.has(str(poach.get("employee_id", ""))):
		out.append(_item("assedio", "assedio", 3, "Vértice quer levar %s: responda até o fim do dia" % (c.employees[str(poach["employee_id"])] as Employee).name, "person", "employees"))


static func _branch(c: Campaign, b: Business, out: Array) -> void:
	if ExpansionService.branch(b).is_empty():
		return
	if b.inventory.products_in("banca2").is_empty():
		out.append(_item("banca2", "banca2", 2, "Segunda banca sem mercadoria para amanhã", "stall", "stall"))
	if ExpansionService.branch_staff(c, b).is_empty():
		out.append(_item("banca2_staff", "banca2", 2, "Segunda banca sem ajudante", "person", "employees"))


static func _contracts(c: Campaign, b: Business, out: Array) -> void:
	for k in ExpansionService.contracts(b):
		var left := int(k["until"]) - c.day()
		if left <= 2:
			var p := c.catalog.get_product(str(k["product_id"]))
			out.append(_item("contrato_" + str(k["product_id"]), "contrato", 1, "Contrato de %s acaba %s" % [p.name, "hoje" if left <= 0 else ("amanhã" if left == 1 else "em 2 dias")], "booklet", "stall"))
