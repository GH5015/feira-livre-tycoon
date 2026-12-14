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
		"test_tutorial_flow", "test_shopper_without_budget", "test_data_validator", "test_ledger_compaction", "test_save_fuzz", "test_chapter_outcomes", "test_finance_costs", "test_price_suggestion", "test_staff", "test_credit", "test_circuit", "test_expansion", "test_ambition", "test_difficulty", "test_no_arbitrage", "test_ai_fair_share", "test_branch_economy", "test_phase4", "test_customer_lines", "test_price_field_and_ui_target", "test_tutorial_chapters", "test_rival_arc", "test_vertice_poach", "test_reputation_axes", "test_why_bar", "test_pending", "test_market_events", "test_vertice_defenses",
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
	check(pb.ledger.balance("emprestimos") == int(c.cfg("starting_debt")), "dívida inicial %s (dificuldade normal)" % Money.fmt(int(c.cfg("starting_debt"))))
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
	# TEC-08: o save guarda só o estado de fornecedores e funcionários
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveRepository.slot_path("teste_auto")))["campaign"]
	check(not raw.has("suppliers") and raw.has("supplier_state") and not (raw["supplier_state"]["tonhao"] as Dictionary).has("description"), "TEC-08 save sem dados fixos de fornecedor")
	var emp_id: String = c.employees.keys()[0]
	BusinessService.hire(c, pb.id, emp_id)
	(c.suppliers["tonhao"] as Supplier).relationship[pb.id] = 12345
	SaveRepository.save(c, "teste_auto")
	var c4: Campaign = SaveRepository.load_campaign("teste_auto", c.catalog, c.config, c.profiles)["campaign"]
	check((c4.employees[emp_id] as Employee).employer_id == pb.id and (c4.employees[emp_id] as Employee).name == (c.employees[emp_id] as Employee).name, "TEC-08 contratação preservada, nome vem dos dados")
	check(int((c4.suppliers["tonhao"] as Supplier).relationship.get(pb.id, 0)) == 12345 and int(c4.suppliers["tonhao"].items["banana"]["stock"]) == int(c.suppliers["tonhao"].items["banana"]["stock"]), "TEC-08 estoque e relacionamento do fornecedor preservados")
	var legacy := c.to_dict()
	var ss := {}
	for id in c.suppliers:
		ss[id] = (c.suppliers[id] as Supplier).to_dict()
	legacy.erase("supplier_state")
	legacy["suppliers"] = ss
	var c5 := Campaign.from_dict(JSON.parse_string(JSON.stringify(legacy)), c.catalog, c.config, c.profiles)
	check(int((c5.suppliers["tonhao"] as Supplier).relationship.get(pb.id, 0)) == 12345, "TEC-08 save antigo com fornecedores completos ainda carrega")
	var meta := SaveRepository.read_meta("teste_auto")
	check(int(meta.get("day", 0)) == c2.day() and meta.has("cash"), "save grava um resumo (dia, caixa) para a lista de espaços")
	SaveRepository.delete_slot("teste_auto")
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
	var debt0 := pb.ledger.balance("emprestimos")
	var r := BusinessService.pay_debt(c, pb.id, 10000)
	check(r["ok"] and pb.ledger.balance("emprestimos") == debt0 - 10000, "amortizou R$100")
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
	# REF-06: domínio forte (≥45%) vale 2 pontos por dia; com 3 pontos ele desiste no 2º dia
	for i in range(2):
		check(vertice.active, "Vértice ainda ativo antes do dia %d" % (i + 1))
		SaleService.sell(c, pb.id, "cebola", 1, 600)
		c.now = Clock.day_start(c.day()) + 800
		DayService.close_day(c)
	check(not vertice.active, "Vértice desistiu após 2 dias de domínio forte")
	check(VerticeDefense.count(c, "desistencia") == 1, "desistência contada")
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
	check(Tutorial.STEPS.size() <= 8, "REF-23: primeiro dia com no máximo 8 passos (%d)" % Tutorial.STEPS.size())
	var ids := []
	for st in Tutorial.STEPS:
		ids.append(st["id"])
		check(st.has("title") and st.has("text") and st.has("kind"), "passo %s completo" % st["id"])
	for must in ["cida", "comprar", "montar", "atender", "pechincha", "encerrar"]:
		check(ids.has(must), "primeiro dia ensina " + must)
	# REF-23: nenhum sistema fica sem lição — o que saiu do primeiro dia está num capítulo
	var taught := ids.duplicate()
	for ch in Tutorial.CHAPTERS:
		check(not (ch["goals"] as Array).is_empty() and (ch["goals"] as Array).size() <= 3, "capítulo %s com 1 a 3 objetivos" % ch["id"])
		for g in ch["goals"]:
			taught.append(g["id"])
	for id in Tutorial.OLD_IDS:
		if id != "fim":
			check(taught.has(id), "%s continua ensinado (primeiro dia ou capítulo)" % id)
	# passos de ação concluem pelo estado do jogo
	c.flags["tut_step"] = ids.find("cida")
	check(not Tutorial.is_done(c, null), "passo da Cida espera a conversa")
	c.flags["talked_cida"] = true
	check(Tutorial.is_done(c, null), "conversar com a Cida conclui o passo")
	Tutorial.advance(c)
	check(Tutorial.current(c)["id"] == "ceasa", "avança para o passo seguinte")
	c.flags["tut_step"] = ids.find("pechincha")
	check(Tutorial.target(c) == "stall", "pechincha aponta para a banca")
	Tutorial.turn_off(c)
	check(not Tutorial.active(c), "tutorial pode ser desligado")
	Tutorial.restart(c)
	check(Tutorial.active(c) and Tutorial.step_index(c) == 0, "tutorial pode ser refeito")
	c.flags["tut_step"] = Tutorial.STEPS.size()
	check(not Tutorial.active(c), "tutorial termina após o último passo do primeiro dia")


func test_tutorial_chapters() -> void:
	var c := new_campaign(2301)
	c.flags["tut_step"] = Tutorial.STEPS.size()
	check(Tutorial.chapter_due(c) == "", "no primeiro dia a Cida não liga")
	c.flags["days_closed"] = 1
	check(Tutorial.chapter_due(c) == "ritmo", "depois do primeiro dia a Cida liga para o capítulo do ritmo")
	# capítulo puxado pelo orelhão: objetivos pedem o gesto de novo
	c.flags["tut_panel_finance"] = true
	check(Tutorial.start_chapter(c, "contas"), "começa o capítulo de contas")
	check(Tutorial.active(c) and Tutorial.current(c)["id"] == "estoque", "primeiro objetivo é o estoque")
	check(Tutorial.ui_target(c) == "inventory", "seta aponta o botão do estoque")
	check(not Tutorial.is_done(c, null), "estoque ainda não visto neste capítulo")
	Tutorial.note_panel(c, "inventory")
	check(Tutorial.is_done(c, null), "abrir o estoque conclui o objetivo")
	Tutorial.advance(c)
	check(Tutorial.current(c)["id"] == "financas" and not Tutorial.is_done(c, null), "finanças vistas antes do capítulo não contam")
	var rep0 := c.player_business().reputation
	Tutorial.note_panel(c, "finance")
	Tutorial.advance(c)
	check(Tutorial.chapter_done(c, "contas") and Tutorial.chapter_id(c) == "", "capítulo concluído e fechado")
	check(is_equal_approx(c.player_business().reputation, minf(100.0, rep0 + 1.0)), "primeira vez vale 1 ponto de reputação")
	check(not Tutorial.active(c), "sem capítulo ativo o caderno some")
	Tutorial.start_chapter(c, "contas")
	Tutorial.note_panel(c, "inventory")
	Tutorial.advance(c)
	Tutorial.note_panel(c, "finance")
	Tutorial.advance(c)
	check(is_equal_approx(c.player_business().reputation, minf(100.0, rep0 + 1.0)), "refazer não dá reputação de novo")
	# xepa no capítulo só conta ligada
	c.flags["tut_speed"] = true
	Tutorial.start_chapter(c, "ritmo")
	check(Tutorial.current(c)["id"] == "tempo" and not Tutorial.is_done(c, null), "mudar a velocidade antes do capítulo não conta")
	c.flags["tut_speed"] = true
	Tutorial.advance(c)
	Tutorial.advance(c)
	c.now += 600
	check(Tutorial.current(c)["id"] == "xepa" and not Tutorial.is_done(c, null), "xepa desligada não conclui")
	c.player_business().xepa = true
	check(Tutorial.is_done(c, null), "xepa ligada conclui")
	# save do roteiro antigo de 18 passos: estava no passo "ajudante" (índice 14)
	var old := new_campaign(2302)
	old.flags["tut_step"] = 14
	Tutorial.migrate(old)
	check(Tutorial.step_index(old) == Tutorial.STEPS.size(), "save antigo no passo 15: primeiro dia completo")
	check(Tutorial.chapter_done(old, "ritmo") and Tutorial.chapter_done(old, "contas") and Tutorial.chapter_done(old, "vizinhos"), "capítulos já passados ficam feitos")
	check(not Tutorial.chapter_done(old, "ajudante") and not Tutorial.chapter_done(old, "telefone"), "capítulos ainda não vistos ficam abertos")
	var mid := new_campaign(2303)
	mid.flags["tut_step"] = 2   # estava em "tempo"
	Tutorial.migrate(mid)
	check(Tutorial.current(mid)["id"] == "ceasa", "save antigo no passo do relógio continua na CEASA")


