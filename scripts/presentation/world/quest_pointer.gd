class_name QuestPointer
extends Node2D
## Seta de objetivo: aponta para o destino da missão atual (borda da tela quando está fora de vista).

var world: Node = null
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if world == null or world.player == null or not world.visible or Game.modal_lock > 0:
		return
	var tgt: Dictionary = world.quest_target()
	if tgt.is_empty():
		return
	var wpos: Vector2 = tgt["pos"]
	if world.player.global_position.distance_to(wpos) < 150.0:
		return
	var xf: Transform2D = get_viewport().get_canvas_transform()
	var sp: Vector2 = xf * wpos
	var vr := get_viewport().get_visible_rect()
	var safe := Rect2(vr.position + Vector2(70, 150), vr.size - Vector2(140, 290))
	var bob := sin(_t * 5.0) * 6.0
	var label: String = tgt["label"]
	if safe.has_point(sp):
		# marcador quicando sobre o destino
		var p := sp + Vector2(0, -110 + bob)
		_arrow(p, Vector2.DOWN)
		return
	var center := vr.get_center()
	var d := (sp - center).normalized()
	var p := _clip(center, d, safe) - d * bob
	_arrow(p, d)
	var m := int(world.player.global_position.distance_to(wpos) / 60.0)
	var txt := "%s · %dm" % [label, m]
	var lp := p - d * 52
	var w := Art.text_width(txt, 16, true) + 18
	var r := Rect2(Vector2(lp.x - w / 2.0, lp.y - 16).round(), Vector2(w, 28))
	draw_rect(r.grow(3), Color("#2b1b17"))
	draw_rect(r, Color("#e8c48a"))
	Art.draw_text(self, Vector2(lp.x, r.position.y + 21), txt, 16, Color("#2b1b17"), true, true, Color(0, 0, 0, 0))


func _clip(c: Vector2, d: Vector2, r: Rect2) -> Vector2:
	var tx := INF
	var ty := INF
	if absf(d.x) > 0.001:
		tx = ((r.end.x if d.x > 0 else r.position.x) - c.x) / d.x
	if absf(d.y) > 0.001:
		ty = ((r.end.y if d.y > 0 else r.position.y) - c.y) / d.y
	return c + d * minf(tx, ty)


## Seta pixelada (amarela com contorno) apontando na direção `d`.
func _arrow(p: Vector2, d: Vector2) -> void:
	var a := d.angle()
	draw_set_transform(p, a, Vector2.ONE)
	var outline := PackedVector2Array([Vector2(22, 0), Vector2(-8, -20), Vector2(-8, -8), Vector2(-26, -8), Vector2(-26, 8), Vector2(-8, 8), Vector2(-8, 20)])
	var grow := PackedVector2Array([Vector2(28, 0), Vector2(-11, -27), Vector2(-11, -11), Vector2(-30, -11), Vector2(-30, 11), Vector2(-11, 11), Vector2(-11, 27)])
	draw_colored_polygon(grow, Color("#2b1b17"))
	draw_colored_polygon(outline, Color("#f7d046"))
	draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(-4, -12), Vector2(-4, -4)]), Color("#fff6b0"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
