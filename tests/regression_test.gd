extends SceneTree
## Regressões da Fase 1 com a cena completa (mundo, interface e clientes visíveis).
## Executar:  godot --headless --fixed-fps 60 --path . -s res://tests/regression_test.gd
##
## Cobre: jogador parado com o jogo pausado; painéis que atualizam sem remontar e guardam a
## rolagem; prazo da pechincha congelado na pausa; freguês sem orçamento sem loop na banca;
## campanha encerrada que não salva e abre parada; save do jogador intocado.

const SLOT := "teste_regressao"

var main: Node
var game: Node
var ui
var step := 0
var frames := 0
var passed := 0
var failed := 0
var user_save_hash := ""
var pos0 := Vector2.ZERO
var gm0 := 0.0
var px_per_min_1x := 0.0
var stub: Node = null
var agent = null
var serving_entries := 0
var last_state := -1
var lost0 := 0
var rep0 := 0.0
var label_ref: Control = null
var scroll_ref: ScrollContainer = null
var slot_hash := ""


func _initialize() -> void:
	user_save_hash = _hash("user://saves/campanha.json")
	# Preferências fixas só na memória (não grava user://settings.cfg): o teste não depende das
	# opções do jogador, e as lições da Cida não abrem diálogo no meio dos passos medidos.
	var sfx := root.get_node_or_null("Sfx")
	if sfx:
		sfx.prefs["haggle_time"] = 9.0
		sfx.prefs["lessons"] = false
		sfx.prefs["ui_scale"] = 1.0
		sfx.prefs["pause_unfocused"] = false
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("  ok   %s" % msg)
	else:
		failed += 1
		print("  FALHOU  %s" % msg)


func _hash(path: String) -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "(ausente)"


## Minutos de jogo com a fração acumulada (mede deslocamento em tempo de jogo).
func _game_minutes() -> float:
	return float(game.campaign.now) + float(game._acc)


func _next() -> void:
	step += 1
	frames = 0


