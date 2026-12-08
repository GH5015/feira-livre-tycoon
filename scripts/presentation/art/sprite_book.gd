class_name SpriteBook
extends RefCounted
## Pixel art do jogo — estilo "feira de chita": paleta quente, contorno marrom-escuro, luz do alto à esquerda.
## Ícones são desenhados à mão em ASCII (1 caractere = 1 pixel); personagens, árvores e pisos
## são pintados por código com as mesmas regras. Tudo vira Image em tempo de execução.

const PAL := {
	"k": Color("#2b1b17"), "K": Color("#4a3a46"), "x": Color("#140c0c"),
	"w": Color("#fff6e0"), "W": Color("#d9cdb4"), "g": Color("#9a907e"), "q": Color("#5d5650"),
	"r": Color("#e04a35"), "R": Color("#9e2a24"), "p": Color("#f7a29a"),
	"o": Color("#f28c28"), "O": Color("#b55a1c"),
	"y": Color("#f7d046"), "Y": Color("#c49a1c"), "z": Color("#fff09a"),
	"l": Color("#a6d94a"), "G": Color("#5aa83a"), "d": Color("#2e6b2f"),
	"b": Color("#3d7fd6"), "B": Color("#26498a"), "c": Color("#9ad6f2"),
	"v": Color("#9a5bc4"), "V": Color("#5e3282"),
	"n": Color("#9a6a3c"), "N": Color("#603e22"), "m": Color("#cfa06a"),
	"t": Color("#f2deb0"), "T": Color("#dcc08a"), "e": Color("#e8b04a"),
}
const OUTLINE := Color("#2b1b17")

## ------------------------------------------------------------------ produtos (12x12)
const PRODUCTS := {
	"tomate": [
		"............",
		".....GG.....",
		"....dGGd....",
		"...kkddkk...",
		"..krrrrrrk..",
		".krprrrrrrk.",
		".krprrrrrrk.",
		".krrrrrrrRk.",
		".krrrrrrRRk.",
		"..krrrRRRk..",
		"...kkkkkk...",
		"............",
	],
	"maca": [
		"............",
		"......N.....",
		"......NGd...",
		"..kkkkNkkk..",
		".krprrrrrRk.",
		".krprrrrrRk.",
		".krrrrrrrRk.",
		".krrrrrrRRk.",
		"..krrrrRRk..",
		"..kRrkkRRk..",
		"...kk..kk...",
		"............",
	],
	"laranja": [
		"............",
		"......Gd....",
		".....NGGd...",
		"...kkNkkk...",
		"..kzoooook..",
		".kzzoooooOk.",
		".kzooooooOk.",
		".koooOoooOk.",
		".kooooooOOk.",
		"..kooooOOk..",
		"...kkkkkk...",
		"............",
	],
	"banana": [
		"............",
		".........kk.",
		"........kNk.",
		"..k....kyk..",
		".kyk..kyyk..",
		".kyyk.kyYk..",
		"..kyykyyYk..",
		"..kzyyyyYk..",
		"...kzyyYYk..",
		"....kyyYk...",
		".....kkk....",
		"............",
	],
	"mamao": [
		"............",
		"......kk....",
		".....kGGk...",
		"....koGGok..",
		"...koooGook.",
		"..kozoooOOk.",
		"..kozoooOOk.",
		"..koooooOOk.",
		"...kooooOk..",
		"...koooOOk..",
		"....kkkkk...",
		"............",
	],
	"abacaxi": [
		"....d.G.d...",
		"....dGGGd...",
		".....dGd....",
		"....kkkkk...",
		"...kyYyYyk..",
		"...kYyYyYk..",
		"...kyYyYyk..",
		"...kYyYyYk..",
		"...kyYyYyk..",
		"...kYyYyYk..",
		"....kkkkk...",
		"............",
	],
	"alface": [
		"............",
		"....kkkk....",
		"..kklGGlkk..",
		".klGllllGlk.",
		"klllGlllGllk",
		"kGllllGlllGk",
		"klGllGllllGk",
		"kGlllllGlllk",
		".kGlGlllGlk.",
		"..kGdGGdGk..",
		"...kkkkkk...",
		"............",
	],
	"couve": [
		"............",
		"...kkk.kkk..",
		"..kGGdkdGGk.",
		".kGlGdkGlGk.",
		".kGdGdGdGGk.",
		".kGGddGGdGk.",
		"..kGGdGGGk..",
		"...kGdGGk...",
		"....kldk....",
		"....kllk....",
		"....kllk....",
		".....kk.....",
	],
	"cheiro_verde": [
		"...G..l.G...",
		"..GlG.lGlG..",
		"..lGlGlGlG..",
		".GlGlGlGlGl.",
		"..GlGlGlGl..",
		"...klklkl...",
		"...kGlGlk...",
		"...krrrrk...",
		"....klGk....",
		"....klGk....",
		"....kllk....",
		".....kk.....",
	],
	"rucula": [
		"............",
		"..d....d....",
		".dGd..dGd.d.",
		".dGGd.dGGdGd",
		"..dGGddGGdGd",
		"...dGGdGGGd.",
		"....dGGGGd..",
		".....dGGd...",
		".....krrk...",
		".....kGdk...",
		".....kGd....",
		"............",
	],
	"batata": [
		"............",
		"............",
		"...kkkkk....",
		"..kmmmmmkk..",
		".kmtmmmmmmk.",
		".kmmmnmmmmk.",
		".kmmmmmmnmk.",
		".kmnmmmmmNk.",
		"..kmmmmmNNk.",
		"...kkkkkkk..",
		"............",
		"............",
	],
	"cebola": [
		".....kN.....",
		".....kmk....",
		"....kmmmk...",
		"...kmtmmmk..",
		"..kmtmmmnmk.",
		"..kmmmnmmnk.",
		"..kmmmnmmnk.",
		"..kmmmmmnnk.",
		"...kmmmnnk..",
		"....kkkkk...",
		".....n.n....",
		"............",
	],
	"cenoura": [
		"....G.G.G...",
		"....dGdGd...",
		".....dGd....",
		"...kkkkkk...",
		"...kozook...",
		"...koooOk...",
		"....kooOk...",
		"....kooOk...",
		".....kOk....",
		".....kOk....",
		"......k.....",
		"............",
	],
	"mandioca": [
		"............",
		".........kk.",
		"........kwwk",
		".......kwnwk",
		"......knnNk.",
		".....knnNk..",
		"....knnNk...",
		"...knnNk....",
		"..knNNk.....",
		".knNk.......",
		".kk.........",
		"............",
	],
	"alho": [
		".....k......",
		".....Wk.....",
		"....kWk.....",
		"...kwWWk....",
		"..kwwWwWk...",
		".kwwWvwWwk..",
		".kwWwvWwWk..",
		".kwWwvWwvk..",
		"..kwWvWvk...",
		"...kkkkk....",
		"...W.W.W....",
		"............",
	],
	"feijao": [
		"............",
		"...kkkkkk...",
		"..knmnmnmk..",
		"..kmnmnmnk..",
		".kTttttttTk.",
		".ktTtttttTk.",
		".kttttttTTk.",
		".ktTttttTTk.",
		".ktttttTTTk.",
		"..kkkkkkkk..",
		"............",
		"............",
	],
	"farinha": [
		"............",
		"....kkkk....",
		"...kzzzzk...",
		"..kzzwzzzk..",
		"..kwwwwwwk..",
		"..kwwwwwWk..",
		"..krrrrrrk..",
		"..kwwwwwWk..",
		"..kwwwwWWk..",
		"..kkkkkkkk..",
		"............",
		"............",
	],
	"ovos": [
		".....kk.....",
		"....kwtk....",
		"...kwtttk...",
		"...kttttk...",
		"...kttTTk...",
		"..kktTTTkk..",
		".kwtkkkkwtk.",
		"kwtttkkwtttk",
		"kttttkkttttk",
		"kttTTkkttTTk",
		"ktTTTkktTTTk",
		".kkkk..kkkk.",
	],
	"queijo": [
		"............",
		"............",
		"...kkkkkk...",
		".kkzzzzzzkk.",
		"kzzzwzzzzzzk",
		"kTzzzzzzzzTk",
		"kkTTTTTTTTkk",
		"kwwwwwwwwwWk",
		"kwwwwwwwwWWk",
		"kWwwwwwwWWWk",
		".kkkkkkkkkk.",
		"............",
	],
	"doce_leite": [
		"............",
		"...rwrwrw...",
		"..kwrwrwrk..",
		"...kkkkkk...",
		"..kNnnnnnk..",
		"..kntttnNk..",
		"..kntttnNk..",
		"..knnnnnNk..",
		"..knnnnNNk..",
		"...kkkkkk...",
		"............",
		"............",
	],
}

