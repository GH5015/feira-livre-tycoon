class_name Lessons
extends RefCounted
## GD-10: "lições da Cida". O tutorial inicial ensina o básico; os sistemas que crescem com a
## campanha (juros, circuito, fiado, microcrédito, aplicação, contratos, Kombi, segunda banca,
## pechincha automática) são explicados quando ficam relevantes pela primeira vez, em um diálogo
## curto da Dona Cida que termina com uma ação concreta.
##
## Cada lição aparece uma vez (campaign.flags["lesson_<id>"]) e só quando o tutorial inicial já
## acabou ou foi desligado. Desligáveis em Opções ("Dicas da Cida"). Dá para reler no F1.

const LIST := [
	{"id": "juros", "title": "Juros não dormem",
		"pages": [
			"Meu bem, repara nas Finanças (F): a dívida com a Cooperativa cresce um pouquinho todo dia. São os juros, 0,4% ao dia sobre o que falta.",
			"E a cada 5 dias eles cobram uma parcela mínima. Se o caixa não cobrir, vira conta atrasada com multa — e aí o buraco aumenta.",
			"Dica de quem já passou por isso: todo fim de dia, se sobrou dinheiro além da mercadoria de amanhã, abata um pedaço da dívida.",
		], "action": "Abra Finanças (F) e pague uma parte da dívida."},
	{"id": "circuito", "title": "Cada dia, uma feira",
		"pages": [
			"Hoje a banca não monta na Vila Esperança! Feirante roda o circuito: cada dia da semana é um bairro.",
			"O público muda: no Jardim Aurora o povo paga mais por qualidade; no Conjunto Operário o freguês conta o centavo e compra mais quantidade.",
			"Os vizinhos também mudam, e a taxa da prefeitura. O nome da feira de hoje fica no topo da tela.",
		], "action": "Confira na concorrência (M) quem está na feira de hoje e ajuste os preços."},
	{"id": "fiado", "title": "O caderninho do fiado",
		"pages": [
			"Tem freguês que chega sem o dinheiro todo. Antigamente a gente anotava no caderninho e ele pagava no fim do mês.",
			"Vender fiado deixa o freguês mais fiel e vende mais, mas sempre tem um ou outro que some sem pagar. O limite fica nas Finanças.",
			"Ali também tem o microcrédito da Cooperativa da Vila: dinheiro rápido, juros menores que os do banco, parcela toda semana.",
		], "action": "Em Finanças (F), ligue \"Vender fiado\" se quiser experimentar."},
	{"id": "aplicacao", "title": "Dinheiro parado",
		"pages": [
			"Olha quanto dinheiro na gaveta! Dinheiro parado na banca não rende nada — e ainda corre risco.",
			"Na Cooperativa dá para deixar numa aplicação que rende um pouquinho por dia. Saca quando precisar de mercadoria ou de uma melhoria.",
			"Mas não exagera: sem caixa para a CEASA de amanhã, a banca fica vazia.",
		], "action": "Em Finanças (F), aplique o que não vai usar nos próximos dias."},
	{"id": "contrato", "title": "Palavra de feirante",
		"pages": [
			"Já reparou que o preço da CEASA sobe e desce todo dia? Fornecedor de confiança faz contrato: preço fixo, entrega certa na banca.",
			"Em troca você se compromete a comprar uma quantidade por dia, por um tempo. Romper sai caro — tem multa.",
			"Vale a pena no que você vende todo santo dia: batata, tomate, cebola...",
		], "action": "Na banca (E), aba Expansão, veja os contratos oferecidos."},
	{"id": "kombi", "title": "Uma Kombi para a banca",
		"pages": [
			"Com o caixa desse jeito, já dá para pensar grande. Uma Kombi usada carrega muito mais na madrugada da CEASA.",
			"E com ela dá para montar uma segunda banca em outro ponto, tocada por um ajudante de confiança.",
			"Mas pensa bem: Kombi bebe gasolina e a licença do ponto custa caro. Se apertar, dá para vender a Kombi de volta.",
		], "action": "Na banca (E), aba Expansão, veja quanto custa e quanto rende."},
	{"id": "banca2", "title": "A segunda banca",
		"pages": [
			"Kombi na garagem! Agora dá para tirar a licença de um segundo ponto e mandar mercadoria para lá.",
			"Ela precisa de alguém tocando: escolha um ajudante e mande o estoque. A aba Expansão mostra o resultado de cada dia.",
			"Se ficar no vermelho, mande menos mercadoria, mude os produtos ou ponha alguém melhor de atendimento.",
		], "action": "Na banca (E), aba Expansão, abra a segunda banca e mande estoque."},
	{"id": "por_que", "title": "Por que o freguês escolhe",
		"pages": [
			"Já reparou que tem freguês que passa direto pela sua banca e compra do vizinho, mesmo mais caro?",
			"Cada um pesa três coisas: o preço, a qualidade da mercadoria e a freguesia — se conhece e confia na banca. A Dona Fátima vende mais caro porque a dela é melhor; a sua pode ganhar no preço.",
			"Na concorrência (M) tem a aba \"Por que compram\": escolha um produto e um tipo de freguês e veja o que puxa cada um para cada banca.",
		], "action": "Abra a concorrência (M), aba \"Por que compram\", e compare o tomate."},
	{"id": "pechincha_auto", "title": "Regra de pechincha",
		"pages": [
			"Você já pechinchou com muita gente. Agora dá para combinar uma regra: até quanto de desconto a banca aceita sozinha.",
			"Assim você só para tudo para negociar quando valer a pena. Fregueses especiais, como a Chef Renata, continuam falando com você.",
		], "action": "Na banca (E), escolha a regra de pechincha."},
]

const AUTO_HAGGLE_UNLOCK := 25  ## pechinchas respondidas para liberar a regra automática


static func get_lesson(id: String) -> Dictionary:
	for l in LIST:
		if str(l["id"]) == id:
			return l
	return {}


static func seen(c: Campaign, id: String) -> bool:
	return bool(c.flags.get("lesson_" + id, false))


static func mark(c: Campaign, id: String) -> void:
	c.flags["lesson_" + id] = true


## Primeira lição ainda não vista cuja condição vale agora ("" se nenhuma).
static func due(c: Campaign) -> String:
	if c == null or Tutorial.active(c) or not c.game_over.is_empty():
		return ""
	for l in LIST:
		var id := str(l["id"])
		if not seen(c, id) and _condition(c, id):
			return id
	return ""


static func _condition(c: Campaign, id: String) -> bool:
	var b := c.player_business()
	var closed := int(c.flags.get("days_closed", 0))
	match id:
		"juros":
			return closed >= 1 and b.ledger.balance("emprestimos") > 0
		"circuito":
			return str(MarketCircuit.today(c).get("id", "")) != "vila_esperanca"
		"fiado":
			return closed >= 3
		"aplicacao":
			return closed >= 4 and b.cash() >= 150000
		"contrato":
			return closed >= 6
		"kombi":
			return not ExpansionService.has_kombi(b) and b.cash() >= ExpansionService.KOMBI_PRICE
		"banca2":
			return ExpansionService.has_kombi(b) and ExpansionService.branch(b).is_empty()
		"por_que":
			return closed >= 5
		"pechincha_auto":
			return auto_haggle_unlocked(c)
	return false


static func auto_haggle_unlocked(c: Campaign) -> bool:
	return int(c.flags.get("haggles_answered", 0)) >= AUTO_HAGGLE_UNLOCK
