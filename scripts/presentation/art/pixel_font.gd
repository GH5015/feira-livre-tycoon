class_name PixelFont
extends RefCounted
## "Feirante" — fonte pixel própria do jogo, desenhada glifo a glifo, com acentos do português.
## Gerada em tempo de execução como FontFile bitmap (sem arquivos externos).
## Célula: 1 linha de respiro + 2 de acento + 7 de altura de maiúscula + 2 de descendente = 12.

const BASE_SIZE := 8          ## tamanho nominal; escalas inteiras: 16 = 2x, 24 = 3x...
const ASCENT := 10
const DESCENT := 2
const CELL_H := 12
const CAP_TOP := 3            ## linha da célula onde começa a caixa de maiúsculas
const ACC_UPPER := 1          ## linha dos acentos de maiúsculas
const ACC_LOWER := 3          ## linha dos acentos de minúsculas

## Glifos na caixa de 7 linhas (linhas extras = descendentes). '#' = tinta.
const GLYPHS := {
	"A": ".##.|#..#|#..#|####|#..#|#..#|#..#",
	"B": "###.|#..#|#..#|###.|#..#|#..#|###.",
	"C": ".##.|#..#|#...|#...|#...|#..#|.##.",
	"D": "###.|#..#|#..#|#..#|#..#|#..#|###.",
	"E": "####|#...|#...|###.|#...|#...|####",
	"F": "####|#...|#...|###.|#...|#...|#...",
	"G": ".##.|#..#|#...|#.##|#..#|#..#|.###",
	"H": "#..#|#..#|#..#|####|#..#|#..#|#..#",
	"I": "###|.#.|.#.|.#.|.#.|.#.|###",
	"J": "..##|...#|...#|...#|#..#|#..#|.##.",
	"K": "#..#|#..#|#.#.|##..|#.#.|#..#|#..#",
	"L": "#...|#...|#...|#...|#...|#...|####",
	"M": "#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#",
	"N": "#..#|##.#|##.#|#.##|#.##|#..#|#..#",
	"O": ".###.|#...#|#...#|#...#|#...#|#...#|.###.",
	"P": "###.|#..#|#..#|###.|#...|#...|#...",
	"Q": ".###.|#...#|#...#|#...#|#.#.#|#..#.|.##.#",
	"R": "###.|#..#|#..#|###.|#.#.|#..#|#..#",
	"S": ".###|#...|#...|.##.|...#|...#|###.",
	"T": "#####|..#..|..#..|..#..|..#..|..#..|..#..",
	"U": "#..#|#..#|#..#|#..#|#..#|#..#|.##.",
	"V": "#...#|#...#|#...#|#...#|.#.#.|.#.#.|..#..",
	"W": "#...#|#...#|#...#|#.#.#|#.#.#|##.##|#...#",
	"X": "#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#",
	"Y": "#...#|#...#|.#.#.|..#..|..#..|..#..|..#..",
	"Z": "####|...#|..#.|.#..|#...|#...|####",
	"a": "....|....|.##.|...#|.###|#..#|.###",
	"b": "#...|#...|###.|#..#|#..#|#..#|###.",
	"c": "...|...|.##|#..|#..|#..|.##",
	"d": "...#|...#|.###|#..#|#..#|#..#|.###",
	"e": "....|....|.##.|#..#|####|#...|.##.",
	"f": "..#|.#.|###|.#.|.#.|.#.|.#.",
	"g": "....|....|.###|#..#|#..#|#..#|.###|...#|.##.",
	"h": "#...|#...|###.|#..#|#..#|#..#|#..#",
	"i": "#|.|#|#|#|#|#",
	"ı": ".|.|#|#|#|#|#",
	"j": ".#|..|.#|.#|.#|.#|.#|.#|#.",
	"k": "#...|#...|#..#|#.#.|##..|#.#.|#..#",
	"l": "#.|#.|#.|#.|#.|#.|.#",
	"m": ".....|.....|####.|#.#.#|#.#.#|#.#.#|#.#.#",
	"n": "....|....|###.|#..#|#..#|#..#|#..#",
	"o": "....|....|.##.|#..#|#..#|#..#|.##.",
	"p": "....|....|###.|#..#|#..#|#..#|###.|#...|#...",
	"q": "....|....|.###|#..#|#..#|#..#|.###|...#|...#",
	"r": "...|...|#.#|##.|#..|#..|#..",
	"s": "....|....|.###|#...|.##.|...#|###.",
	"t": ".#.|.#.|###|.#.|.#.|.#.|..#",
	"u": "....|....|#..#|#..#|#..#|#..#|.###",
	"v": ".....|.....|#...#|#...#|.#.#.|.#.#.|..#..",
	"w": ".....|.....|#...#|#...#|#.#.#|#.#.#|.#.#.",
	"x": "....|....|#..#|#..#|.##.|#..#|#..#",
	"y": "....|....|#..#|#..#|#..#|#..#|.###|...#|.##.",
	"z": "....|....|####|..#.|.#..|#...|####",
	"0": ".##.|#..#|#.##|#..#|##.#|#..#|.##.",
	"1": ".#.|##.|.#.|.#.|.#.|.#.|###",
	"2": ".##.|#..#|...#|..#.|.#..|#...|####",
	"3": "###.|...#|...#|.##.|...#|...#|###.",
	"4": "#..#|#..#|#..#|####|...#|...#|...#",
	"5": "####|#...|#...|###.|...#|...#|###.",
	"6": ".##.|#...|#...|###.|#..#|#..#|.##.",
	"7": "####|...#|...#|..#.|.#..|.#..|.#..",
	"8": ".##.|#..#|#..#|.##.|#..#|#..#|.##.",
	"9": ".##.|#..#|#..#|.###|...#|...#|.##.",
	".": ".|.|.|.|.|.|#",
	",": ".|.|.|.|.|.|#|#",
	":": ".|.|#|.|.|#|.",
	";": ".|.|#|.|.|#|#",
	"!": "#|#|#|#|#|.|#",
	"?": ".##.|#..#|...#|..#.|.#..|....|.#..",
	"'": "#|#|.|.|.|.|.",
	"\"": "#.#|#.#|...|...|...|...|...",
	"-": "...|...|...|###|...|...|...",
	"+": "...|...|.#.|###|.#.|...|...",
	"=": "...|...|###|...|###|...|...",
	"/": "...#|...#|..#.|.##.|.#..|#...|#...",
	"\\": "#...|#...|.#..|.##.|..#.|...#|...#",
	"(": ".#|#.|#.|#.|#.|#.|.#",
	")": "#.|.#|.#|.#|.#|.#|#.",
	"[": "##|#.|#.|#.|#.|#.|##",
	"]": "##|.#|.#|.#|.#|.#|##",
	"%": "##..#|##.#.|...#.|..#..|.#...|.#.##|#..##",
	"$": "..#..|.####|#.#..|.###.|..#.#|####.|..#..",
	"#": ".#.#.|#####|.#.#.|.#.#.|#####|.#.#.|.....",
	"&": ".##..|#..#.|#.#..|.#...|#.#.#|#..#.|.##.#",
	"*": "...|#.#|.#.|#.#|...|...|...",
	"_": "....|....|....|....|....|....|####",
	"<": "...#|..#.|.#..|#...|.#..|..#.|...#",
	">": "#...|.#..|..#.|...#|..#.|.#..|#...",
	"@": ".###.|#...#|#.###|#.#.#|#.###|#....|.###.",
	"~": "....|....|.#.#|#.#.|....|....|....",
	"^": ".#.|#.#|...|...|...|...|...",
	"|": "#|#|#|#|#|#|#",
	"·": ".|.|.|#|.|.|.",
	"×": "...|...|#.#|.#.|#.#|...|...",
	"–": "....|....|....|####|....|....|....",
	"—": "......|......|......|######|......|......|......",
	"−": "...|...|...|###|...|...|...",
	"…": ".....|.....|.....|.....|.....|.....|#.#.#",
	"→": ".....|.....|...#.|#####|...#.|.....|.....",
	"▶": "#...|##..|###.|####|###.|##..|#...",
	"●": ".....|.###.|#####|#####|#####|.###.|.....",
	"★": "..#..|..#..|#####|.###.|.#.#.|#...#|.....",
	"✔": ".....|....#|...##|#.##.|###..|.#...|.....",
	"✕": ".....|#...#|.#.#.|..#..|.#.#.|#...#|.....",
	"✖": ".....|#...#|.#.#.|..#..|.#.#.|#...#|.....",
	"⚠": "..#..|.#.#.|.#.#.|#.#.#|#...#|#.#.#|#####",
	"⚔": "#...#|.#.#.|..#..|.#.#.|#...#|.....|.....",
	"☰": "####|....|####|....|####|....|....",
	"⏸": "##.##|##.##|##.##|##.##|##.##|.....|.....",
	"♥": ".....|##.##|#####|#####|.###.|..#..|.....",
	"°": ".#.|#.#|.#.|...|...|...|...",
	"º": ".#.|#.#|.#.|...|###|...|...",
	"ª": ".##|#.#|.##|...|###|...|...",
	"§": ".###|#...|.##.|#..#|.##.|...#|###.",
	"«": ".....|.....|.#.#.|#.#..|.#.#.|.....|.....",
	"»": ".....|.....|.#.#.|..#.#|.#.#.|.....|.....",
	"€": ".###|#...|###.|#...|###.|#...|.###",
}

