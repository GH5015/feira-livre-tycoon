class_name GameWindow
extends PanelContainer
## Janela base dos painéis administrativos. Atualiza-se quando o estado econômico muda.

signal closed()

var title_label: Label
var content: VBoxContainer
var context: Dictionary = {}
var _dirty := true
var _refresh_cooldown := 0.0
var auto_refresh_events := ["STOCK_UPDATED", "SALE_COMPLETED", "PURCHASE_COMPLETED", "MONEY_CHANGED", "DAY_ENDED", "EMPLOYEE_HIRED", "EMPLOYEE_DISMISSED", "DELIVERY_ARRIVED", "PRODUCT_EXPIRED"]
var refresh_on_tick := false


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


func open(ctx: Dictionary = {}) -> void:
	context = ctx
	refresh()
	_center.call_deferred()


func _center() -> void:
	reset_size()
	var vp := get_viewport_rect().size
	position = ((vp - size) / 2.0).round()
	position.y = maxf(70.0, position.y)


func close() -> void:
	closed.emit()


func _on_game_event(type: String, _data: Dictionary) -> void:
	if auto_refresh_events.has(type):
		_dirty = true


func _on_tick(_now: int) -> void:
	if refresh_on_tick:
		_dirty = true


func _process(delta: float) -> void:
	_refresh_cooldown -= delta
	if _dirty and _refresh_cooldown <= 0.0 and visible:
		_dirty = false
		_refresh_cooldown = 0.35
		refresh()


## Reconstrói o conteúdo — sobrescrito pelos painéis.
func refresh() -> void:
	pass


func c() -> Campaign:
	return Game.campaign
