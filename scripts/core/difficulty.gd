class_name Difficulty
extends RefCounted
## Predefinições de dificuldade (GD-07). Cada uma sobrepõe chaves do balanceamento; a campanha
## guarda só o id (flags.difficulty) e `Campaign.cfg` consulta a sobreposição primeiro.

const ORDER := ["tranquilo", "normal", "dificil"]
static var _data: Dictionary = {}


static func all() -> Dictionary:
	if _data.is_empty():
		var d: Variant = DataLoader.load_json("res://data/balancing/difficulty.json")
		_data = d if d is Dictionary else {}
		if not _data.has("normal"):
			_data["normal"] = {"name": "Normal", "blurb": "", "overrides": {}}
	return _data


static func overrides(id: String) -> Dictionary:
	return (all().get(id, all()["normal"]) as Dictionary).get("overrides", {})


static func display_name(id: String) -> String:
	return str((all().get(id, all()["normal"]) as Dictionary).get("name", id))