## ------------------------------------------------------------------ ícones de interface (12x12)
const ICONS := {
	"cash": [
		"....kkkk....",
		".....kk.....",
		"....kNNk....",
		"...kyyyyk...",
		"..kyyzyyyk..",
		".kyyzYYyyyk.",
		".kyyYzyyyYk.",
		".kyyyYYzyYk.",
		".kyyYYzYYYk.",
		"..kyyyyYYk..",
		"...kkkkkk...",
		"............",
	],
	"debt": [
		"............",
		"..kkkkkkk...",
		"..kwwwwwkk..",
		"..kwkkkwwk..",
		"..kwwwwwwk..",
		"..kwkkkkwk..",
		"..kwwwwwwk..",
		"..kwkkkrrk..",
		"..kwwwkrrrk.",
		"..kkkkkkrk..",
		"............",
		"............",
	],
	"calendar": [
		"............",
		"..k.k..k.k..",
		".krkrrrrkrk.",
		".krrrrrrrrk.",
		".kkkkkkkkkk.",
		".kwwwwwwwwk.",
		".kwkwwkwkwk.",
		".kwwwwwwwwk.",
		".kwkwwkwwwk.",
		".kwwwwwwwWk.",
		".kkkkkkkkkk.",
		"............",
	],
	"sun": [
		".....yy.....",
		"..y..yy..y..",
		"...y....y...",
		"....kkkk....",
		"...kzzyyk...",
		"yy.kzyyyk.yy",
		"yy.kyyyYk.yy",
		"...kyyYYk...",
		"....kkkk....",
		"...y....y...",
		"..y..yy..y..",
		".....yy.....",
	],
	"cloud": [
		"............",
		"............",
		"....kkkk....",
		"...kwwwwk...",
		"..kwwwwwwkk.",
		".kkwwwwwwwwk",
		"kwwwwwwwwwWk",
		"kwwwwwwwWWWk",
		".kWWWWWWWWk.",
		"..kkkkkkkk..",
		"............",
		"............",
	],
	"rain": [
		"....kkkk....",
		"...kWWWWk...",
		"..kWWWWWWkk.",
		".kkWWWWWWWWk",
		"kWWWWWWWWWgk",
		"kWWWWWWWgggk",
		".kkkkkkkkkk.",
		"..b...b...b.",
		".b...b...b..",
		"...b...b....",
		"..b...b.....",
		"............",
	],
	"heat": [
		".....kk.....",
		"....kook....",
		"....kook....",
		"...kooyok...",
		"..koyyyook..",
		"..koyzzyok..",
		".kooyzzyook.",
		".koyyzzyyok.",
		".koyyzzyyok.",
		"..koyyyyok..",
		"...kkkkkk...",
		"............",
	],
	"energy": [
		"....W..W....",
		".....W..W...",
		"....W..W....",
		"............",
		".kkkkkkkk...",
		".kwwwwwwkkk.",
		".kwNNNNwk.k.",
		".kwwwwwwk.k.",
		".kwwwwwwkkk.",
		"..kwwwWk....",
		"kkkkkkkkkkk.",
		".kWWWWWWWk..",
	],
	"cart": [
		"............",
		"kkk.........",
		".kk.........",
		"..kkkkkkkkkk",
		"..knmnmnmnmk",
		"..kmnmnmnmnk",
		"...knmnmnmk.",
		"...kmnmnmnk.",
		"...kkkkkkkk.",
		"....k....k..",
		"...kgk..kgk.",
		"....k....k..",
	],
	"star": [
		".....kk.....",
		".....kyk....",
		"....kyyk....",
		"kkkkkyzykkkk",
		"kyyyyzzyyyyk",
		".kyyyyyyyYk.",
		"..kyyyyyYk..",
		"..kyyyyyYk..",
		".kyyYkkyYYk.",
		".kYYk..kYYk.",
		"kkk......kkk",
		"............",
	],
	"share": [
		"............",
		"....kkkk....",
		"..kkbbrrkk..",
		".kbbbbrrrrk.",
		".kbbbbrrrrk.",
		"kbbbbbrrrrrk",
		"kbbbbbkkkkkk",
		"kbbbbbyyyyyk",
		".kbbbbyyyyk.",
		".kbbbbyyyyk.",
		"..kkbbyykk..",
		"....kkkk....",
	],
	"megaphone": [
		"............",
		".........kk.",
		"......kkkrk.",
		"...kkkrrrrk.",
		".kkrrrrrrrk.",
		"kwkrrrrrrrk.",
		"kwkrrrrrrrk.",
		".kkRRRRRRRk.",
		"...kkkRRRRk.",
		"...kNk.kkRk.",
		"...kNk...kk.",
		"....k.......",
	],
	"haggle": [
		"............",
		".kkkkkkkkkk.",
		"kwwwwwwwwwwk",
		"kwwwwkywwwwk",
		"kwwwkyyywwwk",
		"kwwwwkyywwwk",
		"kwwwykyywwwk",
		"kwwwwyyywwwk",
		"kwwwwwkwwwWk",
		".kkkWkkkkkk.",
		"...kWk......",
		"...kk.......",
	],
	"crate": [
		"............",
		"............",
		"kkkkkkkkkkkk",
		"kmmmmmmmmmmk",
		"knnnnnnnnnnk",
		"kkkkkkkkkkkk",
		"kmmmmmmmmmmk",
		"knnnnnnnnnnk",
		"kkkkkkkkkkkk",
		"kmmmmmmmmmmk",
		"knnnnnnnnnnk",
		"kkkkkkkkkkkk",
	],
	"phone": [
		"............",
		"...kkkkkk...",
		"..koooooOk..",
		".koooooooOk.",
		".kokkkkkkOk.",
		".kok.....k..",
		".kok..kk.k..",
		".kok.kqqkk..",
		".kok.kqqk...",
		".kok..kk....",
		"..kk...k....",
		"............",
	],
	"stall": [
		"............",
		"rrwwrrwwrrww",
		"rrwwrrwwrrww",
		"RRWWRRWWRRWW",
		".r.w.r.w.r.w",
		".k........k.",
		".k........k.",
		"kkkkkkkkkkkk",
		"knmnmnmnmnmk",
		"kkkkkkkkkkkk",
		".k........k.",
		".k........k.",
	],
	"hammer": [
		"............",
		"..kkkkkk....",
		".kgggggWk...",
		".kqgggggkk..",
		"..kkknkkk...",
		"....knk.....",
		"....knk.....",
		"....knk.....",
		"....knk.....",
		"....kNk.....",
		"....kNk.....",
		".....k......",
	],
	"booklet": [
		"............",
		".kkkkkkkkk..",
		".ktttttttkk.",
		".ktkkkkktkTk",
		".ktttttttkTk",
		".ktkkktttkTk",
		".ktttttttkTk",
		".ktkkkkktkTk",
		".ktttttttkTk",
		".kkkkkkkkkTk",
		"..kTTTTTTTTk",
		"..kkkkkkkkkk",
	],
	"help": [
		"............",
		"...kkkkk....",
		"..kbbbbbk...",
		".kbbwwwbbk..",
		".kbwbbbwbk..",
		".kbbbbwbbk..",
		".kbbbwbbbk..",
		".kbbbbbbbk..",
		".kbbbwbbbk..",
		"..kbbbbbk...",
		"...kkkkk....",
		"............",
	],
	"check": [
		"............",
		"..........kk",
		".........kGk",
		"........kGk.",
		".kk....kGk..",
		"kGGk..kGk...",
		".kGGkkGk....",
		"..kGGGk.....",
		"...kGk......",
		"....k.......",
		"............",
		"............",
	],
	"cross": [
		"............",
		".kk.....kk..",
		"krrk...krrk.",
		".krrk.krrk..",
		"..krrkrrk...",
		"...krrrk....",
		"..krrkrrk...",
		".krrk.krrk..",
		"krrk...krrk.",
		".kk.....kk..",
		"............",
		"............",
	],
	"heart": [
		"............",
		".kkk...kkk..",
		"kprrk.krrrk.",
		"kprrrkrrrRk.",
		"krrrrrrrrRk.",
		"krrrrrrrRRk.",
		".krrrrrRRk..",
		"..krrrRRk...",
		"...krRRk....",
		"....kRk.....",
		".....k......",
		"............",
	],
	"happy": [
		"............",
		"...kkkkk....",
		"..kyyyyyk...",
		".kyykyykyk..",
		".kyykyykyk..",
		".kyyyyyyyk..",
		".kykyyyyky..",
		".kyykkkkyk..",
		"..kyyyyyk...",
		"...kkkkk....",
		"............",
		"............",
	],
	"angry": [
		"............",
		"...kkkkk....",
		"..krrrrrk...",
		".krkrrrkrk..",
		".krrkrkrrk..",
		".krkrrrkrk..",
		".krrrrrrrk..",
		".krrkkkrrk..",
		"..krkrrkk...",
		"...kkkkk....",
		"............",
		"............",
	],
	"pricey": [
		"............",
		"..k.....k...",
		".kGk...kGk..",
		"kGGGk.kGGGk.",
		"kGk..kkGk...",
		".kGk..kkGk..",
		"..kGk..kkGk.",
		"kGGGk.kGGGk.",
		".kGk...kGk..",
		"..k.....k...",
		"............",
		"............",
	],
	"tag": [
		"............",
		"......kkkkk.",
		".....krrrrk.",
		"....krrrwrk.",
		"...krrrrrrk.",
		"..krrwwrrk..",
		".krrrwrrk...",
		"krrwwrrk....",
		".krrrrk.....",
		"..krrk......",
		"...kk.......",
		"............",
	],
	"truck": [
		"............",
		"............",
		".kkkkkkkk...",
		".kwwwwwwkkkk",
		".kwwwwwwkcck",
		".kwwwwwwkcck",
		".kbbbbbbkbbk",
		".kbbbbbbbbbk",
		".kkkkkkkkkkk",
		"..kqk...kqk.",
		"..kkk...kkk.",
		"............",
	],
	"clock": [
		"............",
		"...kkkkk....",
		"..kwwkwwk...",
		".kwwwkwwwk..",
		".kwwwkwwwk..",
		".kwwwkkkwk..",
		".kwwwwwwwk..",
		".kwwwwwwWk..",
		"..kwwwwWk...",
		"...kkkkk....",
		"............",
		"............",
	],
	"pause": [
		"............",
		"..kkk.kkk...",
		"..kwk.kwk...",
		"..kwk.kwk...",
		"..kwk.kwk...",
		"..kwk.kwk...",
		"..kwk.kwk...",
		"..kwk.kwk...",
		"..kkk.kkk...",
		"............",
		"............",
		"............",
	],
	"play": [
		"............",
		"..kk........",
		"..kwk.......",
		"..kwwk......",
		"..kwwwk.....",
		"..kwwwwk....",
		"..kwwwk.....",
		"..kwwk......",
		"..kwk.......",
		"..kk........",
		"............",
		"............",
	],
	"menu": [
		"............",
		"............",
		".kkkkkkkkkk.",
		".kwwwwwwwwk.",
		".kkkkkkkkkk.",
		".kwwwwwwwwk.",
		".kkkkkkkkkk.",
		".kwwwwwwwwk.",
		".kkkkkkkkkk.",
		"............",
		"............",
		"............",
	],
	"person": [
		"............",
		"....kkkk....",
		"...kNNNNk...",
		"...kssssk...",
		"...kxssxk...",
		"...kssssk...",
		"....kkkk....",
		"..kkbbbbkk..",
		".kbbbbbbbbk.",
		".kbbbbbbbbk.",
		".kbbbbbbbbk.",
		".kkkkkkkkkk.",
	],
	"alert": [
		".....kk.....",
		"....kyyk....",
		"....kyyk....",
		"...kyykyk...",
		"...kyykyk...",
		"..kyyykyyk..",
		"..kyyykyyk..",
		".kyyyyyyyyk.",
		".kyyyykyyyk.",
		"kyyyyyyyyYYk",
		"kkkkkkkkkkkk",
		"............",
	],
	"key": [
		"............",
		".kkkkkkkkkk.",
		"kwwwwwwwwwWk",
		"kwWWWWWWWWgk",
		"kwWWWWWWWWgk",
		"kwWWWWWWWWgk",
		"kwWWWWWWWWgk",
		"kwWWWWWWWWgk",
		"kwggggggggqk",
		"kqqqqqqqqqqk",
		".kkkkkkkkkk.",
		"............",
	],
	"pin": [
		"....kkkk....",
		"...krrrrk...",
		"..krrwwrrk..",
		"..krwkkwrk..",
		"..krwkkwrk..",
		"..krrwwrrk..",
		"...krrrrk...",
		"...krrrrk...",
		"....krrk....",
		"....krrk....",
		".....kk.....",
		"............",
	],
}

