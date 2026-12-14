class_name MarketCircuit
extends RefCounted
## Circuito semanal (GD-01a): a banca roda três feiras, uma por dia da semana. Cada feira tem
## o seu público (pesos dos perfis), movimento, taxa da prefeitura e concorrentes que vêm nela.
## Dados em res://data/markets/markets.json; nada disso vai no save (deriva do dia).

static var _cache: Array = []


static func all() -> Array:
	if _cache.is_empty():
		var d: Variant = DataLoader.load_json("res://data/markets/markets.json")
		_cache = d if d is Array else []
		if _cache.is_empty():
			_cache = [{"id": "vila_esperanca", "name": "Feira da Vila Esperança", "weekdays": [0, 1, 2, 3, 4, 5, 6], "crowd": 1.0, "fee": 1500, "profiles": {}, "competitors": []}]
	return _cache


## Índice do dia da semana (0 = domingo), igual ao do Clock.
static func weekday(day: int) -> int:
	return (day + 1) % 7


static func for_day(day: int) -> Dictionary:
	var wd := weekday(day)
	for m in all():
		if (m["weekdays"] as Array).has(float(wd)) or (m["weekdays"] as Array).has(wd):
			return m
	return all()[0]


static func today(c: Campaign) -> Dictionary:
	return for_day(c.day())


## A concorrente vem à feira de hoje? (Sem lista = vem em todas.)
static func attends(c: Campaign, b: Business) -> bool:
	if b.is_player():
		return true
	if b.id == "vertice" and c.flags.has("vertice_expanded"):   # REF-06: expandiu para o circuito
		return true
	var comp: Array = today(c).get("competitors", [])
	return comp.is_empty() or comp.has(b.id)


static func profile_mult(c: Campaign, profile_id: String) -> float:
	return float((today(c).get("profiles", {}) as Dictionary).get(profile_id, 1.0))
