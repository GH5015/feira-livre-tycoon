extends SceneTree
## Simulação de balanceamento (sem interface) com a simulação fiel (QA-01): os mesmos fregueses,
## filas e regras do jogo visível, com bots de estratégia no lugar do jogador.
## Executar:  godot --headless --path . -s res://tests/balance_sim.gd [-- dias]
## Imprime uma linha por estratégia e seed, e um CSV em user://balanceamento.csv.

const SEEDS := [11, 22, 33]


func _initialize() -> void:
	var days := 20
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and str(args[0]).is_valid_int():
		days = int(args[0])
	var difficulty := str(args[1]) if args.size() > 1 else "normal"
	var catalog := ProductCatalog.load_default()
	var config := CampaignFactory.load_config()
	var profiles := CustomerProfile.load_default()
	var csv: Array[String] = ["estrategia,seed,dias,faturamento_total,lucro_total,share_medio,divida_restante,dia_divida_paga,capitulo,desfecho,patrimonio_liquido,pechinchas"]
	print("Simulação fiel: %d dias, seeds %s, dificuldade %s" % [days, str(SEEDS), difficulty])
	for strategy in FeiraBot.STRATEGIES:
		for seed_value in SEEDS:
			var c := CampaignFactory.create(catalog, config, profiles, seed_value, difficulty)
			c.flags["talked_cida"] = true
			c.flags["augusto_choice"] = "recusou"
			Tutorial.turn_off(c)
			var sim := FeiraSim.new(c, FeiraBot.new(strategy))
			var revenue := 0
			var profit := 0
			var share := 0.0
			var paid_day := -1
			var played := 0
			for d in range(days):
				if not c.game_over.is_empty():
					break
				var rep := sim.run_day()
				played += 1
				revenue += int(rep["dre"]["faturamento"])
				profit += int(rep["dre"]["resultado"])
				share += float(rep["share"])
				if paid_day < 0 and c.player_business().ledger.balance("emprestimos") <= 0:
					paid_day = played
			var pb := c.player_business()
			var ending := "em andamento"
			if not c.game_over.is_empty():
				ending = "derrota"
			elif bool(c.flags.get("chapter1_complete", false)):
				ending = "vitória " + str(c.flags.get("chapter1_result", ""))
			var pl := int(pb.ledger.balance_sheet()["patrimonio_liquido"])
			print("  %-10s seed %d: faturamento %s | lucro %s | share médio %s | dívida %s (paga no dia %s) | %s | PL %s | pechinchas %d" % [
				strategy, seed_value, Money.fmt(revenue), Money.fmt(profit), Money.pct(share / maxf(played, 1), 0),
				Money.fmt(pb.ledger.balance("emprestimos")), str(paid_day) if paid_day > 0 else "—", ending, Money.fmt(pl), sim.haggles])
			# REF-05/06: quantas vezes cada evento de mercado e cada defesa do Vértice disparou
			var ev_txt := PackedStringArray()
			for k in MarketEvents.KINDS:
				ev_txt.append("%s %d" % [k, MarketEvents.count(c, k)])
			var df_txt := PackedStringArray()
			for k in VerticeDefense.KINDS:
				df_txt.append("%s %d" % [k, VerticeDefense.count(c, k)])
			print("      eventos: %s · Vértice: %s" % [", ".join(ev_txt), ", ".join(df_txt)])
			csv.append("%s,%d,%d,%d,%d,%.4f,%d,%d,%s,%s,%d,%d" % [strategy, seed_value, played, revenue, profit, share / maxf(played, 1),
				pb.ledger.balance("emprestimos"), paid_day, str(bool(c.flags.get("chapter1_complete", false))), ending, pl, sim.haggles])
	var f := FileAccess.open("user://balanceamento_%s.csv" % difficulty, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(csv) + "\n")
		f.close()
		print("CSV: %s" % ProjectSettings.globalize_path("user://balanceamento_%s.csv" % difficulty))
	quit(0)