## Flor da chita (7x7), usada no padrão do menu e nas molduras.
const CHITA_FLOWER := [
	"..rrr..",
	".rprrr.",
	"rrryrrr",
	"rryyyrR",
	"rrryrRR",
	".rrRRR.",
	"..RRR..",
]
const CHITA_LEAF := ["..G", ".GG", "GGd", "Gd."]


static func ascii(rows: Array, overrides: Dictionary = {}) -> Image:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, (r as String).length())
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var row: String = rows[y]
		for x in range(row.length()):
			var ch := row[x]
			if ch == ".":
				continue
			var col: Variant = overrides.get(ch, PAL.get(ch, null))
			if col != null:
				img.set_pixel(x, y, col)
	return img


static func product(pid: String) -> Image:
	if PRODUCTS.has(pid):
		return ascii(PRODUCTS[pid])
	return ascii(ICONS["crate"])


static func icon(id: String) -> Image:
	return ascii(ICONS.get(id, ICONS["help"]))


static func scaled(img: Image, k: int) -> Image:
	var out := img.duplicate() as Image
	out.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	return out


## Contorno automático (4 vizinhos) ao redor dos pixels opacos.
static func outline(img: Image, col: Color = OUTLINE) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var marks: Array[Vector2i] = []
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and img.get_pixel(nx, ny).a > 0.0 and img.get_pixel(nx, ny) != col:
					marks.append(Vector2i(x, y))
					break
	for m in marks:
		img.set_pixelv(m, col)


