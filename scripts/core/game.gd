extends Node
## GameManager (TDD §5.1): inicializa a campanha, controla o relógio híbrido, publica eventos
## e expõe as operações de aplicação para a interface. Não concentra regras de negócio.

const SPEEDS := [0.0, 1.0, 2.0, 4.0, 8.0]
const SPEED_LABELS := ["II", "1x", "2x", "4x", "8x"]
const REAL_SECONDS_PER_MINUTE := 0.6   ## a 1x, 1 minuto do jogo = 0,6 s reais
const DEFAULT_SAVE_SLOT := "campanha"

var catalog: ProductCatalog
var config: Dictionary
var profiles: Array[CustomerProfile] = []
var campaign: Campaign = null
var speed_index := 1
var running := false
var modal_lock := 0                    ## > 0 enquanto um diálogo de história bloqueia o tempo
var save_slot := DEFAULT_SAVE_SLOT     ## os testes usam um slot próprio e nunca tocam no save do jogador
var data_errors: Array[String] = []    ## problemas nos arquivos de res://data; com erro, nenhuma campanha começa
var _acc := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	data_errors = DataValidator.validate_files()
	for e in data_errors:
		push_error("Dados do jogo: " + e)
	catalog = ProductCatalog.load_default()
	config = CampaignFactory.load_config()
	profiles = CustomerProfile.load_default()
	_setup_input()


func _setup_input() -> void:
	var keys := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"interact": [KEY_E], "pregao": [KEY_G],
		"panel_finance": [KEY_F], "panel_inventory": [KEY_I], "panel_employees": [KEY_H],
		"panel_suppliers": [KEY_P], "panel_upgrades": [KEY_B], "panel_quests": [KEY_J], "panel_market": [KEY_M],
		"panel_help": [KEY_F1], "pause": [KEY_SPACE], "cancel": [KEY_ESCAPE],
		"speed_1": [KEY_1], "speed_2": [KEY_2], "speed_3": [KEY_3], "speed_4": [KEY_4],
		"quick_save": [KEY_F5], "quick_load": [KEY_F9],
		"haggle_yes": [KEY_Y], "haggle_no": [KEY_N], "haggle_counter": [KEY_C],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------- campanha

func new_campaign(seed_value: int = 0) -> bool:
	if not data_errors.is_empty():
		EventBus.notify("Os arquivos de dados do jogo estão danificados. Reinstale ou verifique os arquivos do jogo.", "error")
		return false
	campaign = CampaignFactory.create(catalog, config, profiles, seed_value)
	speed_index = 1
	running = true
	modal_lock = 0
	EventBus.campaign_loaded.emit()
	return true


func load_campaign() -> bool:
	if not data_errors.is_empty():
		EventBus.notify("Os arquivos de dados do jogo estão danificados. Reinstale ou verifique os arquivos do jogo.", "error")
		return false
	var r := SaveRepository.load_campaign(save_slot, catalog, config, profiles)
	if not r["ok"]:
		EventBus.notify(r["reason"], "error")
		return false
	campaign = r["campaign"]
	speed_index = 1
	# Uma campanha encerrada (salva por versões antigas) abre parada: a interface mostra o desfecho.
	running = campaign.game_over.is_empty()
	modal_lock = 0
	EventBus.campaign_loaded.emit()
	if running:
		EventBus.notify("Campanha carregada%s." % (" (recuperada do backup)" if r["recovered"] else ""), "ok")
	return true


func save_campaign(silent: bool = false) -> bool:
	if campaign == null:
		return false
	if not campaign.game_over.is_empty():
		# Campanha encerrada não é gravada: preserva o último salvamento jogável.
		if not silent:
			EventBus.notify("Esta campanha terminou e não pode mais ser salva.", "error")
		return false
	var r := SaveRepository.save(campaign, save_slot)
	if not silent:
		EventBus.notify("Jogo salvo." if r["ok"] else str(r["reason"]), "ok" if r["ok"] else "error")
	return r["ok"]


func has_save() -> bool:
	return SaveRepository.exists(save_slot)


# ---------------------------------------------------------------- relógio

