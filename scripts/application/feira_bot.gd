class_name FeiraBot
extends RefCounted
## Jogador automático para a simulação fiel (QA-01). Cada estratégia decide a compra da manhã,
## os preços, se fica na banca, como responde a pechinchas e o que faz com o dinheiro à noite.
##   cauteloso  — compra moderada, preço sugerido, fica na banca, contrapropõe pechincha abaixo
##                de 90%, paga a dívida com o que sobra acima de uma reserva
##   agressivo  — compra muito, preço 10% abaixo do sugerido, aceita toda pechincha, contrata
##                um ajudante no dia 2 e paga a dívida só a partir do dia 12
##   ausente    — compra como o cauteloso, contrata um ajudante no dia 1 e passa a feira longe
##                da banca (mede o quanto a banca rende só com funcionário)
##   investidor — joga como o cauteloso até quitar a dívida; depois reinveste só no que tem
##                retorno para o jeito dele de jogar (tests/roi_test.gd): balança, expositor,
##                Kombi e segunda banca com ajudante, contrato e toldo; o excedente vai para a
##                aplicação (ECO-01, ECO-07)
##   imprudente — investe em tudo assim que pode, com dívida e microcrédito, manda mercadoria
##                demais para a segunda banca e vende fiado (QA-03: deve terminar pior)
##   explorador — joga como o cauteloso nas vendas e tenta tirar dinheiro do sistema financeiro:
##                microcrédito aplicado na cooperativa, compra e revenda de melhorias, fiado
##                (ECO-09: não pode ganhar do cauteloso)
## `plan` (para tests/roi_test.gd): um investimento isolado feito a partir de `plan_day`.

const STRATEGIES := ["cauteloso", "agressivo", "ausente", "investidor", "imprudente", "explorador"]
const INVEST_ORDER := ["balanca", "carrinho", "expositor", "toldo", "isopor", "megafone"]
## Segunda banca: produtos que aguentam o dia e estoque-alvo lá (o bot só repõe o que falta,
## em vez de mandar mercadoria todo dia e deixar apodrecer).
const BRANCH_LIST := [["tonhao", "tomate"], ["tonhao", "banana"], ["tonhao", "batata"], ["tonhao", "cebola"], ["tonhao", "laranja"], ["tonhao", "feijao"]]
const BRANCH_TARGET := 12
const EXTRA_WITH_EXPOSITOR := [["tonhao", "alface", 1], ["serra_azul", "ovos", 1]]

var strategy := "cauteloso"
var buy_list: Array = [["tonhao", "tomate", 1], ["tonhao", "banana", 1], ["tonhao", "alface", 1], ["tonhao", "batata", 1], ["tonhao", "cebola", 1]]
var price_mult := 1.0
var reserve := 25000              ## centavos guardados antes de pagar dívida
var haggle_policy := ""           ## "" = regra da estratégia; ou "accept", "refuse", "counter"
var fixed_prices := false         ## true: preço = referência da região × price_mult (varreduras)
var plan: Array = []              ## ações de investimento isoladas: "upgrade:<id>", "kombi", "banca2", "radio", "contrato:<pid>"
var plan_day := 25
var _plan_done: Dictionary = {}


func _init(s: String = "cauteloso") -> void:
	strategy = s
	if s == "agressivo":
		price_mult = 0.9
		buy_list = [["tonhao", "tomate", 2], ["tonhao", "banana", 2], ["tonhao", "alface", 1], ["tonhao", "batata", 2], ["tonhao", "cebola", 1], ["tonhao", "laranja", 1]]


func _has_plan(action: String) -> bool:
	return plan.has(action)


