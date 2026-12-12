extends SceneTree
## Verifica que botões recebem o mouse no menu e no jogo (clique real via push_input).
var main: Node
var f := 0
var pending: Array = []

func _initialize() -> void:
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)

func _center_of(b: Control) -> Vector2:
	return root.get_final_transform() * b.get_global_rect().get_center()

func _hover(tag: String, b: Control) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = _center_of(b)
	root.push_input(ev)
	var c := root.gui_get_hovered_control()
	print(tag, ": ", ("OK" if c == b or (c and b.is_ancestor_of(c)) else "BLOQUEADO por %s" % (str(c.get_path()) if c else "nada")))

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		_hover("menu/Nova campanha", _find_button(main.ui.menu_layer, "Nova campanha"))
		root.get_node("Game").save_slot = "teste_tour"   # nunca grava nos espaços da campanha do jogador
		main._new_game()
	if f == 40:
		main.ui._end_dialogue("")
	if f == 60:
		_hover("jogo/Encerrar dia", main.ui.close_day_btn)
		_hover("jogo/velocidade", main.ui.speed_buttons[0])
		main.ui.open_panel("finance", {})
	if f == 70:
		_hover("painel/botão", _find_button(main.ui.panel_layer, ""))
		main.ui.close_panel()
		main.ui._toggle_pause_menu()
	if f == 80:
		_hover("pausa/Continuar", _find_button(main.ui.menu_layer, "Continuar"))
		main.ui._close_pause_menu()
	if f == 90:
		_hover("jogo após pausa/Encerrar dia", main.ui.close_day_btn)
		return true
	return false

func _find_button(n: Node, text: String) -> Button:
	for ch in n.get_children():
		if ch is Button and (text == "" or (ch as Button).text == text) and (ch as Button).is_visible_in_tree():
			return ch
		var r := _find_button(ch, text)
		if r:
			return r
	return null
