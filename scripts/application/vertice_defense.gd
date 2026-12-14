class_name VerticeDefense
extends RefCounted
## REF-06: o Vértice reage ao que o jogador faz, cada defesa com fala do Augusto.
##   corte      — o jogador domina um produto (metade ou mais das unidades vendidas na feira):
##                o Vértice baixa o preço dos 3 produtos mais vendidos do jogador por alguns dias.
##   assedio    — oferta de salário a um ajudante (StaffService.poach_check, REF-24).
##   expansao   — o jogador abre a segunda banca: o Vértice passa a ir a
##                todas as feiras do circuito e disputa a freguesia da segunda banca.
##   desistencia — por faixa de vitória (DayService._vertice_pressure).
## Intensidade (desconto, duração, freguesia da 2ª banca, pontos para desistir) vem da dificuldade.

const DOMINATE_SHARE := 0.5
const DOMINATE_MIN_UNITS := 12
const KINDS := ["corte", "assedio", "expansao", "desistencia"]


static func count(c: Campaign, kind: String) -> int:
	return int((c.flags.get("vertice_defenses", {}) as Dictionary).get(kind, 0))


static func note(c: Campaign, kind: String) -> void:
	var d: Dictionary = c.flags.get("vertice_defenses", {})
	d[kind] = int(d.get(kind, 0)) + 1
	c.flags["vertice_defenses"] = d


## Fechamento do dia (depois da participação de mercado).
static func close_day(c: Campaign) -> void:
	var v := c.get_business("vertice")
	if v == null or not v.active:
		return
	_check_cut(c, v)
	_check_expansion(c, v)


## Produto que o jogador domina hoje, ou "".
static func dominated(c: Campaign) -> String:
	var pb := c.player_business()
	var mine: Dictionary = pb.day_stats.get("sold_units", {})
	var best := ""
	for pid in mine:
		var total := 0
		for b in c.active_businesses():
			total += int((b.day_stats.get("sold_units", {}) as Dictionary).get(pid, 0))
		var m := int(mine[pid])
		if m >= DOMINATE_MIN_UNITS and total > 0 and float(m) / total >= DOMINATE_SHARE and (best == "" or m > int(mine[best])):
			best = pid
	return best


static func _check_cut(c: Campaign, v: Business) -> void:
	if not v.is_open:
		return
	var cut: Dictionary = c.flags.get("vertice_cut", {})
	if not cut.is_empty() and c.day() <= int(cut["until_day"]):
		return
	if c.day() < int(c.flags.get("vertice_cut_ready", 0)):
		return
	var dom := dominated(c)
	if dom == "":
		return
	var mine: Dictionary = c.player_business().day_stats.get("sold_units", {})
	var pids: Array = mine.keys()
	pids.sort_custom(func(a: String, b: String) -> bool: return int(mine[a]) > int(mine[b]))
	pids = pids.slice(0, 3)
	var days := int(c.cfg("vertice_cut_days", 3))
	var depth := float(c.cfg("vertice_cut_depth", 0.15))
	c.flags["vertice_cut"] = {"pids": pids, "from_day": c.day(), "until_day": c.day() + days, "depth": depth}
	c.flags["vertice_cut_ready"] = c.day() + days + int(c.cfg("vertice_cut_cooldown", 7))
	note(c, "corte")
	var names: Array = []
	for pid in pids:
		names.append(c.catalog.get_product(pid).name.to_lower())
	var text := "O Vértice vai baixar %d%% em %s pelos próximos %d dias, porque você domina o %s." % [int(round(depth * 100)), ", ".join(names), days, c.catalog.get_product(dom).name.to_lower()]
	MarketEvents.radio(c, "Vértice anuncia promoção de %s." % ", ".join(names))
	c.emit("VERTICE_DEFENSE", {"kind": "corte", "text": text, "pids": pids})


static func _check_expansion(c: Campaign, v: Business) -> void:
	if c.flags.has("vertice_expanded"):
		return
	# Só a segunda banca dispara: a banca principal já roda as 3 feiras do circuito na 1ª semana.
	if ExpansionService.branch(c.player_business()).is_empty():
		return
	var why := "banca2"
	c.flags["vertice_expanded"] = {"day": c.day(), "why": why}
	note(c, "expansao")
	var text := "O Vértice Express agora vai a todas as feiras do circuito%s." % (" e disputa a freguesia da sua segunda banca (−%d%%)" % int(round(float(c.cfg("vertice_branch_cut", 0.12)) * 100)) if why == "banca2" else "")
	MarketEvents.radio(c, "Vértice Express abre banca em todas as feiras do circuito.")
	c.emit("VERTICE_DEFENSE", {"kind": "expansao", "text": text})


## Faixa de vitória: pontos ganhos hoje pela participação do jogador (REF-06).
static func pressure_points(my_share: float, vertice_share: float) -> int:
	if my_share <= vertice_share:
		return 0
	if my_share >= 0.45:
		return 2
	return 1 if my_share >= 0.35 else 0