const ACCENTS := {
	"acute": ["..#", ".#."],
	"grave": ["#..", ".#."],
	"circ": [".#.", "#.#"],
	"tilde": [".#.#", "#.#."],
	"diaer": ["...", "#.#"],
	"cedil": [".#.", "#.."],
}

const COMPOSED := {
	"á": ["a", "acute"], "à": ["a", "grave"], "â": ["a", "circ"], "ã": ["a", "tilde"], "ä": ["a", "diaer"],
	"é": ["e", "acute"], "è": ["e", "grave"], "ê": ["e", "circ"], "ë": ["e", "diaer"],
	"í": ["ı", "acute"], "ì": ["ı", "grave"], "î": ["ı", "circ"], "ï": ["ı", "diaer"],
	"ó": ["o", "acute"], "ò": ["o", "grave"], "ô": ["o", "circ"], "õ": ["o", "tilde"], "ö": ["o", "diaer"],
	"ú": ["u", "acute"], "ù": ["u", "grave"], "û": ["u", "circ"], "ü": ["u", "diaer"],
	"ñ": ["n", "tilde"], "ç": ["c", "cedil"],
	"Á": ["A", "acute"], "À": ["A", "grave"], "Â": ["A", "circ"], "Ã": ["A", "tilde"], "Ä": ["A", "diaer"],
	"É": ["E", "acute"], "È": ["E", "grave"], "Ê": ["E", "circ"],
	"Í": ["I", "acute"], "Ì": ["I", "grave"], "Î": ["I", "circ"],
	"Ó": ["O", "acute"], "Ò": ["O", "grave"], "Ô": ["O", "circ"], "Õ": ["O", "tilde"], "Ö": ["O", "diaer"],
	"Ú": ["U", "acute"], "Ù": ["U", "grave"], "Û": ["U", "circ"], "Ü": ["U", "diaer"],
	"Ñ": ["N", "tilde"], "Ç": ["C", "cedil"],
}