func test_rival_arc() -> void:
	# REF-24: toda tática tem ao menos 2 falas
	for bid in ["seu_jorge", "emporio_fatima", "vertice"]:
		for ev in ["guerra", "tregua", "preço", "qualidade", "enxugar", "expansão"]:
			check((RivalLines.LINES[bid][ev] as Array).size() >= 2, "%s tem 2+ falas de %s" % [bid, ev])
	for ev in ["chegada", "retorno", "rendicao"]:
		check((RivalLines.LINES["vertice"][ev] as Array).size() >= 2, "Augusto tem 2+ falas de %s" % ev)
	var c := new_campaign(2401)
	check(RivalLines.quote(c, "seu_jorge", "guerra").begins_with("Seu Jorge: "), "fala vem com o nome do dono")
	# ícone da guerra de preços aparece e some no dia certo
	var j := c.get_business("seu_jorge")
	var hist: Array = []
	for i in range(4):
		hist.append({"day": i + 1, "revenue": 50000 if i < 2 else 20000, "cash": 100000})
	j.ai["history"] = hist
	CompetitorAI._react_to_share(c, j, hist)
	var t := RivalLines.active_tactics(c)
	check(t.size() >= 1 and str(t[0]["text"]).contains("guerra de preços · 1º dia"), "guerra aparece no dia em que começa: %s" % str(t))
	c.now += 1440
	check(str(RivalLines.active_tactics(c)[0]["text"]).contains("2º dia"), "no dia seguinte conta 2 dias")
	hist.append({"day": 5, "revenue": 50000, "cash": 100000})
	hist.append({"day": 6, "revenue": 50000, "cash": 100000})
	CompetitorAI._react_to_share(c, j, hist)
	var still := false
	for x in RivalLines.active_tactics(c):
		if str(x["text"]).contains("guerra"):
			still = true
	check(not still, "trégua: o ícone some quando a guerra acaba")
	# Vértice fora: contagem até a volta
	c.flags["vertice_return_day"] = c.day() + 3
	var v := c.get_business("vertice")
	if v != null:
		v.active = false
		var found := false
		for x in RivalLines.active_tactics(c):
			if str(x["text"]).contains("volta em 3 dias"):
				found = true
		check(found, "Vértice fora mostra quantos dias faltam para voltar")


func test_vertice_poach() -> void:
	var c := new_campaign(2501)
	var pb := c.player_business()
	if not c.businesses.has("vertice"):
		CampaignFactory.add_vertice(c)
	var v := c.get_business("vertice")
	v.active = true
	v.is_open = true
	var cand := ""
	for id in c.employees:
		if not (c.employees[id] as Employee).is_hired():
			cand = id
			break
	check(cand != "" and BusinessService.hire(c, pb.id, cand)["ok"], "contrata um ajudante")
	var e: Employee = c.employees[cand]
	e.days_worked = 2
	for i in range(40):
		StaffService.poach_check(c)
	check((c.flags.get("poach", {}) as Dictionary).is_empty(), "ajudante novo (menos de 5 dias) não recebe proposta")
	e.days_worked = 6
	for i in range(40):
		c.flags.erase("poach_last_day")
		StaffService.poach_check(c)
		if not (c.flags.get("poach", {}) as Dictionary).is_empty():
			break
	var p: Dictionary = c.flags.get("poach", {})
	check(not p.is_empty() and int(p["offer"]) > e.salary, "Vértice oferece mais que a diária atual")
	var t := RivalLines.active_tactics(c)
	var shown := false
	for x in t:
		if str(x["text"]).contains("quer levar"):
			shown = true
	check(shown, "proposta pendente aparece no HUD")
	var r := StaffService.answer_poach(c, "cobrir")
	check(r["ok"] and r["stays"] and e.salary == int(p["offer"]) and e.employer_id == pb.id, "cobrir: fica e passa a ganhar a oferta")
	for i in range(40):
		c.flags.erase("poach_last_day")
		StaffService.poach_check(c)
	check((c.flags.get("poach", {}) as Dictionary).is_empty(), "quem já ganha a oferta não recebe outra (sem aumento sem fim)")
	c.flags["poach"] = {"employee_id": e.id, "offer": e.salary + 1000, "day": c.day()}
	StaffService.poach_expire(c)
	check(e.employer_id == "" and (c.flags.get("poach", {}) as Dictionary).is_empty(), "sem resposta até o fim do dia: vai para o Vértice")
	BusinessService.hire(c, pb.id, e.id)
	c.flags["poach"] = {"employee_id": e.id, "offer": e.salary + 1000, "day": c.day()}
	r = StaffService.answer_poach(c, "recusar")
	check(r["ok"] and str(r["line"]) != "" and (e.employer_id == pb.id) == bool(r["stays"]), "recusar tem resposta e o resultado bate com quem ficou")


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

func test_ledger_compaction() -> void:
	# SAV-01: lançamentos antigos viram totais diários sem mudar saldos nem relatórios.
	var l := Ledger.new()
	l.post(0, "aporte", [{"account": "caixa", "debit": 100000}, {"account": "capital", "credit": 100000}])
	for d in range(1, 11):
		var at := Clock.day_start(d) + 500
		l.post(at, "venda", [{"account": "caixa", "debit": 1000 * d}, {"account": "receita_vendas", "credit": 1000 * d}])
		l.post(at + 60, "taxa", [{"account": "taxas", "debit": 150}, {"account": "caixa", "credit": 150}])
	var day3 := l.income_statement(Clock.day_start(3), Clock.day_start(4))
	var all_before := l.income_statement(0, Clock.day_start(11))
	var half_day9 := l.income_statement(Clock.day_start(9), Clock.day_start(9) + 530)
	var removed := l.compact(Clock.day_start(8))
	check(removed > 0 and l.entries.size() == 6, "compactação removeu lançamentos antigos (sobraram %d)" % l.entries.size())
	check(l.is_balanced() and l.balance("caixa") == 100000 + 55000 - 1500, "saldos intactos após compactar")
	check(l.income_statement(Clock.day_start(3), Clock.day_start(4)) == day3, "DRE de um dia arquivado igual à de antes")
	check(l.income_statement(0, Clock.day_start(11)) == all_before, "DRE acumulada igual à de antes")
	check(l.income_statement(Clock.day_start(9), Clock.day_start(9) + 530)["faturamento"] == int(half_day9["faturamento"]), "pedaço de dia recente ainda sai dos lançamentos")
	var l2 := Ledger.from_dict(JSON.parse_string(JSON.stringify(l.to_dict())))
	check(l2.is_balanced() and l2.balance("caixa") == l.balance("caixa") and l2.income_statement(0, Clock.day_start(11)) == all_before, "save/carga preserva saldos e totais diários")
	var legacy := {"entries": l.to_dict()["entries"], "next_id": 99}
	check(Ledger.from_dict(legacy).is_balanced(), "save antigo (só lançamentos) continua carregando")

func test_save_fuzz() -> void:
	# SAV-03: saves truncados, com caracteres trocados ou com campos de tipo errado nunca
	# causam erro de script; o backup é usado quando o principal está danificado.
	var c := new_campaign(4242)
	var pb := c.player_business()
	PurchaseService.buy(c, pb.id, "tonhao", "tomate", 2, "carry")
	BusinessService.unload_cart(c, pb.id)
	SaleService.sell(c, pb.id, "tomate", 3, 800, "x")
	SaveRepository.save(c, "teste_fuzz")
	var path := SaveRepository.slot_path("teste_fuzz")
	var text := FileAccess.get_file_as_string(path)
	var good: Dictionary = JSON.parse_string(text)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var broken := 0
	var refused := 0
	for i in range(600):
		var mutated := ""
		match i % 3:
			0:
				mutated = text.substr(0, rng.randi_range(0, text.length() - 1))
			1:
				var pos := rng.randi_range(0, text.length() - 1)
				mutated = text.substr(0, pos) + ["}", "\"", "x", "9", ",", "]", "{"][rng.randi() % 7] + text.substr(pos + 1)
			_:
				var d: Dictionary = good.duplicate(true)
				_mutate(d["campaign"], rng)
				mutated = JSON.stringify(d)
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(mutated)
		f.close()
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		var res: Variant = SaveRepository.load_campaign("teste_fuzz", c.catalog, c.config, c.profiles)
		if not (res is Dictionary and (res as Dictionary).has("ok")):
			broken += 1
		elif not res["ok"]:
			refused += 1
	check(broken == 0, "600 saves danificados sem erro de script (%d quebraram, %d recusados com mensagem)" % [broken, refused])
	SaveRepository.delete_slot("teste_fuzz")
	SaveRepository.save(c, "teste_fuzz")
	SaveRepository.save(c, "teste_fuzz")
	var f2 := FileAccess.open(path, FileAccess.WRITE)
	f2.store_string(text.substr(0, 100))
	f2.close()
	var rec := SaveRepository.load_campaign("teste_fuzz", c.catalog, c.config, c.profiles)
	check(rec["ok"] and rec["recovered"], "save principal danificado: carrega do backup")
	SaveRepository.delete_slot("teste_fuzz")
	var none := SaveRepository.load_campaign("teste_fuzz", c.catalog, c.config, c.profiles)
	check(not none["ok"] and str(none["reason"]).contains("Carregar"), "sem save válido: mensagem orienta a tentar outro espaço")