## ------------------------------------------------------------------ personagens
## look = {skin, hair, hair_style, shirt, pants, shoes, hat, hat_color, apron, skirt}
## dir: 0 = frente (baixo), 1 = costas (cima), 2 = lado (direita; esquerda = espelhado)
## frame: 0 parado, 1 e 2 passos.
const PERSON_W := 14
const PERSON_H := 21


static func person(look: Dictionary, dir: int, frame: int) -> Image:
	var img := Image.create(PERSON_W, PERSON_H, false, Image.FORMAT_RGBA8)
	var skin: Color = look.get("skin", Color("#e0ac69"))
	var skin_s := skin.darkened(0.16)
	var hair: Color = look.get("hair", Color("#3b2416"))
	var hair_l := hair.lightened(0.18)
	var shirt: Color = look.get("shirt", Color("#3d7fd6"))
	var shirt_s := shirt.darkened(0.25)
	var pants: Color = look.get("pants", Color("#3a4660"))
	var pants_s := pants.darkened(0.25)
	var shoes: Color = look.get("shoes", Color("#3a2418"))
	var eye := Color("#140c0c")
	var style: String = look.get("hair_style", "short")
	var hat: String = look.get("hat", "")
	var hat_c: Color = look.get("hat_color", Color("#e8b04a"))
	var apron: bool = look.get("apron", false)
	var skirt: bool = look.get("skirt", false)
	var ox := 1
	var oy := 2
	var px := func(x: int, y: int, c: Color) -> void:
		var X := x + ox
		var Y := y + oy
		if X >= 0 and Y >= 0 and X < PERSON_W and Y < PERSON_H:
			img.set_pixel(X, Y, c)
	var rc := func(x: int, y: int, w: int, h: int, c: Color) -> void:
		for yy in range(y, y + h):
			for xx in range(x, x + w):
				px.call(xx, yy, c)
	var lift_l := 1 if frame == 1 else 0
	var lift_r := 1 if frame == 2 else 0
	if dir == 2:
		# -------- perfil (olhando para a direita)
		if skirt:
			rc.call(3, 12, 7, 3, pants)
			rc.call(3, 14, 7, 1, pants_s)
			if frame == 0:
				rc.call(5, 15, 2, 1, skin)
				rc.call(5, 16, 3, 1, shoes)
			else:
				var f := 1 if frame == 1 else -1
				rc.call(5 + f, 15, 1, 1, skin)
				rc.call(5 - f, 15, 1, 1, skin_s)
				rc.call(5 + f, 16, 2, 1, shoes)
				rc.call(4 - f, 16, 2, 1, shoes)
		else:
			rc.call(4, 12, 5, 1, pants)
			if frame == 0:
				rc.call(5, 13, 3, 3, pants)
				rc.call(5, 16, 4, 1, shoes)
			else:
				var f := 1 if frame == 1 else -1
				rc.call(5 + f * 2, 13, 2, 3, pants)
				rc.call(5 - f, 13, 2, 3, pants_s)
				rc.call(5 + f * 2, 16, 3, 1, shoes)
				rc.call(4 - f, 16, 3, 1, shoes)
		rc.call(3, 7, 6, 5, shirt)
		rc.call(3, 7, 1, 5, shirt_s)
		if apron:
			rc.call(7, 8, 2, 5, Color("#f4f0e6"))
		var hand_x := 6 + (2 if frame == 1 else (-2 if frame == 2 else 0))
		rc.call(5, 7, 2, 3, shirt_s)
		px.call(hand_x, 10, skin)
		px.call(hand_x, 11, skin_s)
		rc.call(3, 0, 7, 7, skin)
		px.call(10, 4, skin)
		px.call(3, 0, Color(0, 0, 0, 0))
		px.call(9, 0, Color(0, 0, 0, 0))
		px.call(9, 6, Color(0, 0, 0, 0))
		px.call(8, 3, eye)
		px.call(9, 5, skin_s)
		_hair_side(rc, px, style, hair, hair_l)
		_hat_side(rc, px, hat, hat_c)
	else:
		# -------- frente / costas
		if skirt:
			rc.call(2, 12, 8, 3, pants)
			rc.call(2, 14, 8, 1, pants_s)
			rc.call(4, 15 - lift_l, 1, 1, skin)
			rc.call(7, 15 - lift_r, 1, 1, skin)
			rc.call(3, 16 - lift_l, 2, 1, shoes)
			rc.call(7, 16 - lift_r, 2, 1, shoes)
		else:
			rc.call(2, 12, 8, 1, pants)
			rc.call(3, 13, 2, 3 - lift_l, pants)
			rc.call(7, 13, 2, 3 - lift_r, pants_s)
			rc.call(3, 16 - lift_l, 2, 1, shoes)
			rc.call(7, 16 - lift_r, 2, 1, shoes)
		rc.call(2, 7, 8, 5, shirt)
		rc.call(9, 7, 1, 5, shirt_s)
		rc.call(2, 11, 8, 1, shirt_s)
		if apron and dir == 0:
			rc.call(3, 8, 6, 5, Color("#f4f0e6"))
			rc.call(8, 8, 1, 5, Color("#d8d0c0"))
		if dir == 0:
			px.call(5, 7, skin)
			px.call(6, 7, skin)
		# braços balançando
		var al := 1 if frame == 2 else (-1 if frame == 1 else 0)
		rc.call(1, 7, 1, 3, shirt)
		rc.call(10, 7, 1, 3, shirt_s)
		px.call(1, 10 + al, skin)
		px.call(10, 10 - al, skin_s)
		# cabeça
		rc.call(2, 0, 8, 7, skin)
		px.call(2, 0, Color(0, 0, 0, 0))
		px.call(9, 0, Color(0, 0, 0, 0))
		px.call(2, 6, Color(0, 0, 0, 0))
		px.call(9, 6, Color(0, 0, 0, 0))
		rc.call(8, 1, 1, 5, skin_s)
		if dir == 0:
			px.call(4, 3, eye)
			px.call(7, 3, eye)
			px.call(5, 5, skin_s)
			px.call(6, 5, skin_s)
		_hair_front(rc, px, style, hair, hair_l, dir == 1)
		_hat_front(rc, px, hat, hat_c, dir == 1)
	outline(img)
	return img


