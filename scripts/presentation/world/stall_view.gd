class_name StallView
extends Node2D
## Representação física de uma barraca e da fila de atendimento.
## Toda a economia (preço, estoque, venda) fica no domínio — aqui só há posição, fila e desenho.

const W := 230.0
const D := 126.0
const MAX_QUEUE := StallQueue.MAX_QUEUE

var business_id := ""
var deco_kind := ""            ## barracas decorativas: pastel, caldo, flores, utilidades, vago
var deco_name := ""
var facing_down := true        ## fileira de cima: freguês fica embaixo
var world: Node = null
var q := StallQueue.new()      ## fila e atendimento (regras no domínio)
var owner_npc: NPCActor = null
var helper_npcs: Array = []
var interact: InteractPoint
var _t := 0.0
var deco_look: Dictionary = {}


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	interact = InteractPoint.new()
	interact.position = Vector2(0, _dir() * (D / 2.0 + 36))
	interact.radius = 95.0
	add_child(interact)
	_add_body()


func _dir() -> float:
	return 1.0 if facing_down else -1.0


func _add_body() -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(W, D)
	shape.shape = rect
	body.add_child(shape)
	add_child(body)


func business() -> Business:
	if business_id == "" or Game.campaign == null:
		return null
	return Game.campaign.get_business(business_id)


func front_pos() -> Vector2:
	return global_position + Vector2(0, _dir() * (D / 2.0 + 30))


func queue_pos(i: int) -> Vector2:
	var side := -1.0 if i % 2 == 0 else 1.0
	return front_pos() + Vector2(side * (34 + (i / 2) * 30), _dir() * (16 + (i / 2) * 6))


func player_attending() -> bool:
	if world == null or world.player == null:
		return false
	var b := business()
	return b != null and b.is_player() and world.player.global_position.distance_to(global_position) < FeiraLayout.PLAYER_ATTEND_RADIUS


func present_employees() -> Array[Employee]:
	return StallQueue.present_employees(Game.campaign, business())


func attendants() -> int:
	if Game.campaign == null:
		return 0
	return StallQueue.attendants(Game.campaign, business(), player_attending())


## Minutos de atendimento (regra no domínio: StallQueue.service_minutes).
func service_minutes(by: String, emp: Employee = null) -> float:
	return StallQueue.service_minutes(Game.campaign, business(), by, emp)


func can_enqueue() -> bool:
	return q.can_enqueue()


func enqueue(agent: Node) -> void:
	q.enqueue(agent)
	_update_queue_targets()


func remove_agent(agent: Node) -> void:
	q.remove(agent)
	_update_queue_targets()


func queue_length() -> int:
	return q.length()


## Avança o atendimento a cada minuto simulado.
func on_tick() -> void:
	if Game.campaign == null or business_id == "":
		return
	q.business_id = business_id
	q.tick(Game.campaign, player_attending())
	_update_queue_targets()


func _update_queue_targets() -> void:
	for i in range(q.queue.size()):
		var a: Node = q.queue[i]
		if is_instance_valid(a):
			a.set_queue_target(queue_pos(i + q.serving.size()))
	for i in range(q.serving.size()):
		var a: Node = q.serving[i]["agent"]
		if is_instance_valid(a):
			a.set_queue_target(front_pos() + Vector2((i - (q.serving.size() - 1) / 2.0) * 34, 0))


func sync_helpers() -> void:
	var b := business()
	if b == null:
		return
	if b.is_player():
		var emps := present_employees()
		while helper_npcs.size() > emps.size():
			(helper_npcs.pop_back() as Node).queue_free()
		while helper_npcs.size() < emps.size():
			var n := NPCActor.new()
			n.look = PersonDraw.look_of("helper")
			n.look["skin"] = PersonDraw.SKINS[(helper_npcs.size() * 2 + 1) % PersonDraw.SKINS.size()]
			n.draw_body = false
			n.show_name = false
			n.facing = Vector2(0, _dir())
			add_child(n)
			helper_npcs.append(n)
		for i in range(helper_npcs.size()):
			var n: NPCActor = helper_npcs[i]
			n.display_name = emps[i].name
			n.position = Vector2(30 + i * 60, -_dir() * 22)
			n.visible = Game.campaign.minute_of_day() < int(Game.config.get("feira_close", 780)) + 30
	if owner_npc:
		owner_npc.visible = b.active and b.is_open


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


