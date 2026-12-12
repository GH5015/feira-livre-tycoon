extends SceneTree
## ECO-01: com o que gastar. O bot "investidor" joga 120 dias na simulação fiel, quita a dívida e
## reinveste (melhorias, Kombi, segunda banca, propaganda, aplicação). Critério: o caixa parado
## fica abaixo de 30% do patrimônio líquido, na média dos dias depois da dívida quitada e no fim.
## (Antes de quitar, o patrimônio é pequeno ou negativo e a razão não diz nada: o caixa existe
## para pagar a dívida.)
## Executar:  godot --headless --path . -s res://tests/sink_test.gd [-- seed]

const DAYS := 120


func _initialize() -> void:
	var seed_value := 11
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and str(args[0]).is_valid_int():
		seed_value = int(args[0])
	var c := CampaignFactory.create(ProductCatalog.load_default(), CampaignFactory.load_config(), CustomerProfile.load_default(), seed_value)
	c.flags["talked_cida"] = true
	c.flags["augusto_choice"] = "recusou"
	Tutorial.turn_off(c)
	var sim := FeiraSim.new(c, FeiraBot.new("investidor"))
	var ratio_sum := 0.0
	var n := 0
	var days_run := 0
	var last := 0.0
	for d in range(DAYS):
		if not c.game_over.is_empty():
			break
		sim.run_day()
		var bs := c.player_business().ledger.balance_sheet()
		last = float(bs["caixa"]) / maxf(1.0, float(bs["patrimonio_liquido"]))
		days_run += 1
		if c.player_business().ledger.balance("emprestimos") <= 0:
			ratio_sum += last
			n += 1
		if (d + 1) % 20 == 0:
			print("  dia %3d  caixa %s  PL %s  caixa/PL %.0f%%" % [d + 1, Money.fmt(bs["caixa"]), Money.fmt(bs["patrimonio_liquido"]), last * 100.0])
	var avg := ratio_sum / maxf(1, n)
	var ok := days_run == DAYS and n > 0 and avg < 0.3 and last < 0.3
	print("%s  %d dias (%d sem dívida): caixa parado médio %.0f%% do PL, no fim %.0f%% (limite 30%%)" % ["  ok  " if ok else "  FALHOU", days_run, n, avg * 100.0, last * 100.0])
	quit(0 if ok else 1)
