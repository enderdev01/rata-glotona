class_name Px
extends RefCounted
## Pixel helpers that draw into an Image. Ports of the canvas helpers in the HTML prototype.

const W := 480
const H := 270
const TS := 12
const LR := 26
const FL := 23


static func ri(v: float) -> int:
	return int(floor(v + 0.5))  # JS Math.round


static func box(img: Image, x: float, y: float, w: float, h: float, c: Color) -> void:
	var rw := ri(w)
	var rh := ri(h)
	if rw > 0 and rh > 0:
		img.fill_rect(Rect2i(ri(x), ri(y), rw, rh), c)  # fill_rect clips to the image


static func dot(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func line(img: Image, x0: float, y0: float, x1: float, y1: float, c: Color) -> void:
	var ax := ri(x0)
	var ay := ri(y0)
	var bx := ri(x1)
	var by := ri(y1)
	var dx := absi(bx - ax)
	var dy := -absi(by - ay)
	var sx := 1 if ax < bx else -1
	var sy := 1 if ay < by else -1
	var e := dx + dy
	for i in 800:
		dot(img, ax, ay, c)
		if ax == bx and ay == by:
			break
		var e2 := 2 * e
		if e2 >= dy:
			e += dy
			ax += sx
		if e2 <= dx:
			e += dx
			ay += sy


static func cable(img: Image, x1: float, y1: float, x2: float, y2: float, sag: float, c: Color, r: RandomNumberGenerator, drip := 0.0, thick := 1) -> void:
	var n := maxi(2, int(absf(x2 - x1)))
	var py := -99999
	for i in n + 1:
		var t := float(i) / n
		var x := ri(x1 + (x2 - x1) * t)
		var y := ri(y1 + (y2 - y1) * t + sag * 4.0 * t * (1.0 - t))
		if py != -99999 and absi(y - py) > 1:
			box(img, x, mini(y, py), 1, absi(y - py), c)
		box(img, x, y, 1, thick, c)
		py = y
		if drip > 0.0 and r.randf() < drip:
			box(img, x, y, 1, 2 + int(r.randf() * r.randf() * 20.0), c)


static func drips(img: Image, x: float, y: float, w: int, r: RandomNumberGenerator, rp: Ramp, base: float, k: float, p: float, mx: float) -> void:
	for i in w:
		if r.randf() < p:
			box(img, x + i, y, 1, 1 + int(r.randf() * r.randf() * mx), rp.at(base + r.randf() * k))


static func ell(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(floor(cy - ry)), int(ceil(cy + ry)) + 1):
		var t := (y + 0.5 - cy) / ry
		if t < -1.0 or t > 1.0:
			continue
		var hw := rx * sqrt(1.0 - t * t)
		var x0 := ri(cx - hw)
		var x1 := ri(cx + hw)
		if x1 > x0:
			img.fill_rect(Rect2i(x0, y, x1 - x0, 1), c)


static func text(img: Image, s: String, x: float, y: float, col: Color, sc := 1) -> void:
	s = PixelFont.norm(s)
	for i in s.length():
		var f: String = PixelFont.GLYPHS.get(s[i], "")
		for b in f.length():
			if f[b] == "1":
				box(img, x + i * 4 * sc + (b % 3) * sc, y + int(b / 3) * sc, sc, sc, col)


## Three-stop colour ramp (dark, mid, light), like ramp() in the prototype.
class Ramp:
	var d: Color
	var m: Color
	var f: Color

	func _init(a: Variant, b: Variant, c: Variant) -> void:
		d = Color(a)
		m = Color(b)
		f = Color(c)

	func at(t: float) -> Color:
		t = clampf(t, 0.0, 1.0)
		return d.lerp(m, t * 2.0) if t < 0.5 else m.lerp(f, (t - 0.5) * 2.0)
