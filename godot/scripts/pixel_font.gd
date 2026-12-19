class_name PixelFont
extends RefCounted
## 3x5 bitmap font from the prototype. Text is drawn uppercase without accents; Ñ uses the "@" glyph.

const GLYPHS := {
	"A": "010101111101101",
	"B": "110101110101110",
	"C": "011100100100011",
	"D": "110101101101110",
	"E": "111100110100111",
	"F": "111100110100100",
	"G": "011100101101011",
	"H": "101101111101101",
	"I": "111010010010111",
	"J": "001001001101010",
	"K": "101101110101101",
	"L": "100100100100111",
	"M": "101111111101101",
	"N": "110101101101101",
	"O": "010101101101010",
	"P": "110101110100100",
	"Q": "010101101110011",
	"R": "110101110101101",
	"S": "011100010001110",
	"T": "111010010010010",
	"U": "101101101101111",
	"V": "101101101101010",
	"W": "101101101111101",
	"X": "101101010101101",
	"Y": "101101010010010",
	"Z": "111001010100111",
	"0": "111101101101111",
	"1": "010110010010111",
	"2": "110001010100111",
	"3": "110001010001110",
	"4": "101101111001001",
	"5": "111100110001110",
	"6": "011100111101111",
	"7": "111001010010010",
	"8": "111101111101111",
	"9": "111101111001110",
	".": "000000000000010",
	",": "000000000010100",
	":": "000010000010000",
	"!": "010010010000010",
	"?": "110001010000010",
	"-": "000000111000000",
	"+": "000010111010000",
	"/": "001001010100100",
	"'": "010010000000000",
	"(": "010100100100010",
	")": "010001001001010",
	"·": "000000010000000",
	"%": "101001010100101",
	"@": "111110101101101",
	"¡": "010000010010010",
	"¿": "010000010100011",
	">": "100010001010100",
	"<": "001010100010001",
	"♥": "101111111010000"
}

static var _atlas: ImageTexture
static var _index := {}


static func norm(s: String) -> String:
	s = s.to_upper().replace("Ñ", "@")
	for pair in [["Á", "A"], ["É", "E"], ["Í", "I"], ["Ó", "O"], ["Ú", "U"], ["Ü", "U"]]:
		s = s.replace(pair[0], pair[1])
	return s


static func width(s: String, sc := 1) -> int:
	return norm(s).length() * 4 * sc - sc


static func atlas() -> ImageTexture:
	if _atlas == null:
		var keys := GLYPHS.keys()
		var img := Image.create_empty(keys.size() * 4, 5, false, Image.FORMAT_RGBA8)
		for i in keys.size():
			_index[keys[i]] = i
			var f: String = GLYPHS[keys[i]]
			for b in 15:
				if f[b] == "1":
					img.set_pixel(i * 4 + b % 3, int(b / 3), Color.WHITE)
		_atlas = ImageTexture.create_from_image(img)
	return _atlas


## Draws text on a CanvasItem. al: 0 left, 1 centre, 2 right. sh: optional 1-step shadow colour.
static func draw(ci: CanvasItem, s: String, x: float, y: float, col: Color, sc := 1, al := 0, sh := Color(0, 0, 0, 0)) -> void:
	s = norm(s)
	var tex := atlas()
	x = round(x)
	y = round(y)
	if al != 0:
		x = round(x - width(s, sc) * (0.5 if al == 1 else 1.0))
	if sh.a > 0.0:
		_run(ci, tex, s, x + sc, y + sc, sh, sc)
	_run(ci, tex, s, x, y, col, sc)


static func _run(ci: CanvasItem, tex: ImageTexture, s: String, x: float, y: float, col: Color, sc: int) -> void:
	for i in s.length():
		if _index.has(s[i]):
			ci.draw_texture_rect_region(tex, Rect2(x + i * 4 * sc, y, 3 * sc, 5 * sc), Rect2(_index[s[i]] * 4, 0, 3, 5), col)
