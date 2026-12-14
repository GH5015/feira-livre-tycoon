class_name Tutorial
extends RefCounted
## Roteiro do tutorial ("Caderno da Cida"). REF-23: o primeiro dia ensina só o essencial (8 passos);
## o resto vira capítulos curtos que o jogador puxa ligando para a Cida no orelhão (ou que a
## Cida liga para oferecer quando o sistema fica importante). Progresso em campaign.flags:
##   tut_step (índice do passo do primeiro dia), tut_off (desligado), tut_v (versão do roteiro),
##   chap_active (capítulo em andamento), chap_done_<id>, chap_called_<id>, chapobj_<cap>_<obj>,
##   tut_panel_<nome> (painéis já abertos), tut_haggle, tut_speed, tut_start_x/y.
##
## Cada passo: id, icon, title, text, keys (atalhos), target (seta no mapa), ui (seta num botão, REF-21)
## e kind: "action" (conclui sozinho quando a condição é verdadeira) ou "info" (botão "Entendi").

const STEPS := [
	{"id": "andar", "icon": "person", "title": "Bem-vindo à Vila Esperança!",
		"text": "Este caderno vai te ensinar o ofício. Para começar, ande pela feira.",
		"keys": "WASD / setas", "kind": "action"},
	{"id": "cida", "icon": "heart", "title": "Fale com a Dona Cida",
		"text": "Siga a seta amarela até a Dona Cida, ao lado da banca dela, e aperte E para conversar.",
		"keys": "E interagir", "target": "cida", "kind": "action"},
	{"id": "ceasa", "icon": "truck", "title": "Rumo à CEASA",
		"text": "Mercadoria se compra no atacado. Atravesse a avenida e vá ao Galpão do Seu Tonhão, a oeste. Corra: a CEASA fecha às 11h (Espaço pausa, 1–4 acelera).",
		"keys": "siga a seta", "target": "tonhao", "kind": "action"},
	{"id": "comprar", "icon": "crate", "title": "Comprando no atacado",
		"text": "Fale com o Seu Tonhão (E) e compre pelo menos 3 caixas. \"Carregar\" põe no carrinho — olhe o peso no topo da tela. \"Frete\" paga para entregar na banca. Dá para pechinchar com ele uma vez por dia!",
		"keys": "E · Carregar / Frete", "target": "tonhao", "kind": "action"},
	{"id": "montar", "ui": "unload", "icon": "stall", "title": "Montando a banca",
		"text": "Volte à sua banca e aperte E. Use \"Descarregar carrinho\", confira os preços e deixe ao menos 4 produtos expostos. Compare com a coluna Ref.: é o preço médio da feira.",
		"keys": "E na banca", "target": "stall", "kind": "action"},
	{"id": "atender", "icon": "person", "title": "Atendendo a freguesia",
		"text": "Cliente só compra se houver alguém na banca: fique perto dela. A feira abre às 7h. Os balões mostram o que cada freguês quer e como reagiu (coração = gostou, etiqueta = achou caro). Faça sua primeira venda.",
		"keys": "fique na banca", "target": "stall", "kind": "action"},
	{"id": "pechincha", "icon": "haggle", "title": "A arte da pechincha",
		"text": "Alguns fregueses pedem desconto (balão com dinheiro). Você tem poucos segundos: Y aceita, N recusa e C propõe meio a meio — às vezes fecha por mais, às vezes o freguês desiste. Responda a uma pechincha.",
		"keys": "Y · C · N", "target": "stall", "kind": "action"},
	{"id": "encerrar", "ui": "close_day", "icon": "check", "title": "Fim de expediente",
		"text": "A feira fecha às 13h. Clique em \"Encerrar dia\" no topo e leia o relatório: faturamento, custo da mercadoria, despesas e lucro. Depois disso, o resto se aprende por capítulos: é só ligar para a Cida no orelhão.",
		"keys": "Encerrar dia", "kind": "action"},
]