func _process(_delta: float) -> bool:
	frames += 1
	if game == null:
		game = root.get_node_or_null("Game")
		return false
	match step:
		0:
			if frames > 5:
				print("== Regressões da Fase 1")
				game.save_slot = SLOT
				_remove_slot()
				main._new_game()
				ui = main.ui
				ui._end_dialogue("")
				game.campaign.flags["talked_cida"] = true
				Tutorial.turn_off(game.campaign)
				check(InputMap.has_action("panel_market"), "tecla M é uma ação configurável (panel_market)")
				game.set_speed(0)
				pos0 = main.world.player.global_position
				Input.action_press("move_left")
				_next()
		1:
			if frames >= 60:
				var moved: float = main.world.player.global_position.distance_to(pos0)
				check(moved < 1.0, "TEC-02 pausado (II): o jogador não anda (andou %.1f px)" % moved)
				game.set_speed(1)
				pos0 = main.world.player.global_position
				_next()
		2:
			if frames == 1:
				gm0 = _game_minutes()
			if frames >= 31:
				Input.action_release("move_left")
				var moved: float = main.world.player.global_position.distance_to(pos0)
				check(moved > 20.0, "TEC-02 com o tempo correndo, o jogador anda (andou %.0f px)" % moved)
				px_per_min_1x = moved / maxf(_game_minutes() - gm0, 0.001)
				game.set_speed(3)   # 4x
				pos0 = main.world.player.global_position
				Input.action_press("move_right")
				step = 101
				_next()
		102:
			if frames == 1:
				gm0 = _game_minutes()
			if frames >= 31:
				Input.action_release("move_right")
				var moved: float = main.world.player.global_position.distance_to(pos0)
				var px4 := moved / maxf(_game_minutes() - gm0, 0.001)
				var diff := absf(px4 - px_per_min_1x) / px_per_min_1x
				check(diff < 0.10, "TEC-02 andar custa o mesmo tempo de jogo em 1x e 4x (%.0f × %.0f px por minuto, diferença %.0f%%)" % [px_per_min_1x, px4, diff * 100.0])
				game.set_speed(1)
				_setup_inventory_panel()
				step = 2
				_next()
		3:
			if frames == 10:
				scroll_ref = ui.current_panel._scroll_areas["lotes"]
				scroll_ref.scroll_vertical = 120
			if frames == 15:
				check(scroll_ref.scroll_vertical == 120, "painel I: lista longa rola (posição %d)" % scroll_ref.scroll_vertical)
				label_ref = ui.current_panel._rows["reg05"]["qty"]
				game.set_speed(4)
			if frames == 135:
				var p = ui.current_panel
				check(is_instance_valid(label_ref) and p._rows["reg05"]["qty"] == label_ref, "TEC-04 minutos passando não recriam as linhas do painel I")
				check(p._scroll_areas["lotes"] == scroll_ref and scroll_ref.scroll_vertical == 120, "TEC-04 rolagem mantida enquanto o tempo corre (posição %d)" % scroll_ref.scroll_vertical)
				# mudança estrutural: entra um lote novo → remonta, mas guarda a rolagem
				_add_test_lot("reg_novo", "tomate", 3, 4000, 300)
			if frames == 200:
				var p = ui.current_panel
				check(p._rows.has("reg_novo") and p._rows["reg05"]["qty"] != label_ref, "TEC-04 lote novo remonta a lista")
				check(p._scroll_areas["lotes"] == scroll_ref and scroll_ref.scroll_vertical == 120, "TEC-04 rolagem mantida depois de remontar (posição %d)" % scroll_ref.scroll_vertical)
				ui.close_panel()
				ui.open_panel("stall", {})
				_next()
		4:
			if frames == 10:
				scroll_ref = ui.current_panel._scroll_areas["estoque"]
				scroll_ref.scroll_vertical = 90
			if frames == 15:
				var p = ui.current_panel
				var pid: String = game.campaign.catalog.order[3]
				label_ref = p._rows[pid]["price"]
				var before := int(game.campaign.player_business().prices.get(pid, 0))
				p._bump_price(pid, 10)
				p._bump_price(pid, 10)
				var after := int(game.campaign.player_business().prices.get(pid, 0))
				check(after == before + 20, "TEC-04 dois cliques de +10 somam a partir do preço atual (%d → %d)" % [before, after])
				check(label_ref.text == Money.fmt(after), "TEC-04 preço atualizado na mesma linha, sem remontar")
			if frames == 30:
				check(scroll_ref.scroll_vertical == 90, "TEC-04 rolagem do painel da banca mantida após mudar preço (posição %d)" % scroll_ref.scroll_vertical)
				ui.close_panel()
				game.campaign.player_business().is_open = true
				_start_haggle()
				_next()
		5:
			if frames == 720:
				check(stub.get("got") == null and not ui.haggle_current.is_empty(), "TEC-06 12 s de pausa: a pechincha continua esperando")
				game.set_speed(1)
			# Espera o prazo vencer de verdade (em tempo real o número de quadros depende da máquina).
			if frames > 720 and (stub.get("got") != null or frames == 720 + 6000):
				check(str(stub.get("got")) == "refuse" and ui.haggle_current.is_empty(), "TEC-06 com o tempo correndo, o prazo vence e recusa sozinho")
				_setup_budget_case()
				_next()
		6:
			if agent != null and is_instance_valid(agent):
				var st: int = agent.state
				if st != last_state:
					if st == 3:  # CustomerAgent.S.SERVING
						serving_entries += 1
					last_state = st
			var c: Campaign = game.campaign
			if c.minute_of_day() >= 600:
				var pb := c.player_business()
				var lost := int(pb.day_stats.get("lost", 0)) - lost0
				check(serving_entries <= 1 and lost <= 1, "TEC-01 freguesa com R$ 15 e queijo a R$ 38: %d atendimento(s), %d perda(s)" % [serving_entries, lost])
				check(absf(pb.reputation - rep0) < 0.3, "TEC-01 reputação não cai por falta de dinheiro do freguês (%.2f → %.2f)" % [rep0, pb.reputation])
				check(agent == null or not is_instance_valid(agent) or agent.state == 5, "TEC-01 a freguesa vai embora em vez de voltar à banca")
				_game_over_case()
				_next()
		7:
			if frames == 10:
				check(not game.running and game.time_scale() == 0.0, "TEC-03 save de campanha encerrada abre com o tempo parado")
				check(ui.ended and _find_button(ui.menu_layer, "Nova campanha") != null, "TEC-03 e mostra o desfecho com a opção Nova campanha")
				_finish()
	if frames > 60 * 60 * 5:
		print("TIMEOUT no passo %d" % step)
		_finish()
	return false


