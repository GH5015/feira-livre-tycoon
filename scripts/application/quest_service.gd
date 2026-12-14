class_name QuestService
extends RefCounted
## Missões do Capítulo 1 — "A feira resiste".

const QUESTS := {
	"q_heranca": {"title": "A herança da Dona Cida", "desc": "Converse com Dona Cida na sua banca (aproxime-se e aperte E).", "next": ["q_ceasa"]},
	"q_ceasa": {"title": "Madrugada na CEASA", "desc": "Vá ao Galpão do Seu Tonhão, a oeste, e compre ao menos 3 caixas de mercadoria. Ele fecha às 11h!", "next": ["q_montar"]},
	"q_montar": {"title": "Montando a banca", "desc": "Volte à banca, descarregue o carrinho e deixe pelo menos 4 produtos expostos com preço.", "next": ["q_freguesia"]},
	"q_freguesia": {"title": "Primeira freguesia", "desc": "Fature R$ 80,00 em vendas. Fique perto da banca para atender — e use o pregão (G)!", "next": ["q_fechar"]},
	"q_fechar": {"title": "Fim de expediente", "desc": "Depois das 13h a feira fecha. Encerre o dia (botão no topo) e confira o relatório.", "next": ["q_ajudante", "q_divida", "q_share"]},
	"q_ajudante": {"title": "Dando conta do recado", "desc": "Contrate um ajudante (tecla H) para atender quando você estiver na CEASA.", "next": []},
	"q_divida": {"title": "A dívida da enchente", "desc": "Quite a dívida com a Cooperativa de Crédito até o fim do dia 20 (tecla F). Ela rende juros de 0,4% ao dia e cobra uma parcela mínima de R$ 300,00 a cada 5 dias. Se não pagar, perde a banca.", "next": [], "main": true},
	"q_share": {"title": "A feira resiste", "desc": "Até o fim do dia 20, feche um dia com 30% ou mais das vendas da feira.", "next": [], "main": true},
	# Epílogo — liberado depois do Capítulo 1
	"q_estrutura": {"title": "Banca de respeito", "desc": "Compre 4 melhorias para a banca (tecla B).", "next": [], "epilogue": true},
	"q_patrimonio": {"title": "Pé-de-meia", "desc": "Chegue a R$ 3.000,00 de patrimônio líquido (caixa + estoque + equipamentos − dívidas).", "next": [], "epilogue": true},
	"q_vertice": {"title": "Fora, Vértice!", "desc": "Venda mais que o Vértice Express: cada dia com 35% da feira vale 1 ponto e com 45% vale 2. Um dia fraco tira 1 ponto; abaixo de 25% zera. Com 3 pontos (4 no Difícil) eles desistem da Vila Esperança.", "next": [], "epilogue": true},
}

const EPILOGUE := ["q_estrutura", "q_patrimonio", "q_vertice"]

## GD-11: metas abertas da região, liberadas junto com o epílogo. Usam os sistemas de
## expansão (circuito, segunda banca, contratos, fiado) e não têm prazo. Progresso em
## `region_progress`; concluídas em c.quests["region_done"].
const REGION_GOALS := {
	"r_circuito": {"title": "Feirante do circuito", "desc": "Venda nas três feiras do circuito: Vila Esperança, Jardim Aurora e Conjunto Operário (cada uma funciona em dias diferentes da semana)."},
	"r_banca2": {"title": "Duas bancas, um nome", "desc": "Tenha a segunda banca com resultado positivo por 7 dias de trabalho seguidos (aba Expansão da banca)."},
	"r_contrato": {"title": "Palavra de feirante", "desc": "Assine um contrato de fornecimento e cumpra até o fim, sem romper."},
	"r_caderninho": {"title": "Caderninho em dia", "desc": "Receba R$ 500,00 de fregueses que compraram fiado."},
	"r_vertice": {"title": "O Vértice não passa", "desc": "Faça o Grupo Vértice desistir da Vila Esperança três vezes — ele sempre volta com outra cara."},
	"r_patrimonio": {"title": "Referência na região", "desc": "Chegue a R$ 20.000,00 de patrimônio líquido."},
	"r_em_dia": {"title": "Nada no prego", "desc": "Fique sem dívida nenhuma (empréstimo, microcrédito e contas a pagar) com R$ 5.000,00 entre caixa e aplicação."},
}
const REGION_ORDER := ["r_circuito", "r_banca2", "r_contrato", "r_caderninho", "r_vertice", "r_patrimonio", "r_em_dia"]


