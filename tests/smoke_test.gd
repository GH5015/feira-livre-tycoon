extends SceneTree
## Teste de fumaça da partida completa (cena, mundo, interface, clientes visíveis).
## Executar:  godot --headless --fixed-fps 60 --path . -s res://tests/smoke_test.gd
## Usa um slot de save próprio: nunca toca na campanha do jogador.

const SLOT := "teste_fumaca"

var main: Node
var step := 0
var frames := 0
var errors: Array = []
var sales := 0
var haggles := 0
var game: Node
var bus: Node


func _initialize() -> void:
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	frames += 1
	if game == null:
		game = root.get_node_or_null("Game")
		bus = root.get_node_or_null("EventBus")
		return false
	match step:
		0:
			if frames > 5:
				game.save_slot = SLOT
				main._new_game()
				var ui = main.ui
				ui._end_dialogue("")
				game.campaign.flags["talked_cida"] = true
				bus.game_event.connect(func(t: String, d: Dictionary) -> void:
					if t == "SALE_COMPLETED" and d["business_id"] == "banca_cida":
						sales += 1)
				bus.haggle_requested.connect(func(_r: Dictionary) -> void: haggles += 1)
				for pid in ["tomate", "banana", "alface", "batata", "cebola"]:
					var r: Dictionary = game.buy("tonhao", pid, 1, "carry")
					if not r["ok"]:
						errors.append("compra falhou: %s" % r["reason"])
				game.buy("serra_azul", "ovos", 1, "frete")
				main.world.player.global_position = main.world.player_stall().global_position + Vector2(0, 80)
				BusinessService.unload_cart(game.campaign, "banca_cida")
				game.flush()
				for p in ["stall", "finance", "inventory", "employees", "suppliers", "market", "quests", "help"]:
					ui.open_panel(p, {})
					ui.current_panel.refresh()
				ui.open_panel("supplier", {"supplier_id": "tonhao", "in_person": true})
				ui.current_panel.refresh()
				ui.close_panel()
				# REF-18: cada botão do rodapé abre e fecha o seu painel só com o mouse
				for id in ["finance", "inventory", "employees", "suppliers", "market", "upgrades", "quests", "help"]:
					(ui.dock_buttons[id] as Button).pressed.emit()
					if ui.current_panel == null:
						errors.append("botão %s não abriu o painel" % id)
					(ui.dock_buttons[id] as Button).pressed.emit()
					if ui.current_panel != null:
						errors.append("botão %s não fechou o painel" % id)
				# REF-19: preço digitado no painel da banca
				ui.open_panel("stall")
				var pbz: Business = game.campaign.player_business()
				var rows: Dictionary = ui.current_panel._rows
				if not rows.is_empty():
					var pid0: String = rows.keys()[0]
					ui.current_panel._commit_price(pid0, rows[pid0]["price"], "9,90")
					if int(pbz.prices.get(pid0, 0)) != 990:
						errors.append("preço digitado não foi aplicado (%s)" % pbz.prices.get(pid0, 0))
				ui.close_panel()
				# REF-23: ligação para a Cida abre a lista de capítulos
				ui.open_panel("chapters", {})
				if ui.current_panel == null:
					errors.append("painel de capítulos da Cida não abriu")
				ui.close_panel()
				# REF-02: aba "Por que compram" monta com barras
				ui.open_panel("market", {})
				ui.current_panel.tab = 1
				ui.current_panel.rebuild()
				ui.close_panel()
				# REF-04: pendências calculam sem erro
				ui._refresh_pending(true)
				# REF-21: a seta acha o botão que o passo atual pede
				var tid := Tutorial.ui_target(game.campaign)
				if tid != "" and tid != "unload" and tid != "xepa" and ui.ui_pointer.find_target() == null:
					errors.append("seta não achou o botão %s" % tid)
				# REF-20: caderno e missões recolhem e voltam
				ui.tutorial_panel._refresh()   # passo atual já mostrado (passo novo reabre o caderno de propósito)
				ui.tutorial_panel.toggle_collapsed()
				if not ui.tutorial_panel.collapsed:
					errors.append("caderno não recolheu")
				ui.tutorial_panel.toggle_collapsed()
				ui.tracker_open = false
				ui._refresh_tracker()
				ui._refresh_tracker(true)
				if not ui.tracker_open:
					errors.append("missões não abriram com missão nova")
				game.set_speed(4)
				step = 1
		1:
			# responde pechinchas automaticamente
			var ui = main.ui
			if not ui.haggle_current.is_empty():
				ui._answer_haggle(randf() < 0.5)
			if not ui.dialogue_current.is_empty():
				ui._end_dialogue("recusou")
			if game.campaign.minute_of_day() >= 790:
				var rep: Dictionary = game.close_day()
				print("Dia 1: faturamento %s | atendidos %d | perdidos %d | share %s | vendas %d | pechinchas %d | clientes na tela agora %d" % [
					Money.fmt(int(rep["dre"]["faturamento"])), int(rep["served"]), int(rep["lost"]), Money.pct(float(rep["share"])), sales, haggles, main.world.customers.size()])
				if int(rep["dre"]["faturamento"]) <= 0:
					errors.append("nenhuma venda no dia 1")
				var v := SaveRepository.verify(game.campaign)
				if not v["ok"]:
					errors.append(v["reason"])
				ui.close_panel()
				step = 2
				frames = 0
		2:
			# dia 2 e 3: só simula (testa IA, eventos e diálogo do Augusto)
			var ui = main.ui
			if not ui.dialogue_current.is_empty():
				ui._end_dialogue("recusou")
			if not ui.haggle_current.is_empty():
				ui._answer_haggle(true)
			if game.campaign.minute_of_day() >= 790:
				game.close_day()
				ui.close_panel()
				if game.campaign.day() >= 6:
					step = 3
		3:
			print("Dia %d alcançado. Empresas: %s" % [game.campaign.day(), ", ".join(game.campaign.business_order)])
			if not game.campaign.businesses.has("vertice"):
				errors.append("Vértice não abriu")
			var v := SaveRepository.verify(game.campaign)
			if not v["ok"]:
				errors.append(v["reason"])
			game.save_campaign(true)
			main._continue()
			step = 4
			frames = 0
		4:
			if frames > 10:
				print("Recarregado no dia %d, %s" % [game.campaign.day(), Clock.hhmm(game.campaign.minute_of_day())])
				print("ERROS: %s" % (str(errors) if not errors.is_empty() else "nenhum"))
				_remove_slot()
				quit(1 if not errors.is_empty() else 0)
	if frames > 60 * 60 * 6:
		print("TIMEOUT no passo %d" % step)
		_remove_slot()
		quit(2)
	return false


## Apaga todos os arquivos deste teste (rápido, espaços, automáticos, backups e resumos).
func _remove_slot() -> void:
	for f in DirAccess.get_files_at(SaveRepository.SAVE_DIR):
		if str(f).begins_with(SLOT):
			DirAccess.remove_absolute("%s/%s" % [SaveRepository.SAVE_DIR, f])