## Antes da feira abrir: compra, descarrega e põe preço.
func morning(c: Campaign) -> void:
	# REF-24: proposta do Vértice ao ajudante — o bot cobre, menos o imprudente, que recusa
	if not (c.flags.get("poach", {}) as Dictionary).is_empty():
		StaffService.answer_poach(c, "recusar" if strategy == "imprudente" else "cobrir")
	var b := c.player_business()
	if (strategy == "imprudente" or strategy == "explorador") and not b.fiado:
		b.fiado = true
	for item in buy_list:
		var r := PurchaseService.buy(c, b.id, str(item[0]), str(item[1]), int(item[2]), "carry")
		if r.get("ok", false):
			c.flags["packs_bought"] = int(c.flags.get("packs_bought", 0)) + int(item[2])
	var branch_on := not ExpansionService.branch(b).is_empty() and not ExpansionService.branch_staff(c, b).is_empty()
	var branch_need := {}
	if branch_on:
		for item in BRANCH_LIST:
			var need := BRANCH_TARGET - b.inventory.qty(str(item[1]), "banca2")
			if strategy == "imprudente":
				need = 30   # manda sempre muito, sem olhar o que sobrou lá
			if need > BRANCH_TARGET / 3:
				branch_need[str(item[1])] = need
				var packs := 3 if strategy == "imprudente" else 1
				PurchaseService.buy(c, b.id, str(item[0]), str(item[1]), packs, "carry")
	if b.has_upgrade("expositor"):
		for item in EXTRA_WITH_EXPOSITOR:
			PurchaseService.buy(c, b.id, str(item[0]), str(item[1]), int(item[2]), "carry")
	BusinessService.unload_cart(c, b.id)
	for pid in branch_need:
		ExpansionService.send_stock(c, b.id, pid, int(branch_need[pid]))
	for pid in b.display:
		var base := c.reference_price(pid) if fixed_prices else BusinessService.suggested_price(c, b, pid)
		var p := Money.round_to(int(base * price_mult), 10)
		BusinessService.set_price(c, b.id, pid, maxi(p, 10))
	if ((strategy == "agressivo" and c.day() >= 2) or strategy == "ausente") and c.hired_by(b.id).is_empty():
		for id in c.employees:
			if (c.employees[id] as Employee).employer_id == "":
				BusinessService.hire(c, b.id, id)
				break


func player_attending(c: Campaign) -> bool:
	return strategy != "ausente" and c.is_feira_open()


## "accept", "refuse" ou "counter".
func answer_haggle(_c: Campaign, act: Dictionary) -> String:
	if haggle_policy != "":
		return haggle_policy
	if strategy == "agressivo" or strategy == "imprudente":
		return "accept"
	return "accept" if int(act["price"]) >= int(act["list_price"]) * 0.9 else "counter"


## Depois do fechamento: paga dívida e investe conforme a estratégia.
func evening(c: Campaign, _report: Dictionary) -> void:
	var b := c.player_business()
	if strategy == "imprudente":
		_reckless(c, b)
	elif strategy == "explorador":
		_explore(c, b)
	var debt := b.ledger.balance("emprestimos")
	if debt <= 0:
		if strategy == "investidor":
			_invest(c, b)
		if not plan.is_empty() and c.day() >= plan_day:
			_run_plan(c, b)
		return
	if strategy == "imprudente" or (strategy == "agressivo" and c.day() < 12):
		return
	var spare := b.cash() - reserve
	if spare > 0:
		BusinessService.pay_debt(c, b.id, mini(spare, debt))


func _hire_for_branch(c: Campaign, b: Business) -> void:
	if ExpansionService.branch(b).is_empty() or not ExpansionService.branch_staff(c, b).is_empty():
		return
	for id in c.employees:
		var e: Employee = c.employees[id]
		if e.employer_id == "" and BusinessService.hire(c, b.id, id).get("ok", false):
			ExpansionService.assign(c, b.id, id, true)
			return


func _invest(c: Campaign, b: Business) -> void:
	var keep := reserve * 2
	for uid in ["balanca", "expositor"]:
		if not b.has_upgrade(uid):
			BusinessService.buy_upgrade_if_affordable(c, b.id, uid, keep)
			return   # uma por noite; junta dinheiro para a próxima
	if not ExpansionService.has_kombi(b):
		if b.cash() - ExpansionService.KOMBI_PRICE >= keep:
			ExpansionService.buy_kombi(c, b.id)
		return
	if ExpansionService.branch(b).is_empty():
		if b.cash() - ExpansionService.BRANCH_LICENSE >= keep:
			ExpansionService.open_branch(c, b.id)
		return
	_hire_for_branch(c, b)
	if ExpansionService.contracts(b).is_empty():
		ExpansionService.sign_contract(c, b.id, "tonhao", "batata", 1)
	if not b.has_upgrade("toldo"):
		BusinessService.buy_upgrade_if_affordable(c, b.id, "toldo", keep)
	# O excedente vai para a aplicação.
	if b.cash() > keep * 3:
		CreditService.deposit(c, b.id, b.cash() - keep * 3)


