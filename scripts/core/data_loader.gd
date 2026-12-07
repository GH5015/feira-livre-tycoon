class_name DataLoader
extends RefCounted
## Carrega conteúdo estático configurável (JSON em res://data).


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Arquivo de dados não encontrado: " + path)
		return null
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		push_error("JSON inválido: " + path)
	return parsed