const PX := 3.0
const INK := Color("#2b1b17")
const CREAM := Color("#f6ecd6")


func _box(r: Rect2, fill: Color) -> void:
	draw_rect(r, INK)
	draw_rect(r.grow(-PX), fill)


func _geom() -> Dictionary:
	var dir := _dir()
	var td := D * 0.62
	var cd := D - td
	var table := Rect2(-W / 2, (D / 2 - td if dir > 0 else -D / 2), W, td)
	var canopy := Rect2(-W / 2 - 9, (-D / 2 - 12 if dir > 0 else D / 2 - cd + 6), W + 18, cd + 6)
	return {"table": table, "canopy": canopy}


func _draw() -> void:
	var dir := _dir()
	var g := _geom()
	var table: Rect2 = g["table"]
	var canopy: Rect2 = g["canopy"]
	draw_rect(Rect2(-W / 2 + 9, -D / 2 + 12, W, D), Color(0, 0, 0, 0.2))
	if deco_kind == "vago":
		_draw_dashed_rect(Rect2(-W / 2, -D / 2, W, D), Color(1, 1, 1, 0.6))
		Art.draw_text(self, Vector2(0, 8), deco_name, 16, Color(1, 1, 1, 0.9))
		return
	var b := business()
	var canopy_color := Color("#c0392b")
	var title := deco_name
	if b:
		canopy_color = b.color if b.active and b.is_open else Color(0.45, 0.45, 0.45)
		title = b.name if b.active and b.is_open else b.name + (" (fechada)" if not b.active else " (em outra feira hoje)")
	elif deco_kind != "":
		canopy_color = {"pastel": Color("#f2a63a"), "caldo": Color("#4a9a3a"), "flores": Color("#e84393"), "utilidades": Color("#3d7fd6"), "temperos": Color("#b55a1c")}.get(deco_kind, canopy_color)
	_draw_canopy(canopy, canopy_color, dir)
	if dir > 0:
		_draw_sellers(b)
		_draw_table(table, dir)
	else:
		_draw_table(table, dir)
		_draw_sellers(b)
	if b:
		_draw_products(b, table)
		if b.xepa:
			_tag_box(Vector2(W / 2 - 34, table.position.y - 4), "XEPA!", Color("#e04a35"))
		if b.attraction_until > Game.campaign.now:
			var front_y := dir * D / 2.0
			for i in range(3):
				var rr := 20.0 + fmod(_t * 60.0 + i * 30.0, 90.0)
				draw_arc(Vector2(0, front_y), rr + 40, PI * (0.15 if dir > 0 else 1.15), PI * (0.85 if dir > 0 else 1.85), 24, Color(1, 0.85, 0.2, 1.0 - rr / 110.0), 3.0)
		# REF-04: caixote baixo na banca do jogador
		if b.is_player() and b.active and b.is_open:
			var lvl := PendingService.stock_level(b)
			if lvl > 0:
				var cp := Vector2(-W / 2 + 40, table.position.y - 30)
				_tag_box(cp + Vector2(0, -6), "ESTOQUE BAIXO" if lvl == 1 else "CAIXOTE VAZIO", Color("#e0a020") if lvl == 1 else Color("#e04a35"))
		if b.is_player() and Game.campaign.is_feira_open() and attendants() == 0:
			_tag_box(Vector2(0, table.position.y + table.size.y + (24 if dir > 0 else -14)), "SEM ATENDIMENTO", Color("#e04a35"))
	else:
		_draw_deco(table)
	_draw_title(title, canopy, dir)


func _draw_canopy(c: Rect2, color: Color, dir: float) -> void:
	# postes
	for x in [c.position.x + 9, c.end.x - 15]:
		draw_rect(Rect2(x, c.get_center().y, 6, D * 0.55 * dir), Color("#5e3a1c"))
	draw_rect(c.grow(PX), INK)
	var stripes := 10
	var sw := c.size.x / stripes
	for i in range(stripes):
		var col := color if i % 2 == 0 else CREAM
		draw_rect(Rect2(c.position.x + i * sw, c.position.y, sw, c.size.y), col)
		draw_rect(Rect2(c.position.x + i * sw, c.position.y, sw, PX * 2), col.lightened(0.2))
	# sanefa ondulada (para o lado do freguês)
	var edge_y := c.end.y if dir > 0 else c.position.y
	for i in range(stripes * 2):
		var col := color if (i / 2) % 2 == 0 else CREAM
		var x := c.position.x + i * sw / 2.0
		var hh := 9.0
		var r := Rect2(x + 3, edge_y if dir > 0 else edge_y - hh, sw / 2.0 - 3, hh)
		draw_rect(r.grow(PX * 0.5), INK)
		draw_rect(r, col.darkened(0.1))