static func _hair_front(rc: Callable, px: Callable, style: String, hair: Color, hair_l: Color, back: bool) -> void:
	match style:
		"bald":
			rc.call(2, 2, 1, 2, hair)
			rc.call(9, 2, 1, 2, hair)
			if back:
				rc.call(2, 3, 8, 2, hair)
		"long":
			rc.call(2, -1, 8, 3, hair)
			rc.call(1, 1, 1, 8, hair)
			rc.call(10, 1, 1, 8, hair)
			rc.call(2, 2, 1, 3, hair)
			rc.call(9, 2, 1, 3, hair)
			rc.call(3, -1, 3, 1, hair_l)
			if back:
				rc.call(2, 2, 8, 7, hair)
		"curly":
			rc.call(1, -2, 10, 4, hair)
			rc.call(0, 0, 1, 4, hair)
			rc.call(11, 0, 1, 4, hair)
			rc.call(1, 2, 1, 3, hair)
			rc.call(10, 2, 1, 3, hair)
			for p in [Vector2i(2, -2), Vector2i(5, -2), Vector2i(8, -2), Vector2i(3, 0), Vector2i(7, 0)]:
				px.call(p.x, p.y, hair_l)
			if back:
				rc.call(1, 2, 10, 4, hair)
		"bun":
			rc.call(2, -1, 8, 3, hair)
			rc.call(4, -3, 4, 2, hair)
			rc.call(2, 2, 1, 2, hair)
			rc.call(9, 2, 1, 2, hair)
			px.call(5, -3, hair_l)
			if back:
				rc.call(2, 2, 8, 3, hair)
		_:
			rc.call(2, -1, 8, 3, hair)
			rc.call(2, 2, 1, 2, hair)
			rc.call(9, 2, 1, 2, hair)
			rc.call(3, -1, 3, 1, hair_l)
			if back:
				rc.call(2, 2, 8, 3, hair)


static func _hair_side(rc: Callable, px: Callable, style: String, hair: Color, hair_l: Color) -> void:
	match style:
		"bald":
			rc.call(3, 2, 2, 2, hair)
		"long":
			rc.call(3, -1, 7, 2, hair)
			rc.call(2, 0, 4, 9, hair)
			rc.call(4, -1, 3, 1, hair_l)
		"curly":
			rc.call(2, -2, 9, 3, hair)
			rc.call(1, 0, 5, 5, hair)
			px.call(4, -2, hair_l)
			px.call(7, -2, hair_l)
		"bun":
			rc.call(3, -1, 7, 2, hair)
			rc.call(2, 0, 3, 4, hair)
			rc.call(1, -2, 3, 3, hair)
		_:
			rc.call(3, -1, 7, 2, hair)
			rc.call(3, 1, 3, 3, hair)
			rc.call(4, -1, 3, 1, hair_l)