## REF-23: capítulos. `call` é quando a Cida liga oferecendo (dias de feira encerrados);
## `goals` são os objetivos (ids de `objective_done`); `reward` é o conselho que ela dá no fim
## (mais 1 ponto de reputação na banca).
const CHAPTERS := [
	{"id": "ritmo", "icon": "clock", "title": "O ritmo da feira", "call": 1,
		"intro": ["Alô, meu bem? É a Cida. Ontem foi bonito! Hoje te ensino o ritmo do dia: o relógio, o pregão e a xepa.", "Vai fazendo com calma, que eu vou te falando pelo caderno."],
		"goals": [
			{"id": "tempo", "ui": "speed", "title": "Mude a velocidade do tempo", "text": "Espaço pausa e 1–4 aceleram (ou os botões do topo). Acelere a madrugada e vá devagar na hora do movimento.", "keys": "Espaço · 1 2 3 4"},
			{"id": "pregao", "ui": "pregao", "target": "stall", "title": "Grite o pregão", "text": "Perto da banca, aperte G para anunciar as ofertas. Atrai fregueses por meia hora, mas gasta energia (barra verde no topo).", "keys": "G pregão"},
			{"id": "xepa", "ui": "xepa", "target": "stall", "title": "Ligue a xepa", "text": "Depois do meio-dia, na banca (E), ligue \"Xepa\": 40% de desconto para desovar o que vai estragar.", "keys": "E · Xepa"},
		], "reward": "Pregão na hora do pico e xepa no fim: assim a banca volta vazia e o caixa volta cheio."},
	{"id": "contas", "icon": "booklet", "title": "Estoque e contas", "call": 2,
		"intro": ["Alô! Cida de novo. Banca boa é banca que sabe o que tem e quanto deve. Vamos olhar o estoque e as contas?"],
		"goals": [
			{"id": "estoque", "ui": "inventory", "title": "Veja o estoque por lote", "text": "Aperte I. Verdura murcha em 2 dias; o que vence vira prejuízo. A banca vende primeiro o lote mais antigo.", "keys": "I estoque"},
			{"id": "financas", "ui": "finance", "title": "Abra as finanças", "text": "Aperte F: resultado do dia, balanço e a dívida com a Cooperativa, que vence no dia 20. Dá para pagar aos poucos.", "keys": "F finanças"},
		], "reward": "Compre só o que vende em dois ou três dias, e todo dia que sobrar, abata um pouco da dívida."},
	{"id": "vizinhos", "icon": "share", "title": "De olho nos vizinhos", "call": 3,
		"intro": ["Alô, meu bem! O Seu Jorge e a Dona Fátima são gente boa, mas negócio é negócio. Vamos ver o que eles cobram?"],
		"goals": [
			{"id": "mercado", "ui": "market", "title": "Veja a concorrência", "text": "Aperte M: preços nas plaquinhas, participação nas vendas e reputação de cada banca. Muito acima do preço deles espanta freguês.", "keys": "M concorrência"},
		], "reward": "Não precisa ser o mais barato em tudo: seja barato no que todo mundo compara (tomate, batata, cebola) e ganhe no resto."},
	{"id": "melhorias", "icon": "hammer", "title": "Melhorando a banca", "call": 4,
		"intro": ["Alô! Já pensou num toldo novo? Banca bonita vende mais. Dá uma olhada no que dá para comprar."],
		"goals": [
			{"id": "melhorias", "ui": "upgrades", "title": "Veja as melhorias", "text": "Aperte B: toldo, balança, caixa térmica, expositor, carrinho maior e megafone. Custam caro, mas viram patrimônio e rendem mais vendas.", "keys": "B melhorias"},
		], "reward": "Primeiro o que segura mercadoria (caixa térmica, toldo), depois o que atrai freguês."},
	{"id": "ajudante", "icon": "person", "title": "Um ajudante na banca", "call": 5,
		"intro": ["Alô, meu bem? Enquanto você está na CEASA, a banca fica sem ninguém. Um ajudante atende sozinho e até decide pechinchas."],
		"goals": [
			{"id": "ajudante", "ui": "employees", "title": "Conheça os candidatos", "text": "Aperte H para ver quem está disponível, o que cada um faz bem e quanto cobra por dia.", "keys": "H funcionários"},
		], "reward": "Quem atende bem vende mais; quem é confiável não falta. Pague em dia, que ajudante mal pago vai embora."},
	{"id": "telefone", "icon": "phone", "title": "Pedidos pelo orelhão", "call": 6,
		"intro": ["Alô! Sabia que dá para comprar sem ir à CEASA? Outros fornecedores entregam na banca, com frete."],
		"goals": [
			{"id": "telefone", "ui": "suppliers", "target": "phone", "title": "Ligue para os fornecedores", "text": "Use o orelhão na entrada da feira ou aperte P. Compare o preço com o do Seu Tonhão e conte o frete.", "keys": "P fornecedores"},
		], "reward": "Frete vale a pena para o que pesa e não estraga, como grãos e farinha. Verdura fresca, busque você."},
]

## Roteiro antigo (18 passos, até a versão de 13/12/2026), para converter saves.
const OLD_IDS := ["andar", "cida", "tempo", "ceasa", "comprar", "montar", "atender", "pregao", "pechincha",
	"estoque", "mercado", "financas", "xepa", "encerrar", "ajudante", "telefone", "melhorias", "fim"]


static func active(c: Campaign) -> bool:
	if c == null or bool(c.flags.get("tut_off", false)):
		return false
	return step_index(c) < STEPS.size() or chapter_id(c) != ""


