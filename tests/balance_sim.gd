extends SceneTree
## Simulação de balanceamento (sem interface): 20 dias com um jogador automático "razoável".
## Executar:  godot --headless --path . -s res://tests/balance_sim.gd


func _initialize() -> void:
	for seed_value in [11, 22, 33]:
		run(seed_value)
	quit(0)


func run(seed_value: int) -> void:
	var catalog := ProductCatalog.load_default()
	var config := CampaignFactory.load_config()
	var profiles := CustomerProfile.load_default()
	var c := CampaignFactory.create(catalog, config, profiles, seed_value)
	c.flags["augusto_choice"] = "recusou"
	var pb := c.player_business()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7
	var assortment := ["tomate", "banana", "alface", "batata", "cebola", "laranja", "cenoura", "couve"]
	var last_sold: Dictionary = {}
	var repaid_day := -1
	var line := ""
	for d in range(20):
		var day := c.day()
		c.now = Clock.day_start(day) + 330
		# compra: o que vendeu ontem +20%, limitado a 70% do caixa
		var budget := int(pb.cash() * 0.75)
		for pid in assortment:
			var p := catalog.get_product(pid)
			var want := int(ceil(float(last_sold.get(pid, p.pack)) * 1.2)) - pb.inventory.total_qty(pid)
			var packs := int(ceil(float(want) / p.pack))
			if packs <= 0:
				continue
			var q := PurchaseService.quote(c, pb.id, "tonhao", pid, packs)
			if q["ok"] and int(q["total"]) <= budget:
				var r := PurchaseService.buy(c, pb.id, "tonhao", pid, packs, "frete" if c.carry_capacity() < pb.inventory.weight_in("carrinho", catalog) + q["weight"] else "carry")
				if r["ok"]:
					budget -= int(r["total"]) + int(r["freight"])
		BusinessService.unload_cart(c, pb.id)
		# exposição: os 6 de maior estoque, preço sugerido
		pb.display.clear()
		var prods := pb.inventory.all_products()
		prods.sort_custom(func(a: String, b: String) -> bool: return pb.inventory.total_qty(a) > pb.inventory.total_qty(b))
		for pid in prods.slice(0, pb.effective_slots()):
			pb.display.append(pid)
			pb.prices[pid] = BusinessService.suggested_price(c, pb, pid)
		for m in range(331, 800):
			c.now = Clock.day_start(day) + m
			DayService.on_minute(c)
			if m == 725:
				pb.xepa = true
			if m >= 420 and m < 780:
				var rate := DemandModel.flow_factor(m, 420, 780) * 0.55 * float(c.weather.get("customer_mult", 1.0))
				while rate > 0.0:
					if rng.randf() < minf(rate, 1.0):
						ShoppingService.simulate_shopper(c, DemandModel.make_shopper(c, DemandModel.pick_profile(c, rng), rng))
					rate -= 1.0
		last_sold = (pb.day_stats.get("sold_units", {}) as Dictionary).duplicate()
		var rep := DayService.close_day(c)
		c.outbox.clear()
		# paga a dívida mantendo R$ 250 de capital de giro
		var spare := pb.cash() - 25000
		if spare > 0 and pb.ledger.balance("emprestimos") > 0:
			BusinessService.pay_debt(c, pb.id, spare)
		if repaid_day < 0 and pb.ledger.balance("emprestimos") <= 0:
			repaid_day = day
		if day % 4 == 0 or day == 20:
			line += "\n  D%02d fat %s res %s share %s dívida %s caixa %s rep %.0f" % [day, Money.fmt(int(rep["dre"]["faturamento"])), Money.fmt(int(rep["dre"]["resultado"])), Money.pct(float(rep["share"]), 0), Money.fmt(pb.ledger.balance("emprestimos")), Money.fmt(pb.cash()), pb.reputation]
	var comp := ""
	for b in c.active_businesses():
		comp += "%s=%s " % [b.id, Money.fmt(b.cash())]
	print("seed %d: dívida quitada no dia %s, melhor share %s%s\n  concorrentes: %s" % [seed_value, str(repaid_day) if repaid_day > 0 else "NUNCA", Money.pct(float(c.flags.get("best_share", 0.0)), 0), line, comp])
	var vb := c.get_business("vertice")
	print("  íntegro: %s · Vértice: %s (sequência %d) · capítulo 1: %s · epílogo: %s" % [str(SaveRepository.verify(c)["ok"]), "ativo" if vb and vb.active else "fora", int(c.flags.get("vertice_streak", 0)), str(c.flags.get("chapter1_complete", false)), str(QuestService.EPILOGUE.filter(func(q: String) -> bool: return QuestService.is_done(c, q)))])
