extends SceneTree
## Exporta folhas de prévia da pixel art e da fonte para docs/art/ (revisão visual).
## Executar:  godot --headless --path . -s res://tests/art_preview.gd


func _initialize() -> void:
	var out := ProjectSettings.globalize_path("res://docs/art")
	DirAccess.make_dir_recursive_absolute(out)
	_sheet(out + "/produtos.png", SpriteBook.PRODUCTS.keys(), func(id: String) -> Image: return SpriteBook.product(id), 6, 5)
	_sheet(out + "/icones.png", SpriteBook.ICONS.keys(), func(id: String) -> Image: return SpriteBook.icon(id), 6, 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var people: Array = []
	var looks: Array = [
		{"skin": Color("#c68650"), "hair": Color("#3b2416"), "hair_style": "short", "shirt": Color("#3d7fd6"), "hat": "palha", "hat_color": Color("#e8b04a")},
		{"skin": Color("#a86b3c"), "hair": Color("#c9c2b8"), "hair_style": "bun", "shirt": Color("#e84393"), "skirt": true, "apron": true},
		{"skin": Color("#7d4a26"), "hair": Color("#1d1210"), "hair_style": "curly", "shirt": Color("#f28c28"), "hat": "bone", "hat_color": Color("#d63c2f")},
		{"skin": Color("#f3c9a0"), "hair": Color("#1d1210"), "hair_style": "bald", "shirt": Color("#1b1b2f"), "pants": Color("#1b1b2f")},
	]
	for i in range(4):
		looks.append(SpriteBook.random_look(rng))
	for look in looks:
		for d in range(3):
			for f in range(3):
				people.append(SpriteBook.person(look, d, f))
	_sheet_imgs(out + "/personagens.png", people, 5, 9)
	var props: Array = [SpriteBook.tree("mangueira", 1), SpriteBook.tree("ipe_amarelo", 2), SpriteBook.tree("ipe_roxo", 3), SpriteBook.palm(), SpriteBook.kombi(), SpriteBook.orelhao()]
	_sheet_imgs(out + "/cenario.png", props, 4, 6)
	var tiles: Array = []
	for k in ["grass", "cobble", "asphalt", "calcada", "concrete", "wood", "roof", "chita"]:
		tiles.append(SpriteBook.tile(k))
	tiles.append(SpriteBook.ui_panel())
	tiles.append(SpriteBook.ui_board())
	tiles.append(SpriteBook.ui_cardboard())
	for s in ["normal", "hover", "pressed", "disabled"]:
		tiles.append(SpriteBook.ui_button(s))
	tiles.append(SpriteBook.ui_toldo_strip(Color("#d63c2f")))
	_sheet_imgs(out + "/pisos_e_ui.png", tiles, 1, 6)
	PixelFont.specimen(false, 3).save_png(out + "/fonte_feirante.png")
	PixelFont.specimen(true, 3).save_png(out + "/fonte_feirante_negrito.png")
	print("prévias salvas em ", out)
	quit(0)


func _sheet(path: String, ids: Array, maker: Callable, scale: int, cols: int) -> void:
	var imgs: Array = []
	for id in ids:
		imgs.append(maker.call(id))
	_sheet_imgs(path, imgs, scale, cols)


func _sheet_imgs(path: String, imgs: Array, scale: int, cols: int) -> void:
	var cw := 0
	var ch := 0
	for im in imgs:
		cw = maxi(cw, (im as Image).get_width() * scale)
		ch = maxi(ch, (im as Image).get_height() * scale)
	cw += 12
	ch += 12
	var rows := int(ceil(imgs.size() / float(cols)))
	var sheet := Image.create(cw * cols, ch * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#8fb860"))
	for i in range(imgs.size()):
		var im: Image = (imgs[i] as Image).duplicate()
		im.resize(im.get_width() * scale, im.get_height() * scale, Image.INTERPOLATE_NEAREST)
		var cx := (i % cols) * cw + 6
		var cy := (i / cols) * ch + 6
		sheet.fill_rect(Rect2i(cx - 2, cy - 2, cw - 8, ch - 8), Color("#f2deb0") if i % 2 == 0 else Color("#e8d2a0"))
		sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(cx, cy))
	sheet.save_png(path)
