extends Node
## Autoload "Art": identidade visual do jogo. Constrói (uma vez) a fonte "Feirante", ícones,
## personagens e pisos a partir do SpriteBook/PixelFont e guarda tudo em cache como texturas.

const PX := 3                 ## 1 pixel de arte = 3 pixels de mundo
const FONT_STEP := PixelFont.BASE_SIZE

var font: FontFile
var font_bold: FontFile
var _cache: Dictionary = {}
var _orig_fallback: Font


func _ready() -> void:
	_orig_fallback = ThemeDB.fallback_font
	font = PixelFont.build(false, _orig_fallback)
	font_bold = PixelFont.build(true, _orig_fallback)
	ThemeDB.fallback_font = font
	ThemeDB.fallback_font_size = fs(16)


## Tamanho de fonte quantizado para escala inteira (pixel nítido). Mínimo 2x.
func fs(size: int) -> int:
	return FONT_STEP * clampi(int(floor((size + 3) / float(FONT_STEP))), 2, 12)


func _tex(key: String, maker: Callable) -> Texture2D:
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(maker.call())
	return _cache[key]


func icon(id: String) -> Texture2D:
	return _tex("icon:" + id, func() -> Image: return SpriteBook.icon(id))


## Ícone já ampliado (para botões, que não escalam o ícone).
func icon_x(id: String, k: int) -> Texture2D:
	return _tex("iconx:%s:%d" % [id, k], func() -> Image: return SpriteBook.scaled(SpriteBook.icon(id), k))


func product(pid: String) -> Texture2D:
	return _tex("prod:" + pid, func() -> Image: return SpriteBook.product(pid))


func tile(kind: String) -> Texture2D:
	return _tex("tile:" + kind, func() -> Image: return SpriteBook.tile(kind))


func ui(kind: String, arg: Variant = null) -> Texture2D:
	match kind:
		"panel":
			return _tex("ui:panel", func() -> Image: return SpriteBook.ui_panel())
		"board":
			return _tex("ui:board", func() -> Image: return SpriteBook.ui_board())
		"cardboard":
			return _tex("ui:cardboard", func() -> Image: return SpriteBook.ui_cardboard())
		"button":
			return _tex("ui:button:" + str(arg), func() -> Image: return SpriteBook.ui_button(str(arg)))
		"toldo":
			var c: Color = arg if arg is Color else Color("#d63c2f")
			return _tex("ui:toldo:" + c.to_html(), func() -> Image: return SpriteBook.ui_toldo_strip(c))
	return null


func sprite(kind: String, seed_value: int = 0) -> Texture2D:
	match kind:
		"kombi":
			return _tex("spr:kombi", func() -> Image: return SpriteBook.kombi())
		"orelhao":
			return _tex("spr:orelhao", func() -> Image: return SpriteBook.orelhao())
		"palm":
			return _tex("spr:palm", func() -> Image: return SpriteBook.palm())
		_:
			return _tex("spr:%s:%d" % [kind, seed_value], func() -> Image: return SpriteBook.tree(kind, seed_value))


## Quadros de um personagem: {dir: [parado, passo1, passo2]} com dir 0 frente, 1 costas, 2 lado.
func person(look: Dictionary) -> Dictionary:
	var key := "person:" + str(look.hash())
	if not _cache.has(key):
		var frames := {}
		for d in range(3):
			var arr: Array[Texture2D] = []
			for f in range(3):
				arr.append(ImageTexture.create_from_image(SpriteBook.person(look, d, f)))
			frames[d] = arr
		_cache[key] = frames
	return _cache[key]


## Gera uma aparência aleatória coerente (pele, cabelo, roupa, chapéu).
func random_look(rng: RandomNumberGenerator, shirt: Color = Color.TRANSPARENT) -> Dictionary:
	return SpriteBook.random_look(rng, shirt)


## ------------------------------------------------------------------ desenho em CanvasItem

