class_name FeiraBot
extends RefCounted
## Jogador automático para a simulação fiel (QA-01). Cada estratégia decide a compra da manhã,
## os preços, se fica na banca, como responde a pechinchas e o que faz com o dinheiro à noite.
##   cauteloso — compra moderada, preço sugerido, fica na banca, contrapropõe pechincha abaixo de 90%,
##               paga a dívida com o que sobra acima de uma reserva
##   agressivo — compra muito, preço 10% abaixo do sugerido, aceita toda pechincha, contrata
##               um ajudante no dia 2 e paga a dívida só a partir do dia 12
##   ausente   — compra como o cauteloso, contrata um ajudante no dia 1 e passa a feira longe
##               da banca (mede o quanto a banca rende só com funcionário)
##   investidor — joga como o cauteloso até quitar a dívida; depois reinveste o que sobra:
##               melhorias, Kombi, segunda banca com ajudante e mais mercadoria (ECO-01)

const STRATEGIES := ["cauteloso", "agressivo", "ausente", "investidor"]
const INVEST_ORDER := ["balanca", "carrinho", "expositor", "toldo", "isopor", "megafone"]
const BRANCH_LIST := [["tonhao", "tomate", 1], ["tonhao", "banana", 1], ["tonhao", "batata", 1], ["tonhao", "laranja", 1]]

var strategy := "cauteloso"
var buy_list: Array = [["tonhao", "tomate", 1], ["tonhao", "banana", 1], ["tonhao", "alface", 1], ["tonhao", "batata", 1], ["tonhao", "cebola", 1]]
var price_mult := 1.0
var reserve := 25000              ## centavos guardados antes de pagar dívida
var haggle_policy := ""           ## "" = regra da estratégia; ou "accept", "refuse", "counter"
var fixed_prices := false         ## true: preço = referência da região × price_mult (varreduras)


func _init(s: String = "cauteloso") -> void:
	strategy = s
	if s == "agressivo":
		price_mult = 0.9
		buy_list = [["tonhao", "tomate", 2], ["tonhao", "banana", 2], ["tonhao", "alface", 1], ["tonhao", "batata", 2], ["tonhao", "cebola", 1], ["tonhao", "laranja", 1]]


## Antes da feira abrir: compra, descarrega e põe preço.
func morning(c: Campaign) -> void:
	var b := c.player_business()
	for item in buy_list:
		var r := PurchaseService.buy(c, b.id, str(item[0]), str(item[1]), int(item[2]), "carry")
		if r.get("ok", false):
			c.flags["packs_bought"] = int(c.flags.get("packs_bought", 0)) + int(item[2])
	var branch_on := strategy == "investidor" and not ExpansionService.branch(b).is_empty() and not ExpansionService.branch_staff(c, b).is_empty()
	if branch_on:
		for item in BRANCH_LIST:
			PurchaseService.buy(c, b.id, str(item[0]), str(item[1]), int(item[2]), "carry")
	if strategy == "investidor" and b.has_upgrade("expositor"):
		for item in [["tonhao", "alface", 1], ["serra_azul", "ovos", 1]]:
			PurchaseService.buy(c, b.id, str(item[0]), str(item[1]), int(item[2]), "carry")
	BusinessService.unload_cart(c, b.id)
	if branch_on:
		for item in BRANCH_LIST:
			ExpansionService.send_stock(c, b.id, str(item[1]), b.inventory.qty(str(item[1]), "banca") / 2)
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
	if strategy == "agressivo":
		return "accept"
	return "accept" if int(act["price"]) >= int(act["list_price"]) * 0.9 else "counter"


## Depois do fechamento: paga dívida (e o investidor reinveste).
func evening(c: Campaign, _report: Dictionary) -> void:
	var b := c.player_business()
	var debt := b.ledger.balance("emprestimos")
	if debt <= 0:
		if strategy == "investidor":
			_invest(c, b)
		return
	if strategy == "agressivo" and c.day() < 12:
		return
	var spare := b.cash() - reserve
	if spare > 0:
		BusinessService.pay_debt(c, b.id, mini(spare, debt))


func _invest(c: Campaign, b: Business) -> void:
	var keep := reserve * 2
	for uid in INVEST_ORDER:
		if not b.has_upgrade(uid):
			if BusinessService.buy_upgrade_if_affordable(c, b.id, uid, keep).get("ok", false):
				return
			return   # junta dinheiro para a próxima da lista
	if not ExpansionService.has_kombi(b):
		if b.cash() - ExpansionService.KOMBI_PRICE >= keep:
			ExpansionService.buy_kombi(c, b.id)
		return
	if ExpansionService.branch(b).is_empty():
		if b.cash() - ExpansionService.BRANCH_LICENSE >= keep:
			ExpansionService.open_branch(c, b.id)
		return
	if ExpansionService.branch_staff(c, b).is_empty():
		for id in c.employees:
			var e: Employee = c.employees[id]
			if e.employer_id == "" and BusinessService.hire(c, b.id, id).get("ok", false):
				ExpansionService.assign(c, b.id, id, true)
				return
	# Tudo montado: propaganda quando sobra, e o excedente vai para a aplicação.
	if not ExpansionService.ad_active(c, b) and b.cash() - int(ExpansionService.ADS["radio"]["price"]) >= keep * 2:
		ExpansionService.advertise(c, b.id, "radio")
	if b.cash() > keep * 3:
		CreditService.deposit(c, b.id, b.cash() - keep * 3)
