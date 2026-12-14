class_name RivalLines
extends RefCounted
## REF-24: arco de falas dos rivais. Cada dono tem fala de chegada, aviso de guerra de preços,
## uma por postura (preço, qualidade, enxugar, expansão), trégua e rendição, com 2 ou 3
## variantes. Também monta os sinais de tática ativa que o HUD mostra com os dias.

const SPEAKERS := {"seu_jorge": "Seu Jorge", "emporio_fatima": "Dona Fátima", "vertice": "Augusto Valença"}

const LINES := {
	"seu_jorge": {
		"guerra": ["Desculpa, vizinho, mas freguês meu não vai embora assim não. Baixei tudo!", "Tá levando minha freguesia? Então hoje o tomate é quase de graça aqui!", "Briga boa é na plaquinha. Pode olhar meus preços agora."],
		"tregua": ["Ufa. Chega de vender no osso, né? Volto pro meu preço de sempre.", "Vizinho, trégua? Meu bolso não aguenta mais essa guerra."],
		"preço": ["O povo tá contando moeda. Vou brigar no preço, vizinho.", "Freguês quer barato? Barato vai ter."],
		"qualidade": ["Cansei de vender barato. Agora é mercadoria de primeira e preço justo.", "Quem quer qualidade sabe onde me achar."],
		"enxugar": ["O caixa apertou, vizinho. Vou trazer menos coisa por uns dias.", "Mês difícil. Enxuguei a banca pra não afundar."],
		"expansão": ["Sobrou um dinheirinho: vou vender coisa nova também!", "A banca cresceu, vizinho. Olha a novidade na plaquinha."],
		"fechou": ["Vizinho... não deu. Vou desmontar a banca. Cuida da feira por mim.", "Trinta anos de feira e hoje é o último dia. Boa sorte, viu?"],
	},
	"emporio_fatima": {
		"guerra": ["Meu bem, não leva a mal: preciso dos meus fregueses. Baixei os preços.", "Ah, é assim? Pois no Empório hoje tá tudo em promoção!", "Concorrência boa é essa: quem ganha é o freguês. Confere meus preços."],
		"tregua": ["Pronto, meu bem, já me acertei. Voltei pros preços de antes.", "Chega de promoção, que o Empório tem conta pra pagar."],
		"preço": ["Freguês sumiu? Então o Empório vai ter o melhor preço da rua.", "Vou baixar uns preços pra trazer o povo de volta."],
		"qualidade": ["Mercadoria fina pra quem sabe escolher. O Empório subiu de nível!", "Agora só trago do bom. Quem quer barato, que procure barato."],
		"enxugar": ["Tô segurando as compras, meu bem. A coisa tá difícil.", "O Empório vai ficar menorzinho uns dias, até o caixa respirar."],
		"expansão": ["O Empório cresceu! Tem novidade nas prateleiras.", "Deu certo, meu bem: agora vendo mais coisa."],
		"fechou": ["Meu bem, fechei o Empório. Não tinha mais como. Cuida bem da freguesia.", "Hoje é a última feira do Empório. Obrigada por tudo, viu?"],
	},
	"vertice": {
		"chegada": ["Bom dia, vizinhos. O Vértice Express chegou para modernizar esta feira.", "Preço de atacarejo, balança digital e cartão. Bem-vindos ao futuro da Vila Esperança."],
		"guerra": ["Temos caixa para vender abaixo do custo por meses. Vocês têm?", "Corte de preços autorizado pela diretoria. Nada pessoal.", "O mercado premia escala. Confira nossos preços."],
		"tregua": ["Ajustamos a política de preços. Uma pausa estratégica, apenas.", "A diretoria pediu margem. Por enquanto."],
		"preço": ["Volume é tudo. Vamos baixar mais.", "O consumidor quer preço, e preço é o que o Vértice tem."],
		"qualidade": ["Reposicionamento: linha premium a partir de hoje.", "Trocamos de público-alvo. Qualidade custa."],
		"enxugar": ["Contenção de custos. Medida temporária.", "A matriz cortou o orçamento desta unidade."],
		"expansão": ["Ampliamos o mix. Mais categorias, mais share.", "Novas linhas de produto na Vila Esperança."],
		"retorno": ["Eu disse que voltaria. Nova marca, nova estratégia.", "O Grupo Vértice não desiste de um mercado. Bom dia de novo."],
		"rendicao": ["A operação não atingiu as metas. Por ora. Volto daqui a umas semanas.", "Vocês venceram esta rodada. O Grupo voltará."],
		"defesa_corte": ["Reparei que você manda nesse produto. Vamos ver quanto tempo aguenta o nosso preço.", "Liderança de categoria se combate com preço. Promoção autorizada.", "O freguês é fiel até a segunda plaquinha mais barata."],
		"defesa_expansao": ["Belo circuito o seu. O Vértice Express agora atende todas as feiras da região.", "Você cresceu, nós crescemos junto. Nos vemos nas outras feiras.", "Onde houver freguesia, haverá um Vértice."],
	},
}


