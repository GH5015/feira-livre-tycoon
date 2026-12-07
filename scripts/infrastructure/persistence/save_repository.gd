class_name SaveRepository
extends RefCounted
## Persistência versionada em JSON (TDD §22). Grava em arquivo temporário e troca de forma
## atômica, mantém backup do salvamento anterior e recupera do backup se o principal corromper.
## A interface é independente do formato: uma implementação SQLite pode substituí-la depois.

const SAVE_DIR := "user://saves"
const FORMAT := "feira_livre_tycoon_save"


static func slot_path(slot: String) -> String:
	return "%s/%s.json" % [SAVE_DIR, slot]


static func exists(slot: String) -> bool:
	return FileAccess.file_exists(slot_path(slot)) or FileAccess.file_exists(slot_path(slot) + ".bak")


static func save(campaign: Campaign, slot: String) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var payload := {
		"format": FORMAT,
		"version": Campaign.VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"day": campaign.day(),
		"campaign": campaign.to_dict(),
	}
	var text := JSON.stringify(payload)
	var path := slot_path(slot)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "reason": "Não foi possível gravar (%s)." % error_string(FileAccess.get_open_error())}
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		return {"ok": false, "reason": "Falha ao finalizar o salvamento (%s)." % error_string(err)}
	return {"ok": true, "path": path}


static func load_campaign(slot: String, catalog: ProductCatalog, config: Dictionary, profiles: Array[CustomerProfile]) -> Dictionary:
	var path := slot_path(slot)
	for candidate in [path, path + ".bak"]:
		var data := _read(candidate)
		if data.is_empty():
			continue
		data = migrate(data)
		if data.is_empty():
			continue
		var c := Campaign.from_dict(data["campaign"], catalog, config, profiles)
		var integrity := verify(c)
		if not integrity["ok"]:
			push_warning("Salvamento com inconsistência: %s" % integrity["reason"])
			continue
		return {"ok": true, "campaign": c, "recovered": candidate != path}
	return {"ok": false, "reason": "Nenhum salvamento válido encontrado."}


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or parsed.get("format", "") != FORMAT:
		return {}
	return parsed


## Migração de versões antigas do salvamento.
static func migrate(data: Dictionary) -> Dictionary:
	var v := int(data.get("version", 1))
	if v > Campaign.VERSION:
		push_error("Salvamento de versão mais nova (%d)." % v)
		return {}
	if v < 2:
		# v1 não tinha eventos econômicos nem histórico de mercado
		var camp: Dictionary = data["campaign"]
		if not camp.has("economic_events"):
			camp["economic_events"] = []
		if not camp.has("market_history"):
			camp["market_history"] = []
		data["version"] = 2
	return data


## Verificação de dados: razões balanceados, estoque não negativo e custo coerente com a contabilidade.
static func verify(c: Campaign) -> Dictionary:
	for id in c.businesses:
		var b: Business = c.businesses[id]
		if not b.ledger.is_balanced():
			return {"ok": false, "reason": "Razão desbalanceado em %s" % b.name}
		for l in b.inventory.lots:
			if l.qty < 0:
				return {"ok": false, "reason": "Estoque negativo em %s" % b.name}
		if b.inventory.total_value() != b.ledger.balance("estoque"):
			return {"ok": false, "reason": "Estoque físico (%d) difere do contábil (%d) em %s" % [b.inventory.total_value(), b.ledger.balance("estoque"), b.name]}
	return {"ok": true}