## Primeiro dia ainda em andamento (os 8 passos).
static func first_day(c: Campaign) -> bool:
	return c != null and not bool(c.flags.get("tut_off", false)) and step_index(c) < STEPS.size()


static func step_index(c: Campaign) -> int:
	return int(c.flags.get("tut_step", 0))


## Passo atual: do primeiro dia, ou o primeiro objetivo pendente do capítulo em andamento.
static func current(c: Campaign) -> Dictionary:
	if not active(c):
		return {}
	if step_index(c) < STEPS.size():
		return STEPS[step_index(c)]
	var ch := get_chapter(chapter_id(c))
	var goals: Array = ch["goals"]
	var gi := goal_index(c)
	if gi >= goals.size():
		return {}
	var g: Dictionary = (goals[gi] as Dictionary).duplicate()
	g["icon"] = ch["icon"]
	g["kind"] = "action"
	g["chapter"] = ch["id"]
	return g


## Contagem para o caderno: [atual (1..n), total].
static func progress(c: Campaign) -> Array:
	if step_index(c) < STEPS.size():
		return [step_index(c) + 1, STEPS.size()]
	var ch := get_chapter(chapter_id(c))
	return [goal_index(c) + 1, (ch.get("goals", []) as Array).size()]


static func advance(c: Campaign) -> void:
	if step_index(c) < STEPS.size():
		c.flags["tut_step"] = step_index(c) + 1
		return
	var st := current(c)
	if st.is_empty():
		return
	c.flags["chapobj_%s_%s" % [st["chapter"], st["id"]]] = true
	if goal_index(c) >= (get_chapter(str(st["chapter"]))["goals"] as Array).size():
		finish_chapter(c, str(st["chapter"]))


static func turn_off(c: Campaign) -> void:
	c.flags["tut_off"] = true
	c.flags["chap_active"] = ""


static func restart(c: Campaign) -> void:
	c.flags["tut_off"] = false
	c.flags["tut_step"] = 0
	c.flags["chap_active"] = ""


# ------------------------------------------------------------------ capítulos (REF-23)

static func get_chapter(id: String) -> Dictionary:
	for ch in CHAPTERS:
		if str(ch["id"]) == id:
			return ch
	return {}


static func chapter_id(c: Campaign) -> String:
	return str(c.flags.get("chap_active", ""))


static func chapter_done(c: Campaign, id: String) -> bool:
	return bool(c.flags.get("chap_done_" + id, false))


static func goal_index(c: Campaign) -> int:
	var id := chapter_id(c)
	var goals: Array = get_chapter(id).get("goals", [])
	for i in goals.size():
		if not bool(c.flags.get("chapobj_%s_%s" % [id, goals[i]["id"]], false)):
			return i
	return goals.size()


## Começa (ou recomeça) um capítulo. Puxar um capítulo religa o caderno e pula o resto do
## primeiro dia, se o jogador tinha desligado o tutorial no meio.
static func start_chapter(c: Campaign, id: String) -> bool:
	if get_chapter(id).is_empty():
		return false
	c.flags["tut_off"] = false
	c.flags["tut_step"] = maxi(step_index(c), STEPS.size())
	c.flags["chap_active"] = id
	c.flags["chap_called_" + id] = true
	c.flags["chap_started_at"] = c.now
	for g in get_chapter(id)["goals"]:
		c.flags.erase("chapobj_%s_%s" % [id, g["id"]])
		# o objetivo pede o gesto de novo, mesmo que o jogador já tenha feito antes
		match str(g["id"]):
			"tempo":
				c.flags.erase("tut_speed")
			"estoque":
				c.flags.erase("tut_panel_inventory")
			"financas":
				c.flags.erase("tut_panel_finance")
			"mercado":
				c.flags.erase("tut_panel_market")
				c.flags.erase("tut_panel_competitor")
			"ajudante":
				c.flags.erase("tut_panel_employees")
			"telefone":
				c.flags.erase("tut_panel_suppliers")
			"melhorias":
				c.flags.erase("tut_panel_upgrades")
	return true


## Fecha o capítulo: marca feito, dá 1 ponto de reputação (uma vez) e avisa a interface.
static func finish_chapter(c: Campaign, id: String) -> void:
	var ch := get_chapter(id)
	if ch.is_empty():
		return
	var first := not chapter_done(c, id)
	c.flags["chap_done_" + id] = true
	c.flags["chap_active"] = ""
	if first:
		var b := c.player_business()
		b.reputation = clampf(b.reputation + 1.0, 0.0, 100.0)
	c.emit("TUTORIAL_CHAPTER_DONE", {"id": id, "title": ch["title"], "reward": ch["reward"], "first": first})


