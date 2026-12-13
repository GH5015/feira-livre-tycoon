class_name Tutorial
extends RefCounted
## Roteiro do tutorial ("Caderno da Cida"): passos guiados do início da campanha até o jogador
## ter usado todas as mecânicas. O progresso fica em campaign.flags (salvo junto com a campanha):
##   tut_step (índice do passo atual), tut_off (desligado), tut_panel_<nome> (painéis já abertos),
##   tut_haggle (respondeu pechincha), tut_speed (mudou velocidade), tut_start_x/y (posição inicial).
##
## Cada passo: id, icon, title, text (pode usar \n), keys (atalhos mostrados), target (destino da seta)
## e kind: "action" (conclui sozinho quando a condição é verdadeira) ou "info" (botão "Entendi").

const STEPS := [
	{"id": "andar", "icon": "person", "title": "Bem-vindo à Vila Esperança!",
		"text": "Este caderno vai te ensinar o ofício. Para começar, ande pela feira.",
		"keys": "WASD / setas", "kind": "action"},
	{"id": "cida", "icon": "heart", "title": "Fale com a Dona Cida",
		"text": "Siga a seta amarela até a Dona Cida, ao lado da banca dela, e aperte E para conversar.",
		"keys": "E interagir", "target": "cida", "kind": "action"},
	{"id": "tempo", "ui": "speed", "icon": "clock", "title": "O relógio da feira",
		"text": "O tempo corre: a CEASA fecha às 11h e a feira funciona das 7h às 13h. Pause com Espaço ou acelere com 1–4 (ou nos botões do topo). Experimente mudar a velocidade.",
		"keys": "Espaço · 1 2 3 4", "kind": "action"},
	{"id": "ceasa", "icon": "truck", "title": "Rumo à CEASA",
		"text": "Mercadoria se compra no atacado. Atravesse a avenida e vá ao Galpão do Seu Tonhão, a oeste.",
		"keys": "siga a seta", "target": "tonhao", "kind": "action"},
	{"id": "comprar", "icon": "crate", "title": "Comprando no atacado",
		"text": "Fale com o Seu Tonhão (E) e compre pelo menos 3 caixas. \"Carregar\" põe no carrinho — olhe o peso no topo da tela. \"Frete\" paga para entregar na banca. Dá para pechinchar com ele uma vez por dia!",
		"keys": "E · Carregar / Frete", "target": "tonhao", "kind": "action"},
	{"id": "montar", "ui": "unload", "icon": "stall", "title": "Montando a banca",
		"text": "Volte à sua banca e aperte E. Use \"Descarregar carrinho\", confira os preços (−/+) e deixe ao menos 4 produtos expostos. Compare com a coluna Ref.: é o preço médio da feira.",
		"keys": "E na banca", "target": "stall", "kind": "action"},
	{"id": "atender", "icon": "person", "title": "Atendendo a freguesia",
		"text": "Cliente só compra se houver alguém na banca: fique perto dela. A feira abre às 7h. Os balões mostram o que cada freguês quer e como reagiu (coração = gostou, etiqueta = achou caro). Faça sua primeira venda.",
		"keys": "fique na banca", "target": "stall", "kind": "action"},
	{"id": "pregao", "ui": "pregao", "icon": "megaphone", "title": "Grite o pregão!",
		"text": "Perto da banca, aperte G para anunciar as ofertas. Atrai fregueses por meia hora, mas cansa: gasta energia (barra verde no topo).",
		"keys": "G pregão", "target": "stall", "kind": "action"},
	{"id": "pechincha", "icon": "haggle", "title": "A arte da pechincha",
		"text": "Alguns fregueses pedem desconto (balão com dinheiro). Você tem poucos segundos: Y aceita, N recusa e C propõe meio a meio — às vezes fecha por mais, às vezes o freguês desiste. Responda a uma pechincha.",
		"keys": "Y · C · N", "target": "stall", "kind": "action"},
	{"id": "estoque", "ui": "inventory", "icon": "booklet", "title": "Estoque e validade",
		"text": "Aperte I para ver o estoque por lote. Verdura murcha em 2 dias; o que vence vira prejuízo. A banca vende primeiro o lote mais antigo.",
		"keys": "I estoque", "kind": "action"},
	{"id": "mercado", "ui": "market", "icon": "share", "title": "De olho na concorrência",
		"text": "Aperte M para ver os vizinhos: preços nas plaquinhas, participação nas vendas e reputação. Ficar muito acima do preço deles espanta freguês.",
		"keys": "M concorrência", "kind": "action"},
	{"id": "financas", "ui": "finance", "icon": "cash", "title": "As contas da banca",
		"text": "Aperte F: resultado do dia, balanço e a dívida de R$ 2.000,00 com a Cooperativa, que vence no dia 20. Dá para pagar aos poucos por lá.",
		"keys": "F finanças", "kind": "action"},
	{"id": "xepa", "ui": "xepa", "icon": "tag", "title": "Hora da xepa",
		"text": "Depois do meio-dia vem a xepa: na banca (E), ligue \"Xepa\" para dar 40% de desconto e desovar o que vai estragar. Ligue a xepa ou espere a feira fechar.",
		"keys": "E · Xepa", "target": "stall", "kind": "action"},
	{"id": "encerrar", "ui": "close_day", "icon": "check", "title": "Fim de expediente",
		"text": "A feira fecha às 13h. Clique em \"Encerrar dia\" no topo e leia o relatório: faturamento, custo da mercadoria, despesas e lucro.",
		"keys": "Encerrar dia", "kind": "action"},
	{"id": "ajudante", "ui": "employees", "icon": "person", "title": "Um ajudante na banca",
		"text": "Enquanto você está na CEASA, a banca fica sem atendimento. Aperte H para ver quem está disponível: um ajudante atende sozinho e até decide pechinchas.",
		"keys": "H funcionários", "kind": "action"},
	{"id": "telefone", "ui": "suppliers", "icon": "phone", "title": "Pedidos pelo orelhão",
		"text": "Outros fornecedores só vendem por telefone e entregam na banca com frete. Use o orelhão na entrada da feira ou aperte P.",
		"keys": "P fornecedores", "target": "phone", "kind": "action"},
	{"id": "melhorias", "ui": "upgrades", "icon": "hammer", "title": "Melhorando a banca",
		"text": "Aperte B: toldo, balança, caixa térmica, expositor, carrinho maior e megafone. Custam caro, mas viram patrimônio e rendem mais vendas.",
		"keys": "B melhorias", "kind": "action"},
	{"id": "fim", "ui": "quests", "icon": "star", "title": "Pronto para a feira!",
		"text": "Missões ficam em J e a ajuda em F1. F5 salva e F9 carrega (o jogo também salva sozinho ao fim do dia). Agora é com você: quite a dívida e faça a feira resistir ao Grupo Vértice!",
		"keys": "J · F1 · F5", "kind": "info"},
]


static func active(c: Campaign) -> bool:
	return c != null and not bool(c.flags.get("tut_off", false)) and step_index(c) < STEPS.size()


static func step_index(c: Campaign) -> int:
	return int(c.flags.get("tut_step", 0))


static func current(c: Campaign) -> Dictionary:
	return STEPS[step_index(c)] if active(c) else {}


static func advance(c: Campaign) -> void:
	c.flags["tut_step"] = step_index(c) + 1


static func turn_off(c: Campaign) -> void:
	c.flags["tut_off"] = true


static func restart(c: Campaign) -> void:
	c.flags["tut_off"] = false
	c.flags["tut_step"] = 0


## Marca um painel como já aberto (usado pelos passos "abra o painel X").
static func note_panel(c: Campaign, panel_name: String) -> void:
	if c != null:
		c.flags["tut_panel_" + panel_name] = true


## Condição de conclusão do passo atual. `world` pode ser null (testes).
static func is_done(c: Campaign, world: Node) -> bool:
	var st := current(c)
	if st.is_empty() or st["kind"] == "info":
		return false
	var b := c.player_business()
	match str(st["id"]):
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
