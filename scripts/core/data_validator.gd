class_name DataValidator
extends RefCounted
## Confere os arquivos de dados (res://data) antes de qualquer campanha começar.
## Um JSON quebrado num patch não pode virar, em silêncio, uma feira sem fornecedores:
## o jogo mostra o erro no menu e não inicia campanha.

const FILES := {
	"products": "res://data/products/products.json",
	"suppliers": "res://data/suppliers/suppliers.json",
	"profiles": "res://data/customers/profiles.json",
	"employees": "res://data/employees/candidates.json",
	"balancing": "res://data/balancing/balancing.json",
}
const EXPECTED_TYPE := {
	"products": TYPE_ARRAY, "suppliers": TYPE_ARRAY, "profiles": TYPE_ARRAY,
	"employees": TYPE_ARRAY, "balancing": TYPE_DICTIONARY,
}
const BALANCING_KEYS := [
	"starting_cash", "starting_debt", "starting_equipment", "start_day_minute",
	"feira_open", "feira_close", "auto_close_day", "debt_due_day", "upgrades",
]


## Lê e valida todos os arquivos. Lista vazia = dados íntegros.
static func validate_files() -> Array[String]:
	var errors: Array[String] = []
	var data := {}
	for key in FILES:
		var path: String = FILES[key]
		if not FileAccess.file_exists(path):
			errors.append("Arquivo ausente: %s" % path)
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed == null or typeof(parsed) != EXPECTED_TYPE[key]:
			errors.append("Arquivo ilegível ou em formato inesperado: %s" % path)
			continue
		data[key] = parsed
	if errors.is_empty():
		errors.append_array(validate(data))
	return errors


## Regras de conteúdo sobre dados já lidos (testável sem arquivos).
static func validate(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var product_ids := {}
	var products: Array = data.get("products", [])
	if products.is_empty():
		errors.append("products.json: nenhum produto.")
	for p in products:
		if not _has_keys(p, ["id", "name", "category", "unit", "base_price"]):
			errors.append("products.json: produto sem id/name/category/unit/base_price: %s" % _short(p))
			continue
		if product_ids.has(str(p["id"])):
			errors.append("products.json: id repetido '%s'." % p["id"])
		product_ids[str(p["id"])] = true
		if int(p["base_price"]) <= 0:
			errors.append("products.json: '%s' com preço base inválido." % p["id"])

	var suppliers: Array = data.get("suppliers", [])
	if suppliers.is_empty():
		errors.append("suppliers.json: nenhum fornecedor.")
	for s in suppliers:
		if not _has_keys(s, ["id", "name"]):
			errors.append("suppliers.json: fornecedor sem id/name: %s" % _short(s))
			continue
		var items: Variant = (s as Dictionary).get("items", {})
		if not (items is Dictionary) or (items as Dictionary).is_empty():
			errors.append("suppliers.json: '%s' não vende nada." % s["id"])
			continue
		for pid in items:
			if not product_ids.has(str(pid)):
				errors.append("suppliers.json: '%s' vende produto desconhecido '%s'." % [s["id"], pid])

	var profiles: Array = data.get("profiles", [])
	if profiles.is_empty():
		errors.append("profiles.json: nenhum perfil de freguês.")
	for pr in profiles:
		if not _has_keys(pr, ["id", "name"]):
			errors.append("profiles.json: perfil sem id/name: %s" % _short(pr))
			continue
		for f in (pr as Dictionary).get("favorites", []):
			if not product_ids.has(str(f)):
				errors.append("profiles.json: '%s' tem favorito desconhecido '%s'." % [pr["id"], f])
		var hours: Variant = (pr as Dictionary).get("hours", [420, 780])
		if not (hours is Array) or (hours as Array).size() != 2:
			errors.append("profiles.json: '%s' com horário inválido." % pr["id"])

	for e in data.get("employees", []):
		if not _has_keys(e, ["id", "name"]):
			errors.append("candidates.json: funcionário sem id/name: %s" % _short(e))

	var bal: Dictionary = data.get("balancing", {})
	for k in BALANCING_KEYS:
		if not bal.has(k):
			errors.append("balancing.json: falta a chave '%s'." % k)
	for u in bal.get("upgrades", []):
		if not _has_keys(u, ["id", "name", "price", "description"]):
			errors.append("balancing.json: melhoria sem id/name/price/description: %s" % _short(u))
	return errors


static func _has_keys(v: Variant, keys: Array) -> bool:
	if not (v is Dictionary):
		return false
	for k in keys:
		if not (v as Dictionary).has(k):
			return false
	return true


static func _short(v: Variant) -> String:
	var s := JSON.stringify(v)
	return s if s.length() <= 80 else s.substr(0, 77) + "..."
