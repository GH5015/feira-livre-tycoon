extends Node
## Cena principal: alterna entre menu e partida, montando mundo e interface.

const WorldScript := preload("res://scripts/presentation/world/world.gd")
const UIRootScript := preload("res://scripts/presentation/ui/ui_root.gd")

var world: Node2D = null
var ui: CanvasLayer


func _ready() -> void:
	ui = UIRootScript.new()
	add_child(ui)
	ui.request_new_game.connect(_new_game)
	ui.request_continue.connect(_continue)
	ui.request_load.connect(_load_slot)
	ui.request_main_menu.connect(_main_menu)
	get_viewport().size_changed.connect(_on_resize)
	get_tree().auto_accept_quit = false   ## fechar a janela no meio da partida pergunta se quer salvar


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		ui.ask_quit()


func _new_game() -> void:
	if not Game.new_campaign():
		return
	_build_world()
	ui.show_dialogue({
		"speaker": "São Bento do Cerrado — 1º de dezembro de 2026, 05:00",
		"pages": [
			"A Feira Livre da Vila Esperança funciona há mais de 50 anos na Rua das Palmeiras. Lá, a Banca da Cida foi ponto de encontro do bairro por quatro décadas.",
			"No verão passado, uma enchente levou tudo. Dona Cida reconstruiu a banca com um empréstimo — e agora, com o joelho cansado, passa o negócio para você.",
			"Ela está esperando ao lado da banca. Vá falar com ela (WASD para andar, E para interagir). F1 mostra todos os controles.",
		],
	})


func _continue() -> void:
	_load_slot("")


## Carrega um espaço ("" = o mais recente). Se falhar, a tela atual continua.
func _load_slot(slot: String) -> void:
	if Game.load_campaign(slot):
		_build_world()


func _main_menu() -> void:
	Game.running = false
	Game.campaign = null
	_clear_world()
	ui.show_main_menu()


func _clear_world() -> void:
	if world:
		world.queue_free()
		remove_child(world)
		world = null


func _build_world() -> void:
	_clear_world()
	world = WorldScript.new()
	add_child(world)
	move_child(world, 0)
	ui.enter_game(world)
	Game.flush()


func _on_resize() -> void:
	pass
