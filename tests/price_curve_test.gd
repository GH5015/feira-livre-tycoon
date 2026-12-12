extends SceneTree
## ECO-03: varre o preço (0,8× a 2,3× a referência da região, degraus de 10%) na simulação fiel e mede o lucro bruto médio
## (5 seeds × 4 dias). Critério: nenhum degrau de 10% no preço muda o lucro em mais de 25% do
## lucro máximo — a curva não tem "precipício".
## Executar:  godot --headless --path . -s res://tests/price_curve_test.gd

const SEEDS := [11, 22, 33, 44, 55]
const DAYS := 4


func _initialize() -> void:
	var cat := ProductCatalog.load_default()
	var cfg := CampaignFactory.load_config()
	var prof := CustomerProfile.load_default()
	var gs: Array = []
	var mults: Array = []
	for i in range(16):
		var mult := 0.8 + i * 0.1
		var gross := 0
		for sd in SEEDS:
			var c := CampaignFactory.create(cat, cfg, prof, sd)
			c.flags["talked_cida"] = true
			c.flags["augusto_choice"] = "recusou"
			Tutorial.turn_off(c)
			var bot := FeiraBot.new("cauteloso")
			bot.price_mult = mult
			bot.fixed_prices = true
			bot.haggle_policy = "counter"
			for r in FeiraSim.new(c, bot).run_days(DAYS):
				gross += int(r["dre"]["lucro_bruto"])
		gs.append(gross / float(SEEDS.size()))
		mults.append(mult)
	var peak := 0.0
	var best := 0
	for i in range(gs.size()):
		if gs[i] > peak:
			peak = gs[i]
			best = i
	var worst := 0.0
	for i in range(gs.size()):
		var jump := 0.0 if i == 0 else absf(gs[i] - gs[i - 1]) / peak
		worst = maxf(worst, jump)
		print("  x%.1f  lucro bruto %s%s" % [mults[i], Money.fmt(int(gs[i])), "  ← máximo" if i == best else ""])
	var ok := worst <= 0.25
	print("%s  maior degrau: %.0f%% do lucro máximo (limite 25%%)" % ["  ok  " if ok else "  FALHOU", worst * 100.0])
	quit(0 if ok else 1)
