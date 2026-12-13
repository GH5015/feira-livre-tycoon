class_name PlaytestLog
extends RefCounted
## QA-06: registro local de playtest. Desligado por padrão (Opções → "Registro de playtest").
## Nada sai do computador: grava uma linha JSON por dia fechado (e no fim de capítulo/campanha)
## em user://playtest/partida_<seed>.jsonl. O botão nas opções só abre a pasta.
##
## Cada linha responde às metas de playtest do plano: passo do tutorial, lições vistas,
## sistemas da Fase 3 usados, dívida, participação, perdas de freguês e o desfecho.

const DIR := "user://playtest"


static func path_for(c: Campaign) -> String:
	return "%s/partida_%d.jsonl" % [DIR, c.seed_value]


## Fotografia do estado da campanha (pura: não grava nada). `kind`: "dia", "capitulo", "fim".
static func snapshot(c: Campaign, kind: String, report: Dictionary = {}) -> Dictionary:
	var b := c.player_business()
	var bs := b.ledger.balance_sheet()
	var lessons: Array = []
	for k in c.flags:
		if str(k).begins_with("lesson_"):
			lessons.append(str(k).trim_prefix("lesson_"))
	lessons.sort()
	var systems: Array = []
	if ExpansionService.has_kombi(b):
		systems.append("kombi")
	if not ExpansionService.branch(b).is_empty():
		systems.append("banca2")
	if not ExpansionService.contracts(b).is_empty() or int(c.flags.get("contracts_completed", 0)) > 0:
		systems.append("contrato")
	if b.fiado or int(bs.get("fiado", 0)) > 0:
		systems.append("fiado")
	if not b.micro.is_empty():
		systems.append("microcredito")
	if int(bs.get("aplicacao", 0)) > 0:
		systems.append("aplicacao")
	if b.auto_haggle > 0:
		systems.append("pechincha_auto")
	if (c.flags.get("markets_sold", {}) as Dictionary).size() > 1:
		systems.append("circuito")
	return {
		"tipo": kind,
		"dia": c.day(),
		"dificuldade": str(c.flags.get("difficulty", "normal")),
		"hora_real": Time.get_datetime_string_from_system(),
		"tutorial_passo": Tutorial.step_index(c),
		"tutorial_desligado": bool(c.flags.get("tut_off", false)),
		"licoes": lessons,
		"sistemas": systems,
		"divida": int(bs.get("emprestimos", 0)),
		"caixa": int(bs.get("caixa", 0)),
		"patrimonio": int(bs.get("patrimonio_liquido", 0)),
		"participacao": snappedf(float(report.get("share", 0.0)), 0.001),
		"faturamento_dia": int((report.get("dre", {}) as Dictionary).get("faturamento", 0)),
		"resultado_dia": int((report.get("dre", {}) as Dictionary).get("resultado", 0)),
		"atendidos": int(report.get("served", 0)),
		"perdidos": int(report.get("lost", 0)),
		"pechinchas_respondidas": int(c.flags.get("haggles_answered", 0)),
		"melhorias": b.upgrades.size(),
		"missoes_feitas": (c.quests.get("done", []) as Array).size(),
		"metas_regiao": (c.quests.get("region_done", []) as Array).size(),
		"capitulo": str(c.flags.get("chapter1_result", "")),
		"fim": c.game_over.duplicate(),
	}


static func append(c: Campaign, kind: String, report: Dictionary = {}) -> bool:
	if c == null:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var p := path_for(c)
	var f := FileAccess.open(p, FileAccess.READ_WRITE if FileAccess.file_exists(p) else FileAccess.WRITE)
	if f == null:
		return false
	f.seek_end()
	f.store_line(JSON.stringify(snapshot(c, kind, report)))
	f.close()
	return true


static func open_folder() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	OS.shell_open(ProjectSettings.globalize_path(DIR))