## Troca um valor qualquer da árvore por algo de tipo errado (ou apaga a chave).
func _mutate(node: Variant, rng: RandomNumberGenerator) -> void:
	var spots: Array = []
	_collect(node, spots, 0)
	if spots.is_empty():
		return
	var spot: Array = spots[rng.randi() % spots.size()]
	var container: Variant = spot[0]
	var key: Variant = spot[1]
	var junk: Array = [null, "x", -7, 3.5, [], {}, true]
	if container is Dictionary and rng.randf() < 0.3:
		(container as Dictionary).erase(key)
	else:
		container[key] = junk[rng.randi() % junk.size()]


func _collect(node: Variant, out: Array, depth: int) -> void:
	if depth > 7:
		return
	if node is Dictionary:
		for k in node:
			out.append([node, k])
			_collect(node[k], out, depth + 1)
	elif node is Array:
		for i in range((node as Array).size()):
			out.append([node, i])
			_collect(node[i], out, depth + 1)

func test_chapter_outcomes() -> void:
	# GD-04: paga/não paga × atingiu/não atingiu os 30% — cada combinação tem desfecho.
	for paid in [true, false]:
		for share in [true, false]:
			var c := new_campaign(500)
			var pb := c.player_business()
			var due := int(c.cfg("debt_due_day", 20))
			c.quests = {"active": ["q_divida", "q_share"], "done": ["q_heranca", "q_ceasa", "q_montar", "q_freguesia", "q_fechar"]}
			c.flags["days_closed"] = 1
			c.now = Clock.day_start(due) + 600
			if paid:
				pb.ledger.post(c.now, "aporte de teste", [{"account": "caixa", "debit": 300000}, {"account": "capital", "credit": 300000}])
				BusinessService.pay_debt(c, pb.id, pb.ledger.balance("emprestimos"))
			if share:
				c.flags["goal_share"] = 0.5
			DayService.close_day(c)
			var label := "%s/%s" % ["paga" if paid else "não paga", "30%" if share else "sem 30%"]
			var res := str(c.flags.get("chapter1_result", ""))
			if not paid:
				check(not c.game_over.is_empty() and not bool(c.game_over["victory"]), "GD-04 %s: derrota" % label)
			elif share:
				check(c.game_over.is_empty() and res == "completa", "GD-04 %s: vitória completa" % label)
			else:
				check(c.game_over.is_empty() and res == "apertada" and (c.quests["failed"] as Array).has("q_share"), "GD-04 %s: vitória apertada, meta registrada como perdida" % label)
			if c.game_over.is_empty():
				check(QuestService.is_active(c, "q_vertice"), "GD-04 %s: epílogo aberto" % label)
	# a meta não conta dias anteriores à missão
	var c2 := new_campaign(501)
	c2.flags["best_share"] = 0.9
	QuestService.check(c2)
	check(float(c2.flags.get("goal_share", 0.0)) == 0.0, "GD-04 participação de antes da missão não conta para a meta")

func test_finance_costs() -> void:
	# ECO-05: juros, parcela mínima, depreciação e revenda; ECO-04: nenhuma despesa some.
	var c := new_campaign(900)
	var pb := c.player_business()
	var debt0 := pb.ledger.balance("emprestimos")
	var equip0 := pb.ledger.balance("equipamentos")
	DayService.close_day(c)
	var d1 := pb.ledger.income_statement(Clock.day_start(1), Clock.day_start(2))
	check(int(d1["despesas"]["juros"]) == int(round(debt0 * 0.004)) and pb.ledger.balance("emprestimos") == debt0 + int(d1["despesas"]["juros"]), "juros de 0,4%% ao dia somados à dívida (%s)" % Money.fmt(int(d1["despesas"]["juros"])))
	check(int(d1["despesas"]["depreciacao"]) > 0 and pb.ledger.balance("equipamentos") == equip0 - int(d1["despesas"]["depreciacao"]), "depreciação lançada na DRE e no ativo")
	check(consistent(c), "consistente após juros e depreciação")
	# parcela mínima no dia 5 sem pagamento voluntário
	for i in range(3):
		DayService.close_day(c)
	var before := pb.ledger.balance("emprestimos")
	pb.ledger.post(c.now, "aporte de teste", [{"account": "caixa", "debit": 100000}, {"account": "capital", "credit": 100000}])
	DayService.close_day(c)   # fecha o dia 5
	var d5 := pb.ledger.income_statement(Clock.day_start(5), Clock.day_start(6))
	check(pb.ledger.balance("emprestimos") <= before + int(d5["despesas"]["juros"]) - 30000, "parcela mínima de R$ 300 debitada no dia 5")
	# pagamento voluntário conta para a parcela seguinte
	BusinessService.pay_debt(c, pb.id, 30000)
	for i in range(5):
		DayService.close_day(c)
	check(int(c.flags.get("loan_late", 0)) == 0, "quem paga por conta própria não leva multa de parcela")
	# revenda de melhoria com deságio
	BusinessService.buy_upgrade(c, pb.id, "toldo")
	var price := FinanceService.resale_value(c, pb, "toldo")
	var cash0 := pb.cash()
	var r := FinanceService.sell_upgrade(c, pb.id, "toldo")
	check(r["ok"] and pb.cash() == cash0 + price and price == 10800 and not pb.has_upgrade("toldo"), "revenda do toldo por 60%% do valor contábil (%s)" % Money.fmt(price))
	check(consistent(c), "consistente após revenda")
	# despesas sem caixa viram contas a pagar com multa e são quitadas depois
	var c2 := new_campaign(901)
	var b2 := c2.player_business()
	b2.ledger.post(c2.now, "retirada de teste", [{"account": "capital", "debit": b2.cash()}, {"account": "caixa", "credit": b2.cash()}])
	var emp_id: String = c2.employees.keys()[0]
	BusinessService.hire(c2, b2.id, emp_id)
	(c2.employees[emp_id] as Employee).present_today = true
	DayService.close_day(c2)
	var dd := b2.ledger.income_statement(Clock.day_start(1), Clock.day_start(2))
	check(int(dd["despesas"]["taxas"]) == int(c2.cfg("market_fee_per_day", 1500)) and int(dd["despesas"]["salarios"]) == (c2.employees[emp_id] as Employee).salary, "sem caixa, taxa e diária continuam na DRE")
	check(b2.ledger.balance("contas_pagar") > 0 and FinanceService.payables_total(b2) == b2.ledger.balance("contas_pagar") and consistent(c2), "o que não foi pago virou conta a pagar com multa")
	b2.ledger.post(c2.now, "aporte de teste", [{"account": "caixa", "debit": 50000}, {"account": "capital", "credit": 50000}])
	DayService.close_day(c2)
	check(b2.ledger.balance("contas_pagar") == 0 and b2.payables.is_empty() and consistent(c2), "contas em aberto quitadas quando entra dinheiro")
	SaveRepository.save(c2, "teste_fin")
	var l: Dictionary = SaveRepository.load_campaign("teste_fin", c2.catalog, c2.config, c2.profiles)
	check(l["ok"] and (l["campaign"] as Campaign).player_business().assets.size() == b2.assets.size(), "bens depreciáveis sobrevivem ao save")
	SaveRepository.delete_slot("teste_fin")
	# vitrine cheia: produto esgotado cede o lugar ao descarregar
	var c3 := new_campaign(902)
	var b3 := c3.player_business()
	while b3.display.size() < b3.effective_slots():
		b3.display.append(["tomate", "banana", "alface", "batata", "laranja", "mamao"][b3.display.size() % 6])
	var gone := ""
	for pid in b3.display:
		if b3.inventory.qty(pid, "banca") <= 0:
			gone = pid
			break
	PurchaseService.buy(c3, b3.id, "tonhao", "abacaxi", 1, "carry")
	BusinessService.unload_cart(c3, b3.id)
	check(b3.display.has("abacaxi") and not b3.display.has(gone), "vitrine cheia: %s esgotado cede lugar ao abacaxi" % gone)

func test_price_suggestion() -> void:
	# ECO-03: chance de compra contínua e sugestão que aprende com o último dia.
	var prev := DemandModel.buy_probability(0.7)
	var smooth := true
	for i in range(1, 61):
		var p := DemandModel.buy_probability(0.7 + i * 0.01)
		if p > prev or prev - p > 0.03:
			smooth = false
		prev = p
	check(smooth, "chance de compra cai sem saltos entre 70% e 130% do wtp")
	var c := new_campaign(950)
	var pb := c.player_business()
	PurchaseService.buy(c, pb.id, "tonhao", "tomate", 1, "carry")
	BusinessService.unload_cart(c, pb.id)
	var base := BusinessService.suggested_price(c, pb, "tomate")
	check(base >= Money.round_to(int(c.reference_price("tomate") * 1.2), 10), "sem histórico, sugere acima da referência (%s)" % Money.fmt(base))
	pb.prices["tomate"] = 900
	pb.stats["price_memory"] = {"tomate": {"price": 900, "sold": 10, "left": 0, "day": c.day()}}
	var up := BusinessService.suggested_price(c, pb, "tomate")
	pb.stats["price_memory"] = {"tomate": {"price": 900, "sold": 0, "left": 10, "day": c.day()}}
	var down := BusinessService.suggested_price(c, pb, "tomate")
	check(up > 900 and down < 900, "esgotou → sugere mais (%s); encalhou → sugere menos (%s)" % [Money.fmt(up), Money.fmt(down)])

