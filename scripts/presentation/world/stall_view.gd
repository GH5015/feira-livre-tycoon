class_name StallView
extends Node2D
## Representação física de uma barraca e da fila de atendimento.
## Toda a economia (preço, estoque, venda) fica no domínio — aqui só há posição, fila e desenho.

const W := 230.0
const D := 112.0
const MAX_QUEUE := 6

var business_id := ""
var deco_kind := ""            ## barracas decorativas: pastel, caldo, flores, utilidades, vago
var deco_name := ""
var facing_down := true        ## fileira de cima: freguês fica embaixo
var world: Node = null
var queue: Array = []          ## CustomerAgent
var serving: Array = []        ## [{agent, remaining, by}]
var owner_npc: NPCActor = null
var helper_npcs: Array = []
var interact: InteractPoint
var _t := 0.0


func _ready() -> void:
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
	return b != null and b.is_player() and world.player.global_position.distance_to(global_position) < 175.0


func present_employees() -> Array[Employee]:
	var out: Array[Employee] = []
	var b := business()
	if b == null or Game.campaign == null:
		return out
	for e in Game.campaign.hired_by(b.id):
		if e.present_today:
			out.append(e)
	return out


func attendants() -> int:
	var b := business()
	if b == null or not b.active or not b.is_open or not Game.campaign.is_feira_open():
		return 0
	if b.is_player():
		return (1 if player_attending() else 0) + present_employees().size()
	return 2 if b.has_upgrade("balanca") else 1


func service_minutes(by: String) -> float:
	var b := business()
	var m := float(Game.config.get("service_minutes", 2.5))
	if b and b.has_upgrade("balanca"):
		m *= 0.65
	if by == "employee":
		var emps := present_employees()
		if not emps.is_empty():
			m *= emps[0].service_factor()
	return m


func can_enqueue() -> bool:
	return queue.size() < MAX_QUEUE


func enqueue(agent: Node) -> void:
	queue.append(agent)
	_update_queue_targets()


func remove_agent(agent: Node) -> void:
	queue.erase(agent)
	for s in serving.duplicate():
		if s["agent"] == agent:
			serving.erase(s)
	_update_queue_targets()


func queue_length() -> int:
	return queue.size() + serving.size()


## Avança o atendimento a cada minuto simulado.
func on_tick() -> void:
	for s in serving.duplicate():
		var a: Node = s["agent"]
		if not is_instance_valid(a):
			serving.erase(s)
			continue
		if a.state == CustomerAgent.S.HAGGLE:
			continue
		s["remaining"] = float(s["remaining"]) - 1.0
		if float(s["remaining"]) <= 0.0:
			serving.erase(s)
			a.on_served(self, s["by"])
	var cap := attendants()
	while serving.size() < cap and not queue.is_empty():
		var a: Node = queue.pop_front()
		if not is_instance_valid(a):
			continue
		var by := "owner"
		var b := business()
		if b.is_player():
			var player_busy := false
			for s in serving:
				if s["by"] == "player":
					player_busy = true
			by = "player" if (player_attending() and not player_busy) else "employee"
		serving.append({"agent": a, "remaining": service_minutes(by), "by": by})
		a.on_service_started(self)
		if by == "player" and Game.campaign:
			Game.campaign.player["energy"] = maxf(0.0, float(Game.campaign.player["energy"]) - 0.4)
	_update_queue_targets()