func _process(delta: float) -> void:
	if campaign == null or not running or get_tree().paused:
		return
	var spd: float = SPEEDS[speed_index]
	if spd <= 0.0 or modal_lock > 0:
		return
	_acc += delta * spd / REAL_SECONDS_PER_MINUTE
	var steps := 0
	while _acc >= 1.0 and steps < 30:
		_acc -= 1.0
		steps += 1
		_tick_minute()
	if steps >= 30:
		_acc = 0.0


func _tick_minute() -> void:
	campaign.now += 1
	DayService.on_minute(campaign)
	flush()
	EventBus.time_tick.emit(campaign.now)
	if campaign.minute_of_day() >= int(config.get("auto_close_day", 1200)):
		close_day()


func time_scale() -> float:
	if campaign == null or not running or modal_lock > 0:
		return 0.0
	return SPEEDS[speed_index]


func set_speed(i: int) -> void:
	speed_index = clampi(i, 0, SPEEDS.size() - 1)
	if campaign:
		campaign.flags["tut_speed"] = true


func toggle_pause() -> void:
	if campaign:
		campaign.flags["tut_speed"] = true
	if speed_index == 0:
		speed_index = int(campaign.flags.get("last_speed", 1)) if campaign else 1
	else:
		if campaign:
			campaign.flags["last_speed"] = speed_index
		speed_index = 0


## Publica no EventBus os eventos de domínio acumulados e reavalia missões.
func flush() -> void:
	if campaign == null:
		return
	var guard := 0
	while not campaign.outbox.is_empty() and guard < 8:
		guard += 1
		var events := campaign.outbox.duplicate()
		campaign.outbox.clear()
		for e in events:
			EventBus.game_event.emit(e["type"], e["data"])
		QuestService.check(campaign)


# ---------------------------------------------------------------- operações (Application Layer)

func pb() -> Business:
	return campaign.player_business()


func buy(supplier_id: String, product_id: String, packs: int, mode: String) -> Dictionary:
	var r := PurchaseService.buy(campaign, campaign.player_business_id, supplier_id, product_id, packs, mode)
	if r["ok"]:
		campaign.flags["packs_bought"] = int(campaign.flags.get("packs_bought", 0)) + packs
	flush()
	return r


func negotiate(supplier_id: String) -> Dictionary:
	var r := PurchaseService.negotiate(campaign, campaign.player_business_id, supplier_id)
	flush()
	return r


func sell(product_id: String, qty: int, price: int, customer: String) -> Dictionary:
	var r := SaleService.sell(campaign, campaign.player_business_id, product_id, qty, price, customer)
	flush()
	return r


func act(result: Dictionary) -> Dictionary:
	if not result.get("ok", false):
		EventBus.notify(str(result.get("reason", "Não foi possível.")), "error")
	flush()
	return result


func close_day() -> Dictionary:
	if campaign == null:
		return {}
	var report := DayService.close_day(campaign)
	flush()
	if campaign.game_over.is_empty():
		save_campaign(true)
	return report


func can_close_day() -> bool:
	return campaign != null and campaign.minute_of_day() >= int(config.get("feira_close", 780))


func resolve_story(story_id: String, choice: String) -> void:
	match story_id:
		"augusto_offer":
			campaign.flags["augusto_choice"] = choice
			if choice == "aceitou":
				var b := pb()
				var offer := 300000
				b.ledger.post(campaign.now, "Venda do ponto ao Grupo Vértice", [
					{"account": "caixa", "debit": offer},
					{"account": "equipamentos", "credit": b.ledger.balance("equipamentos")},
					{"account": "capital", "credit": offer - b.ledger.balance("equipamentos")},
				] if offer >= b.ledger.balance("equipamentos") else [
					{"account": "caixa", "debit": offer},
					{"account": "capital", "debit": b.ledger.balance("equipamentos") - offer},
					{"account": "equipamentos", "credit": b.ledger.balance("equipamentos")},
				], "historia")
				campaign.game_over = {"victory": false, "reason": "Você vendeu o ponto da Dona Cida para o Grupo Vértice. Seis meses depois, a Feira da Vila Esperança virou estacionamento do Vértice Mega Atacarejo."}
				campaign.emit("GAME_OVER", campaign.game_over)
		"talk_cida":
			campaign.flags["talked_cida"] = true
	flush()