static func speaker(business_id: String) -> String:
	return str(SPEAKERS.get(business_id, ""))


## Uma fala do dono para o evento (variante sorteada pelo fluxo "falas_rivais", que não mexe
## na economia). "" quando não há fala.
static func line(c: Campaign, business_id: String, event: String) -> String:
	var opts: Array = (LINES.get(business_id, {}) as Dictionary).get(event, [])
	if opts.is_empty():
		return ""
	return str(opts[c.stream("falas_rivais").randi() % opts.size()])


## "Seu Jorge: “...”" ou "" sem fala.
static func quote(c: Campaign, business_id: String, event: String) -> String:
	var l := line(c, business_id, event)
	return "%s: \u201c%s\u201d" % [speaker(business_id), l] if l != "" else ""


const STANCE_NAMES := {"preço": "brigando no preço", "qualidade": "aposta em qualidade", "enxugar": "enxugando a banca", "expansão": "vendendo coisa nova", "retorno": "de volta com marca nova"}


## Táticas dos rivais em andamento, para o HUD: [{business_id, icon, text}].
static func active_tactics(c: Campaign) -> Array:
	var out: Array = []
	for b in c.active_businesses():
		if b.is_player():
			continue
		var who := speaker(b.id) if b.id != "vertice" else "Vértice"
		if str(b.ai.get("mode", "")) == "guerra de preços":
			var since := int(b.ai.get("war_since", -1))
			var txt := "%s: guerra de preços" % who
			if since > 0:
				txt += " · %dº dia" % (c.day() - since + 1)
			out.append({"business_id": b.id, "icon": "tag", "text": txt})
			continue
		var stance := str(b.ai.get("stance", ""))
		if STANCE_NAMES.has(stance):
			var history: Array = b.ai.get("history", [])
			var left := 6 - (history.size() - int(b.ai.get("reviewed_at", 0)))
			if left > 0 and (history.size() - int(b.ai.get("reviewed_at", 0))) < 6:
				out.append({"business_id": b.id, "icon": "share", "text": "%s: %s · revê em %d dia%s" % [who, STANCE_NAMES[stance], left, "" if left == 1 else "s"]})
	var v := c.get_business("vertice")
	var due := int(c.flags.get("vertice_return_day", -1))
	if v != null and not v.active and due >= 0 and c.day() < due:
		var n := due - c.day()
		out.append({"business_id": "vertice", "icon": "truck", "text": "Vértice fora da feira · volta em %d dia%s" % [n, "" if n == 1 else "s"]})
	var cut: Dictionary = c.flags.get("vertice_cut", {})
	if not cut.is_empty() and c.day() > int(cut["from_day"]) and c.day() <= int(cut["until_day"]):
		var names: Array = []
		for pid in cut["pids"]:
			names.append(c.catalog.get_product(str(pid)).name)
		var left2 := int(cut["until_day"]) - c.day() + 1
		out.append({"business_id": "vertice", "icon": "tag", "text": "Vértice: −%d%% em %s · %d dia%s" % [int(round(float(cut["depth"]) * 100)), ", ".join(names), left2, "" if left2 == 1 else "s"]})
	var poach: Dictionary = c.flags.get("poach", {})
	if not poach.is_empty():
		var e: Employee = c.employees.get(str(poach.get("employee_id", "")))
		if e != null:
			out.append({"business_id": "vertice", "icon": "person", "text": "Vértice quer levar %s · responda hoje (H)" % e.name})
	return out