func test_staff() -> void:
	# GD-02: candidatos semanais, salvos inteiros; atributos com efeito.
	var c := new_campaign(960)
	DayService.start_day(c)
	var gen := []
	for id in c.employees:
		if (c.employees[id] as Employee).generated:
			gen.append(id)
	check(gen.size() == StaffService.PER_WEEK, "chegaram %d candidatos na semana 1" % gen.size())
	var e: Employee = c.employees[gen[0]]
	check(e.salary >= 3000 and e.salary <= 9000, "diária de mercado coerente (%s)" % Money.fmt(e.salary))
	var r := SaveValidator.check(c.to_dict(), c.catalog)
	check(r.is_empty(), "save com candidatos é válido (%s)" % r)
	var c2 := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())), c.catalog, c.config, c.profiles)
	check(c2.employees.has(e.id) and (c2.employees[e.id] as Employee).name == e.name, "candidato sobrevive ao salvar/carregar")
	BusinessService.hire(c, c.player_business_id, e.id)
	c.now += 7 * 1440
	DayService.start_day(c)
	check(c.employees.has(e.id), "contratado não vai embora na troca de semana")
	check(not c.employees.has(gen[1]) or (c.employees[gen[1]] as Employee).is_hired(), "não contratado da semana anterior foi embora")
	# atendimento: satisfação e contraproposta
	var good := Employee.new()
	good.atendimento = 0.95
	var bad := Employee.new()
	bad.atendimento = 0.2
	check(StaffService.salary_for(good) > StaffService.salary_for(bad), "atendimento melhor custa mais")
	var m := CustomerMind.new()
	m.shopper = {"budget": 10000, "spent": 0, "list": [], "done": []}
	c.employees["x_good"] = good
	m.begin_shopping(c, "employee", "x_good")
	var hi := float(m.shopper["service_bonus"])
	c.employees["x_bad"] = bad
	m.begin_shopping(c, "employee", "x_bad")
	check(hi > 0.0 and float(m.shopper["service_bonus"]) < 0.0, "atendimento muda a satisfação do freguês")
	c.employees.erase("x_good")
	c.employees.erase("x_bad")
	var slow := Employee.new()
	slow.velocidade = 0.2
	var fast := Employee.new()
	fast.velocidade = 0.9
	check(slow.service_factor() > fast.service_factor(), "velocidade muda o tempo de atendimento")
	var flaky := Employee.new()
	flaky.confiabilidade = 0.4
	var solid := Employee.new()
	solid.confiabilidade = 0.95
	check(flaky.absence_chance() > solid.absence_chance(), "confiabilidade muda a chance de falta")

func test_credit() -> void:
	# GD-03: fiado (risco de calote) e microcrédito (parcela obrigatória).
	var c := new_campaign(970)
	var pb := c.player_business()
	PurchaseService.buy(c, pb.id, "tonhao", "tomate", 2, "carry")
	BusinessService.unload_cart(c, pb.id)
	var price := int(pb.prices["tomate"])
	var shopper := {"name": "Seu Teste", "profile_id": c.profiles[0].id, "budget": price, "spent": 0, "qd": 0.0}
	var ev := {"ref": price, "wtp": price, "quality": 1.0}
	var r0 := ShoppingService.purchase(c, shopper, pb.id, "tomate", 3, price, ev, false, 0.0)
	check(int(r0.get("qty", 1)) == 1 or not r0.has("fiado"), "sem fiado, freguês leva só o que pode pagar")
	pb.fiado = true
	var s2 := {"name": "Dona Fiada", "profile_id": c.profiles[0].id, "budget": price, "spent": 0, "qd": 0.0}
	var r1 := ShoppingService.purchase(c, s2, pb.id, "tomate", 3, price, ev, false, 0.0)
	check(int(r1.get("fiado", 0)) > 0 and pb.ledger.balance("fiado") == int(r1["fiado"]), "com fiado, o resto vai pro caderninho (%s)" % Money.fmt(int(r1.get("fiado", 0))))
	var s3 := {"name": "Dona Fiada", "profile_id": c.profiles[0].id, "budget": 0, "spent": 0, "qd": 0.0}
	check(CreditService.credit_room(c, pb, s3) == 0, "quem já deve não leva mais fiado")
	check(SaveRepository.verify(c).get("ok", false), "razão bate com o caderninho")
	# vencido há 3 dias sem pagar vira calote; nenhum centavo some
	var owed := pb.ledger.balance("fiado")
	pb.receivables[0]["risk"] = 1.0
	c.now += 12 * 1440
	CreditService.collect(c, pb)
	check(pb.receivables.is_empty() and pb.ledger.balance("fiado") == 0 and pb.ledger.balance("calote") == owed, "fiado vencido vira calote de %s" % Money.fmt(owed))
	# microcrédito
	var c2 := new_campaign(971)
	var b2 := c2.player_business()
	var cash0 := b2.cash()
	var t := CreditService.take_micro(c2, b2.id, 50000)
	check(t.get("ok", false) and b2.cash() == cash0 + 50000 and b2.ledger.balance("microcredito") == 50000, "microcrédito libera o dinheiro")
	check(not CreditService.take_micro(c2, b2.id, 50000).get("ok", false), "só um microcrédito por vez")
	CreditService.micro_day(c2, b2)
	check(b2.ledger.balance("microcredito") == 50100, "juros diários de 0,2%")
	b2.ledger.post(c2.now, "saque teste", [{"account": "capital", "debit": b2.cash()}, {"account": "caixa", "credit": b2.cash()}])
	c2.now += 7 * 1440
	CreditService.micro_day(c2, b2)
	check(int(b2.micro.get("late", 0)) == 1 and b2.ledger.balance("contas_pagar") > 0, "parcela sem caixa vira conta a pagar com multa")
	check(SaveRepository.verify(c2).get("ok", false), "contabilidade fecha com microcrédito em atraso")
	var c3 := Campaign.from_dict(JSON.parse_string(JSON.stringify(c2.to_dict())), c2.catalog, c2.config, c2.profiles)
	check(int(c3.player_business().micro.get("late", 0)) == 1, "microcrédito sobrevive ao salvar/carregar")

func test_circuit() -> void:
	# GD-01a: três feiras na semana, cada uma com público e concorrência diferentes.
	var seen := {}
	for d in range(1, 8):
		seen[str(MarketCircuit.for_day(d)["id"])] = true
	check(seen.size() == 3, "a semana passa pelas 3 feiras")
	check(str(MarketCircuit.for_day(1)["id"]) == "vila_esperanca", "o dia 1 é na feira da Dona Cida")
	var comps := {}
	var mixes := {}
	for m in MarketCircuit.all():
		comps[JSON.stringify(m["competitors"])] = true
		mixes[JSON.stringify(m["profiles"])] = true
	check(comps.size() == 3 and mixes.size() == 3, "cada feira tem concorrência e público próprios")
	var c := new_campaign(980)
	while str(MarketCircuit.today(c)["id"]) != "conjunto_operario":
		c.now += 1440
	DayService.start_day(c)
	var fatima := c.get_business("emporio_fatima")
	check(not fatima.is_open and fatima.offers(c.now, 0.0).is_empty(), "Empório da Fátima não vem ao Conjunto Operário")
	check(c.get_business("seu_jorge").is_open, "Seu Jorge vem ao Conjunto Operário")
	check(MarketCircuit.profile_mult(c, "tiao") > 1.0 and MarketCircuit.profile_mult(c, "chef_renata") < 1.0, "Conjunto Operário: mais caçador de xepa, menos restaurante")
	var taxas0 := fatima.ledger.balance("taxas")
	DayService.close_day(c)
	check(fatima.ledger.balance("taxas") == taxas0, "quem não veio não paga taxa")
	check(SaveRepository.verify(c).get("ok", false), "contabilidade fecha no circuito")

func test_expansion() -> void:
	# GD-01b: Kombi, segunda banca tocada por ajudante, contratos.
	var c := new_campaign(990)
	var pb := c.player_business()
	pb.ledger.post(c.now, "aporte teste", [{"account": "caixa", "debit": 500000}, {"account": "capital", "credit": 500000}])
	check(not ExpansionService.open_branch(c, pb.id).get("ok", false), "sem Kombi, sem segunda banca")
	var fee0 := ExpansionService.freight_for(c, pb, 1500)
	check(ExpansionService.buy_kombi(c, pb.id).get("ok", false), "comprou a Kombi")
	check(ExpansionService.freight_for(c, pb, 1500) < fee0, "Kombi barateia o frete")
	check(ExpansionService.open_branch(c, pb.id).get("ok", false), "abriu a segunda banca")
	var emp_id := ""
	for id in c.employees:
		if not (c.employees[id] as Employee).is_hired():
			emp_id = id
			break
	BusinessService.hire(c, pb.id, emp_id)
	ExpansionService.assign(c, pb.id, emp_id, true)
	check(StallQueue.present_employees(c, pb).is_empty(), "ajudante escalado na banca 2 não atende na principal")
	PurchaseService.buy(c, pb.id, "tonhao", "tomate", 2, "carry")
	BusinessService.unload_cart(c, pb.id)
	var have := pb.inventory.qty("tomate", "banca")
	ExpansionService.send_stock(c, pb.id, "tomate", have)
	check(have > 0 and pb.inventory.qty("tomate", "banca2") == have and pb.inventory.qty("tomate", "banca") == 0, "mandou %d tomates para a banca 2" % have)
	c.now = c.now - c.minute_of_day() + 780
	var res := ExpansionService.run_branch_day(c, pb)
	check(int(res.get("revenue", 0)) > 0 and int(pb.day_stats.get("revenue", 0)) == 0, "banca 2 vendeu %s sem entrar na participação da feira" % Money.fmt(int(res.get("revenue", 0))))
	(c.employees[emp_id] as Employee).present_today = false
	check(int(ExpansionService.run_branch_day(c, pb).get("revenue", -1)) == 0, "sem equipe presente, a banca 2 não abre")
	var k := ExpansionService.sign_contract(c, pb.id, "tonhao", "tomate", 2)
	check(k.get("ok", false), "contrato assinado")
	var est0 := pb.ledger.balance("estoque")
	ExpansionService.deliver_contracts(c, pb)
	check(pb.ledger.balance("estoque") == est0 + int(k["pack_price"]) * 2, "entrega do contrato entra no estoque pelo preço travado")
	check(ExpansionService.cancel_contract(c, pb.id, 0).get("ok", false) and ExpansionService.contracts(pb).is_empty(), "contrato rompido com multa")
	check(SaveRepository.verify(c).get("ok", false), "contabilidade fecha com Kombi, banca 2 e contrato")
	var c2 := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())), c.catalog, c.config, c.profiles)
	check(ExpansionService.has_kombi(c2.player_business()) and not ExpansionService.branch(c2.player_business()).is_empty() and (c2.employees[emp_id] as Employee).assignment == "banca2", "expansão sobrevive ao salvar/carregar")