static func _hat_front(rc: Callable, px: Callable, hat: String, c: Color, back: bool) -> void:
	match hat:
		"palha":
			rc.call(3, -3, 6, 3, c)
			rc.call(3, -1, 6, 1, Color("#9e2a24"))
			rc.call(0, 0, 12, 1, c.darkened(0.12))
			px.call(4, -3, c.lightened(0.2))
		"bone":
			rc.call(2, -2, 8, 3, c)
			px.call(4, -2, c.lightened(0.25))
			if not back:
				rc.call(3, 1, 6, 1, c.darkened(0.3))
		"lenco":
			rc.call(2, -2, 8, 4, c)
			rc.call(3, -1, 1, 1, c.lightened(0.3))
			rc.call(7, 0, 1, 1, c.lightened(0.3))
			if back:
				rc.call(5, 2, 2, 2, c.darkened(0.2))


static func _hat_side(rc: Callable, px: Callable, hat: String, c: Color) -> void:
	match hat:
		"palha":
			rc.call(4, -3, 5, 3, c)
			rc.call(4, -1, 5, 1, Color("#9e2a24"))
			rc.call(1, 0, 11, 1, c.darkened(0.12))
		"bone":
			rc.call(3, -2, 7, 3, c)
			rc.call(9, 0, 3, 1, c.darkened(0.3))
		"lenco":
			rc.call(3, -2, 7, 4, c)
			rc.call(2, 1, 2, 2, c.darkened(0.2))


## Gera uma aparência aleatória coerente (pele, cabelo, roupa, chapéu).
static func random_look(rng: RandomNumberGenerator, shirt: Color = Color.TRANSPARENT) -> Dictionary:
	var skins := [Color("#f3c9a0"), Color("#e0ac79"), Color("#c68650"), Color("#a86b3c"), Color("#7d4a26"), Color("#5c341b")]
	var hairs := [Color("#1d1210"), Color("#3b2416"), Color("#6b3e1e"), Color("#a8743e"), Color("#d8c08a"), Color("#c9c2b8"), Color("#8e2a1a")]
	var styles := ["short", "short", "long", "curly", "bun", "bald"]
	var pants := [Color("#3a4660"), Color("#2b3a55"), Color("#5a4a3a"), Color("#6e6a60"), Color("#3c5a3a"), Color("#7a3a3a")]
	var style: String = styles[rng.randi_range(0, styles.size() - 1)]
	var look := {
		"skin": skins[rng.randi_range(0, skins.size() - 1)],
		"hair": hairs[rng.randi_range(0, hairs.size() - 1)],
		"hair_style": style,
		"shirt": shirt if shirt.a > 0.0 else Color.from_hsv(rng.randf(), rng.randf_range(0.35, 0.7), rng.randf_range(0.6, 0.9)),
		"pants": pants[rng.randi_range(0, pants.size() - 1)],
		"skirt": (style == "long" or style == "bun") and rng.randf() < 0.55,
	}
	var r := rng.randf()
	if r < 0.18:
		look["hat"] = "palha"
		look["hat_color"] = Color("#e8b04a")
	elif r < 0.32:
		look["hat"] = "bone"
		look["hat_color"] = [Color("#d63c2f"), Color("#26498a"), Color("#f2f2f2"), Color("#2e6b2f")][rng.randi_range(0, 3)]
	elif r < 0.40 and style != "bald":
		look["hat"] = "lenco"
		look["hat_color"] = [Color("#e84393"), Color("#f7d046"), Color("#9a5bc4")][rng.randi_range(0, 2)]
	return look