## Capítulo que a Cida liga para oferecer agora ("" se nenhum): só depois do primeiro dia,
## com o caderno ligado, sem capítulo em andamento e uma ligação por capítulo.
static func chapter_due(c: Campaign) -> String:
	if c == null or first_day(c) or bool(c.flags.get("tut_off", false)) or chapter_id(c) != "":
		return ""
	var closed := int(c.flags.get("days_closed", 0))
	for ch in CHAPTERS:
		var id := str(ch["id"])
		if not chapter_done(c, id) and not bool(c.flags.get("chap_called_" + id, false)) and closed >= int(ch["call"]):
			return id
	return ""


## Converte o progresso do roteiro antigo de 18 passos. Capítulos cujos passos o jogador já
## tinha passado ficam feitos (sem recompensa nova).
static func migrate(c: Campaign) -> void:
	if int(c.flags.get("tut_v", 1)) >= 2:
		return
	c.flags["tut_v"] = 2
	if not c.flags.has("tut_step"):
		return
	var old := int(c.flags["tut_step"])
	var n := 0
	for st in STEPS:
		if OLD_IDS.find(str(st["id"])) < old:
			n += 1
	c.flags["tut_step"] = n
	for ch in CHAPTERS:
		var all_done := true
		for g in ch["goals"]:
			if OLD_IDS.find(str(g["id"])) >= old:
				all_done = false
		if all_done:
			c.flags["chap_done_" + str(ch["id"])] = true


## Marca um painel como já aberto (usado pelos passos "abra o painel X").
static func note_panel(c: Campaign, panel_name: String) -> void:
	if c != null:
		c.flags["tut_panel_" + panel_name] = true


## Condição de conclusão do passo atual. `world` pode ser null (testes).
static func is_done(c: Campaign, world: Node) -> bool:
	var st := current(c)
	if st.is_empty() or st["kind"] == "info":
		return false
	return objective_done(c, world, str(st["id"]), st.has("chapter"))


## Condição de cada objetivo. Nos capítulos (`in_chapter`) a xepa só conta ligada de verdade.
static func objective_done(c: Campaign, world: Node, id: String, in_chapter: bool = false) -> bool:
	var b := c.player_business()
	match id:
		"andar":
			if world == null or world.player == null:
				return false
			if not c.flags.has("tut_start_x"):
				c.flags["tut_start_x"] = world.player.global_position.x
				c.flags["tut_start_y"] = world.player.global_position.y
				return false
			var start := Vector2(float(c.flags["tut_start_x"]), float(c.flags["tut_start_y"]))
			return world.player.global_position.distance_to(start) > 140.0
		"cida":
			return bool(c.flags.get("talked_cida", false))
		"tempo":
			return bool(c.flags.get("tut_speed", false))
		"ceasa":
			if int(c.flags.get("packs_bought", 0)) >= 3:
				return true
			return world != null and world.player != null and world.tonhao != null \
				and world.player.global_position.distance_to(world.tonhao.global_position) < 280.0
		"comprar":
			return int(c.flags.get("packs_bought", 0)) >= 3
		"montar":
			return QuestService.is_done(c, "q_montar")
		"atender":
			return b.ledger.balance("receita_vendas") > 0
		"pregao":
			if in_chapter:
				return int(c.flags.get("last_pregao", -9999)) >= int(c.flags.get("chap_started_at", 0))
			return c.flags.has("last_pregao")
		"pechincha":
			return bool(c.flags.get("tut_haggle", false))
		"estoque":
			return bool(c.flags.get("tut_panel_inventory", false))
		"mercado":
			return bool(c.flags.get("tut_panel_market", false)) or bool(c.flags.get("tut_panel_competitor", false))
		"financas":
			return bool(c.flags.get("tut_panel_finance", false))
		"xepa":
			if in_chapter:
				return b.xepa
			return b.xepa or c.minute_of_day() >= 13 * 60 or int(c.flags.get("days_closed", 0)) >= 1
		"encerrar":
			return int(c.flags.get("days_closed", 0)) >= 1
		"ajudante":
			return bool(c.flags.get("tut_panel_employees", false))
		"telefone":
			return bool(c.flags.get("tut_panel_suppliers", false))
		"melhorias":
			return bool(c.flags.get("tut_panel_upgrades", false))
	return false


## REF-21: botão da interface que o passo atual pede ("" quando não há).
## O HUD registra os seus em `ui_root.ui_targets`; botões de painel usam a meta "tut_target".
static func ui_target(c: Campaign) -> String:
	if not active(c):
		return ""
	var st := current(c)
	return str(st.get("ui", "")) if not st.is_empty() else ""


## Destino da seta de objetivo para o passo atual ("" quando o passo não aponta para nada).
static func target(c: Campaign) -> String:
	var st := current(c)
	return str(st.get("target", "")) if not st.is_empty() else ""