static func region_unlocked(c: Campaign) -> bool:
	return bool(c.flags.get("chapter1_complete", false))


static func region_done(c: Campaign, id: String) -> bool:
	return (c.quests.get("region_done", []) as Array).has(id)


## Progresso legível de uma meta da região: [atual, alvo, texto].
static func region_progress(c: Campaign, id: String) -> Array:
	var b := c.player_business()
	match id:
		"r_circuito":
			var n := (c.flags.get("markets_sold", {}) as Dictionary).size()
			return [n, 3, "%d de 3 feiras" % n]
		"r_banca2":
			var s := int(c.flags.get("branch_streak_best", 0))
			return [s, 7, "melhor sequência: %d de 7 dias" % s]
		"r_contrato":
			var k := int(c.flags.get("contracts_completed", 0))
			return [k, 1, "contratos cumpridos: %d" % k]
		"r_caderninho":
			var f := int(c.flags.get("fiado_received", 0))
			return [f, 50000, "%s de %s" % [Money.fmt(f), Money.fmt(50000)]]
		"r_vertice":
			var d := int(c.flags.get("vertice_defeats", 0))
			return [d, 3, "%d de 3" % d]
		"r_patrimonio":
			var pl := int(b.ledger.balance_sheet()["patrimonio_liquido"])
			return [pl, 2000000, "%s de %s" % [Money.fmt(pl), Money.fmt(2000000)]]
		"r_em_dia":
			var bs := b.ledger.balance_sheet()
			var debt := int(bs["passivo_total"])
			var money := int(bs["caixa"]) + int(bs["aplicacao"])
			var ok := 1 if debt <= 0 and money >= 500000 else 0
			return [ok, 1, ("sem dívidas" if debt <= 0 else "dívidas: %s" % Money.fmt(debt)) + " · caixa + aplicação: %s" % Money.fmt(money)]
	return [0, 1, ""]


static func _check_region(c: Campaign) -> Array:
	if not region_unlocked(c):
		return []
	var done: Array = c.quests.get("region_done", [])
	var now: Array = []
	for id in REGION_ORDER:
		if done.has(id):
			continue
		var p := region_progress(c, id)
		if int(p[0]) >= int(p[1]):
			done.append(id)
			now.append(id)
			c.emit("QUEST_UPDATED", {"quest_id": id, "title": REGION_GOALS[id]["title"]})
	c.quests["region_done"] = done
	if done.size() == REGION_ORDER.size() and not bool(c.flags.get("region_complete", false)):
		c.flags["region_complete"] = true
		c.flags["region_day"] = c.day()
		c.emit("STORY", {"id": "region_complete"})
	return now


static func start(c: Campaign) -> void:
	c.quests = {"active": ["q_heranca"], "done": []}


static func is_done(c: Campaign, id: String) -> bool:
	return (c.quests.get("done", []) as Array).has(id)


static func is_active(c: Campaign, id: String) -> bool:
	return (c.quests.get("active", []) as Array).has(id)