func _setup_inventory_panel() -> void:
	var c: Campaign = game.campaign
	var pb := c.player_business()
	pb.is_open = false     # sem vendas: o teste controla quando a estrutura muda
	for i in range(30):
		_add_test_lot("reg%02d" % i, c.catalog.order[i % c.catalog.order.size()], 5, 5000 + i, 500)
	ui.open_panel("inventory", {})


## Lote de teste com lançamento no razão (estoque contra capital), para o save continuar íntegro.
func _add_test_lot(lot_id: String, pid: String, qty: int, shelf: int, cost: int) -> void:
	var c: Campaign = game.campaign
	var pb := c.player_business()
	pb.inventory.add_lot(InventoryLot.create(lot_id, pid, qty, "tonhao", c.now, shelf, 0.8, "banca"), cost)
	pb.ledger.post(c.now, "Estoque de teste", [{"account": "estoque", "debit": cost}, {"account": "capital", "credit": cost}])


func _start_haggle() -> void:
	var s := GDScript.new()
	s.source_code = "extends Node\nvar got = null\nfunc resolve_haggle(choice) -> void:\n\tgot = choice\n"
	s.reload()
	stub = Node.new()
	stub.set_script(s)
	root.add_child(stub)
	ui._on_haggle({"agent": stub, "name": "Freguesa teste", "product": "Tomate", "product_id": "tomate", "unit": "kg",
		"price": 500, "list_price": 600, "counter": 550, "qty": 1})
	game.set_speed(0)


func _setup_budget_case() -> void:
	var c: Campaign = game.campaign
	var pb := c.player_business()
	PurchaseService.buy(c, pb.id, "serra_azul", "queijo", 1, "frete")
	for l in pb.inventory.lots:
		if l.location == "transito":
			l.arrives_at = c.now
	pb.inventory.arrive(c.now)
	pb.display.clear()
	pb.display.append("queijo")
	pb.prices["queijo"] = 3800
	for b in c.active_businesses():
		if not b.is_player():
			b.is_open = false
	c.now = Clock.day_start(1) + 450
	game.config["max_customers"] = 0   # só a freguesa do teste
	main.world.player.global_position = main.world.player_stall().front_pos() + Vector2(0, 20)
	lost0 = int(pb.day_stats.get("lost", 0))
	rep0 = pb.reputation
	var profile: CustomerProfile = c.profiles[0]
	var shopper := {"profile_id": profile.id, "name": "Freguesa teste", "archetype": "", "sens": 0.0, "qd": 0.2,
		"budget": 1500, "spent": 0, "list": ["queijo"], "done": [], "qty_mult": 1.0, "haggle_chance": 0.0,
		"xepa_hunter": false, "noise": 0.0}
	agent = load("res://scripts/presentation/world/customer_agent.gd").new()
	var mind := CustomerMind.new()
	mind.shopper = shopper
	mind.profile = profile
	mind.seed_value = 7
	mind.rng.seed = 7
	mind.exit_left = false
	agent.setup(main.world, mind)
	agent.position = Vector2(1900, 1000)
	main.world.entities.add_child(agent)
	main.world.customers.append(agent)
	agent.choose_next()
	game.set_speed(4)