func test_ambition() -> void:
	# GD-05: concorrente muda de postura visivelmente; Vértice derrotado volta com outra tática.
	var c := new_campaign(11)
	c.flags["augusto_choice"] = "recusou"
	var sim := FeiraSim.new(c, FeiraBot.new("agressivo"))
	var changed := ""
	for d in range(14):
		sim.run_day()
		for b in c.active_businesses():
			if not (b.ai.get("stance_log", []) as Array).is_empty() and changed == "":
				changed = "%s no dia %d" % [b.name, c.day()]
	check(changed != "", "um concorrente mudou de estratégia em 14 dias (%s)" % changed)
	var v := c.get_business("vertice")
	check(v != null, "Vértice chegou")
	c.flags["vertice_streak"] = 2
	var shares := {"vertice": 0.1}
	DayService._vertice_pressure(c, shares, 0.5)
	check(not v.active and int(c.flags.get("vertice_return_day", -1)) > c.day(), "Vértice saiu e marcou a volta")
	c.now += (int(c.flags["vertice_return_day"]) - c.day()) * 1440
	DayService.start_day(c)
	check(v.active and int(c.flags.get("vertice_returns", 0)) == 1 and v.name.contains("Popular"), "Vértice voltou como %s" % v.name)
	check(str((v.ai["stance_log"] as Array)[-1]["stance"]) == "retorno", "a volta aparece no histórico de estratégia")
	check(SaveRepository.verify(c).get("ok", false), "contabilidade fecha após a volta do Vértice")

func test_difficulty() -> void:
	# GD-07: as predefinições mudam o começo e são lembradas no save.
	var debts := {}
	for id in Difficulty.ORDER:
		var c := CampaignFactory.create(ProductCatalog.load_default(), CampaignFactory.load_config(), CustomerProfile.load_default(), 5, id)
		var pb := c.player_business()
		debts[id] = pb.ledger.balance("emprestimos")
		check(pb.ledger.balance("emprestimos") == int(c.cfg("starting_debt")) and pb.ledger.is_balanced(), "%s: abertura com dívida de %s" % [id, Money.fmt(debts[id])])
		var c2 := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())), c.catalog, c.config, c.profiles)
		check(c2.cfg("starting_debt") == c.cfg("starting_debt") and str(c2.flags["difficulty"]) == id, "%s: dificuldade sobrevive ao salvar/carregar" % id)
	check(int(debts["tranquilo"]) < int(debts["normal"]) and int(debts["normal"]) < int(debts["dificil"]), "dívida cresce com a dificuldade")


# ECO-09: nenhuma combinação dos sistemas financeiros dá lucro sem vender mercadoria.
func test_no_arbitrage() -> void:
	var c := new_campaign(4242)
	var pb := c.player_business()
	pb.reputation = 60.0
	pb.ledger.post(c.now, "aporte teste", [{"account": "caixa", "debit": 300000}, {"account": "capital", "credit": 300000}])
	var pl0 := int(pb.ledger.balance_sheet()["patrimonio_liquido"])
	# Microcrédito inteiro aplicado na cooperativa, pago em dia com o resgate.
	check(CreditService.take_micro(c, pb.id, 200000).get("ok", false), "pegou microcrédito")
	CreditService.deposit(c, pb.id, 200000)
	for d in range(28):
		CreditService.micro_day(c, pb)
		CreditService.savings_day(c, pb)
		if not pb.micro.is_empty() and int(pb.micro.get("next_due", 0)) == c.day() + 1:
			CreditService.withdraw(c, pb.id, int(pb.micro["installment"]))
		c.now += Clock.MINUTES_PER_DAY
	CreditService.withdraw(c, pb.id, pb.ledger.balance("aplicacao"))
	CreditService.pay_micro(c, pb.id, pb.ledger.balance("microcredito"))
	var pl1 := int(pb.ledger.balance_sheet()["patrimonio_liquido"])
	check(pl1 < pl0, "microcrédito aplicado na cooperativa dá prejuízo (%s)" % Money.fmt(pl1 - pl0))
	# Comprar e revender uma melhoria no mesmo dia perde dinheiro.
	var cash0 := pb.cash()
	BusinessService.buy_upgrade(c, pb.id, "megafone")
	FinanceService.sell_upgrade(c, pb.id, "megafone")
	check(pb.cash() < cash0, "comprar e revender melhoria perde %s" % Money.fmt(cash0 - pb.cash()))
	# Atrasar a parcela da dívida custa mais que o rendimento da aplicação no mesmo período.
	var late_fee := float(c.cfg("late_fee", 0.02)) + float(c.cfg("loan_daily_rate", 0.004)) * float(c.cfg("loan_installment_every", 5))
	var savings := float(c.cfg("savings_daily_rate", 0.0005)) * float(c.cfg("loan_installment_every", 5))
	check(late_fee > savings, "atrasar parcela (%.1f%%) custa mais que aplicar o dinheiro (%.2f%%)" % [late_fee * 100.0, savings * 100.0])
	check(float(c.cfg("micro_daily_rate", 0.002)) > float(c.cfg("savings_daily_rate", 0.0005)), "juro do microcrédito acima do rendimento da aplicação")
	check(consistent(c), "contabilidade fecha depois das tentativas de arbitragem")


# GD-05: às 05:00 a IA não esvazia o fornecedor; o resto do pedido fica para as 06:00.
func test_ai_fair_share() -> void:
	var c := new_campaign(777)
	var jorge := c.get_business("seu_jorge")
	var s := c.get_supplier("tonhao")
	s.items["tomate"]["stock"] = 5   # quebra de safra: pouco tomate na CEASA
	jorge.ai["last_sold"] = {"tomate": 90}
	jorge.ledger.post(c.now, "aporte teste", [{"account": "caixa", "debit": 500000}, {"account": "capital", "credit": 500000}])
	CompetitorAI.morning(c, jorge)
	check(int(s.items["tomate"]["stock"]) >= 3, "às 05:00 o Seu Jorge deixou %d de 5 caixas de tomate na CEASA" % int(s.items["tomate"]["stock"]))
	var pending: Array = jorge.ai.get("pending_buy", [])
	check(not pending.is_empty(), "o resto do pedido ficou para as 06:00")
	s.items["tomate"]["stock"] = 0   # o jogador madrugou e levou o resto
	CompetitorAI.second_pass(c, jorge)
	check(int(s.items["tomate"]["stock"]) == 0 and (jorge.ai.get("pending_buy", []) as Array).is_empty(), "às 06:00 a IA só compra o que sobrou")
	check(consistent(c), "contabilidade fecha com a compra em duas etapas")


