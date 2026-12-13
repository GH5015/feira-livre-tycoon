class_name CustomerLines
extends RefCounted
## REF-22: falas do freguês que dizem a causa (preço, falta, qualidade, fila).
## Funções puras sobre o estado da campanha, para o balão e para os testes.


## Banca concorrente que vende `pid` mais barato que `price` agora (ou {} se nenhuma).
## Retorna {business, price}.
static func cheapest_rival(c: Campaign, pid: String, price: int, here: Business, others: Array) -> Dictionary:
	var best := {}
	for b in others:
		var biz := b as Business
		if biz == null or biz == here or not biz.active:
			continue
		var o := biz.offer_for(pid, c.now, c.xepa_discount())
		if o.is_empty():
			continue
		var p := int(o["price"])
		if p < price and (best.is_empty() or p < int(best["price"])):
			best = {"business": biz, "price": p}
	return best


## REF-19: o menor preço de `pid` entre as outras bancas abertas hoje ({business, price} ou {}).
static func lowest_rival(c: Campaign, pid: String, here: Business) -> Dictionary:
	return cheapest_rival(c, pid, 1 << 30, here, c.active_businesses())


## "o Seu Jorge", "a Dona Fátima", "o Grupo Vértice"; vazio se a banca não tem dono com nome.
static func owner_ref(b: Business) -> String:
	var n := b.owner_name.split(" (")[0].strip_edges()
	if n == "" or b.is_player():
		return ""
	return ("a " if n.begins_with("Dona") else "o ") + n


## Recusa pelo preço. Na banca do jogador, compara com o concorrente mais barato.
static func price_complaint(c: Campaign, pid: String, price: int, here: Business, others: Array) -> String:
	var name := c.catalog.get_product(pid).name
	if here != null and here.is_player():
		var r := cheapest_rival(c, pid, price, here, others)
		if not r.is_empty():
			var who := owner_ref(r["business"])
			if who != "":
				return "%s a %s? Com %s sai %s!" % [name, Money.fmt(price), who, Money.fmt(int(r["price"]))]
			return "%s a %s? Ali do lado sai %s!" % [name, Money.fmt(price), Money.fmt(int(r["price"]))]
	return "%s a %s? Tá caro, hein!" % [name, Money.fmt(price)]


static func quality_complaint(c: Campaign, pid: String) -> String:
	return "Esse %s já viu dias melhores..." % c.catalog.get_product(pid).name.to_lower()


static func missing(c: Campaign, pid: String, b: Business) -> String:
	return "Ué, hoje não tem %s na %s?" % [c.catalog.get_product(pid).name.to_lower(), b.name]


const QUEUE_GIVE_UP := ["Essa fila não anda...", "Vou ver em outra banca, tá demorando.", "Não dá pra esperar tanto!"]
const NOBODY_GIVE_UP := ["Desisto, ninguém atende.", "Banca sem feirante? Vou embora."]
