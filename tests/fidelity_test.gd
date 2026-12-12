extends SceneTree
## QA-01 / TEC-05: o mesmo dia 1 (mesma seed, mesmo bot) na cena real e na simulação sem tela.
## Executar:  godot --headless --fixed-fps 60 --path . -s res://tests/fidelity_test.gd [-- seed]
## Critérios: faturamento do dia 1 diverge menos de 10%; a simulação repete razões idênticos
## com a mesma seed (10 dias). Usa um slot de save próprio: nunca toca na campanha do jogador.

const SLOT := "teste_fidelidade"
const CLOSE_MINUTE := 790

var main: Node
var game: Node
var step := 0
var frames := 0
var seed_value := 20261212
var bot := FeiraBot.new("cauteloso")
var failures := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and str(args[0]).is_valid_int():
		seed_value = int(args[0])
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FALHOU  ") + what)
	if not ok:
		failures += 1


func _prepare(c: Campaign) -> void:
	c.flags["talked_cida"] = true
	Tutorial.turn_off(c)


func _process(_delta: float) -> bool:
	frames += 1
	if game == null:
		game = root.get_node_or_null("Game")
		return false
	match step:
		0:
			if frames > 5:
				game.save_slot = SLOT
				game.new_campaign(seed_value)
				_prepare(game.campaign)
				main._build_world()
				bot.morning(game.campaign)
				game.flush()
				main.world.player.global_position = main.world.player_stall().global_position + Vector2(0, 80)
				game.set_speed(3)
				step = 1
		1:
			var ui = main.ui
			if not ui.dialogue_current.is_empty():
				ui._end_dialogue("recusou")
			if not ui.haggle_current.is_empty():
				ui._answer_haggle(bot.answer_haggle(game.campaign, ui.haggle_current))
			if game.campaign.minute_of_day() >= CLOSE_MINUTE:
				var rep: Dictionary = DayService.close_day(game.campaign)
				game.flush()
				_compare(rep)
				step = 2
	if frames > 60 * 60 * 4:
		print("TIMEOUT no passo %d" % step)
		_finish(2)
	return false


func _compare(real: Dictionary) -> void:
	print("== Fidelidade (seed %d)" % seed_value)
	var real_rev := int(real["dre"]["faturamento"])
	print("  jogo real:  faturamento %s | atendidos %d | perdidos %d | share %s" % [Money.fmt(real_rev), int(real["served"]), int(real["lost"]), Money.pct(float(real["share"]))])
	var c2 := CampaignFactory.create(game.catalog, game.config, game.profiles, seed_value)
	_prepare(c2)
	var sim := FeiraSim.new(c2, FeiraBot.new("cauteloso"))
	var rep := sim.run_day(CLOSE_MINUTE)
	var sim_rev := int(rep["dre"]["faturamento"])
	print("  simulação:  faturamento %s | atendidos %d | perdidos %d | share %s" % [Money.fmt(sim_rev), int(rep["served"]), int(rep["lost"]), Money.pct(float(rep["share"]))])
	var diff := absf(float(sim_rev - real_rev)) / maxf(float(real_rev), 1.0)
	check(real_rev > 0 and diff < 0.10, "QA-01 simulação e jogo real divergem %.1f%% no faturamento do dia 1 (limite 10%%)" % (diff * 100.0))
	# TEC-05: duas execuções da simulação com a mesma seed dão razões idênticos após 10 dias
	var hashes: Array = []
	for i in range(2):
		var c3 := CampaignFactory.create(game.catalog, game.config, game.profiles, seed_value)
		_prepare(c3)
		FeiraSim.new(c3, FeiraBot.new("cauteloso")).run_days(10)
		var all := ""
		for id in c3.business_order:
			all += JSON.stringify(c3.get_business(id).ledger.to_dict())
		hashes.append(all.sha256_text())
	check(hashes[0] == hashes[1], "TEC-05 mesma seed, 10 dias: razões idênticos (%s)" % str(hashes[0]).substr(0, 12))
	print("  razão do jogo real (dia 1): %s" % JSON.stringify(game.campaign.player_business().ledger.to_dict()).sha256_text().substr(0, 12))
	_finish(1 if failures > 0 else 0)


func _finish(code: int) -> void:
	for f in DirAccess.get_files_at(SaveRepository.SAVE_DIR):
		if str(f).begins_with(SLOT):
			DirAccess.remove_absolute("%s/%s" % [SaveRepository.SAVE_DIR, f])
	print("==== %s ====" % ("passou" if code == 0 else "falhou"))
	quit(code)
