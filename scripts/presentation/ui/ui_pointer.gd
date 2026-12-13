class_name UIPointer
extends Control
## REF-21: a seta do tutorial também aponta botões da interface, não só lugares do mapa.
## Desenha uma moldura pulsante e uma seta amarela sobre o botão que o passo atual pede.
## Não captura o mouse. O alvo vem de `Tutorial.ui_target`; o botão é achado no registro
## `ui.ui_targets` ou, dentro do painel aberto, pela meta "tut_target".

const YELLOW := Color("#ffd54a")
const DARK := Color("#3b2410")

var ui: Node = null
var _t := 0.0
var _rect := Rect2()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	var target := find_target()
	visible = target != null
	if target == null:
		return
	var gr := target.get_global_rect()
	var inv := get_global_transform_with_canvas().affine_inverse()
	_rect = Rect2(inv * gr.position, inv.basis_xform(gr.size))
	queue_redraw()


## O botão que o passo atual pede, se estiver na tela agora (senão null).
func find_target() -> Control:
	if ui == null or Game.campaign == null or ui.in_menu or ui.paused_menu or ui.ended:
		return null
	if not ui.dialogue_current.is_empty() or not ui.haggle_current.is_empty() or ui.confirm_layer != null:
		return null
	var id := Tutorial.ui_target(Game.campaign)
	if id == "":
		return null
	var n: Control = null
	if ui.current_panel != null:
		n = _find_meta(ui.current_panel, id)   # botão dentro do painel aberto
	elif ui.ui_targets.has(id):
		n = ui.ui_targets[id]                  # botão do HUD (só sem painel por cima)
	if n == null or not is_instance_valid(n) or not n.is_visible_in_tree():
		return null
	return n


func _find_meta(node: Node, id: String) -> Control:
	if node is Control and str(node.get_meta("tut_target", "")) == id:
		return node
	for ch in node.get_children():
		var f := _find_meta(ch, id)
		if f != null:
			return f
	return null


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 6.0)
	var grow := 3.0 + 3.0 * pulse
	var r := _rect.grow(grow)
	draw_rect(r.grow(2.0), DARK, false, 2.0)
	draw_rect(r, Color(YELLOW, 0.6 + 0.4 * pulse), false, 4.0)
	# seta: em cima do botão, ou embaixo se o botão estiver colado no topo da tela
	var below := r.position.y < 70.0
	var bob := 6.0 * pulse
	var cx := r.get_center().x
	var tip_y := (r.end.y + 4.0 + bob) if below else (r.position.y - 4.0 - bob)
	var dir := -1.0 if below else 1.0   # +1 aponta para baixo
	var base_y := tip_y - dir * 26.0
	var tri := PackedVector2Array([Vector2(cx, tip_y), Vector2(cx - 16, base_y), Vector2(cx + 16, base_y)])
	var out := PackedVector2Array([Vector2(cx, tip_y + dir * 3.0), Vector2(cx - 20, base_y - dir * 2.0), Vector2(cx + 20, base_y - dir * 2.0)])
	draw_colored_polygon(out, DARK)
	draw_colored_polygon(tri, YELLOW)
	draw_rect(Rect2(cx - 6, base_y - dir * 16.0 - (16.0 if dir > 0 else 0.0), 12, 16), DARK)
	draw_rect(Rect2(cx - 4, base_y - dir * 14.0 - (14.0 if dir > 0 else 0.0), 8, 15), YELLOW)
