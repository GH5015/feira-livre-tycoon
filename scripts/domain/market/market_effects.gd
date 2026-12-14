class_name MarketEffects
extends RefCounted
## Leitura dos efeitos ativos de eventos de mercado (REF-05) e das defesas do Vértice (REF-06),
## guardados em `c.flags`. Só consulta: quem cria e encerra é MarketEvents / VerticeDefense.
## Sem evento ativo, todo multiplicador é exatamente 1.0 (a economia não muda).


static func events(c: Campaign) -> Array:
	return (c.flags.get("mkt", {}) as Dictionary).get("events", [])


## Evento ativo de um tipo para o produto na feira de hoje ({} se não há).
static func active(c: Campaign, kind: String, pid: String) -> Dictionary:
	var here := str(MarketCircuit.today(c).get("id", ""))
	for ev in events(c):
		if str(ev["kind"]) == kind and str(ev["product_id"]) == pid and int(ev["until_day"]) >= c.day() and int(ev.get("from_day", 0)) <= c.day():
			if str(ev.get("market_id", "")) in ["", here]:
				return ev
	return {}


## Procura reprimida: peso maior do produto na lista de compras.
static func demand_mult(c: Campaign, pid: String) -> float:
	var ev := active(c, "procura", pid)
	return float(ev["mult"]) if not ev.is_empty() else 1.0


## Saturação: o freguês espera o produto mais barato (preço de referência menor).
static func ref_mult(c: Campaign, pid: String) -> float:
	var ev := active(c, "saturacao", pid)
	return float(ev["mult"]) if not ev.is_empty() else 1.0


## REF-06: desconto do Vértice no produto hoje (0 sem corte).
static func vertice_cut(c: Campaign, b: Business, pid: String) -> float:
	if b.id != "vertice":
		return 0.0
	var cut: Dictionary = c.flags.get("vertice_cut", {})
	if cut.is_empty() or c.day() <= int(cut["from_day"]) or c.day() > int(cut["until_day"]):
		return 0.0
	return float(cut["depth"]) if (cut["pids"] as Array).has(pid) else 0.0


## REF-06: fração da freguesia da segunda banca que o Vértice leva depois de se expandir.
static func vertice_branch_cut(c: Campaign) -> float:
	var v := c.get_business("vertice")
	if v == null or not v.active or not c.flags.has("vertice_expanded"):
		return 0.0
	return float(c.cfg("vertice_branch_cut", 0.12))