## Retorna {char: {"w": largura, "px": Array[Vector2i] na célula}}.
static func glyph_table(bold: bool) -> Dictionary:
	var out := {}
	for ch in GLYPHS:
		out[ch] = _from_rows((GLYPHS[ch] as String).split("|"))
	for ch in COMPOSED:
		var base: String = COMPOSED[ch][0]
		var acc: Array = ACCENTS[COMPOSED[ch][1]]
		var g: Dictionary = _from_rows((GLYPHS[base] as String).split("|"))
		var aw: int = (acc[0] as String).length()
		var ox: int = maxi(0, (int(g["w"]) - aw + 1) / 2)
		# ART-03: base mais estreita que o acento (o "ı" do í/ì/î/ï): centraliza a haste sob o
		# acento; antes ela ficava à esquerda e o conjunto virava uma barra inclinada ("⁄").
		if int(g["w"]) < aw:
			var shift: int = (aw - int(g["w"])) / 2
			var moved: Array = []
			for q in g["px"]:
				moved.append(Vector2i(q.x + shift, q.y))
			g["px"] = moved
			g["w"] = int(g["w"]) + shift
		var top: int
		if COMPOSED[ch][1] == "cedil":
			top = CAP_TOP + 7
		else:
			top = ACC_UPPER if base == base.to_upper() and base != "ı" else ACC_LOWER
			if base == "ı":
				top -= 1   # ART-03: um pixel de folga entre o acento e a haste (senão vira "ſ")
		var px: Array = g["px"]
		for r in range(acc.size()):
			var row: String = acc[r]
			for x in range(row.length()):
				if row[x] == "#":
					px.append(Vector2i(ox + x, top + r))
		g["w"] = maxi(int(g["w"]), ox + aw)
		out[ch] = g
	out[" "] = {"w": 2, "px": []}
	if bold:
		for ch in out:
			var g: Dictionary = out[ch]
			var px: Array = g["px"]
			var extra: Array = []
			for p in px:
				var q := Vector2i(p.x + 1, p.y)
				if not px.has(q) and not extra.has(q):
					extra.append(q)
			px.append_array(extra)
			g["w"] = int(g["w"]) + (1 if ch != " " else 0)
	return out


