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
	ui.request_main_menu.connect(_main_menu)
	get_viewport().size_changed.connect(_on_resize)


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
	if Game.load_campaign():
		_build_world()
	elif world == null:
		ui.show_main_menu()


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