func _draw_table(t: Rect2, dir: float) -> void:
	draw_rect(t.grow(PX), INK)
	draw_texture_rect(Art.tile("wood"), t, true)
	# frente da mesa (lado do freguês) com pés
	var fy := t.end.y if dir > 0 else t.position.y - 12
	_box(Rect2(t.position.x, fy, t.size.x, 12), Color("#6b4426"))
	for x in [t.position.x + 9, t.end.x - 18]:
		draw_rect(Rect2(x, fy + (12 if dir > 0 else -9), 9, 9), INK)


func _draw_sellers(b: Business) -> void:
	var dir := _dir()
	var facing := Vector2(0, dir)
	if b and owner_npc and owner_npc.visible:
		PersonDraw.draw_actor(self, owner_npc.position, owner_npc.look, facing, 0.0, owner_npc.bob())
	for n in helper_npcs:
		if (n as NPCActor).visible:
			PersonDraw.draw_actor(self, n.position, n.look, facing, 0.0, n.bob())
	if b == null and deco_kind != "" and deco_kind != "vago":
		if deco_look.is_empty():
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(deco_name)
			deco_look = SpriteBook.random_look(rng)
			deco_look["apron"] = true
		var bob := -3.0 if int(_t * 1.3 + hash(deco_name) % 3) % 2 == 0 else 0.0
		PersonDraw.draw_actor(self, Vector2(-50, -dir * 22), deco_look, facing, 0.0, bob)


func _draw_title(title: String, c: Rect2, dir: float) -> void:
	var w := Art.text_width(title, 16, true) + 24
	var y := c.position.y - 22 if dir > 0 else c.end.y + 4
	var r := Rect2(-w / 2.0, y, w, 27)
	_box(r, Color("#8a5a32"))
	draw_rect(Rect2(r.position.x + PX, r.position.y + PX, r.size.x - 2 * PX, PX), Color("#b07a40"))
	Art.draw_text(self, Vector2(0, r.position.y + 20), title, 16, Color("#fff1c9"), true)


func _draw_products(b: Business, table: Rect2) -> void:
	if not b.is_open:
		return
	var slots := b.effective_slots()
	var per_row := int(ceil(slots / 2.0))
	var cw := (table.size.x - 12) / per_row
	var ch := (table.size.y - 9) / 2.0
	for i in range(slots):
		var row := i / per_row
		var col := i % per_row
		var r := Rect2(table.position.x + 6 + col * cw + 2, table.position.y + 5 + row * ch + 1, cw - 4, ch - 3)
		_box(r, Color("#b07a40"))
		draw_rect(Rect2(r.position.x + PX, r.get_center().y, r.size.x - 2 * PX, PX), Color("#7a4a26"))
		if i >= b.display.size():
			continue
		var pid: String = b.display[i]
		var p := Game.catalog.get_product(pid)
		var q := b.inventory.qty(pid, "banca")
		if p == null or q <= 0:
			draw_rect(r.grow(-PX), Color(0.2, 0.13, 0.08, 0.85))
			continue
		var fresh := b.inventory.next_quality(pid, "banca", Game.campaign.now)
		var tint := Color.WHITE.lerp(Color("#8a7a50"), clampf(0.8 - fresh, 0.0, 0.7))
		var tex := Art.product(pid)
		var full := float(q) / float(maxi(p.pack, 1))
		var n := 1 if full < 0.34 else (2 if full < 0.8 else 3)
		var isz := 27.0
		var spots := [Vector2(r.position.x + 3, r.position.y - 6), Vector2(r.position.x + r.size.x - isz - 3, r.position.y - 6), Vector2(r.get_center().x - isz / 2.0, r.position.y - 12)]
		for k in range(n):
			draw_texture_rect(tex, Rect2(spots[k], Vector2(isz, isz)), false, tint)
		# plaquinha de papelão com o preço escrito à mão
		var price := b.price_of(pid, Game.campaign.xepa_discount())
		var txt := Money.fmt(price).replace("R$ ", "")
		var tw := Art.text_width(txt, 16) + 9
		var tag := Rect2(r.end.x - tw + 3, r.end.y - 15, tw, 21)
		draw_rect(tag.grow(PX * 0.67), INK)
		draw_rect(tag, Color("#e8c48a") if not b.xepa else Color("#ffd9cf"))
		draw_string(Art.font, Vector2(tag.position.x + 5, tag.end.y - 3), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.fs(16), Color("#2b1b17") if not b.xepa else Color("#b02418"))