func _update_queue_targets() -> void:
	for i in range(queue.size()):
		var a: Node = queue[i]
		if is_instance_valid(a):
			a.set_queue_target(queue_pos(i + serving.size()))
	for i in range(serving.size()):
		var a: Node = serving[i]["agent"]
		if is_instance_valid(a):
			a.set_queue_target(front_pos() + Vector2((i - (serving.size() - 1) / 2.0) * 34, 0))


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
			n.shirt = Color("#2d7dd2")
			n.hat = Color("#f5f5f5")
			n.skin = PersonDraw.SKINS[helper_npcs.size() % PersonDraw.SKINS.size()]
			n.facing = Vector2(0, _dir())
			add_child(n)
			helper_npcs.append(n)
		for i in range(helper_npcs.size()):
			var n: NPCActor = helper_npcs[i]
			n.display_name = emps[i].name
			n.position = Vector2(-50 + i * 100, -_dir() * 30)
			n.visible = Game.campaign.minute_of_day() < int(Game.config.get("feira_close", 780)) + 30
	if owner_npc:
		owner_npc.visible = b.active


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var dir := _dir()
	var front_y := dir * D / 2.0
	# sombra
	draw_rect(Rect2(-W / 2 + 6, -D / 2 + 8, W, D), Color(0, 0, 0, 0.18))
	if deco_kind == "vago":
		_draw_dashed_rect(Rect2(-W / 2, -D / 2, W, D), Color(1, 1, 1, 0.6))
		PersonDraw.label(self, Vector2(0, 6), deco_name, 16, Color(1, 1, 1, 0.85))
		return
	var b := business()
	var canopy_color := Color("#c0392b")
	var title := deco_name
	if b:
		canopy_color = b.color if b.active else Color(0.45, 0.45, 0.45)
		title = b.name if b.active else b.name + " (fechada)"
	# mesa (60% da frente) e toldo (40% de trás)
	var td := D * 0.6
	var cd := D - td
	var table := Rect2(-W / 2, (D / 2 - td if dir > 0 else -D / 2), W, td)
	var canopy := Rect2(-W / 2 - 6, (-D / 2 - 6 if dir > 0 else D / 2 - cd), W + 12, cd + 6)
	draw_rect(table, Color("#8b5a2b"))
	draw_rect(table.grow(-4), Color("#a0703f"))
	var stripes := 8
	for i in range(stripes):
		var c := canopy_color if i % 2 == 0 else Color(0.97, 0.95, 0.9)
		var sw := canopy.size.x / stripes
		draw_rect(Rect2(canopy.position.x + i * sw, canopy.position.y, sw, canopy.size.y), c)
	draw_rect(canopy, Color(0, 0, 0, 0.35), false, 2.0)
	# borda ondulada do toldo
	var edge_y := canopy.position.y + (canopy.size.y if dir > 0 else 0.0)
	for i in range(stripes * 2):
		var x := canopy.position.x + (i + 0.5) * canopy.size.x / (stripes * 2)
		draw_circle(Vector2(x, edge_y), canopy.size.x / (stripes * 4), canopy_color if (i / 2) % 2 == 0 else Color(0.97, 0.95, 0.9))
	var title_y := (canopy.position.y - 8) if dir > 0 else (canopy.end.y + 22)
	PersonDraw.label(self, Vector2(0, title_y), title, 16, Color("#fff3c4"))
	if b:
		_draw_products(b, table)
		if b.xepa:
			_tag(Vector2(W / 2 - 30, table.position.y + 8), "XEPA!", Color("#e74c3c"))
		if b.attraction_until > Game.campaign.now:
			for i in range(3):
				var r := 20.0 + fmod(_t * 60.0 + i * 30.0, 90.0)
				draw_arc(Vector2(0, front_y), r + 40, PI * (0.15 if dir > 0 else 1.15), PI * (0.85 if dir > 0 else 1.85), 24, Color(1, 0.85, 0.2, 1.0 - r / 110.0), 3.0)
		if b.is_player() and Game.campaign.is_feira_open():
			var att := attendants()
			if att == 0:
				_tag(Vector2(-W / 2 + 70, table.position.y + table.size.y + (14 if dir > 0 else -22)), "SEM ATENDIMENTO", Color("#c0392b"))
	else:
		_draw_deco(table)