## Texto pixel com sombra (legível sobre o mapa).
func draw_text(ci: CanvasItem, pos: Vector2, text: String, size: int = 16, color: Color = Color.WHITE, bold: bool = false, center: bool = true, shadow: Color = Color(0.1, 0.06, 0.04, 0.85)) -> void:
	var f: Font = font_bold if bold else font
	var s := fs(size)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var p := pos - Vector2(w / 2.0 if center else 0.0, 0)
	p = p.round()
	var k := float(s) / FONT_STEP
	if shadow.a > 0.0:
		ci.draw_string(f, p + Vector2(k, k), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, shadow)
		ci.draw_string(f, p + Vector2(-k, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, shadow)
		ci.draw_string(f, p + Vector2(k, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, shadow)
		ci.draw_string(f, p + Vector2(0, -k), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, shadow)
	ci.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, color)


func text_width(text: String, size: int = 16, bold: bool = false) -> float:
	var f: Font = font_bold if bold else font
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(size)).x


## Desenha uma textura de pixel art centrada na base (pés) em `pos`, na escala do mundo.
func draw_sprite(ci: CanvasItem, tex: Texture2D, pos: Vector2, flip: bool = false, scale: int = PX, modulate: Color = Color.WHITE) -> void:
	var sz := tex.get_size() * scale
	var rect := Rect2((pos - Vector2(sz.x / 2.0, sz.y)).round(), sz)
	if flip:
		rect.position.x += sz.x
		rect.size.x = -sz.x
	ci.draw_texture_rect(tex, rect, false, modulate)


## Painel/placa de pixel em qualquer tamanho (9-patch manual).
func draw_nine(ci: CanvasItem, tex: Texture2D, rect: Rect2, margin: float) -> void:
	var ts := tex.get_size()
	var m := margin
	var src := [0.0, m, ts.x - m, ts.x]
	var srcy := [0.0, m, ts.y - m, ts.y]
	var dst := [rect.position.x, rect.position.x + m, rect.end.x - m, rect.end.x]
	var dsty := [rect.position.y, rect.position.y + m, rect.end.y - m, rect.end.y]
	for j in range(3):
		for i in range(3):
			var s := Rect2(src[i], srcy[j], src[i + 1] - src[i], srcy[j + 1] - srcy[j])
			var d := Rect2(dst[i], dsty[j], dst[i + 1] - dst[i], dsty[j + 1] - dsty[j])
			if d.size.x > 0 and d.size.y > 0:
				ci.draw_texture_rect_region(tex, d, s)


## Balão de fala em pixel art: texto e/ou até dois ícones (ex.: produto + reação).
func draw_bubble(ci: CanvasItem, pos: Vector2, text: String, icon_tex: Texture2D = null, size: int = 16, icon2: Texture2D = null) -> void:
	var s := fs(size)
	var tw := text_width(text, size) if text != "" else 0.0
	var icons: Array = []
	if icon_tex:
		icons.append(icon_tex)
	if icon2:
		icons.append(icon2)
	var iw := icons.size() * 36.0 + maxf(0, icons.size() - 1) * 3.0
	var gap := 6.0 if (not icons.is_empty() and text != "") else 0.0
	var w := tw + iw + gap + 18.0
	var h := maxf(float(s) * 1.5, 36.0 if not icons.is_empty() else 0.0) + 10.0
	var r := Rect2((pos - Vector2(w / 2.0, h + 8.0)).round(), Vector2(w, h).round())
	ci.draw_rect(r.grow(3), SpriteBook.OUTLINE)
	ci.draw_rect(r, Color("#fff6e0"))
	ci.draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), Color("#e3d3b0"))
	var tip := (pos - Vector2(0, 8)).round()
	for i in range(3):
		ci.draw_rect(Rect2(tip.x - 6 + i * 3, tip.y + i * 3, 12 - i * 6, 3), SpriteBook.OUTLINE)
	ci.draw_rect(Rect2(tip.x - 3, tip.y - 3, 6, 6), Color("#fff6e0"))
	var x := r.position.x + 9
	for t in icons:
		ci.draw_texture_rect(t, Rect2(x, r.get_center().y - 18, 36, 36), false)
		x += 39.0
	if not icons.is_empty():
		x += gap - 3.0
	if text != "":
		ci.draw_string(font, Vector2(x, r.get_center().y + s * 0.35).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color("#2b1b17"))