static func _from_rows(rows: PackedStringArray) -> Dictionary:
	var px: Array = []
	var w := 0
	for r in range(rows.size()):
		var row := rows[r]
		w = maxi(w, row.length())
		for x in range(row.length()):
			if row[x] == "#":
				px.append(Vector2i(x, CAP_TOP + r))
	return {"w": w, "px": px}


## Monta o FontFile bitmap. `fallback` cobre caracteres não desenhados (emoji etc.).
static func build(bold: bool, fallback: Font) -> FontFile:
	var table := glyph_table(bold)
	var atlas := Image.create(512, 128, false, Image.FORMAT_RGBA8)
	var f := FontFile.new()
	f.fixed_size = BASE_SIZE
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.generate_mipmaps = false
	f.allow_system_fallback = false
	f.font_name = "Feirante" + (" Negrito" if bold else "")
	var sz := Vector2i(BASE_SIZE, 0)
	var x := 1
	var y := 1
	for ch in table:
		var g: Dictionary = table[ch]
		var w: int = maxi(1, int(g["w"]))
		if x + w + 1 >= atlas.get_width():
			x = 1
			y += CELL_H + 1
		for p in g["px"]:
			atlas.set_pixel(x + p.x, y + p.y, Color.WHITE)
		var cp := (ch as String).unicode_at(0)
		f.set_glyph_advance(0, BASE_SIZE, cp, Vector2(int(g["w"]) + 1, 0))
		f.set_glyph_offset(0, sz, cp, Vector2(0, -ASCENT))
		f.set_glyph_size(0, sz, cp, Vector2(w, CELL_H))
		f.set_glyph_uv_rect(0, sz, cp, Rect2(x, y, w, CELL_H))
		f.set_glyph_texture_idx(0, sz, cp, 0)
		x += w + 2
	f.set_texture_image(0, sz, 0, atlas)
	f.set_cache_ascent(0, BASE_SIZE, ASCENT)
	f.set_cache_descent(0, BASE_SIZE, DESCENT)
	if fallback:
		f.fallbacks = [fallback]
	return f


## Folha de amostra da fonte (para revisão visual).
static func specimen(bold: bool, scale: int = 3) -> Image:
	var table := glyph_table(bold)
	var lines := [
		"FEIRA LIVRE TYCOON — Capítulo 1: A feira resiste!",
		"ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz",
		"0123456789 R$ 1.234,56 · 12:30 · 30% · +-=/×→▶●★✔✕⚠⚔☰♥",
		"ÁÀÂÃÉÊÍÓÔÕÚÜÇ áàâãéêíóôõúüç — Maçã, Mamão, Feijão, Pé",
		"\"Freguês, olha a xepa!\" Tomate é R$ 6,90 o quilo... (ç, ã)",
	]
	var img := Image.create(560 * scale, (CELL_H + 2) * lines.size() * scale + 8, false, Image.FORMAT_RGBA8)
	img.fill(Color("#f2deb0"))
	for li in range(lines.size()):
		var cx := 4
		for ch in (lines[li] as String):
			var g: Dictionary = table.get(ch, table["?"])
			for p in g["px"]:
				img.fill_rect(Rect2i((cx + p.x) * scale, (li * (CELL_H + 2) + p.y) * scale + 4, scale, scale), Color("#2b1b17"))
			cx += int(g["w"]) + 1
	return img