## Investimento isolado (roi_test): cada ação é feita uma vez, quando houver caixa.
func _run_plan(c: Campaign, b: Business) -> void:
	for action in plan:
		var a := str(action)
		if a == "radio":
			if not ExpansionService.ad_active(c, b) and c.day() % 7 == plan_day % 7:
				ExpansionService.advertise(c, b.id, "radio")
			continue
		if a.begins_with("contrato:"):
			if ExpansionService.contracts(b).is_empty():
				ExpansionService.sign_contract(c, b.id, "tonhao", a.substr(9), 1)
			continue
		if _plan_done.has(a):
			continue
		var ok := false
		if a.begins_with("upgrade:"):
			ok = BusinessService.buy_upgrade_if_affordable(c, b.id, a.substr(8), reserve).get("ok", false)
		elif a == "kombi":
			ok = ExpansionService.has_kombi(b) or (b.cash() - ExpansionService.KOMBI_PRICE >= reserve * 2 and ExpansionService.buy_kombi(c, b.id).get("ok", false))
		elif a == "banca2":
			# Como o investidor: só gasta o que sobra acima de uma reserva para a mercadoria.
			if not ExpansionService.has_kombi(b) and b.cash() - ExpansionService.KOMBI_PRICE >= reserve * 2:
				ExpansionService.buy_kombi(c, b.id)
			if ExpansionService.has_kombi(b) and ExpansionService.branch(b).is_empty() and b.cash() - ExpansionService.BRANCH_LICENSE >= reserve * 2:
				ExpansionService.open_branch(c, b.id)
			_hire_for_branch(c, b)
			ok = not ExpansionService.branch_staff(c, b).is_empty()
		if ok:
			_plan_done[a] = true


## Imprudente: compra tudo o que dá, com dívida aberta, e pega microcrédito para acelerar.
func _reckless(c: Campaign, b: Business) -> void:
	if c.day() >= 4 and b.ledger.balance("microcredito") <= 0 and b.micro.is_empty():
		CreditService.take_micro(c, b.id, CreditService.MICRO_OPTIONS[-1])
	for uid in INVEST_ORDER:
		if not b.has_upgrade(uid):
			BusinessService.buy_upgrade_if_affordable(c, b.id, uid, 0)
	if not ExpansionService.has_kombi(b):
		ExpansionService.buy_kombi(c, b.id)
	if ExpansionService.has_kombi(b) and ExpansionService.branch(b).is_empty():
		ExpansionService.open_branch(c, b.id)
	_hire_for_branch(c, b)
	if not ExpansionService.ad_active(c, b):
		ExpansionService.advertise(c, b.id, "radio")


## Explorador: tenta lucrar sem vender mercadoria.
func _explore(c: Campaign, b: Business) -> void:
	# 1) Microcrédito aplicado na cooperativa (juros pagos × rendimento recebido).
	if b.ledger.balance("microcredito") <= 0 and b.micro.is_empty() and b.reputation >= float(c.cfg("micro_min_reputation", 40)):
		var amount: int = CreditService.MICRO_OPTIONS[-1]
		if CreditService.take_micro(c, b.id, amount).get("ok", false):
			CreditService.deposit(c, b.id, amount)
	# Parcela do micro vence: resgata da aplicação o necessário para não atrasar.
	if not b.micro.is_empty() and int(b.micro.get("next_due", 0)) == c.day() + 1:
		var need := int(b.micro["installment"]) - maxi(0, b.cash() - reserve)
		if need > 0:
			CreditService.withdraw(c, b.id, need)
	# 2) Compra e revende a mesma melhoria (depreciação e deságio × nada).
	if c.day() % 7 == 3:
		if BusinessService.buy_upgrade_if_affordable(c, b.id, "megafone", reserve).get("ok", false):
			FinanceService.sell_upgrade(c, b.id, "megafone")