# ECO-07: a banca 2 bem abastecida e com ajudante vende mais do que custa; o resultado do dia
# fica registrado para o jogador.
func test_branch_economy() -> void:
	var c := new_campaign(31337)
	var pb := c.player_business()
	pb.ledger.post(c.now, "aporte teste", [{"account": "caixa", "debit": 800000}, {"account": "capital", "credit": 800000}])
	ExpansionService.buy_kombi(c, pb.id)
	check(c.carry_capacity() >= float(c.cfg("base_carry_capacity", 80.0)) + 300.0, "com a Kombi cabe bem mais na compra (%.0f kg)" % c.carry_capacity())
	ExpansionService.open_branch(c, pb.id)
	var emp_id := ""
	for id in c.employees:
		if not (c.employees[id] as Employee).is_hired():
			emp_id = id
			break
	BusinessService.hire(c, pb.id, emp_id)
	ExpansionService.assign(c, pb.id, emp_id, true)
	(c.employees[emp_id] as Employee).present_today = true
	var total_result := 0
	for d in range(5):
		for pid in ["tomate", "banana", "batata", "cebola", "laranja", "feijao"]:
			var need := 12 - pb.inventory.qty(pid, "banca2")
			if need > 4:
				PurchaseService.buy(c, pb.id, "tonhao", pid, 1, "carry")
		BusinessService.unload_cart(c, pb.id)
		for pid in ["tomate", "banana", "batata", "cebola", "laranja", "feijao"]:
			ExpansionService.send_stock(c, pb.id, pid, 12 - pb.inventory.qty(pid, "banca2"))
		c.now = Clock.day_start(c.day()) + 780
		if d == 0:
			pb.prices.erase("feijao")
			check(pb.price_of("feijao", 0.0) == 0 and ExpansionService.branch_price(c, pb, "feijao") > 0, "produto só da banca 2 sai pelo preço sugerido")
		ExpansionService.run_branch_day(c, pb)
		ExpansionService.branch_costs(c, pb)
		total_result += int((ExpansionService.branch(pb)["last"] as Dictionary).get("result", 0))
		c.now = Clock.day_start(c.day() + 1) + 300
	check(total_result > 0, "5 dias de banca 2 abastecida: resultado %s (venda − mercadoria − taxa − combustível − salário)" % Money.fmt(total_result))
	check(consistent(c), "contabilidade fecha com a banca 2")
	# Saída de emergência: vender a Kombi fecha a banca 2 e devolve a mercadoria para a principal.
	var left_there := 0
	for pid in pb.inventory.products_in("banca2"):
		left_there += pb.inventory.qty(pid, "banca2")
	var here0 := 0
	for pid in pb.inventory.products_in("banca"):
		here0 += pb.inventory.qty(pid, "banca")
	var cash0 := pb.cash()
	var sk := ExpansionService.sell_kombi(c, pb.id)
	var here1 := 0
	for pid in pb.inventory.products_in("banca"):
		here1 += pb.inventory.qty(pid, "banca")
	check(sk.get("ok", false) and pb.cash() == cash0 + int(sk["price"]) and int(sk["price"]) > 0, "vendeu a Kombi por %s" % Money.fmt(int(sk.get("price", 0))))
	check(not ExpansionService.has_kombi(pb) and ExpansionService.branch(pb).is_empty() and here1 == here0 + left_there, "sem Kombi a banca 2 fecha e a mercadoria volta (%d unidades)" % left_there)
	check((c.employees[emp_id] as Employee).assignment == "", "ajudante da banca 2 volta para a principal")
	check(consistent(c), "contabilidade fecha depois da venda da Kombi")


## Fase 4: regra de pechincha (GD-13), metas da região (GD-11) e lições da Cida (GD-10).
func test_price_field_and_ui_target() -> void:
	# REF-19: o campo de preço aceita o jeito brasileiro de escrever
	check(Money.parse("8,50") == 850 and Money.parse("R$ 8,50") == 850 and Money.parse("8.5") == 850, "preço digitado: 8,50 / R$ 8,50 / 8.5")
	check(Money.parse("12") == 1200 and Money.parse("1.234,50") == 123450, "preço inteiro e com milhar")
	check(Money.parse("abc") == -1 and Money.parse("") == -1 and Money.parse("-3") == -1, "preço inválido é recusado")
	var c := new_campaign(2223)
	var pb := c.player_business()
	var jorge := c.get_business("seu_jorge")
	for b in [pb, jorge]:
		PurchaseService.buy(c, b.id, "tonhao", "tomate", 1, "carry")
		BusinessService.unload_cart(c, b.id)
		b.is_open = true
	jorge.prices["tomate"] = 640
	var low := CustomerLines.lowest_rival(c, "tomate", pb)
	check(not low.is_empty() and low["business"] == jorge and int(low["price"]) <= 640, "menor na feira vem do concorrente, não da própria banca")
	# REF-21: passos que pedem um botão apontam para ele
	var seen := {}
	for st in Tutorial.STEPS:
		if st.has("ui"):
			seen[st["ui"]] = true
	for ch in Tutorial.CHAPTERS:
		for g in ch["goals"]:
			if g.has("ui"):
				seen[g["ui"]] = true
	for id in ["speed", "inventory", "market", "finance", "close_day", "employees", "suppliers", "upgrades", "unload", "xepa"]:
		check(seen.has(id), "algum passo ou capítulo do tutorial aponta para o botão %s" % id)
	c.flags["tut_off"] = true
	check(Tutorial.ui_target(c) == "", "tutorial desligado não aponta nada")


func test_reputation_axes() -> void:
	# REF-01: os termos somam exatamente a satisfação que a venda sempre usou
	var ev := {"ref": 800, "wtp": 950.0}
	var t := ReputationAxes.terms(ev, 900, 0.8, 0.6, true, 4.0, 0.05, 300)
	var sat := 0.55 + (950.0 - 900.0) / 800.0 * 0.6
	sat += (0.8 - 0.6) * 0.4
	sat += 0.08
	sat -= 4.0 * 0.015
	sat += 0.05
	sat += 0.1
	check(float(t["total"]) == sat, "total dos termos = satisfação da venda (%f = %f)" % [t["total"], sat])
	check(is_equal_approx(float(t["base"]) + float(t["preco"]) + float(t["frescor"]) + float(t["atendimento"]), sat), "base + eixos reproduz a satisfação")
	var c := new_campaign(2601)
	var pb := c.player_business()
	PurchaseService.buy(c, pb.id, "tonhao", "tomate", 1, "carry")
	BusinessService.unload_cart(c, pb.id)
	var rep0 := pb.reputation
	var shopper := DemandModel.make_shopper(c, c.profiles[0], c.rng)
	var r := ShoppingService.purchase(c, shopper, pb.id, "tomate", 1, int(pb.prices["tomate"]), {"ref": c.reference_price("tomate"), "wtp": float(pb.prices["tomate"]) * 0.7}, false, 0.0)
	check(r["ok"] and pb.reputation != rep0, "venda mexe na reputação como antes")
	ShoppingService.lost_customer(c, pb.id, "fila")
	var m := ReputationAxes.day_means(pb)
	check(m.has("preco") and float(m["preco"]) < 0.0, "preço caro aparece negativo no eixo do preço")
	check(m.has("atendimento") and float(m["atendimento"]) < 0.0, "desistência da fila pesa no atendimento")
	ReputationAxes.fold(pb)
	var sc := ReputationAxes.scores(c, pb)
	check(float(sc["preco"]) < 50.0 and sc.has("banca"), "nota do preço abaixo do neutro; banca informativa presente")
	check(str(pb.stats.get("rep_pesou", "")).begins_with("Hoje o que mais pesou"), "frase do que mais pesou: %s" % pb.stats.get("rep_pesou", ""))


func test_why_bar() -> void:
	# REF-02: as três parcelas somam a utilidade da decisão, sem o ruído do freguês
	var c := new_campaign(2701)
	var pb := c.player_business()
	for b in [pb, c.get_business("seu_jorge")]:
		PurchaseService.buy(c, b.id, "tonhao", "tomate", 1, "carry")
		BusinessService.unload_cart(c, b.id)
		b.is_open = true
	pb.attraction_until = c.now + 30
	c.loyalty[c.profiles[0].id] = {pb.id: 0.4}
	for prof in c.profiles:
		var sh := DemandModel.typical_shopper(prof)
		for b in [pb, c.get_business("seu_jorge")]:
			var parts := DemandModel.utility_parts(c, sh, b, "tomate", 2)
			var ev := DemandModel.evaluate(c, sh, b, "tomate", 2)
			if ev.has("utility") and not parts.is_empty():
				check(is_equal_approx(float(parts["preco"]) + float(parts["qualidade"]) + float(parts["freguesia"]), float(ev["utility"])), "%s em %s: parcelas = utilidade (%f vs %f)" % [prof.id, b.id, float(parts["total"]), float(ev["utility"])])
	var hunter := DemandModel.typical_shopper(c.profiles[0])
	hunter["xepa_hunter"] = true
	var ph := DemandModel.utility_parts(c, hunter, pb, "tomate")
	var eh := DemandModel.evaluate(c, hunter, pb, "tomate")
	check(is_equal_approx(float(ph["total"]), float(eh["utility"])), "caçador de xepa: teto entra no preço e a soma bate")


