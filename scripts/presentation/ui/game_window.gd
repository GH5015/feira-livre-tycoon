class_name GameWindow
extends PanelContainer
## Janela base dos painéis administrativos. Atualiza-se quando o estado econômico muda.
##
## Dois caminhos de atualização:
## - `refresh()` (sobrescrito pelos painéis) monta o conteúdo do zero. Chame-o por `rebuild()`.
## - `update_live()` só troca textos e barras dos nós já criados. Roda quando `structure_key()`
##   não mudou desde a última montagem: o relógio e as vendas não recriam a tela a cada minuto,
##   então a rolagem, as dicas e os cliques não se perdem.
## Áreas de rolagem criadas com `scroll_area()` são reaproveitadas entre montagens e guardam a posição.

signal closed()

var title_label: Label
var content: VBoxContainer
var context: Dictionary = {}
var _dirty := true
var _refresh_cooldown := 0.0
var auto_refresh_events := ["STOCK_UPDATED", "SALE_COMPLETED", "PURCHASE_COMPLETED", "MONEY_CHANGED", "DAY_ENDED", "EMPLOYEE_HIRED", "EMPLOYEE_DISMISSED", "DELIVERY_ARRIVED", "PRODUCT_EXPIRED"]
var refresh_on_tick := false
var listen_all_businesses := false     ## painéis que mostram concorrentes reagem às vendas deles
var _built_key := ""
var _scroll_areas: Dictionary = {}     ## id -> ScrollContainer em uso na montagem atual
var _spare_scrolls: Dictionary = {}    ## id -> ScrollContainer guardado durante a remontagem


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var root := UIKit.vbox(8)
	add_child(root)
	var header := UIKit.hbox()
	title_label = UIKit.label("", 26, UIKit.WOOD_DARK, true)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	header.add_child(UIKit.button("✕ Fechar (Esc)", close))
	root.add_child(header)
	root.add_child(UIKit.separator())
	content = UIKit.vbox(6)
	root.add_child(content)


func _ready() -> void:
	EventBus.game_event.connect(_on_game_event)
	EventBus.time_tick.connect(_on_tick)


func _exit_tree() -> void:
	_free_spares()


func open(ctx: Dictionary = {}) -> void:
	context = ctx
	rebuild()
	_center.call_deferred()


func _center() -> void:
	reset_size()
	var parent_ctl := get_parent() as Control
	var vp := parent_ctl.size if parent_ctl != null and parent_ctl.size.x > 0.0 else get_viewport_rect().size
	position = ((vp - size) / 2.0).round()
	position.y = maxf(70.0, position.y)


func close() -> void:
	closed.emit()


func _on_game_event(type: String, data: Dictionary) -> void:
	if not auto_refresh_events.has(type):
		return
	# Venda ou compra de um concorrente não muda os painéis da sua banca.
	if not listen_all_businesses and data.has("business_id") and c() != null and str(data["business_id"]) != c().player_business_id:
		return
	_dirty = true


func _on_tick(_now: int) -> void:
	if refresh_on_tick:
		_dirty = true


func _process(delta: float) -> void:
	_refresh_cooldown -= delta
	if _dirty and _refresh_cooldown <= 0.0 and visible and c() != null:
		_dirty = false
		_refresh_cooldown = 0.35
		var key := structure_key()
		if key != "" and key == _built_key:
			update_live()
		else:
			rebuild()


## Monta o painel do zero (preservando a rolagem das áreas criadas com `scroll_area`).
func rebuild() -> void:
	refresh()
	_built_key = structure_key()


## Monta o conteúdo — sobrescrito pelos painéis. Fora da classe, prefira `rebuild()`.
func refresh() -> void:
	pass


## Resumo do que define as linhas e os botões do painel. Igual ao da última montagem → basta
## `update_live()`. String vazia (padrão) = sempre remontar.
func structure_key() -> String:
	return ""


## Atualiza os valores na tela sem criar nós — sobrescrito pelos painéis que usam `structure_key()`.
func update_live() -> void:
	pass


## Limpa o conteúdo guardando as áreas de rolagem para a próxima montagem.
func clear_content() -> void:
	for id in _scroll_areas:
		var sc: ScrollContainer = _scroll_areas[id]
		if is_instance_valid(sc):
			if sc.get_parent():
				sc.get_parent().remove_child(sc)
			_spare_scrolls[id] = sc
	_scroll_areas.clear()
	UIKit.clear(content)
	_free_spares.call_deferred()


## Área de rolagem reaproveitada pelo `id`: mantém a posição entre montagens.
func scroll_area(id: String, min_h: float) -> ScrollContainer:
	var sc: ScrollContainer = _spare_scrolls.get(id)
	if sc != null and is_instance_valid(sc):
		_spare_scrolls.erase(id)
		for ch in sc.get_children():
			sc.remove_child(ch)
			ch.queue_free()
		sc.custom_minimum_size.y = min_h
	else:
		sc = UIKit.scroll(min_h)
	_scroll_areas[id] = sc
	return sc


func _free_spares() -> void:
	for id in _spare_scrolls:
		var sc: ScrollContainer = _spare_scrolls[id]
		if is_instance_valid(sc) and sc.get_parent() == null:
			sc.queue_free()
	_spare_scrolls.clear()


func c() -> Campaign:
	return Game.campaign
