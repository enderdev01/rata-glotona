class_name LevelArt
extends RefCounted
## Pre-renders a level's tiles and parallax layers into images (port of renderTiles/bgLayers).

const TS := 12
const FL := 23
const H := 270


static func _item(img: Image, x: float, y: float, r: RandomNumberGenerator, rp: Px.Ramp) -> void:
	var k := int(r.randf() * 4)
	var c := rp.at(0.24 + r.randf() * 0.16)
	var hl := rp.at(0.52)
	if k == 0:
		Px.box(img, x, y - 8, 3, 8, c); Px.box(img, x + 1, y - 11, 1, 3, c); Px.box(img, x, y - 8, 1, 1, hl)
	elif k == 1:
		Px.box(img, x, y - 4, 5, 4, c); Px.box(img, x, y - 4, 5, 1, hl)
	elif k == 2:
		Px.box(img, x, y - 6, 7, 6, c); Px.box(img, x, y - 6, 7, 1, hl); Px.box(img, x + 3, y - 6, 1, 6, rp.at(0.18))
	else:
		Px.box(img, x, y - 6, 4, 6, c); Px.box(img, x, y - 7, 4, 1, rp.at(0.16))


static func render_tiles(lv: Level) -> Image:
	var img := Image.create_empty(lv.pw, lv.ph, false, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = lv.seed_ * 977 + lv.i * 13
	var rp := lv.rp
	var th := lv.tk
	var solid := func(x: int, y: int) -> bool:
		var t := lv.tile(x, y)
		return t == Level.C_HASH or t == Level.C_G or t == Level.C_LT or t == Level.C_GT
	if th != "callejon":
		for k in int(lv.w / 12.0):
			var x1 := r.randf() * lv.pw
			Px.cable(img, x1, 24, x1 + 45 + r.randf() * 150, 24 + r.randf() * 12, 12 + r.randf() * 42, rp.at(0.1), r, 0.06)
	else:
		for k in int(lv.w / 18.0):
			var x1 := r.randf() * lv.pw
			Px.cable(img, x1, r.randf() * 30, x1 + 90 + r.randf() * 180, r.randf() * 30, 22 + r.randf() * 45, rp.at(0.12), r, 0.02)
	for ty in lv.h:
		for tx in lv.w:
			var ch := lv.tile(tx, ty)
			var x := tx * TS
			var y := ty * TS
			if ch == Level.C_HASH:
				var up: bool = not solid.call(tx, ty - 1)
				var dn: bool = not solid.call(tx, ty + 1)
				var lf: bool = not solid.call(tx - 1, ty)
				var rt: bool = not solid.call(tx + 1, ty)
				var st := ty >= FL or ty <= 1 or tx == 0 or tx == lv.w - 1
				var deep := not (up or dn or lf or rt)
				Px.box(img, x, y, TS, TS, rp.at(0.09 if deep else 0.14))
				var mc := rp.at(0.06 if deep else 0.09)
				for j in TS:
					for i in TS:
						var a := x + i
						var b := y + j
						var m := false
						if st:
							if th == "cocina": m = a % 12 == 11 or b % 12 == 11
							elif th == "almacen": m = b % 6 == 5 and (a + b * 3) % 19 > 1
							else: m = b % 6 == 5 or (a + (int(b / 6) % 2) * 6) % 12 == 11
						else:
							if th == "cocina": m = a % 12 == 0 and j > 1
							elif th == "almacen": m = b % 4 == 3
							else: m = a % 4 == 0 and j > 1
						if m:
							img.set_pixel(a, b, mc)
				for k in 8:
					Px.dot(img, x + int(r.randf() * TS), y + int(r.randf() * TS), rp.at(0.05 if r.randf() < 0.5 else 0.22))
				if lf: Px.box(img, x, y, 1, TS, rp.at(0.22))
				if rt: Px.box(img, x + TS - 1, y, 1, TS, rp.at(0.05))
				if up:
					Px.box(img, x, y, TS, 1, rp.at(0.5 if st else 0.62)); Px.box(img, x, y + 1, TS, 1, rp.at(0.34)); Px.box(img, x, y + 2, TS, 1, rp.at(0.2))
					for i in TS:
						if r.randf() < 0.28:
							Px.dot(img, x + i, y - 1, rp.at(0.4 + r.randf() * 0.15))
				if dn:
					Px.box(img, x, y + TS - 1, TS, 1, rp.at(0.05))
					Px.drips(img, x, y + TS, TS, r, rp, 0.06, 0.06, 0.35, 13)
				if not st and up and r.randf() < 0.25:
					_item(img, x + 1 + int(r.randf() * 5), y, r, rp)
			elif ch == Level.C_EQ:
				var L := lv.tile(tx - 1, ty) != Level.C_EQ
				var R := lv.tile(tx + 1, ty) != Level.C_EQ
				var shades := [0.62, 0.45, 0.3, 0.18, 0.08]
				for k in 5:
					Px.box(img, x, y + k, TS, 1, rp.at(shades[k]))
				if th == "callejon":
					for i in range(0, TS, 3):
						Px.dot(img, x + i, y + 2, rp.at(0.12))
					if tx % 2 == 0: Px.box(img, x, y - 9, 1, 9, rp.at(0.22))
					Px.box(img, x, y - 9, TS, 1, rp.at(0.25))
				if L:
					for k in 6: Px.box(img, x + 1 + k, y + 5 + k, 2, 1, rp.at(0.1))
				if R:
					for k in 6: Px.box(img, x + 9 - k, y + 5 + k, 2, 1, rp.at(0.1))
				Px.drips(img, x, y + 5, TS, r, rp, 0.06, 0.05, 0.3, 10)
				if th != "callejon" and r.randf() < 0.2:
					_item(img, x + int(r.randf() * 6), y, r, rp)
			elif ch == Level.C_G:
				Px.box(img, x, y, TS, TS, rp.at(0.1)); Px.box(img, x, y + 4, TS, 1, rp.at(0.24)); Px.box(img, x, y + 8, TS, 1, rp.at(0.2))
				if tx % 2 == 0: Px.box(img, x + 4, y + 6, 4, 1, rp.at(0.5))
				Px.box(img, x, y + TS - 1, TS, 1, rp.at(0.05))
			elif ch == Level.C_LT or ch == Level.C_GT:
				Px.box(img, x, y, TS, TS, rp.at(0.12)); Px.box(img, x, y + TS - 3, TS, 3, rp.at(0.06))
				if tx % 2 == 0:
					Px.box(img, x + 3, y + 5, 5, 5, rp.at(0.22)); Px.box(img, x + 5, y + 7, 1, 1, rp.at(0.4))
	return img


static func _layer(lv: Level, f: float, rp: Px.Ramp) -> Dictionary:
	var w := int(ceil(Level.WMAX + (lv.pw - Level.WMAX) * f)) + 2
	return {"img": Image.create_empty(w, lv.ph, false, Image.FORMAT_RGBA8), "f": f, "w": w, "lights": [], "rp": rp}


## Returns {layers: [{tex, f, lights}], fg: ImageTexture}.
static func bg_layers(lv: Level) -> Dictionary:
	var th := lv.tk
	var r := RandomNumberGenerator.new()
	r.seed = lv.seed_ * 331 + lv.i * 7
	var LH := lv.ph
	var G := LH - 36
	var far := _layer(lv, 0.15, lv.rf)
	var mid := _layer(lv, 0.4, lv.rm)
	var near := _layer(lv, 0.7, lv.rn)
	var fw := int(ceil(Level.WMAX + (lv.pw - Level.WMAX) * 1.3)) + 2
	var fx := Image.create_empty(fw, H, false, Image.FORMAT_RGBA8)
	var img: Image
	var w: float
	var C: Px.Ramp
	if th == "cocina":
		img = far.img; w = far.w; C = far.rp
		Px.box(img, 0, G - 138, w, LH, C.at(0.86))
		for y in range(G - 138, LH, 15): Px.box(img, 0, y, w, 1, C.at(0.83))
		for x in range(0, int(w), 15): Px.box(img, x, G - 138, 1, LH, C.at(0.84))
		var x := r.randf() * 45
		while x < w:
			var hw := 75 + r.randf() * 45
			Px.box(img, x + hw * 0.38, 0, hw * 0.24, 36, C.at(0.77))
			for k in 18:
				var ww := hw * 0.45 + k * hw * 0.55 / 18
				Px.box(img, x + hw / 2 - ww / 2, 36 + k, ww, 1, C.at(0.75))
			Px.box(img, x - 1, 54, hw + 2, 3, C.at(0.71))
			x += 165 + r.randf() * 120
		x = r.randf() * 60
		while x < w:
			var pw := 18 + r.randf() * 18
			Px.box(img, x, 0, pw, LH, C.at(0.79)); Px.box(img, x + 3, 0, 1, LH, C.at(0.84)); Px.box(img, x - 3, G - 144, pw + 6, 4, C.at(0.76))
			x += 105 + r.randf() * 90
		Px.box(img, 0, 15, w, 6, C.at(0.78)); Px.box(img, 0, 15, w, 1, C.at(0.85))
		img = mid.img; w = mid.w; C = mid.rp
		x = r.randf() * 75
		while x < w:
			var sw := 45 + r.randf() * 36
			var top := G - 90 - r.randf() * 75
			Px.box(img, x, top, 3, LH, C.at(0.52)); Px.box(img, x + sw - 3, top, 3, LH, C.at(0.52))
			var y := top + 12
			while y < G + 6:
				Px.box(img, x, y, sw, 3, C.at(0.57)); Px.box(img, x, y, sw, 1, C.at(0.66))
				var ix := x + 4
				while ix < x + sw - 7:
					var iw := 3 + int(r.randf() * 7)
					var ih := 4 + int(r.randf() * 10)
					Px.box(img, ix, y - ih, iw, ih, C.at(0.49 + r.randf() * 0.1))
					if r.randf() < 0.5: Px.box(img, ix, y - ih, iw, 1, C.at(0.65))
					ix += iw + 1 + int(r.randf() * 4)
				y += 21
			x += 105 + r.randf() * 90
		var tops: Array = []
		x = r.randf() * 45
		while x < w:
			var hh := 60 + r.randf() * 120
			Px.box(img, x, 0, 4, hh, C.at(0.5)); Px.box(img, x, 0, 1, hh, C.at(0.6))
			var y := 18 + r.randf() * 15
			while y < hh:
				Px.box(img, x - 1, y, 6, 3, C.at(0.58))
				y += 36
			tops.append(Vector2(x + 2, hh * 0.35 + r.randf() * hh * 0.3))
			x += 60 + r.randf() * 105
		for k in range(1, tops.size()):
			if r.randf() < 0.7:
				Px.cable(img, tops[k - 1].x, tops[k - 1].y, tops[k].x, tops[k].y, 12 + r.randf() * 36, C.at(0.48), r, 0.08)
		x = 90 + r.randf() * 120
		while x < w:
			Px.box(img, x, 66, 90, 3, C.at(0.55))
			var px := x + 6
			while px < x + 84:
				var ln := 8 + r.randf() * 10
				var pw := 6 + r.randf() * 6
				Px.box(img, px, 69, 1, ln, C.at(0.5)); Px.box(img, px - pw / 2, 69 + ln, pw, 4 + r.randf() * 4, C.at(0.49))
				px += 12 + r.randf() * 8
			x += 255 + r.randf() * 180
		img = near.img; w = near.w; C = near.rp
		x = r.randf() * 90
		while x < w:
			var f2 := 33 + r.randf() * 12
			var fh := 84 + r.randf() * 33
			Px.box(img, x, G - fh, f2, fh + 36, C.at(0.33)); Px.box(img, x, G - fh, f2, 1, C.at(0.48)); Px.box(img, x + 1, G - fh, 1, fh, C.at(0.4))
			Px.box(img, x, G - fh * 0.6, f2, 1, C.at(0.25)); Px.box(img, x + f2 - 6, G - fh + 12, 1, 12, C.at(0.52)); Px.box(img, x + f2 - 6, G - fh * 0.52, 1, 15, C.at(0.52))
			x += 135 + r.randf() * 135
		x = 45 + r.randf() * 60
		while x < w:
			var y := G + 3.0
			for k in 1 + int(r.randf() * 3):
				var cw := 18 + r.randf() * 12
				var chh := 12 + r.randf() * 8
				var cx := x + r.randf() * 6 - 3
				Px.box(img, cx, y - chh, cw, chh, C.at(0.3)); Px.box(img, cx, y - chh, cw, 1, C.at(0.44))
				var yy := y - chh + 4
				while yy < y:
					Px.box(img, cx, yy, cw, 1, C.at(0.25))
					yy += 4
				y -= chh
			x += 90 + r.randf() * 120
		x = r.randf() * 60
		while x < w:
			if r.randf() < 0.5:
				var ln := 21 + r.randf() * 45
				Px.box(img, x, 0, 1, ln, C.at(0.27)); Px.box(img, x - 3, ln, 7, 4, C.at(0.3)); Px.box(img, x - 3, ln, 7, 1, C.at(0.42))
			x += 45 + r.randf() * 90
		for k in int(w / 75):
			var x1 := r.randf() * w
			Px.cable(img, x1, r.randf() * 9, x1 + 75 + r.randf() * 180, r.randf() * 15, 30 + r.randf() * 75, C.at(0.23), r, 0.1, 2)
	elif th == "almacen":
		img = far.img; w = far.w; C = far.rp
		for y in range(39, LH, 51):
			Px.box(img, 0, y, w, 4, C.at(0.78))
			var x := r.randf() * 15
			while x < w:
				if r.randf() < 0.75:
					var bw := 8 + r.randf() * 15
					var bh := 9 + r.randf() * 21
					Px.box(img, x, y - bh, bw, bh, C.at(0.8 + r.randf() * 0.05)); Px.box(img, x, y - bh, bw, 1, C.at(0.86))
				x += 8 + r.randf() * 13
		var x := 0.0
		while x < w:
			Px.box(img, x, 12, 4, LH, C.at(0.76))
			x += 54 + r.randf() * 12
		x = 30 + r.randf() * 90
		while x < w:
			Px.box(img, x, 6, 45, 21, C.at(0.9)); Px.box(img, x + 21, 6, 3, 21, C.at(0.8)); Px.box(img, x, 15, 45, 1, C.at(0.8))
			x += 180 + r.randf() * 135
		img = mid.img; w = mid.w; C = mid.rp
		x = r.randf() * 60
		while x < w:
			var rw := 75 + r.randf() * 45
			var top := G - 150
			Px.box(img, x, top, 4, LH, C.at(0.5)); Px.box(img, x + rw, top, 4, LH, C.at(0.5))
			var y := top + 15
			while y < G + 9:
				Px.box(img, x, y, rw + 4, 3, C.at(0.57)); Px.box(img, x, y, rw + 4, 1, C.at(0.65))
				var bx := x + 6
				while bx < x + rw - 12:
					var bw := 12 + r.randf() * 15
					var bh := 12 + r.randf() * 21
					Px.box(img, bx, y - bh, bw, bh, C.at(0.51 + r.randf() * 0.08)); Px.box(img, bx, y - bh, bw, 1, C.at(0.64)); Px.box(img, bx + bw / 2, y - bh, 1, bh, C.at(0.46))
					bx += bw + 1 + r.randf() * 6
				y += 45
			Px.line(img, x + 4, top + 18, x + rw, top + 60, C.at(0.48)); Px.line(img, x + rw, top + 18, x + 4, top + 60, C.at(0.48))
			x += 120 + r.randf() * 90
		x = 45 + r.randf() * 60
		while x < w:
			var ln := 27 + r.randf() * 51
			Px.box(img, x, 0, 1, ln, C.at(0.42)); Px.box(img, x - 1, ln, 4, 3, C.at(0.47))
			mid.lights.append({"x": x, "y": ln + 3, "r": 24.0, "a": 0.2})
			x += 105 + r.randf() * 90
		for k in int(w / 105):
			var x1 := r.randf() * w
			Px.cable(img, x1, 3, x1 + 75 + r.randf() * 135, 6, 15 + r.randf() * 30, C.at(0.46), r, 0.06)
		img = near.img; w = near.w; C = near.rp
		x = r.randf() * 60
		while x < w:
			var t := r.randf()
			if t < 0.5:
				var y := G + 3.0
				for k in 1 + int(r.randf() * 4):
					var bw := 24 + r.randf() * 15
					var bh := 15 + r.randf() * 12
					var bx := x + r.randf() * 9 - 4
					Px.box(img, bx, y - bh, bw, bh, C.at(0.3)); Px.box(img, bx, y - bh, bw, 1, C.at(0.43)); Px.box(img, bx + bw / 2 - 1, y - bh, 3, bh, C.at(0.36))
					y -= bh
			elif t < 0.8:
				for k in 3:
					var sx := x + k * 14
					var sy := G - 12 - (10 if k == 1 else 0)
					Px.box(img, sx, sy + 3, 15, G + 3 - sy, C.at(0.32)); Px.box(img, sx + 1, sy, 13, 3, C.at(0.32)); Px.box(img, sx + 4, sy, 6, 1, C.at(0.42))
			else:
				var lh := 90 + r.randf() * 60
				Px.box(img, x, G - lh, 3, lh + 6, C.at(0.28)); Px.box(img, x + 15, G - lh, 3, lh + 6, C.at(0.28))
				var y := G - lh + 9
				while y < G:
					Px.box(img, x, y, 18, 1, C.at(0.31))
					y += 12
			x += 60 + r.randf() * 105
		for k in int(w / 90):
			var x1 := r.randf() * w
			Px.cable(img, x1, r.randf() * 9, x1 + 60 + r.randf() * 165, r.randf() * 12, 27 + r.randf() * 60, C.at(0.22), r, 0.08, 2)
	else:
		img = far.img; w = far.w; C = far.rp
		var lamps: Array = lv.th.lamps
		var x := -15.0
		while x < w:
			var bw := 36 + r.randf() * 75
			var bh := 75 + r.randf() * 165
			var col := C.at(0.75 + r.randf() * 0.07)
			Px.box(img, x, G - bh, bw, bh + 36, col); Px.box(img, x, G - bh, bw, 1, C.at(0.86))
			var wy := G - bh + 9
			while wy < G - 6:
				var wx := x + 4
				while wx < x + bw - 4:
					var q := r.randf()
					if q < 0.07:
						var wc := Themes.c8(lamps[int(r.randf() * lamps.size())])
						Px.box(img, wx, wy, 3, 4, wc.lerp(lv.rf.at(0.85), 0.3))
						if r.randf() < 0.3: far.lights.append({"x": wx + 1, "y": wy + 2, "r": 8.0, "a": 0.14, "col": wc})
					elif q < 0.4:
						Px.box(img, wx, wy, 3, 4, C.at(0.71))
					wx += 9
				wy += 12
			if r.randf() < 0.25:
				var tx := x + bw / 2 - 7
				Px.box(img, tx, G - bh - 18, 15, 13, col); Px.box(img, tx + 1, G - bh - 5, 1, 5, col); Px.box(img, tx + 12, G - bh - 5, 1, 5, col); Px.box(img, tx - 1, G - bh - 19, 17, 1, col)
			x += bw + r.randf() * 9
		img = mid.img; w = mid.w; C = mid.rp
		var top := G - 192
		Px.box(img, 0, top, w, LH - top, C.at(0.55)); Px.box(img, 0, top, w, 3, C.at(0.63))
		for y in range(top + 6, LH, 6):
			for xx in range((int(y / 6) % 2) * 9, int(w), 18):
				if r.randf() < 0.22: Px.box(img, xx, y, 8, 1, C.at(0.51))
		x = 15 + r.randf() * 30
		while x < w:
			var y := top + 18
			while y < G - 39:
				var lit := r.randf() < 0.15
				var wc := Themes.c8(lamps[int(r.randf() * lamps.size())])
				Px.box(img, x, y, 21, 27, wc.lerp(lv.rm.at(0.6), 0.4) if lit else C.at(0.42)); Px.box(img, x + 10, y, 1, 27, C.at(0.48)); Px.box(img, x - 1, y + 27, 23, 3, C.at(0.62))
				if lit: mid.lights.append({"x": x + 10, "y": y + 13, "r": 27.0, "a": 0.14, "col": wc})
				y += 51
			x += 51 + r.randf() * 36
		x = 60 + r.randf() * 90
		while x < w:
			var y := top + 45
			while y < G - 15:
				Px.box(img, x, y, 60, 3, C.at(0.4))
				for k in range(0, 61, 6): Px.box(img, x + k, y - 10, 1, 10, C.at(0.42))
				Px.box(img, x, y - 10, 61, 1, C.at(0.42)); Px.line(img, x + 6, y + 3, x + 45, y + 50, C.at(0.4)); Px.line(img, x + 9, y + 3, x + 48, y + 50, C.at(0.4))
				y += 51
			x += 225 + r.randf() * 180
		x = r.randf() * 90
		while x < w:
			Px.box(img, x, top, 4, LH, C.at(0.5)); Px.box(img, x, top, 1, LH, C.at(0.58))
			x += 90 + r.randf() * 120
		x = 30 + r.randf() * 120
		while x < w:
			var y := top + 30 + r.randf() * 105
			Px.box(img, x, y, 24, 15, C.at(0.47)); Px.box(img, x, y, 24, 1, C.at(0.6))
			for k in range(3, 24, 3): Px.box(img, x + k, y + 3, 1, 9, C.at(0.42))
			x += 135 + r.randf() * 135
		var signs := ["BURGER", "ABIERTO 24H", "DON GRASA"]
		x = 105 + r.randf() * 60
		var si := 0
		while x < w - 90:
			var s: String = signs[si % 3]
			var y := Px.ri(top + 66 + r.randf() * 45)
			var sw := PixelFont.width(s, 2) + 10
			var nc := Color8(120, 200, 190) if si % 2 else Color8(235, 95, 80)
			x = Px.ri(x)
			Px.box(img, x - 5, y - 5, sw, 20, C.at(0.3))
			Px.text(img, s, x, y, nc, 2)
			mid.lights.append({"x": x + sw / 2.0 - 5, "y": y + 5, "r": maxf(24, sw * 0.6), "a": 0.22, "col": nc, "flick": si == 1})
			x += 360 + r.randf() * 240
			si += 1
		img = near.img; w = near.w; C = near.rp
		var poles: Array = []
		x = r.randf() * 75
		while x < w:
			Px.box(img, x, G - 186, 4, 222, C.at(0.25)); Px.box(img, x - 15, G - 174, 34, 3, C.at(0.25)); Px.box(img, x - 12, G - 177, 1, 3, C.at(0.3)); Px.box(img, x + 15, G - 177, 1, 3, C.at(0.3))
			poles.append(x)
			x += 165 + r.randf() * 90
		for k in range(1, poles.size()):
			for j in 3:
				Px.cable(img, poles[k - 1] - 12 + j * 14, G - 172, poles[k] - 12 + j * 14, G - 172, 15 + r.randf() * 21 + j * 4, C.at(0.2), r, 0.02)
		x = r.randf() * 120
		while x < w:
			var f2 := 75 + r.randf() * 60
			for k in range(0, int(f2) + 1, 18): Px.box(img, x + k, G - 54, 3, 90, C.at(0.29))
			Px.box(img, x, G - 54, f2, 1, C.at(0.33))
			for yy in range(G - 51, G + 6, 4):
				for k in range(yy % 2, int(f2), 4): Px.box(img, x + k, yy, 1, 1, C.at(0.33))
			x += 150 + r.randf() * 180
		x = 75 + r.randf() * 120
		while x < w:
			Px.box(img, x, G - 27, 48, 39, C.at(0.3)); Px.box(img, x - 1, G - 30, 50, 4, C.at(0.37))
			for k in range(3, 48, 6): Px.box(img, x + k, G - 24, 1, 21, C.at(0.26))
			x += 195 + r.randf() * 150
	# foreground silhouettes, scrolling faster than the play layer
	var col := C.at(0.03)
	var x := r.randf() * 45
	while x < fw:
		var t := r.randf()
		if th == "callejon":
			if t < 0.5:
				for k in 3:
					var bw := 15 + r.randf() * 9
					var bh := 10 + r.randf() * 8
					Px.box(fx, x + k * 12, H - bh, bw, bh, col); Px.box(fx, x + k * 12 + 3, H - bh - 1, bw - 6, 1, col)
			else:
				Px.box(fx, x, H - 45, 4, 45, col); Px.box(fx, x + 21, H - 45, 4, 45, col); Px.box(fx, x, H - 40, 25, 2, col)
		elif t < 0.33:
			for k in 3:
				var bh := 10 + r.randf() * 12
				Px.box(fx, x + k * 6, H - bh, 4, bh, col); Px.box(fx, x + k * 6 + 1, H - bh - 4, 2, 4, col)
		elif t < 0.66:
			Px.box(fx, x, H - 13, 18, 13, col); Px.box(fx, x + 1, H - 15, 16, 2, col); Px.line(fx, x + 9, H - 15, x + 21, H - 45, col)
		else:
			Px.box(fx, x, H - 19, 30, 19, col); Px.box(fx, x + 6, H - 25, 18, 6, col)
		x += 68 + r.randf() * 135
	x = r.randf() * 75
	while x < fw:
		var ln := 8 + r.randf() * 30
		Px.box(fx, x, 0, 1, ln, col); Px.box(fx, x - 1, ln, 4, 3, col)
		x += 90 + r.randf() * 165
	for k in int(fw / 225.0):
		var x1 := r.randf() * fw
		Px.cable(fx, x1, -3, x1 + 90 + r.randf() * 135, -3, 15 + r.randf() * 24, col, r, 0.06, 2)
	var out: Array = []
	for L in [far, mid, near]:
		out.append({"tex": ImageTexture.create_from_image(L.img), "f": L.f, "lights": L.lights, "rp": L.rp})
	return {"layers": out, "fg": ImageTexture.create_from_image(fx)}
