extends SceneTree
## Testes automatizados das regras econômicas (TDD §26).
## Executar:  godot --headless --path . -s res://tests/run_tests.gd

var _passed := 0
var _failed := 0
var _current := ""


func _initialize() -> void:
	var tests := [
		"test_money_format", "test_ledger_balanced", "test_ledger_rejects_unbalanced",
		"test_inventory_fefo_and_cost", "test_inventory_transfer_keeps_cost", "test_inventory_expiry",
		"test_new_campaign_consistent", "test_purchase_flow", "test_purchase_validations",
		"test_sale_flow", "test_sale_requires_display_and_stock", "test_expiry_posts_loss",
		"test_market_share", "test_demand_reacts_to_price", "test_ai_restocks_and_prices",
		"test_freight_delivery_arrives", "test_day_close_report", "test_save_load_roundtrip",
		"test_simulated_week", "test_debt_payment_and_quests", "test_epilogue_and_vertice_retreat", "test_ai_invests_and_price_war",
		"test_tutorial_flow", "test_shopper_without_budget", "test_data_validator",
	]
	for t in tests:
		_current = t
		call(t)
	print("\n==== %d passaram, %d falharam ====" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		print("FALHOU [%s]: %s" % [_current, msg])


func new_campaign(seed_value: int = 12345) -> Campaign:
	var catalog := ProductCatalog.load_default()
	var config := CampaignFactory.load_config()
	var profiles := CustomerProfile.load_default()
	return CampaignFactory.create(catalog, config, profiles, seed_value)


func consistent(c: Campaign) -> bool:
	return SaveRepository.verify(c)["ok"]


# ------------------------------------------------------------------

func test_money_format() -> void:
	check(Money.fmt(0) == "R$ 0,00", Money.fmt(0))
	check(Money.fmt(123456) == "R$ 1.234,56", Money.fmt(123456))
	check(Money.fmt(-990) == "-R$ 9,90", Money.fmt(-990))
	check(Money.round_to(1234, 10) == 1230, "round_to")


func test_ledger_balanced() -> void:
	var l := Ledger.new()
	check(l.post(0, "x", [{"account": "caixa", "debit": 1000}, {"account": "capital", "credit": 1000}]), "post válido")
	check(l.balance("caixa") == 1000 and l.balance("capital") == 1000, "saldos")
	check(l.is_balanced(), "balanceado")


func test_ledger_rejects_unbalanced() -> void:
	var l := Ledger.new()
	check(not l.post(0, "x", [{"account": "caixa", "debit": 1000}, {"account": "capital", "credit": 900}]), "rejeita desbalanceado")
	check(l.entries.is_empty() and l.balance("caixa") == 0, "nada alterado")


func test_inventory_fefo_and_cost() -> void:
	var inv := Inventory.new()
	var a := InventoryLot.create("a", "tomate", 10, "s", 0, 1000, 0.8, "banca")
	var b := InventoryLot.create("b", "tomate", 10, "s", 0, 500, 0.8, "banca")
	inv.add_lot(a, 1000)
	inv.add_lot(b, 2000)
	check(inv.avg_cost("tomate") == 150, "custo médio 150 (=%d)" % inv.avg_cost("tomate"))
	var r := inv.remove("tomate", 12, "banca", 10)
	check(r["ok"] and r["cost"] == 1800, "baixa a custo médio (=%s)" % str(r.get("cost")))
	check(b.qty == 0 and a.qty == 8, "FEFO: lote que vence antes sai primeiro")
	var r2 := inv.remove("tomate", 8, "banca", 10)
	check(r2["cost"] == 1200 and inv.total_value() == 0, "zera custo exatamente")
	check(not inv.remove("tomate", 1, "banca", 10)["ok"], "não permite negativo")


func test_inventory_transfer_keeps_cost() -> void:
	var inv := Inventory.new()
	inv.add_lot(InventoryLot.create("a", "batata", 10, "s", 0, 1000, 0.7, "carrinho"), 3000)
	var moved := inv.transfer("batata", 4, "carrinho", "banca", func() -> String: return "x%d" % randi())
	check(moved == 4 and inv.qty("batata", "banca") == 4 and inv.qty("batata", "carrinho") == 6, "transferência parcial")
	check(inv.total_value() == 3000, "custo inalterado")


func test_inventory_expiry() -> void:
	var inv := Inventory.new()
	inv.add_lot(InventoryLot.create("a", "alface", 10, "s", 0, 100, 0.8, "banca"), 1500)
	var lot: InventoryLot = inv.lots[0]
	check(lot.quality(0) > lot.quality(90), "qualidade cai com o tempo")
	var losses := inv.expire(200)
	check(losses.size() == 1 and losses[0]["cost"] == 1500 and inv.total_value() == 0, "vencimento gera perda total")


func test_new_campaign_consistent() -> void:
	var c := new_campaign()
	check(c.businesses.size() == 3, "3 empresas iniciais")
	check(consistent(c), "campanha nova consistente")
	var pb := c.player_business()
	check(pb.cash() == 40000, "caixa inicial R$400 (=%s)" % Money.fmt(pb.cash()))
	check(pb.ledger.balance("emprestimos") == 200000, "dívida inicial R$2000")
	check(c.get_business("seu_jorge").inventory.total_qty("tomate") > 0 or c.get_business("seu_jorge").inventory.lots.size() > 0, "IA comprou mercadoria de manhã")


func test_purchase_flow() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	var cash0 := pb.cash()
	var q := PurchaseService.quote(c, pb.id, "tonhao", "tomate", 2)
	var r := PurchaseService.buy(c, pb.id, "tonhao", "tomate", 2, "carry")
	check(r["ok"], "compra ok: %s" % str(r.get("reason", "")))
	check(pb.cash() == cash0 - int(q["total"]), "caixa reduzido exatamente")
	check(pb.inventory.qty("tomate", "carrinho") == 20, "estoque no carrinho aumentou")
	check(pb.ledger.balance("estoque") == pb.inventory.total_value(), "estoque contábil = físico")
	check(consistent(c), "consistente após compra")


func test_purchase_validations() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	check(not PurchaseService.buy(c, pb.id, "tonhao", "queijo", 1, "carry")["ok"], "fornecedor não vende")
	check(not PurchaseService.buy(c, pb.id, "raizes", "alface", 1, "carry")["ok"], "remoto não permite carregar")
	check(not PurchaseService.buy(c, pb.id, "tonhao", "batata", 9, "carry")["ok"], "carrinho limita peso (90kg > 80kg)")
	check(not PurchaseService.buy(c, pb.id, "tonhao", "feijao", 40, "frete")["ok"], "sem dinheiro/estoque")
	c.now = Clock.day_start(1) + 700
	check(not PurchaseService.buy(c, pb.id, "tonhao", "tomate", 1, "carry")["ok"], "CEASA fechada às 11h40")
	check(pb.cash() == 40000 and consistent(c), "nada alterado por compras inválidas")


func test_sale_flow() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	PurchaseService.buy(c, pb.id, "tonhao", "tomate", 1, "carry")
	BusinessService.unload_cart(c, pb.id)
	check(pb.inventory.qty("tomate", "banca") == 10, "descarregou na banca")
	check(pb.display.has("tomate"), "exposto automaticamente")
	var cost_before := pb.inventory.total_value()
	var avg := pb.inventory.avg_cost("tomate")
	var cash0 := pb.cash()
	var r := SaleService.sell(c, pb.id, "tomate", 3, 800, "teste")
	check(r["ok"], "venda ok")
	check(pb.cash() == cash0 + 2400, "receita no caixa")
	check(pb.inventory.qty("tomate", "banca") == 7, "baixa de estoque")
	check(pb.ledger.balance("cmv") == cost_before - pb.inventory.total_value(), "CMV = redução do estoque")
	check(abs(int(r["cost"]) - avg * 3) <= 2, "CMV a custo médio")
	check(consistent(c), "consistente após venda")


func test_sale_requires_display_and_stock() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	check(not SaleService.sell(c, pb.id, "tomate", 1, 800)["ok"], "sem estoque")
	pb.display.erase("cebola")
	check(not SaleService.sell(c, pb.id, "cebola", 1, 500)["ok"], "não exposto")
	check(not SaleService.sell(c, pb.id, "alho", 999, 100)["ok"], "quantidade acima do estoque")


func test_expiry_posts_loss() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	PurchaseService.buy(c, pb.id, "tonhao", "alface", 1, "carry")
	c.now += 3 * 1440
	DayService.process_expiry(c)
	check(pb.inventory.qty("alface", "carrinho") == 0, "alface venceu")
	check(pb.ledger.balance("perdas") > 0, "perda lançada")
	check(consistent(c), "consistente após vencimento")


func test_market_share() -> void:
	var c := new_campaign()
	c.get_business("banca_cida").day_stats["revenue"] = 3000
	c.get_business("seu_jorge").day_stats["revenue"] = 6000
	c.get_business("emporio_fatima").day_stats["revenue"] = 1000
	var s := c.market_share_today()
	check(is_equal_approx(float(s["banca_cida"]), 0.3), "share 30%")
	var total := 0.0
	for k in s:
		total += float(s[k])
	check(is_equal_approx(total, 1.0), "soma 100%")


func test_demand_reacts_to_price() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	PurchaseService.buy(c, pb.id, "tonhao", "tomate", 2, "carry")
	BusinessService.unload_cart(c, pb.id)
	var profile: CustomerProfile = c.profiles[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var accept_cheap := 0
	var accept_exp := 0
	for i in range(200):
		var shopper := DemandModel.make_shopper(c, profile, rng)
		pb.prices["tomate"] = int(c.reference_price("tomate") * 0.8)
		if DemandModel.evaluate(c, shopper, pb, "tomate")["ok"]:
			accept_cheap += 1
		pb.prices["tomate"] = int(c.reference_price("tomate") * 1.6)
		if DemandModel.evaluate(c, shopper, pb, "tomate")["ok"]:
			accept_exp += 1
	check(accept_cheap > accept_exp, "preço alto reduz aceitação (%d vs %d)" % [accept_cheap, accept_exp])


func test_ai_restocks_and_prices() -> void:
	var c := new_campaign()
	var j := c.get_business("seu_jorge")
	check(j.cash() < 70000, "IA gastou caixa comprando")
	check(j.inventory.total_value() > 0, "IA tem estoque")
	var priced := true
	for pid in j.inventory.all_products():
		if int(j.prices.get(pid, 0)) <= j.inventory.avg_cost(pid):
			priced = false
	check(priced, "IA precifica acima do custo")
	check(consistent(c), "IA respeita a contabilidade")


func test_freight_delivery_arrives() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	var r := PurchaseService.buy(c, pb.id, "serra_azul", "ovos", 1, "frete")
	check(r["ok"] and int(r["freight"]) > 0, "frete cobrado")
	check(pb.inventory.qty("ovos", "transito") == 5, "em trânsito")
	for i in range(121):
		c.now += 1
		DayService.on_minute(c)
	check(pb.inventory.qty("ovos", "banca") == 5, "entregue na banca")


func test_day_close_report() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	SaleService.sell(c, pb.id, "cebola", 2, 600)
	c.now = Clock.day_start(1) + 800
	var rep := DayService.close_day(c)
	check(int(rep["dre"]["faturamento"]) == 1200, "faturamento do dia = 1200")
	check(int(rep["dre"]["despesas"]["taxas"]) == 1500, "taxa da feira")
	check(c.day() == 2 and c.minute_of_day() == 300, "avançou para 05:00 do dia 2")
	check(consistent(c), "consistente após fechamento")


func test_save_load_roundtrip() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	PurchaseService.buy(c, pb.id, "tonhao", "banana", 2, "carry")
	BusinessService.unload_cart(c, pb.id)
	SaleService.sell(c, pb.id, "banana", 2, 700)
	var r := SaveRepository.save(c, "teste_auto")
	check(r["ok"], "salvou")
	var l := SaveRepository.load_campaign("teste_auto", c.catalog, c.config, c.profiles)
	check(l["ok"], "carregou")
	var c2: Campaign = l["campaign"]
	check(c2.now == c.now and c2.player_business().cash() == pb.cash(), "tempo e caixa preservados")
	check(c2.player_business().inventory.total_value() == pb.inventory.total_value(), "estoque preservado")
	check(c2.rng.randi() == c.rng.randi(), "estado aleatório preservado")
	SaveRepository.save(c2, "teste_auto")
	var c3: Campaign = SaveRepository.load_campaign("teste_auto", c.catalog, c.config, c.profiles)["campaign"]
	check(JSON.stringify(c3.to_dict()) == JSON.stringify(c2.to_dict()), "salvar/carregar é estável (idempotente)")
	check(c3.player_business().ledger.entries.size() == pb.ledger.entries.size(), "lançamentos preservados")
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SaveRepository.slot_path("teste_auto") + suffix):
			DirAccess.remove_absolute(SaveRepository.slot_path("teste_auto") + suffix)
	check(not SaveRepository.exists("teste_auto"), "teste não deixa arquivos de save para trás")


func test_simulated_week() -> void:
	# Simulação agregada sem interface: 7 dias de feira com clientes estatísticos.
	var c := new_campaign(777)
	var pb := c.player_business()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for d in range(7):
		c.now = Clock.day_start(c.day()) + 330
		for pid in ["tomate", "banana", "alface", "batata"]:
			PurchaseService.buy(c, pb.id, "tonhao", pid, 1, "carry")
		BusinessService.unload_cart(c, pb.id)
		for m in range(420, 780):
			c.now = Clock.day_start(c.day()) + m
			DayService.on_minute(c)
			var rate := DemandModel.flow_factor(m, 420, 780) * 0.5
			if rng.randf() < rate:
				var shopper := DemandModel.make_shopper(c, DemandModel.pick_profile(c, rng), rng)
				ShoppingService.simulate_shopper(c, shopper)
		c.now = Clock.day_start(c.day()) + 800
		DayService.close_day(c)
		c.outbox.clear()
	check(c.day() == 8, "chegou ao dia 8")
	check(c.market_history.size() == 7, "histórico de 7 dias")
	var total := 0
	for h in c.market_history:
		total += int(h["total"])
	check(total > 0, "houve vendas na feira (%s)" % Money.fmt(total))
	check(pb.ledger.balance("receita_vendas") > 0, "jogador vendeu")
	var ok := true
	for id in c.businesses:
		if not SaveRepository.verify(c)["ok"]:
			ok = false
	check(ok, "contabilidade íntegra após uma semana: %s" % SaveRepository.verify(c).get("reason", ""))
	print("  semana simulada: feira %s | jogador %s | caixa %s" % [Money.fmt(total), Money.fmt(pb.ledger.balance("receita_vendas")), Money.fmt(pb.cash())])


func test_debt_payment_and_quests() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	c.flags["talked_cida"] = true
	QuestService.check(c)
	check(QuestService.is_active(c, "q_ceasa"), "missão avançou")
	check(not BusinessService.pay_debt(c, pb.id, 999999)["ok"], "não paga sem caixa")
	var r := BusinessService.pay_debt(c, pb.id, 10000)
	check(r["ok"] and pb.ledger.balance("emprestimos") == 190000, "amortizou R$100")
	check(consistent(c), "consistente após pagamento")


func test_epilogue_and_vertice_retreat() -> void:
	var c := new_campaign()
	var pb := c.player_business()
	CampaignFactory.add_vertice(c)
	c.quests = {"active": [], "done": ["q_divida", "q_share"]}
	QuestService.check(c)
	check(bool(c.flags.get("chapter1_complete", false)), "capítulo 1 concluído")
	for id in QuestService.EPILOGUE:
		check(QuestService.is_active(c, id), "epílogo ativo: " + id)
	var vertice := c.get_business("vertice")
	for i in range(3):
		check(vertice.active, "Vértice ainda ativo antes do dia %d" % (i + 1))
		SaleService.sell(c, pb.id, "cebola", 1, 600)
		c.now = Clock.day_start(c.day()) + 800
		DayService.close_day(c)
	check(not vertice.active, "Vértice desistiu após 3 dias de domínio")
	QuestService.check(c)
	check(QuestService.is_done(c, "q_vertice"), "missão Fora, Vértice! concluída")
	check(consistent(c), "consistente após a retirada")


func test_ai_invests_and_price_war() -> void:
	var c := new_campaign()
	var jorge := c.get_business("seu_jorge")
	jorge.ledger.post(c.now, "Aporte de teste", [{"account": "caixa", "debit": 500000}, {"account": "capital", "credit": 500000}])
	jorge.ai["history"] = [{"day": 0, "revenue": 10000, "cash": 0}, {"day": 0, "revenue": 10000, "cash": 0}, {"day": 0, "revenue": 10000, "cash": 0}]
	var mk_before := float((jorge.ai.get("markups", {}) as Dictionary).get("tomate", jorge.ai.get("markup", 1.5)))
	jorge.ai["markups"] = {"tomate": mk_before}
	var cash_before := jorge.cash()
	CompetitorAI.evening(c, jorge)
	check(jorge.has_upgrade("toldo"), "IA com caixa sobrando comprou o toldo")
	check(jorge.cash() < cash_before, "investimento saiu do caixa")
	check(str(jorge.ai.get("mode", "")) == "guerra de preços", "queda de vendas aciona guerra de preços")
	check(float(jorge.ai["markups"]["tomate"]) < mk_before, "margem caiu na guerra de preços")
	var found := false
	for e in c.outbox:
		found = found or e["type"] == "COMPETITOR_PRICE_WAR"
	check(found, "evento de guerra de preços emitido")
	check(consistent(c), "consistente após investimento da IA")


func test_tutorial_flow() -> void:
	var c := new_campaign()
	check(Tutorial.active(c) and Tutorial.step_index(c) == 0, "tutorial começa no passo 1 em campanha nova")
	check(Tutorial.STEPS.size() >= 15, "roteiro cobre as mecânicas principais")
	var ids := []
	for st in Tutorial.STEPS:
		ids.append(st["id"])
		check(st.has("title") and st.has("text") and st.has("kind"), "passo %s completo" % st["id"])
	for must in ["cida", "comprar", "montar", "atender", "pregao", "pechincha", "financas", "encerrar", "ajudante", "telefone", "melhorias"]:
		check(ids.has(must), "tutorial ensina " + must)
	# passos de ação concluem pelo estado do jogo
	c.flags["tut_step"] = ids.find("cida")
	check(not Tutorial.is_done(c, null), "passo da Cida espera a conversa")
	c.flags["talked_cida"] = true
	check(Tutorial.is_done(c, null), "conversar com a Cida conclui o passo")
	Tutorial.advance(c)
	check(Tutorial.current(c)["id"] == "tempo", "avança para o passo seguinte")
	c.flags["tut_step"] = ids.find("financas")
	Tutorial.note_panel(c, "finance")
	check(Tutorial.is_done(c, null), "abrir o painel F conclui o passo de finanças")
	check(Tutorial.target(c) == "", "passo de painel não aponta seta")
	c.flags["tut_step"] = ids.find("pregao")
	check(Tutorial.target(c) == "stall", "pregão aponta para a banca")
	Tutorial.turn_off(c)
	check(not Tutorial.active(c), "tutorial pode ser desligado")
	Tutorial.restart(c)
	check(Tutorial.active(c) and Tutorial.step_index(c) == 0, "tutorial pode ser refeito")
	c.flags["tut_step"] = Tutorial.STEPS.size()
	check(not Tutorial.active(c), "tutorial termina após o último passo")

func test_shopper_without_budget() -> void:
	# TEC-01: quem não pode pagar nem uma unidade não considera a oferta nem pune a banca.
	var c := new_campaign()
	var pb := c.player_business()
	PurchaseService.buy(c, pb.id, "tonhao", "tomate", 1, "carry")
	BusinessService.unload_cart(c, pb.id)
	pb.prices["tomate"] = 900
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var shopper := DemandModel.make_shopper(c, c.profiles[0], rng)
	shopper["budget"] = 500
	shopper["spent"] = 0
	shopper["sens"] = 0.0
	var ev := DemandModel.evaluate(c, shopper, pb, "tomate")
	check(not ev.has("utility") and ev.get("reason", "") == "sem orçamento", "oferta acima do orçamento não é candidata")
	check(DemandModel.best_stall(c, shopper, "tomate").get("business_id", "") != pb.id, "banca cara demais não é escolhida")
	var rep0 := pb.reputation
	var loyal0 := DemandModel.loyalty_of(c, shopper["profile_id"], pb.id)
	var r := ShoppingService.purchase(c, shopper, pb.id, "tomate", 1, 900, {}, false, 0.0)
	check(not r["ok"] and r["reason"] == "sem orçamento", "compra sem orçamento recusada")
	check(pb.reputation == rep0 and DemandModel.loyalty_of(c, shopper["profile_id"], pb.id) == loyal0, "reputação e fidelidade intactas")
	shopper["budget"] = 5000
	check(DemandModel.evaluate(c, shopper, pb, "tomate").has("utility"), "com orçamento, a oferta volta a ser avaliada")


func test_data_validator() -> void:
	# TEC-09: dados íntegros passam; dados quebrados são apontados.
	var errs := DataValidator.validate_files()
	check(errs.is_empty(), "arquivos de res://data íntegros: %s" % str(errs))
	var good := {
		"products": [{"id": "tomate", "name": "Tomate", "category": "legumes", "unit": "kg", "base_price": 700}],
		"suppliers": [{"id": "s", "name": "S", "items": {"tomate": {}}}],
		"profiles": [{"id": "p", "name": "P", "favorites": ["tomate"]}],
		"employees": [{"id": "e", "name": "E"}],
		"balancing": {"starting_cash": 1, "starting_debt": 1, "starting_equipment": 1, "start_day_minute": 300,
			"feira_open": 420, "feira_close": 780, "auto_close_day": 1200, "debt_due_day": 20,
			"upgrades": [{"id": "u", "name": "U", "price": 100, "description": "d"}]},
	}
	check(DataValidator.validate(good).is_empty(), "conjunto mínimo válido passa")
	var bad := good.duplicate(true)
	bad["suppliers"][0]["items"] = {"jaca": {}}
	check(not DataValidator.validate(bad).is_empty(), "fornecedor vendendo produto inexistente é apontado")
	bad = good.duplicate(true)
	(bad["products"][0] as Dictionary).erase("base_price")
	check(not DataValidator.validate(bad).is_empty(), "produto sem preço é apontado")
	bad = good.duplicate(true)
	(bad["balancing"] as Dictionary).erase("upgrades")
	check(not DataValidator.validate(bad).is_empty(), "balancing sem chave obrigatória é apontado")
	bad = good.duplicate(true)
	bad["products"] = []
	check(not DataValidator.validate(bad).is_empty(), "catálogo vazio é apontado")