## ------------------------------------------------------------------ cenário
static func tree(kind: String, seed_value: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var img := Image.create(26, 30, false, Image.FORMAT_RGBA8)
	var trunk := Color("#6b4426")
	for y in range(18, 28):
		for x in range(11, 15):
			img.set_pixel(x, y, trunk if x < 14 else trunk.darkened(0.25))
	img.set_pixel(10, 27, trunk)
	img.set_pixel(15, 27, trunk.darkened(0.25))
	var base: Color
	var dark: Color
	var light: Color
	match kind:
		"ipe_amarelo":
			base = Color("#f2c230")
			dark = Color("#c98d1a")
			light = Color("#fff09a")
		"ipe_roxo":
			base = Color("#c86fb6")
			dark = Color("#8e3f86")
			light = Color("#f2b6e4")
		_:
			base = Color("#4a9a3a")
			dark = Color("#2e6b2f")
			light = Color("#8fcf4a")
	var blobs := [Vector2(13, 11), Vector2(8, 13), Vector2(18, 13), Vector2(10, 7), Vector2(16, 7), Vector2(13, 15)]
	for b in blobs:
		var r := rng.randf_range(4.5, 6.0)
		for y in range(26):
			for x in range(26):
				if Vector2(x, y).distance_to(b) <= r:
					img.set_pixel(x, y, base)
	for y in range(26):
		for x in range(26):
			var c := img.get_pixel(x, y)
			if c != base:
				continue
			var shade := (x - 13) * 0.6 + (y - 11) * 1.0
			if shade > 5.5 or (shade > 3.0 and (x + y) % 2 == 0):
				img.set_pixel(x, y, dark)
			elif shade < -6.0 or (shade < -4.0 and (x + y) % 2 == 0):
				img.set_pixel(x, y, light)
	if kind != "mangueira":
		for i in range(6):
			img.set_pixel(rng.randi_range(6, 20), rng.randi_range(4, 17), Color("#4a9a3a"))
	outline(img)
	return img


static func palm() -> Image:
	var img := Image.create(28, 34, false, Image.FORMAT_RGBA8)
	for y in range(10, 33):
		var x := 13 + int(sin(y * 0.25) * 1.2)
		var c := Color("#8a6a42") if y % 3 != 0 else Color("#6b4f30")
		img.set_pixel(x, y, c)
		img.set_pixel(x + 1, y, c.darkened(0.2))
	var fronds := [Vector2(-1, -0.2), Vector2(1, -0.2), Vector2(-0.8, 0.5), Vector2(0.8, 0.5), Vector2(-0.3, -1), Vector2(0.4, -1)]
	for f in fronds:
		var d: Vector2 = (f as Vector2).normalized()
		for t in range(13):
			var p := Vector2(13.5, 10) + d * t + Vector2(0, t * t * 0.03)
			var c := Color("#4a9a3a") if t < 9 else Color("#2e6b2f")
			img.set_pixel(clampi(int(p.x), 0, 27), clampi(int(p.y), 0, 33), c)
			var n := Vector2(-d.y, d.x)
			if t > 2 and t % 2 == 0:
				var q := p + n
				img.set_pixel(clampi(int(q.x), 0, 27), clampi(int(q.y), 0, 33), Color("#8fcf4a"))
	for c2 in [Vector2i(12, 11), Vector2i(15, 11), Vector2i(13, 12)]:
		img.set_pixelv(c2, Color("#6b4426"))
	outline(img)
	return img


const KOMBI := [
	"......kkkkkkkkkkkkkkkkkkk.....",
	".....kwwwwwwwwwwwwwwwwwwwk....",
	"....kwckwckwckwckwckwckwwkk...",
	"....kwckwckwckwckwckwckwcckk..",
	"....kwwwwwwwwwwwwwwwwwwwwcccck",
	"....kbbbbbbbbbbbbbbbbbbbbbbbbk",
	"....kbbbbbbbbbbbbbbbbbbbbbbwbk",
	"....kbbbbbbbbbbbbbbbbbbbbbbbbk",
	"....kBBkkkBBBBBBBBBBBkkkBBBBBk",
	".....kkqqqkkkkkkkkkkkqqqkkkkk.",
	"......kqWqk.........kqWqk.....",
	".......kkk...........kkk......",
]

const OREHLAO := [
	"...kkkkkkk...",
	"..kooooooOk..",
	".kozoooooOOk.",
	"kozooooooOOOk",
	"kooo.....OOOk",
	"koo.......OOk",
	"koo.kkkk..OOk",
	"koo.kqqk..OOk",
	"koo.kqqk..OOk",
	"koo..kk...OOk",
	"kkk.......kkk",
	".....kqk.....",
	".....kqk.....",
	".....kqk.....",
	".....kqk.....",
	"....kqqqk....",
	"...kkkkkkk...",
]


static func kombi() -> Image:
	return ascii(KOMBI)


static func orelhao() -> Image:
	return ascii(OREHLAO)


## ------------------------------------------------------------------ pisos (já ampliados 3x)
static func tile(kind: String) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	match kind:
		"grass":
			img.fill(Color("#79b443"))
			for i in range(70):
				var x := rng.randi_range(0, n - 1)
				var y := rng.randi_range(0, n - 2)
				img.set_pixel(x, y, Color("#5e9a35"))
				img.set_pixel(x, (y + 1) % n, Color("#5e9a35"))
			for i in range(40):
				img.set_pixel(rng.randi_range(0, n - 1), rng.randi_range(0, n - 1), Color("#93c95a"))
			for i in range(3):
				var x := rng.randi_range(1, n - 2)
				var y := rng.randi_range(1, n - 2)
				var fc: Color = [Color("#fff6e0"), Color("#f7d046"), Color("#f7a29a")][i % 3]
				img.set_pixel(x, y, fc)
		"cobble":
			img.fill(Color("#7d776c"))
			var y := 0
			var row := 0
			while y < n:
				var h := 6
				var x := (row % 2) * 4
				while x < n + 8:
					var w := 7 + rng.randi_range(0, 2)
					var base := Color("#a8a091").lerp(Color("#bdb5a3"), rng.randf())
					for yy in range(y + 1, mini(y + h, n)):
						for xx in range(x + 1, x + w):
							img.set_pixel(posmod(xx, n), yy, base)
					for xx in range(x + 1, x + w):
						img.set_pixel(posmod(xx, n), mini(y + 1, n - 1), base.lightened(0.12))
					x += w
				y += h
				row += 1
		"asphalt":
			img.fill(Color("#4b4a4f"))
			for i in range(90):
				img.set_pixel(rng.randi_range(0, n - 1), rng.randi_range(0, n - 1), Color("#57565c") if i % 2 == 0 else Color("#403f44"))
		"calcada":
			for y in range(n):
				for x in range(n):
					var v := sin((x + sin(y * TAU / 16.0) * 2.5) * TAU / 8.0)
					img.set_pixel(x, y, Color("#3a3634") if v > 0.45 else Color("#ece4d0"))
		"concrete":
			img.fill(Color("#cfc7b8"))
			for i in range(60):
				img.set_pixel(rng.randi_range(0, n - 1), rng.randi_range(0, n - 1), Color("#c2b9a8"))
			for x in range(n):
				img.set_pixel(x, 0, Color("#b0a796"))
			for y in range(n):
				img.set_pixel(0, y, Color("#b0a796"))
		"wood":
			for y in range(n):
				var plank := y / 8
				var base := Color("#a8743e") if plank % 2 == 0 else Color("#9a6a36")
				for x in range(n):
					var c := base
					if y % 8 == 0:
						c = Color("#5e3a1c")
					elif (x * 7 + plank * 13) % 23 == 0:
						c = base.darkened(0.15)
					img.set_pixel(x, y, c)
		"roof":
			for y in range(n):
				for x in range(n):
					var ry := y % 6
					var rx := (x + (y / 6 % 2) * 3) % 6
					var c := Color("#c4572e")
					if ry == 5:
						c = Color("#7e3016")
					elif rx == 0:
						c = Color("#9e4022")
					elif ry < 2 and rx < 4:
						c = Color("#de7a4a")
					img.set_pixel(x, y, c)
		"chita":
			img = Image.create(48, 48, false, Image.FORMAT_RGBA8)
			img.fill(Color("#2a63ad"))
			for i in range(60):
				img.set_pixel(rng.randi_range(0, 47), rng.randi_range(0, 47), Color("#3572c0"))
			var flowers := [
				[Vector2(10, 10), 6.0, Color("#e04a35"), Color("#f7d046")],
				[Vector2(34, 16), 5.0, Color("#f7d046"), Color("#e04a35")],
				[Vector2(20, 34), 6.5, Color("#fff6e0"), Color("#e04a35")],
				[Vector2(42, 40), 4.5, Color("#f58fb0"), Color("#fff09a")],
				[Vector2(2, 30), 4.0, Color("#e04a35"), Color("#fff09a")],
			]
			for f in flowers:
				_leaf(img, f[0] + Vector2(f[1] * 0.9, f[1] * 0.6), 1.0)
				_leaf(img, f[0] + Vector2(-f[1] * 0.8, f[1] * 0.8), -1.0)
			for f in flowers:
				_flower(img, f[0], f[1], f[2], f[3])
			return scaled(img, 3)
	return scaled(img, 3)


static func _flower(img: Image, c: Vector2, r: float, petal: Color, center: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var dark := petal.darkened(0.3)
	var light := petal.lightened(0.35)
	var ri := int(ceil(r + 2))
	for dy in range(-ri, ri + 1):
		for dx in range(-ri, ri + 1):
			var d := Vector2(dx, dy)
			var ang := d.angle()
			var rr := r * (0.72 + 0.28 * absf(cos(ang * 2.5)))
			var dist := d.length()
			if dist > rr:
				continue
			var col := petal
			if dist <= r * 0.32:
				col = center if (dx + dy) % 3 != 0 else center.darkened(0.25)
			elif dist > rr - 1.0:
				col = dark
			elif dx + dy < -r * 0.5:
				col = light
			elif dx + dy > r * 0.6:
				col = petal.darkened(0.12)
			img.set_pixel(posmod(int(c.x) + dx, w), posmod(int(c.y) + dy, h), col)


static func _leaf(img: Image, c: Vector2, side: float) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for t in range(-4, 5):
		for k in range(-1, 2):
			var p := c + Vector2(t, t * 0.5 * side + k)
			var col := Color("#3f9a3a") if k <= 0 else Color("#246b2a")
			if absi(t) == 4 and k != 0:
				continue
			img.set_pixel(posmod(int(p.x), w), posmod(int(p.y), h), col)


static func _stamp(img: Image, rows: Array, ox: int, oy: int, over: Dictionary = {}) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(rows.size()):
		var row: String = rows[y]
		for x in range(row.length()):
			if row[x] == ".":
				continue
			var col: Color = over.get(row[x], PAL[row[x]])
			img.set_pixel(posmod(ox + x, w), posmod(oy + y, h), col)


## ------------------------------------------------------------------ peças de interface (9-patch, 3x)
static func ui_panel() -> Image:
	var n := 16
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var paper := Color("#f6e7c1")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	img.fill(paper)
	for i in range(14):
		img.set_pixel(rng.randi_range(4, 11), rng.randi_range(4, 11), Color("#efdcb0"))
	var wood := Color("#7a4a26")
	var wood_d := Color("#4e2c16")
	for i in range(n):
		for t in range(3):
			var c := wood if t == 1 else wood_d
			img.set_pixel(i, t, c)
			img.set_pixel(i, n - 1 - t, c)
			img.set_pixel(t, i, c)
			img.set_pixel(n - 1 - t, i, c)
	for i in range(3, n - 3):
		img.set_pixel(i, 3, Color("#e3cc98"))
		img.set_pixel(3, i, Color("#e3cc98"))
	for p in [Vector2i(0, 0), Vector2i(n - 1, 0), Vector2i(0, n - 1), Vector2i(n - 1, n - 1)]:
		img.set_pixelv(p, Color(0, 0, 0, 0))
	for p in [Vector2i(1, 1), Vector2i(n - 2, 1), Vector2i(1, n - 2), Vector2i(n - 2, n - 2)]:
		img.set_pixelv(p, Color("#e8b04a"))
	return scaled(img, 3)


static func ui_button(state: String) -> Image:
	var w := 12
	var h := 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base := Color("#d8642a")
	match state:
		"hover":
			base = Color("#ea7a36")
		"pressed":
			base = Color("#b44e1e")
		"disabled":
			base = Color("#b9a88c")
		"green":
			base = Color("#4a9a3a")
	var top := base.lightened(0.22)
	var bottom := base.darkened(0.3)
	img.fill(Color(0, 0, 0, 0))
	for y in range(h):
		for x in range(w):
			var c := base
			var edge := x == 0 or y == 0 or x == w - 1 or y == h - 1
			if edge:
				c = OUTLINE
			elif state != "pressed" and y >= h - 3:
				c = bottom
			elif state == "pressed" and y == 1:
				c = bottom
			elif y == 1 or (state != "pressed" and y == 2 and (x == 1 or x == w - 2)):
				c = top
			img.set_pixel(x, y, c)
	for p in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]:
		img.set_pixelv(p, Color(0, 0, 0, 0))
	return scaled(img, 3)


static func ui_board() -> Image:
	## Lousa de giz (HUD): verde-escuro com moldura de madeira.
	var n := 12
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color("#2f4a3a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(8):
		img.set_pixel(rng.randi_range(3, 8), rng.randi_range(3, 8), Color("#36523f"))
	for i in range(n):
		for t in range(2):
			var c := Color("#8a5a32") if t == 1 else OUTLINE
			img.set_pixel(i, t, c)
			img.set_pixel(i, n - 1 - t, c)
			img.set_pixel(t, i, c)
			img.set_pixel(n - 1 - t, i, c)
	for p in [Vector2i(0, 0), Vector2i(n - 1, 0), Vector2i(0, n - 1), Vector2i(n - 1, n - 1)]:
		img.set_pixelv(p, Color(0, 0, 0, 0))
	return scaled(img, 3)


static func ui_cardboard() -> Image:
	## Papelão (avisos e plaquinhas).
	var n := 12
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color("#d2a868"))
	for y in range(2, n - 2, 3):
		for x in range(2, n - 2):
			img.set_pixel(x, y, Color("#c89a5a"))
	for i in range(n):
		img.set_pixel(i, 0, OUTLINE)
		img.set_pixel(i, n - 1, OUTLINE)
		img.set_pixel(0, i, OUTLINE)
		img.set_pixel(n - 1, i, OUTLINE)
		img.set_pixel(i, n - 2, Color("#a87a40"))
	for p in [Vector2i(0, 0), Vector2i(n - 1, 0), Vector2i(0, n - 1), Vector2i(n - 1, n - 1)]:
		img.set_pixelv(p, Color(0, 0, 0, 0))
	return scaled(img, 3)


static func ui_toldo_strip(color: Color) -> Image:
	## Faixa de toldo listrado com borda ondulada (repete na horizontal).
	var w := 16
	var h := 9
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cream := Color("#f6ecd6")
	for y in range(h):
		for x in range(w):
			var c := color if (x / 4) % 2 == 0 else cream
			if y >= 6:
				var cx := (x % 4) - 1.5
				if (y - 6) * 2.0 > 2.2 - absf(cx) * 0.9 + 1.0:
					continue
			if y == 5:
				c = c.darkened(0.15)
			img.set_pixel(x, y, c)
	return scaled(img, 3)