func test_pending() -> void:
	# REF-04: cada pendência aparece quando o problema existe e some quando é resolvido
	var c := new_campaign(2801)
	var pb := c.player_business()
	var has := func(kind: String) -> bool:
		for it in PendingService.list(c):
			if str(it["kind"]) == kind:
				return true
		return false
	PurchaseService.buy(c, pb.id, "tonhao", "tomate", 1, "carry")
	BusinessService.unload_cart(c, pb.id)
	pb.is_open = true
	c.now = Clock.day_start(c.day()) + 480   # 08:00, feira aberta
	pb.display.append("abacaxi")
	check(has.call("estoque"), "produto exposto sem estoque: pendência de estoque")
	pb.display.erase("abacaxi")
	pb.day_stats["sold_units"] = {"tomate": 30}
	check(PendingService.minutes_left(c, pb, "tomate") > 0 and has.call("estoque"), "tomate vendendo rápido: acaba em menos de uma hora")
	pb.day_stats["sold_units"] = {}
	check(not has.call("estoque"), "sem pressa de venda, sem pendência de estoque")
	var lot := InventoryLot.create("teste_lote", "alface", 5, "tonhao", c.now, 300, 0.9, "banca")
	pb.inventory.add_lot(lot, 500)
	check(has.call("validade"), "lote vencendo em 5 h: pendência de validade")
	lot.qty = 0
	check(not has.call("validade"), "lote vendido: pendência some")
	# parcela: vence no fim do dia múltiplo de 5
	c.now = Clock.day_start(5) + 600
	check(has.call("parcela"), "parcela da Cooperativa vencendo hoje")
	c.flags["loan_paid_window"] = 99999999
	check(not has.call("parcela"), "parcela paga na janela: some")
	pb.payables.append({"memo": "teste", "amount": 1000, "since_day": c.day()})
	check(has.call("contas"), "conta atrasada aparece")
	pb.payables.clear()
	check(not has.call("contas"), "conta paga some")
	var cand := ""
	for id in c.employees:
		if not (c.employees[id] as Employee).is_hired():
			cand = id
			break
	BusinessService.hire(c, pb.id, cand)
	var e: Employee = c.employees[cand]
	e.present_today = false
	check(has.call("ajudante"), "ajudante faltou")
	e.present_today = true
	check(not has.call("ajudante"), "ajudante presente: some")
	pb.stats["branch"] = {"since": c.day()}
	check(has.call("banca2"), "segunda banca sem mercadoria")
	pb.inventory.add_lot(InventoryLot.create("teste_b2", "batata", 10, "tonhao", c.now, 20000, 0.9, "banca2"), 500)
	ExpansionService.assign(c, pb.id, e.id, true)
	check(not has.call("banca2"), "com mercadoria e ajudante: some")
	pb.stats.erase("branch")
	pb.stats["contracts"] = [{"supplier_id": "tonhao", "product_id": "batata", "packs": 1, "pack_price": 100, "until": c.day() + 1}]
	check(has.call("contrato"), "contrato acabando amanhã")
	pb.stats["contracts"] = []
	check(not has.call("contrato"), "sem contrato: some")
	c.flags["poach"] = {"employee_id": e.id, "offer": 99999, "day": c.day()}
	check(has.call("assedio"), "proposta do Vértice pendente")
	StaffService.answer_poach(c, "cobrir")
	check(not has.call("assedio"), "respondida: some")
	# caixote
	check(PendingService.stock_level(pb) >= 0, "nível do caixote calculado")
	pb.display.clear()
	check(PendingService.stock_level(pb) == 2, "banca sem nada exposto: caixote vazio")


func test_market_events() -> void:
	# REF-05: cada evento nasce do gatilho, tem efeito e acaba
	var c := new_campaign(2901)
	var pb := c.player_business()
	CampaignFactory.add_vertice(c)
	var here := str(MarketCircuit.today(c)["id"])
	check(MarketEffects.demand_mult(c, "abacaxi") == 1.0 and MarketEffects.ref_mult(c, "tomate") == 1.0, "sem evento, multiplicadores neutros")
	# procura reprimida: 3 feiras com freguês sem achar abacaxi em banca nenhuma
	for i in range(3):
		for k in range(MarketEvents.PROCURA_MIN_UNMET):
			MarketEvents.note_unmet(c, "abacaxi")
		MarketEvents.close_day(c)
	check(MarketEvents.count(c, "procura") == 1, "procura reprimida disparou")
	c.now += 1440
	while str(MarketCircuit.today(c)["id"]) != here:   # o efeito vale na mesma feira
		check(MarketEffects.demand_mult(c, "abacaxi") == 1.0, "procura não vale em outra feira")
		c.now += 1440
	check(MarketEffects.demand_mult(c, "abacaxi") > 1.0, "abacaxi com procura extra no dia seguinte")
	var prof: CustomerProfile = c.profiles[0]
	var hits := [0, 0]
	for on in [0, 1]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		if on == 0:
			(MarketEvents.state(c)["events"] as Array)[0]["mult"] = 1.0
		else:
			(MarketEvents.state(c)["events"] as Array)[0]["mult"] = MarketEvents.PROCURA_MULT
		for k in range(400):
			if (DemandModel.make_shopper(c, prof, rng)["list"] as Array).has("abacaxi"):
				hits[on] += 1
	check(hits[1] > hits[0], "mais listas de compras com abacaxi durante a procura (%d > %d)" % [hits[1], hits[0]])
	c.now += 1440 * MarketEvents.PROCURA_DAYS
	MarketEvents.start_day(c)
	check(MarketEffects.demand_mult(c, "abacaxi") == 1.0, "procura acabou")
	# compra grande na CEASA
	var s: Supplier = c.get_supplier("tonhao")
	var pid := "tomate"
	var cap := int(s.items[pid]["capacity"])
	MarketEvents.note_bought(c, "tonhao", pid, maxi(MarketEvents.BULK_MIN_PACKS, int(cap * 0.5) + 1))
	var before := s.pack_price(c.catalog.get_product(pid), c.month(), pb.id, c.day())
	MarketEvents.close_day(c)
	check(MarketEvents.count(c, "compra_grande") == 1 and is_equal_approx(float(s.items[pid]["event_mult"]), MarketEvents.BULK_MULT), "compra grande encarece o fornecedor")
	check(s.pack_price(c.catalog.get_product(pid), c.month(), pb.id, c.day()) > before, "caixa mais cara depois da compra grande")
	c.now += 1440
	MarketEvents.start_day(c)
	check(float(s.items[pid]["event_mult"]) > 1.0, "ainda caro no dia seguinte")
	c.now += 1440
	MarketEvents.start_day(c)
	check(float(s.items[pid]["event_mult"]) == 1.0, "preço do fornecedor volta ao normal")
	MarketEvents.note_bought(c, "tonhao", pid, 1)
	MarketEvents.close_day(c)
	check(MarketEvents.count(c, "compra_grande") == 1, "compra pequena não dispara")
	# saturação: 4 bancas com tomate e sobrando mais da metade
	var n := 0
	for b in c.active_businesses():
		b.is_open = true
		if not b.display.has("tomate"):
			b.display.append("tomate")
		if b.inventory.qty("tomate", "banca") <= 0:
			b.inventory.add_lot(InventoryLot.create(c.new_id("lot"), "tomate", 20, "tonhao", c.now, 50000, 0.9, "banca"), 1000)
		b.day_stats["sold_units"] = {"tomate": 1}
		n += 1
	if n >= MarketEvents.SAT_STALLS:
		MarketEvents.close_day(c)
		check(MarketEvents.count(c, "saturacao") == 1, "saturação disparou com %d bancas" % n)
		var sat_market := str(MarketCircuit.today(c)["id"])
		c.now += 1440
		while str(MarketCircuit.today(c)["id"]) != sat_market:
			c.now += 1440
		check(c.day() <= int((MarketEvents.state(c)["events"] as Array)[-1]["until_day"]), "a feira volta dentro do prazo da saturação")
		check(MarketEffects.ref_mult(c, "tomate") < 1.0, "freguês espera tomate mais barato")
		pb.prices["tomate"] = c.reference_price("tomate")
		var sh := DemandModel.typical_shopper(c.profiles[0])
		var with_sat := DemandModel.utility_parts(c, sh, pb, "tomate")
		(MarketEvents.state(c)["events"] as Array)[-1]["mult"] = 1.0
		var without := DemandModel.utility_parts(c, sh, pb, "tomate")
		check(not with_sat.is_empty() and float(with_sat.get("preco", 0)) < float(without.get("preco", 0)), "saturação pesa no preço da decisão")
	else:
		check(false, "precisa de 4 bancas para o teste de saturação (tem %d)" % n)
	check(MarketEvents.radio_list(c).size() >= 3, "rádio da feira guardou as notícias")
	var c2 := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())), c.catalog, c.config, c.profiles)
	check(MarketEvents.count(c2, "procura") == 1 and not MarketEvents.radio_list(c2).is_empty(), "eventos e rádio sobrevivem ao save")


