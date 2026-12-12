class_name FeiraBot
extends RefCounted
## Jogador automático para a simulação fiel (QA-01). Cada estratégia decide a compra da manhã,
## os preços, se fica na banca, como responde a pechinchas e o que faz com o dinheiro à noite.
##   cauteloso — compra moderada, preço sugerido, fica na banca, recusa pechincha abaixo de 90%,
##               paga a dívida com o que sobra acima de uma reserva
##   agressivo — compra muito, preço 10% abaixo do sugerido, aceita toda pechincha, contrata
##               um ajudante no dia 2 e paga a dívida só a partir do dia 12
##   ausente   — compra como o cauteloso, contrata um ajudante no dia 1 e passa a feira longe
##               da banca (mede o quanto a banca rende só com funcionário)

const STRATEGIES := ["cauteloso", "agressivo", "ausente"]

var strategy := "cauteloso"
var buy_list: Array = [["tonhao", "tomate", 1], ["tonhao", "banana", 1], ["tonhao", "alface", 1], ["tonhao", "batata", 1], ["tonhao", "cebola", 1]]
var price_mult := 1.0
var reserve := 25000              ## centavos guardados antes de pagar dívida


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
	BusinessService.unload_cart(c, b.id)
	for pid in b.display:
		var p := Money.round_to(int(BusinessService.suggested_price(c, b, pid) * price_mult), 10)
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
	if strategy == "agressivo":
		return "accept"
	return "accept" if int(act["price"]) >= int(act["list_price"]) * 0.9 else "refuse"


## Depois do fechamento: paga dívida.
func evening(c: Campaign, _report: Dictionary) -> void:
	var b := c.player_business()
	var debt := b.ledger.balance("emprestimos")
	if debt <= 0:
		return
	if strategy == "agressivo" and c.day() < 12:
		return
	var spare := b.cash() - reserve
	if spare > 0:
		BusinessService.pay_debt(c, b.id, mini(spare, debt))
