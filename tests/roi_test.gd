extends SceneTree
## ECO-07 / QA-03 / ECO-09: retorno de cada investimento e estratégias de risco, na simulação fiel.
##  1. Tabela de retorno: o bot cauteloso joga até o dia 25 e então faz UM investimento; a partir
##     daí comparamos o patrimônio líquido (PL) com o cauteloso puro, mesma seed, 30 e 60 dias depois.
##  2. Estratégias de 120 dias: o investidor tem PL crescente e termina acima do cauteloso; o
##     imprudente termina abaixo; o explorador (arbitragem financeira) não ganha do cauteloso.
## Leva alguns minutos (é um teste noturno, não de cada commit).
## Executar:  godot --headless --path . -s res://tests/roi_test.gd [-- seeds separadas por vírgula]

const INVEST_DAY := 25
## "a+b" = as duas ações juntas (a rádio só rende se a banca tem fôlego para atender mais gente).
const ACTIONS := ["upgrade:balanca", "upgrade:carrinho", "upgrade:expositor", "upgrade:toldo", "upgrade:isopor", "upgrade:megafone", "kombi", "banca2", "radio", "upgrade:balanca+radio", "contrato:batata"]

var failures := 0


func _initialize() -> void:
	var seeds: Array = [11, 22]
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		seeds = []
		for s in str(args[0]).split(","):
			seeds.append(int(s))
	_roi_table(seeds)
	_strategies(seeds)
	print("==== %s ====" % ("passou" if failures == 0 else "%d falha(s)" % failures))
	quit(1 if failures > 0 else 0)


func _check(ok: bool, msg: String) -> void:
	print(("  ok    " if ok else "  FALHOU ") + msg)
	if not ok:
		failures += 1


func _campaign(seed_value: int) -> Campaign:
	var c := CampaignFactory.create(ProductCatalog.load_default(), CampaignFactory.load_config(), CustomerProfile.load_default(), seed_value)
	c.flags["talked_cida"] = true
	c.flags["augusto_choice"] = "recusou"
	Tutorial.turn_off(c)
	return c


func _pl(c: Campaign) -> int:
	return int(c.player_business().ledger.balance_sheet()["patrimonio_liquido"])


## PL nos dias pedidos (dia → PL). Campanha encerrada antes conta o PL do último dia.
func _run(seed_value: int, bot: FeiraBot, days: Array) -> Dictionary:
	var c := _campaign(seed_value)
	var sim := FeiraSim.new(c, bot)
	var out := {}
	var last_day: int = days.max()
	for d in range(1, last_day + 1):
		if c.game_over.is_empty():
			sim.run_day()
		if days.has(d):
			out[d] = _pl(c)
	# REF-05/06: eventos e defesas que dispararam nesta campanha
	var parts := PackedStringArray()
	for k in MarketEvents.KINDS:
		parts.append("%s %d" % [k, MarketEvents.count(c, k)])
	for k in VerticeDefense.KINDS:
		parts.append("V.%s %d" % [k, VerticeDefense.count(c, k)])
	out["eventos"] = ", ".join(parts)
	return out


func _roi_table(seeds: Array) -> void:
	print("== Retorno de cada investimento (feito no dia %d, comparado ao cauteloso puro)" % INVEST_DAY)
	var d30 := INVEST_DAY + 30
	var d60 := INVEST_DAY + 60
	print("  %-20s %12s %12s" % ["investimento", "+30 dias", "+60 dias"])
	var sums := {}
	for s in seeds:
		# Todos partem do mesmo dia 25 (save em memória), então a diferença é só o investimento.
		var c0 := _campaign(s)
		var sim0 := FeiraSim.new(c0, FeiraBot.new("cauteloso"))
		sim0.run_days(INVEST_DAY)
		var snap: String = JSON.stringify(c0.to_dict())
		for a in [""] + ACTIONS:
			var c := Campaign.from_dict(JSON.parse_string(snap), c0.catalog, c0.config, c0.profiles)
			var bot := FeiraBot.new("cauteloso")
			if a != "":
				bot.plan = Array(a.split("+"))
				bot.plan_day = INVEST_DAY
			var sim := FeiraSim.new(c, bot)
			var r := {}
			for d in range(INVEST_DAY + 1, d60 + 1):
				if c.game_over.is_empty():
					sim.run_day()
				if d == d30 or d == d60:
					r[d] = _pl(c)
			sums[a] = (sums.get(a, []) as Array) + [r]
	var results := {}
	for a in ACTIONS:
		var s30 := 0
		var s60 := 0
		for i in range(seeds.size()):
			s30 += int(sums[a][i][d30]) - int(sums[""][i][d30])
			s60 += int(sums[a][i][d60]) - int(sums[""][i][d60])
		s30 /= seeds.size()
		s60 /= seeds.size()
		results[a] = s60
		print("  %-20s %12s %12s" % [a, Money.fmt(s30), Money.fmt(s60)])
	# A segunda banca é o investimento grande do jogo: bem tocada, precisa se pagar em 60 dias.
	_check(int(results["banca2"]) > 0, "Kombi + segunda banca com ajudante se paga em 60 dias (%s)" % Money.fmt(int(results["banca2"])))
	var radio_with_room := int(results["upgrade:balanca+radio"]) - int(results["upgrade:balanca"])
	print("  rádio com balança (efeito só da rádio): %s em 60 dias" % Money.fmt(radio_with_room))
	# Decisão de design (Fase 3.5): a rádio é ferramenta de ocasião (dia de feira cheia, chegada do
	# Vértice), não uma máquina de dinheiro; repetida toda semana ela não se paga sozinha, mas
	# também não pode ser inútil: precisa devolver pelo menos 40% do que custa.
	var ads := int(ceil(60.0 / 7.0))
	var cost := ads * int(ExpansionService.ADS["radio"]["price"])
	var back := cost + radio_with_room
	_check(back * 100 >= cost * 40, "rádio semanal devolve %d%% do que custa (%s de %s; mínimo 40%%)" % [int(back * 100 / maxi(cost, 1)), Money.fmt(back), Money.fmt(cost)])


func _strategies(seeds: Array) -> void:
	print("== Estratégias em 120 dias (PL nos dias 60 e 120)")
	for s in seeds:
		var r := {}
		for strat in ["cauteloso", "investidor", "imprudente", "explorador"]:
			r[strat] = _run(s, FeiraBot.new(strat), [60, 120])
			print("  seed %d  %-11s  dia 60 %s  dia 120 %s" % [s, strat, Money.fmt(int(r[strat][60])), Money.fmt(int(r[strat][120]))])
			print("      eventos: %s" % r[strat]["eventos"])
		_check(int(r["investidor"][120]) > int(r["investidor"][60]), "seed %d: o investidor continua crescendo do dia 60 ao 120" % s)
		_check(int(r["investidor"][120]) > int(r["cauteloso"][120]), "seed %d: investir bem rende mais que guardar dinheiro" % s)
		_check(int(r["imprudente"][120]) < int(r["investidor"][120]), "seed %d: investir sem critério rende menos que investir bem" % s)
		_check(int(r["explorador"][120]) <= int(r["cauteloso"][120]), "seed %d: arbitragem financeira não ganha do cauteloso" % s)
