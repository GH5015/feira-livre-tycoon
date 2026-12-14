extends SceneTree
## Tira screenshots de momentos-chave (menu, mundo, painéis) para revisão visual.
## Executar (com janela):  godot --path . -s res://tests/screenshot_tour.gd -- <pasta_saida>

var main: Node
var game: Node
var step := 0
var frames := 0
var out_dir := "user://shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)


func shot(name: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, name])
	print("shot ", name)


func _process(_delta: float) -> bool:
	frames += 1
	if game == null:
		game = root.get_node_or_null("Game")
		return false
	match step:
		0:
			if frames == 20:
				shot("01_menu")
				game.save_slot = "teste_tour"   # nunca grava nos espaços da campanha do jogador
				main._new_game()
			if frames == 40:
				shot("02_intro")
				main.ui._end_dialogue("")
				step = 1
				frames = 0
		1:
			if frames == 10:
				for pid in ["tomate", "banana", "alface", "batata", "cebola", "laranja"]:
					game.buy("tonhao", pid, 1, "carry")
				main.world.player.global_position = main.world.player_stall().global_position + Vector2(0, 90)
				BusinessService.unload_cart(game.campaign, "banca_cida")
				game.flush()
				game.campaign.now += 160   # 07:40
				game.set_speed(2)
			if frames == 400:
				shot("03_feira")
				# REF-21/23/24: capítulo "Estoque e contas" (seta no botão), rival em guerra no quadro
				game.campaign.flags["tut_step"] = Tutorial.STEPS.size()
				Tutorial.start_chapter(game.campaign, "contas")
				# REF-04: banca só com abacaxi (sem estoque): pendência e caixote vazio
				game.campaign.flags["tour_display"] = Array(game.campaign.player_business().display)
				game.campaign.player_business().display.assign(["abacaxi"])
				main.ui._refresh_pending(true)
				var jz: Business = game.campaign.get_business("seu_jorge")
				jz.ai["mode"] = "guerra de preços"
				jz.ai["war_since"] = game.campaign.day()
				main.ui._refresh_tracker()
			if frames == 406:
				shot("03b_seta_botao")
				main.ui.open_panel("chapters", {})
			if frames == 409:
				shot("03c_orelhao_cida")
				main.ui.close_panel()
				game.campaign.flags["chap_active"] = ""
				game.campaign.player_business().display.assign(game.campaign.flags["tour_display"])
				game.campaign.flags.erase("tour_display")
				game.campaign.flags["tut_step"] = 1
				var jz2: Business = game.campaign.get_business("seu_jorge")
				jz2.ai["mode"] = ""
				jz2.ai.erase("war_since")
				main.ui._refresh_tracker()
			if frames == 410:
				main.ui.open_panel("stall", {})
			if frames == 430:
				shot("04_banca")
				main.ui.close_panel()
				main.ui.open_panel("finance", {})
			if frames == 450:
				shot("05_financas")
				main.ui.close_panel()
				# REF-05: uma procura reprimida e notícias na rádio da feira
				var st := MarketEvents.state(game.campaign)
				MarketEvents._start(game.campaign, st, {"kind": "procura", "product_id": "abacaxi", "market_id": str(MarketCircuit.today(game.campaign)["id"]), "from_day": game.campaign.day(), "until_day": game.campaign.day() + 7, "mult": 1.6},
					"Procura reprimida: ninguém vende abacaxi na Feira da Vila Esperança há 3 feiras e tem freguês procurando. Quem trouxer vende mais na próxima semana.")
				MarketEvents.radio(game.campaign, "Abriu na Vila Esperança o Hortifruti Vértice Express, do Grupo Vértice.")
				main.ui.open_panel("market", {})
			if frames == 470:
				shot("06_mercado")
				main.ui.current_panel.tab = 1   # REF-02: por que compram
				main.ui.current_panel.rebuild()
			if frames == 476:
				shot("06b_por_que_compram")
				main.ui.close_panel()
				main.world.camera.zoom = Vector2(0.5, 0.5)
			if frames == 500:
				shot("07_zoom")
				main.world.camera.zoom = Vector2(1, 1)
				main.world.player.global_position = Vector2(530, 380)
				main.world.camera.reset_smoothing()
			if frames == 530:
				main.ui.open_panel("supplier", {"supplier_id": "tonhao", "in_person": true})
			if frames == 550:
				shot("08_ceasa_painel")
				main.ui.close_panel()
			if frames == 570:
				shot("09_ceasa")
				main.ui._toggle_pause_menu()
			if frames == 590:
				shot("10_pausa")
				main.ui._close_pause_menu()
				main.ui._show_options(func() -> void: pass)
			if frames == 610:
				shot("11_opcoes")
				UIKit.clear(main.ui.menu_layer)
				game.campaign.quests = {"active": [], "done": ["q_heranca", "q_ceasa", "q_montar", "q_freguesia", "q_fechar", "q_divida", "q_share"]}
				game.flush()
				QuestService.check(game.campaign)
				game.flush()
			if frames == 630:
				shot("12_vitoria_dialogo")
				main.ui._end_dialogue("")
			if frames == 650:
				shot("13_vitoria_resumo")
				UIKit.clear(main.ui.menu_layer)
				game.modal_lock = 0
				# fecha alguns dias direto no domínio (sem gravar por cima do save do jogador)
				for i in range(4):
					var pb: Business = game.campaign.player_business()
					if pb.inventory.qty("cebola", "banca") > 0:
						SaleService.sell(game.campaign, pb.id, "cebola", 1, 500 + i * 100)
					game.campaign.now = Clock.day_start(game.campaign.day()) + 800
					DayService.close_day(game.campaign)
				game.campaign.outbox.clear()
				main.ui.close_panel()
				main.ui.open_panel("finance", {})
				main.ui.current_panel.period = 3
				main.ui.current_panel.refresh()
			if frames == 680:
				shot("14_financas_historico")
				quit(0)
	return false
