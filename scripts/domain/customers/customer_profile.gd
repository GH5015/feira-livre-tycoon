class_name CustomerProfile
extends RefCounted
## Perfil de consumidor (TDD §11). Indivíduos são gerados a partir dos perfis com variação.

var id: String
var name: String
var archetype: String
var weight: float
var budget_min: int
var budget_max: int
var price_sensitivity: float
var quality_demand: float
var prefs: Dictionary = {}
var favorites: Array[String] = []
var items_min: int
var items_max: int
var qty_mult: float
var haggle_chance: float
var xepa_hunter: bool
var hour_from: int
var hour_to: int
var loyalty_bias: float
var color: Color


static func from_dict(d: Dictionary) -> CustomerProfile:
	var c := CustomerProfile.new()
	c.id = str(d["id"])
	c.name = str(d["name"])
	c.archetype = str(d.get("archetype", ""))
	c.weight = float(d.get("weight", 1.0))
	c.budget_min = int(d.get("budget_min", 2000))
	c.budget_max = int(d.get("budget_max", 5000))
	c.price_sensitivity = float(d.get("price_sensitivity", 0.5))
	c.quality_demand = float(d.get("quality_demand", 0.5))
	c.prefs = d.get("prefs", {})
	for f in d.get("favorites", []):
		c.favorites.append(str(f))
	c.items_min = int(d.get("items_min", 1))
	c.items_max = int(d.get("items_max", 3))
	c.qty_mult = float(d.get("qty_mult", 1.0))
	c.haggle_chance = float(d.get("haggle_chance", 0.3))
	c.xepa_hunter = bool(d.get("xepa_hunter", false))
	var hours: Array = d.get("hours", [420, 780])
	c.hour_from = int(hours[0])
	c.hour_to = int(hours[1])
	c.loyalty_bias = float(d.get("loyalty_bias", 0.0))
	c.color = Color.html(str(d.get("color", "#888888")))
	return c


static func load_default() -> Array[CustomerProfile]:
	var out: Array[CustomerProfile] = []
	var data: Variant = DataLoader.load_json("res://data/customers/profiles.json")
	if data is Array:
		for d in data:
			out.append(from_dict(d))
	return out