static func _condition(c: Campaign, id: String) -> bool:
	var b := c.player_business()
	match id:
		"q_heranca":
			return bool(c.flags.get("talked_cida", false))
		"q_ceasa":
			return int(c.flags.get("packs_bought", 0)) >= 3
		"q_montar":
			var n := 0
			for pid in b.display:
				if b.inventory.qty(pid, "banca") > 0 and int(b.prices.get(pid, 0)) > 0:
					n += 1
			return n >= 4
		"q_freguesia":
			return b.ledger.balance("receita_vendas") >= 8000
		"q_fechar":
			return int(c.flags.get("days_closed", 0)) >= 1
		"q_ajudante":
			return not c.hired_by(b.id).is_empty()
		"q_divida":
			return b.ledger.balance("emprestimos") <= 0
		"q_share":
			return float(c.flags.get("goal_share", 0.0)) >= float(c.cfg("victory_market_share", 0.3))
		"q_estrutura":
			return b.upgrades.size() >= 4
		"q_patrimonio":
			return int(b.ledger.balance_sheet()["patrimonio_liquido"]) >= 300000
		"q_vertice":
			var v := c.get_business("vertice")
			return bool(c.flags.get("vertice_defeated", false)) or (v != null and not v.active)
	return false


## Regras do Capítulo 1 no fechamento do dia do prazo (GD-04):
## - dívida paga e 30% atingidos antes: vitória completa (já resolvida por `check`);
## - dívida não paga: derrota, com ou sem os 30%;
## - dívida paga sem os 30%: vitória apertada — a banca fica, a meta é registrada como perdida
##   e o epílogo abre normalmente.
static func resolve_deadline(c: Campaign, day: int) -> void:
	if day < int(c.cfg("debt_due_day", 20)) or not c.game_over.is_empty() or bool(c.flags.get("chapter1_complete", false)):
		return
	if c.player_business().ledger.balance("emprestimos") > 0:
		c.game_over = {"victory": false, "reason": "O prazo da Cooperativa venceu. A dívida foi vendida ao Grupo Vértice, que tomou o ponto da Banca da Cida."}
		c.emit("GAME_OVER", c.game_over)
		return
	var active: Array = c.quests.get("active", [])
	var failed: Array = c.quests.get("failed", [])
	if active.has("q_share"):
		active.erase("q_share")
		failed.append("q_share")
	c.quests["active"] = active
	c.quests["failed"] = failed
	_complete_chapter(c, "apertada")
	c.emit("STORY", {"id": "victory_partial"})


static func _complete_chapter(c: Campaign, result: String) -> void:
	c.flags["chapter1_complete"] = true
	c.flags["chapter1_result"] = result
	c.flags["chapter1_day"] = c.day()
	var active: Array = c.quests.get("active", [])
	var done: Array = c.quests.get("done", [])
	for id in EPILOGUE:
		if not done.has(id) and not active.has(id):
			active.append(id)
	c.quests["active"] = active


## Dias que faltam até o prazo do capítulo (0 = hoje é o último dia).
static func days_left(c: Campaign) -> int:
	return int(c.cfg("debt_due_day", 20)) - c.day()


## Verifica e avança missões. Retorna lista de missões concluídas agora.
static func check(c: Campaign) -> Array:
	var completed: Array = []
	var active: Array = c.quests.get("active", [])
	var done: Array = c.quests.get("done", [])
	var changed := true
	while changed:
		changed = false
		for id in active.duplicate():
			if _condition(c, id):
				active.erase(id)
				done.append(id)
				completed.append(id)
				for n in QUESTS[id]["next"]:
					if not done.has(n) and not active.has(n):
						active.append(n)
				changed = true
	c.quests["active"] = active
	c.quests["done"] = done
	for id in completed:
		c.emit("QUEST_UPDATED", {"quest_id": id, "title": QUESTS[id]["title"]})
	if is_done(c, "q_divida") and is_done(c, "q_share") and not bool(c.flags.get("chapter1_complete", false)) and c.game_over.is_empty():
		_complete_chapter(c, "completa")
		c.emit("STORY", {"id": "victory"})
		return completed + check(c)
	if bool(c.flags.get("chapter1_complete", false)) and not bool(c.flags.get("epilogue_complete", false)):
		var all_done := true
		for id in EPILOGUE:
			all_done = all_done and done.has(id)
		if all_done:
			c.flags["epilogue_complete"] = true
			c.flags["epilogue_day"] = c.day()
			c.emit("STORY", {"id": "epilogue"})
	_check_region(c)
	return completed