func test_vertice_defenses() -> void:
	# REF-06: corte de preço, expansão e intensidade pela dificuldade
	var c := new_campaign(3001)
	var pb := c.player_business()
	CampaignFactory.add_vertice(c)
	var v := c.get_business("vertice")
	v.is_open = true
	var pid := ""
	for p in v.inventory.all_products():
		if v.inventory.avg_cost(p) > 0:
			pid = p
			break
	check(pid != "", "Vértice tem mercadoria")
	pb.day_stats["sold_units"] = {pid: 30, "cebola": 10, "alho": 5, "feijao": 2}
	v.day_stats["sold_units"] = {pid: 6}
	check(VerticeDefense.dominated(c) == pid, "jogador domina %s" % pid)
	CompetitorAI.reprice(c, v)
	v.ai["aggressiveness"] = 0.0   # sem sorteio de reação aos rivais neste teste
	CompetitorAI.reprice(c, v)
	var normal_price := int(v.prices[pid])
	VerticeDefense.close_day(c)
	var cut: Dictionary = c.flags.get("vertice_cut", {})
	check(VerticeDefense.count(c, "corte") == 1 and (cut["pids"] as Array).size() == 3 and (cut["pids"] as Array)[0] == pid, "corte nos 3 mais vendidos do jogador")
	check(is_equal_approx(float(cut["depth"]), 0.15) and int(cut["until_day"]) - int(cut["from_day"]) == 3, "Normal: 15% por 3 dias")
	CompetitorAI.reprice(c, v)
	check(int(v.prices[pid]) == normal_price, "o corte começa no dia seguinte")
	c.now += 1440
	CompetitorAI.reprice(c, v)
	check(int(v.prices[pid]) < normal_price and int(v.prices[pid]) >= Money.round_to(int(v.inventory.avg_cost(pid)), 10), "Vértice baixou %s (%s → %s), sem vender abaixo do custo" % [pid, Money.fmt(normal_price), Money.fmt(int(v.prices[pid]))])
	check(not RivalLines.active_tactics(c).filter(func(t: Dictionary) -> bool: return str(t["text"]).begins_with("Vértice: −")).is_empty(), "HUD mostra o corte com os dias")
	VerticeDefense.close_day(c)
	check(VerticeDefense.count(c, "corte") == 1, "sem novo corte enquanto o atual vale")
	c.now += 1440 * 3
	CompetitorAI.reprice(c, v)
	check(int(v.prices[pid]) == normal_price, "preço volta quando o corte acaba")
	# expansão: segunda banca aberta
	var conj := -1
	for d in range(1, 8):
		if str(MarketCircuit.for_day(d).get("id", "")) == "conjunto_operario":
			conj = d
			break
	var saved_now := c.now
	c.now = Clock.day_start(conj) + 300
	check(not MarketCircuit.attends(c, v), "antes da expansão o Vértice não vai ao Conjunto Operário")
	c.now = saved_now
	pb.stats["branch"] = {"since": c.day()}
	VerticeDefense.close_day(c)
	check(VerticeDefense.count(c, "expansao") == 1 and c.flags.has("vertice_expanded"), "expansão disparou com a segunda banca")
	c.now = Clock.day_start(conj) + 300
	check(MarketCircuit.attends(c, v), "depois da expansão o Vértice vai a todas as feiras")
	check(is_equal_approx(MarketEffects.vertice_branch_cut(c), 0.12), "Vértice leva 12% da freguesia da segunda banca no Normal")
	# faixas de vitória
	check(VerticeDefense.pressure_points(0.5, 0.2) == 2 and VerticeDefense.pressure_points(0.38, 0.2) == 1 and VerticeDefense.pressure_points(0.3, 0.2) == 0 and VerticeDefense.pressure_points(0.4, 0.45) == 0, "pontos por faixa de vitória")
	var hard := CampaignFactory.create(c.catalog, c.config, c.profiles, 5, "dificil")
	check(float(hard.cfg("vertice_cut_depth", 0)) > 0.15 and int(hard.cfg("vertice_quit_points", 0)) == 4, "Difícil: corte maior e mais pontos para desistir")
	var easy := CampaignFactory.create(c.catalog, c.config, c.profiles, 5, "tranquilo")
	check(float(easy.cfg("vertice_cut_depth", 0)) < 0.15, "Tranquilo: corte menor")
	check(RivalLines.line(c, "vertice", "defesa_corte") != "" and RivalLines.line(c, "vertice", "defesa_expansao") != "", "cada defesa tem fala do Augusto")


func test_customer_lines() -> void:
	# REF-22: a fala de preço cita o concorrente mais barato de verdade
	var c := new_campaign(2222)
	var pb := c.player_business()
	var jorge := c.get_business("seu_jorge")
	for b in [pb, jorge]:
		var r := PurchaseService.buy(c, b.id, "tonhao", "tomate", 1, "carry")
		check(r["ok"], "compra de tomate para %s" % b.id)
		BusinessService.unload_cart(c, b.id)
		b.is_open = true
	pb.prices["tomate"] = 1090
	jorge.prices["tomate"] = 780
	var others: Array = []
	for id in c.business_order:
		others.append(c.get_business(id))
	var best := CustomerLines.cheapest_rival(c, "tomate", 1090, pb, others)
	check(not best.is_empty() and best["business"] == jorge and int(best["price"]) == 780, "concorrente mais barato é o Seu Jorge a R$ 7,80")
	var line := CustomerLines.price_complaint(c, "tomate", 1090, pb, others)
	check(line.contains(Money.fmt(1090)) and line.contains(Money.fmt(780)) and line.contains("Seu Jorge"), "fala cita os dois preços e quem vende: %s" % line)
	check(not CustomerLines.price_complaint(c, "tomate", 780, jorge, others).contains("Com "), "na banca concorrente a fala não compara")
	jorge.prices["tomate"] = 1200
	check(CustomerLines.price_complaint(c, "tomate", 1090, pb, others).ends_with("Tá caro, hein!"), "sem concorrente mais barato a fala é só o preço")
	check(CustomerLines.owner_ref(c.get_business("emporio_fatima")) == "a Dona Fátima", "artigo da Dona Fátima")
	check(CustomerLines.owner_ref(pb) == "", "a banca do jogador não tem dono citado")
	check(CustomerLines.missing(c, "alface", pb).contains(pb.name), "falta cita a banca")
	check(CustomerLines.quality_complaint(c, "tomate").contains("tomate"), "qualidade cita o produto")


func test_phase4() -> void:
	# GD-13
	check(CustomerMind.auto_choice(0, 900, 1000, "dona_maria") == "", "regra 0: sempre pergunta")
	check(CustomerMind.auto_choice(10, 920, 1000, "dona_maria") == "accept", "8% de desconto com limite 10%: aceita")
	check(CustomerMind.auto_choice(10, 800, 1000, "dona_maria") == "counter", "20% com limite 10%: meio a meio")
	check(CustomerMind.auto_choice(15, 950, 1000, "chef_renata") == "", "Chef Renata sempre fala com o jogador")
	var c := new_campaign(4242)
	var pb := c.player_business()
	pb.auto_haggle = 10
	var c2 := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())), c.catalog, c.config, c.profiles)
	check(c2.player_business().auto_haggle == 10, "regra de pechincha vai no save")
	# Com a regra ligada, a simulação não pergunta pechincha nenhuma ao jogador.
	var sim := FeiraSim.new(c, FeiraBot.new("cauteloso"))
	pb.auto_haggle = 15
	for i in range(8):
		sim.run_day()
	# Só a Chef Renata (freguesa especial) continua pedindo ao jogador; sem a regra são ~18 por dia.
	check(sim.haggles <= 20, "com regra de pechincha quase nenhuma vai para o jogador (%d em 8 dias)" % sim.haggles)
	check(consistent(c), "contas consistentes com pechincha automática")
	# UX-06: receita por produto bate com a do dia; demanda perdida é registrada
	var rsum := 0
	for pid in pb.day_stats.get("sold_revenue", {}):
		rsum += int(pb.day_stats["sold_revenue"][pid])
	check(rsum == int(pb.day_stats.get("revenue", 0)), "receita por produto soma a do dia (%d × %d)" % [rsum, int(pb.day_stats.get("revenue", 0))])
	check(pb.day_stats.get("missed", {}) is Dictionary, "demanda perdida registrada")
	# UX-02: plano de reposição pelo que vendeu ontem
	var plan := PurchaseService.restock_plan(c, pb.id, "tonhao")
	var ok_plan := true
	for it in plan:
		ok_plan = ok_plan and int(it["packs"]) > 0 and int(it["total"]) > 0
	check(ok_plan, "plano de reposição com caixas e preço (%d itens)" % plan.size())
	# GD-11: o circuito é contado e as metas da região só abrem depois do capítulo
	var ms: Dictionary = c.flags.get("markets_sold", {})
	check(ms.size() == 3, "8 dias vendendo passam pelas 3 feiras do circuito (%s)" % str(ms.keys()))
	check(not QuestService.region_unlocked(c) or bool(c.flags.get("chapter1_complete", false)), "metas da região presas ao capítulo")
	c.flags["chapter1_complete"] = true
	QuestService.check(c)
	check(QuestService.region_done(c, "r_circuito"), "meta do circuito concluída depois do capítulo")
	check(not QuestService.region_done(c, "r_vertice"), "Vértice ainda não desistiu 3 vezes")
	for id in QuestService.REGION_ORDER:
		check(str(QuestService.region_progress(c, id)[2]) != "", "progresso legível de %s" % id)
	var open := 0
	for id in QuestService.REGION_ORDER:
		if not QuestService.region_done(c, id):
			open += 1
	check(open >= 3, "depois do epílogo há ao menos 3 metas abertas (%d)" % open)
	# QA-06: fotografia do registro de playtest (sem gravar arquivo)
	var snap := PlaytestLog.snapshot(c, "dia", {"share": 0.31, "served": 40, "lost": 5, "dre": {"faturamento": 9000, "resultado": 1200}})
	check(snap["dia"] == c.day() and snap["sistemas"] is Array and (snap["sistemas"] as Array).has("pechincha_auto") and (snap["sistemas"] as Array).has("circuito"), "registro de playtest lista os sistemas usados (%s)" % str(snap["sistemas"]))
	check(JSON.parse_string(JSON.stringify(snap)) is Dictionary, "registro vira JSON")
	# GD-10
	var c3 := new_campaign(777)
	check(Lessons.due(c3) == "", "durante o tutorial inicial nenhuma lição aparece")
	Tutorial.turn_off(c3)
	c3.flags["days_closed"] = 1
	var first := Lessons.due(c3)
	check(first == "juros" or first == "circuito", "primeira lição: juros ou circuito (%s)" % first)
	Lessons.mark(c3, "juros")
	Lessons.mark(c3, "circuito")
	check(Lessons.due(c3) == "", "nada mais no dia 1")
	c3.player_business().ledger.post(c3.now, "aporte teste", [{"account": "caixa", "debit": 300000}, {"account": "capital", "credit": 300000}])
	check(Lessons.due(c3) == "kombi", "caixa para a Kombi chama a lição da Kombi (%s)" % Lessons.due(c3))
	for l in Lessons.LIST:
		check(str(l.get("action", "")) != "" and (l["pages"] as Array).size() >= 2, "lição %s tem ação concreta" % l["id"])