func _draw_deco(table: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(deco_kind)
	match deco_kind:
		"pastel":
			_box(Rect2(table.position.x + 18, table.position.y + 12, 54, 42), Color("#5d5650"))
			draw_rect(Rect2(table.position.x + 24, table.position.y + 18, 42, 30), Color("#d9a11a"))
			for i in range(6):
				var pr := Rect2(table.position.x + 100 + (i % 3) * 36, table.position.y + 12 + (i / 3) * 24, 30, 18)
				_box(pr, Color("#f2c060"))
				draw_rect(Rect2(pr.position.x + 6, pr.position.y + 6, 3, 3), Color("#c98d1a"))
		"caldo":
			_box(Rect2(table.position.x + 18, table.position.y + 9, 60, 48), Color("#9a907e"))
			draw_rect(Rect2(table.position.x + 30, table.position.y + 18, 36, 9), Color("#5d5650"))
			for i in range(12):
				var x := table.position.x + 96 + i * 9
				_box(Rect2(x, table.position.y + 6, 6, table.size.y - 12), Color("#6aa84f"))
		"flores":
			var cols := [Color("#e84393"), Color("#f7d046"), Color("#fff6e0"), Color("#e04a35"), Color("#9a5bc4")]
			for i in range(16):
				var c := Vector2(rng.randf_range(table.position.x + 15, table.end.x - 15), rng.randf_range(table.position.y + 12, table.end.y - 12))
				draw_rect(Rect2(c - Vector2(6, 6), Vector2(12, 12)), INK)
				draw_rect(Rect2(c - Vector2(3, 6), Vector2(6, 12)), cols[i % cols.size()])
				draw_rect(Rect2(c - Vector2(6, 3), Vector2(12, 6)), cols[i % cols.size()])
				draw_rect(Rect2(c - Vector2(1.5, 1.5), Vector2(3, 3)), Color("#f7d046"))
		"utilidades":
			var cols := [Color("#74b9ff"), Color("#dfe6e9"), Color("#fab1a0"), Color("#55efc4")]
			for i in range(8):
				_box(Rect2(table.position.x + 12 + i * 26, table.position.y + 12, 21, 30), cols[i % 4])
		"temperos":
			var cols := [Color("#e17055"), Color("#fdcb6e"), Color("#d35400"), Color("#6ab04c"), Color("#b55a1c")]
			for i in range(10):
				var x := table.position.x + 12 + (i % 5) * 42
				var y := table.position.y + 9 + (i / 5) * 33
				_box(Rect2(x, y, 33, 27), Color("#dcc08a"))
				draw_rect(Rect2(x + 6, y + 3, 21, 12), cols[i % cols.size()])


func _tag_box(pos: Vector2, text: String, color: Color) -> void:
	var w := Art.text_width(text, 16, true) + 18
	var r := Rect2(pos.x - w / 2.0, pos.y - 21, w, 27)
	_box(r, color)
	Art.draw_text(self, Vector2(pos.x, pos.y - 1), text, 16, Color.WHITE, true, true, Color(0, 0, 0, 0))


func _draw_dashed_rect(r: Rect2, c: Color) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in range(4):
		var a: Vector2 = pts[i]
		var bpt: Vector2 = pts[i + 1]
		var n := int(a.distance_to(bpt) / 15.0)
		for k in range(0, n, 2):
			draw_line(a.lerp(bpt, float(k) / n), a.lerp(bpt, float(k + 1) / n), c, 3.0)