func _game_over_case() -> void:
	# SAV-02: autosave rotativo, espaços e confirmações
	for i in range(4):
		check(game.autosave(), "autosave %d gravado" % (i + 1)) if i == 0 else game.autosave()
	check(SaveRepository.exists(game.auto_slot(3)) and not SaveRepository.exists(game.auto_slot(4)), "SAV-02 autosave guarda só os 3 últimos")
	check(game.latest_slot() == game.auto_slot(1), "SAV-02 o mais recente é o automático 1")
	check(game.save_campaign(true, game.manual_slot(2)) and game.latest_slot() == game.manual_slot(2), "SAV-02 salvar no espaço 2 e ele vira o mais recente")
	check(game.load_campaign(game.auto_slot(2)), "SAV-02 carregar um espaço escolhido (automático 2)")
	for suffix in ["", ".bak"]:
		var f := FileAccess.open(SaveRepository.slot_path(game.manual_slot(2)) + suffix, FileAccess.WRITE)
		f.store_string("{\"format\": \"feira_livre_tycoon_save\", \"version\": 3, \"campaign\": {\"now\": \"x\"}}")
		f.close()
	var day_before: int = game.campaign.day()
	check(game.load_campaign() and game.campaign.day() == day_before, "SAV-03 Continuar pula o espaço danificado e carrega o próximo")
	check(game.is_manual_slot(game.manual_slot(1)) and not game.is_manual_slot(game.auto_slot(1)), "SAV-02 automáticos não aceitam gravação manual")
	ui.ask_quit()
	check(ui.confirm_layer != null and is_instance_valid(ui.confirm_layer) and game.time_scale() == 0.0, "SAV-02 fechar a janela pergunta antes e pausa o tempo")
	ui._close_confirm()
	ui._ask_load_latest()
	check(ui.confirm_layer != null and is_instance_valid(ui.confirm_layer), "SAV-02 F9 pede confirmação antes de carregar")
	ui._close_confirm()
	check(game.time_scale() > 0.0, "SAV-02 cancelar a pergunta devolve o tempo")
	check(game.save_campaign(true), "salvamento normal funciona antes do fim de jogo")
	slot_hash = _hash(SaveRepository.slot_path(SLOT))
	game.resolve_story("augusto_offer", "aceitou")
	check(not game.campaign.game_over.is_empty() and ui.ended, "venda do ponto encerra a campanha e mostra o fim")
	check(not game.save_campaign(true), "TEC-03 campanha encerrada não pode ser salva")
	var f5 := InputEventKey.new()
	f5.physical_keycode = KEY_F5
	f5.keycode = KEY_F5
	f5.pressed = true
	ui._unhandled_input(f5)
	check(_hash(SaveRepository.slot_path(SLOT)) == slot_hash, "TEC-03 F5 na tela de fim não grava nada")
	# Save encerrado como os de versões antigas: gravado direto pelo repositório.
	SaveRepository.save(game.campaign, SLOT)
	main._continue()


func _find_button(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text:
		return n
	for ch in n.get_children():
		var b := _find_button(ch, text)
		if b:
			return b
	return null


## Apaga todos os arquivos deste teste (rápido, espaços, automáticos, backups e resumos).
func _remove_slot() -> void:
	for f in DirAccess.get_files_at(SaveRepository.SAVE_DIR):
		if str(f).begins_with(SLOT):
			DirAccess.remove_absolute("%s/%s" % [SaveRepository.SAVE_DIR, f])


func _finish() -> void:
	_remove_slot()
	check(_hash("user://saves/campanha.json") == user_save_hash, "TEC-07 o save do jogador não foi tocado")
	print("==== %d passaram, %d falharam ====" % [passed, failed])
	quit(1 if failed > 0 else 0)