func _draw_products(b: Business, table: Rect2) -> void:
	var slots := b.effective_slots()
	var per_row := int(ceil(slots / 2.0))
	var cw := (table.size.x - 16) / per_row
	var ch := (table.size.y - 10) / 2.0
	for i in range(slots):
		var row := i / per_row
		var col := i % per_row
		var r := Rect2(table.position.x + 8 + col * cw + 2, table.position.y + 5 + row * ch + 1, cw - 4, ch - 2)
		draw_rect(r, Color("#5d3a1a"))
		if i >= b.display.size():
			continue
		var pid: String = b.display[i]
		var p := Game.catalog.get_product(pid)
		var q := b.inventory.qty(pid, "banca")
		if p == null or q <= 0:
			draw_rect(r.grow(-3), Color(0.25, 0.18, 0.1))
			continue
		var dots := clampi(int(ceil(q / 2.0)), 1, 10)
		var fresh := b.inventory.next_quality(pid, "banca", Game.campaign.now)
		var col_p := p.color.lerp(Color("#6b5b3e"), clampf(0.75 - fresh, 0.0, 0.6))
		for d in range(dots):
			var dx := r.position.x + 7 + (d % 5) * (r.size.x - 12) / 4.5
			var dy := r.position.y + 6 + (d / 5) * (r.size.y - 22) / 1.5
			draw_circle(Vector2(dx, dy), minf(r.size.x, r.size.y) * 0.15, col_p)
		var price := b.price_of(pid, Game.campaign.xepa_discount())
		var font := ThemeDB.fallback_font
		var txt := Money.fmt(price).replace("R$ ", "")
		var tag := Rect2(r.position.x + 1, r.end.y - 14, minf(r.size.x - 2, 44), 13)
		draw_rect(tag, Color(1, 1, 1, 0.9))
		draw_string(font, Vector2(tag.position.x + 2, tag.end.y - 2), txt, HORIZONTAL_ALIGNMENT_LEFT, tag.size.x, 12, Color("#1b1b1b"))


func _draw_deco(table: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(deco_kind)
	match deco_kind:
		"pastel":
			draw_circle(table.get_center() + Vector2(-40, 0), 20, Color("#333333"))
			draw_circle(table.get_center() + Vector2(-40, 0), 16, Color("#d4a017"))
			for i in range(6):
				draw_rect(Rect2(table.position.x + 120 + (i % 3) * 30, table.position.y + 8 + (i / 3) * 18, 24, 12), Color("#e8b04a"))
		"caldo":
			draw_rect(Rect2(table.position.x + 20, table.position.y + 8, 60, 30), Color("#7f8c8d"))
			for i in range(10):
				draw_line(Vector2(table.position.x + 100 + i * 10, table.position.y + 6), Vector2(table.position.x + 104 + i * 10, table.end.y - 6), Color("#6aa84f"), 4.0)
		"flores":
			for i in range(30):
				var cols := [Color("#e84393"), Color("#fdcb6e"), Color("#ffffff"), Color("#d63031"), Color("#a29bfe")]
				draw_circle(Vector2(rng.randf_range(table.position.x + 10, table.end.x - 10), rng.randf_range(table.position.y + 8, table.end.y - 8)), 5, cols[i % cols.size()])
		"utilidades":
			for i in range(8):
				draw_rect(Rect2(table.position.x + 12 + i * 26, table.position.y + 10, 20, 26), [Color("#74b9ff"), Color("#dfe6e9"), Color("#fab1a0"), Color("#55efc4")][i % 4])
		"temperos":
			for i in range(10):
				draw_circle(Vector2(table.position.x + 18 + i * 20, table.get_center().y), 8, [Color("#e17055"), Color("#fdcb6e"), Color("#d35400"), Color("#6ab04c")][i % 4])


func _tag(pos: Vector2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_rect(Rect2(pos - Vector2(w / 2 + 6, 14), Vector2(w + 12, 19)), color)
	draw_string(font, pos - Vector2(w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


func _draw_dashed_rect(r: Rect2, c: Color) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in range(4):
		var a: Vector2 = pts[i]
		var bpt: Vector2 = pts[i + 1]
		var n := int(a.distance_to(bpt) / 14.0)
		for k in range(0, n, 2):
			draw_line(a.lerp(bpt, float(k) / n), a.lerp(bpt, float(k + 1) / n), c, 2.0)
