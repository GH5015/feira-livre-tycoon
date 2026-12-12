class_name SaveRepository
extends RefCounted
## Persistência versionada em JSON (TDD §22). Grava em arquivo temporário e troca de forma
## atômica, mantém backup do salvamento anterior e recupera do backup se o principal corromper.
## A interface é independente do formato: uma implementação SQLite pode substituí-la depois.

const SAVE_DIR := "user://saves"
const FORMAT := "feira_livre_tycoon_save"


static func slot_path(slot: String) -> String:
	return "%s/%s.json" % [SAVE_DIR, slot]


static func meta_path(slot: String) -> String:
	return "%s/%s.meta.json" % [SAVE_DIR, slot]


static func exists(slot: String) -> bool:
	return FileAccess.file_exists(slot_path(slot)) or FileAccess.file_exists(slot_path(slot) + ".bak")


## Resumo de um espaço de save para listas e para achar o mais recente, sem ler o save inteiro.
## {} se o espaço estiver vazio. Saves antigos sem arquivo de resumo são lidos uma vez.
static func read_meta(slot: String) -> Dictionary:
	if not exists(slot):
		return {}
	var parsed: Variant = null
	if FileAccess.file_exists(meta_path(slot)):
		parsed = JSON.parse_string(FileAccess.get_file_as_string(meta_path(slot)))
	if parsed is Dictionary:
		return parsed
	var main := slot_path(slot) if FileAccess.file_exists(slot_path(slot)) else slot_path(slot) + ".bak"
	var data := _read(main)
	var meta := {"unix": FileAccess.get_modified_time(main), "saved_at": str(data.get("saved_at", "")), "day": int(data.get("day", 0)),
		"date": "", "cash": 0, "ended": false, "legacy": true}
	return meta


## Move um espaço (save, backup e resumo) para outro nome, apagando o destino.
static func move_slot(from_slot: String, to_slot: String) -> void:
	delete_slot(to_slot)
	for pair in [[slot_path(from_slot), slot_path(to_slot)], [slot_path(from_slot) + ".bak", slot_path(to_slot) + ".bak"], [meta_path(from_slot), meta_path(to_slot)]]:
		if FileAccess.file_exists(pair[0]):
			DirAccess.rename_absolute(pair[0], pair[1])


static func delete_slot(slot: String) -> void:
	for p in [slot_path(slot), slot_path(slot) + ".bak", slot_path(slot) + ".tmp", meta_path(slot)]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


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
	var pb := campaign.player_business()
	var meta := {"unix": Time.get_unix_time_from_system(), "saved_at": payload["saved_at"], "day": campaign.day(),
		"date": campaign.date_label(), "time": Clock.hhmm(campaign.minute_of_day()), "cash": pb.cash() if pb else 0,
		"ended": not campaign.game_over.is_empty(), "version": Campaign.VERSION}
	var mf := FileAccess.open(meta_path(slot), FileAccess.WRITE)
	if mf:
		mf.store_string(JSON.stringify(meta))
		mf.close()
	return {"ok": true, "path": path}


static func load_campaign(slot: String, catalog: ProductCatalog, config: Dictionary, profiles: Array[CustomerProfile]) -> Dictionary:
	var path := slot_path(slot)
	var problem := "arquivo ausente ou ilegível"
	for candidate in [path, path + ".bak"]:
		var data := _read(candidate)
		if data.is_empty():
			continue
		data = migrate(data)
		if data.is_empty():
			problem = "versão desconhecida"
			continue
		var shape := SaveValidator.check(data.get("campaign"), catalog)
		if shape != "":
			problem = shape
			push_warning("Salvamento danificado (%s): %s" % [candidate.get_file(), shape])
			continue
		var c := Campaign.from_dict(data["campaign"], catalog, config, profiles)
		var integrity := verify(c)
		if not integrity["ok"]:
			problem = integrity["reason"]
			push_warning("Salvamento com inconsistência: %s" % integrity["reason"])
			continue
		return {"ok": true, "campaign": c, "recovered": candidate != path}
	return {"ok": false, "reason": "Este salvamento e o backup dele estão danificados (%s). Tente outro em Carregar..., por exemplo um automático." % problem}


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or parsed.get("format", "") != FORMAT or not _is_num(parsed.get("version", 1)):
		return {}
	return parsed


static func _is_num(v: Variant) -> bool:
	return v is int or v is float


## Migração de versões antigas do salvamento.
static func migrate(data: Dictionary) -> Dictionary:
	var v := int(data.get("version", 1))
	if v > Campaign.VERSION:
		push_error("Salvamento de versão mais nova (%d)." % v)
		return {}
	if not (data.get("campaign") is Dictionary):
		return {}
	if v < 2:
		# v1 não tinha eventos econômicos nem histórico de mercado
		var camp: Dictionary = data["campaign"]
		if not camp.has("economic_events"):
			camp["economic_events"] = []
		if not camp.has("market_history"):
			camp["market_history"] = []
		data["version"] = 2
	if int(data["version"]) < 3:
		# v2 guardava todos os lançamentos; Ledger.from_dict reconstrói saldos e totais diários.
		data["version"] = 3
	if int(data["version"]) < 4:
		# v3 guardava fornecedores e funcionários inteiros; Campaign.from_dict ainda lê esse formato.
		data["version"] = 4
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
		if FinanceService.payables_total(b) != b.ledger.balance("contas_pagar"):
			return {"ok": false, "reason": "Contas a pagar (%d) diferem do razão (%d) em %s" % [FinanceService.payables_total(b), b.ledger.balance("contas_pagar"), b.name]}
		if CreditService.receivables_total(b) != b.ledger.balance("fiado"):
			return {"ok": false, "reason": "Fiado (%d) difere do razão (%d) em %s" % [CreditService.receivables_total(b), b.ledger.balance("fiado"), b.name]}
		if not b.assets.is_empty():
			var book := 0
			for k in b.assets:
				book += int(b.assets[k]["book"])
			if book != b.ledger.balance("equipamentos"):
				return {"ok": false, "reason": "Equipamentos (%d) diferem do razão (%d) em %s" % [book, b.ledger.balance("equipamentos"), b.name]}
	return {"ok": true}
