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
	if not lv.th.out:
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
							elif th == "mercado": m = a % 6 == 5 or b % 6 == 5
							elif th == "alcantarillas": m = b % 4 == 3 or (a + (int(b / 4) % 2) * 4) % 8 == 7
							elif th == "azotea": m = a % 24 == 23 or b % 12 == 0
							else: m = b % 6 == 5 or (a + (int(b / 6) % 2) * 6) % 12 == 11
						else:
							if th == "cocina": m = a % 12 == 0 and j > 1
							elif th == "almacen": m = b % 4 == 3
							elif th == "mercado": m = b % 3 == 2
							elif th == "alcantarillas": m = b % 4 == 3 or (a + (int(b / 4) % 2) * 4) % 8 == 7
							elif th == "azotea": m = (a * 3 + b * 7) % 11 == 0 and j > 2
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
				if lv.th.out:
					for i in range(0, TS, 3):
						Px.dot(img, x + i, y + 2, rp.at(0.12))
					if tx % 2 == 0: Px.box(img, x, y - 9, 1, 9, rp.at(0.22))
					Px.box(img, x, y - 9, TS, 1, rp.at(0.25))
				if L:
					for k in 6: Px.box(img, x + 1 + k, y + 5 + k, 2, 1, rp.at(0.1))
				if R:
					for k in 6: Px.box(img, x + 9 - k, y + 5 + k, 2, 1, rp.at(0.1))
				Px.drips(img, x, y + 5, TS, r, rp, 0.06, 0.05, 0.3, 10)
				if not lv.th.out and r.randf() < 0.2:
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
	elif th in ["mercado", "alcantarillas", "azotea"]:
		match th:
			"mercado": _bg_mercado(lv, r, far, mid, near, G, LH)
			"alcantarillas": _bg_alcantarillas(lv, r, far, mid, near, G, LH)
			"azotea": _bg_azotea(lv, r, far, mid, near, G, LH)
		C = near.rp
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
		if lv.th.out:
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


## El mercado: the market hall (skylights, iron arches, pennants), striped stalls with produce and bare bulbs, crates.
static func _bg_mercado(lv: Level, r: RandomNumberGenerator, far: Dictionary, mid: Dictionary, near: Dictionary, G: float, LH: float) -> void:
	var img: Image = far.img
	var w: float = far.w
	var C: Px.Ramp = far.rp
	Px.box(img, 0, 0, w, LH, C.at(0.8))
	for y in range(30, int(LH), 24):
		Px.box(img, 0, y, w, 1, C.at(0.78))
	var x := r.randf() * 40
	while x < w:
		Px.box(img, x, 26, 34, 70, C.at(0.9))
		Px.box(img, x + 16, 26, 2, 70, C.at(0.82))
		for yy in range(26, 96, 14):
			Px.box(img, x, yy, 34, 1, C.at(0.82))
		far.lights.append({"x": x + 17, "y": 60, "r": 30.0, "a": 0.08, "col": C.at(1.0)})
		x += 70 + r.randf() * 40
	x = r.randf() * 60
	while x < w:
		var aw := 150 + r.randf() * 60
		Px.box(img, x, 60, 4, LH, C.at(0.72))
		Px.box(img, x + aw, 60, 4, LH, C.at(0.72))
		for k in 41:
			var t := k / 40.0
			var ax := x + t * aw
			var ay := 60 - sin(t * PI) * 36
			Px.box(img, ax, ay, 3, 2, C.at(0.72))
			if k % 5 == 0:
				Px.line(img, ax, ay, ax, 60, C.at(0.74))
		x += aw + 30 + r.randf() * 60
	var lamps: Array = lv.th.lamps
	for k in int(w / 160.0):
		var x1 := r.randf() * w
		var x2 := x1 + 90 + r.randf() * 90
		var y1 := 70 + r.randf() * 20
		var sag := 10 + r.randf() * 14
		Px.cable(img, x1, y1, x2, y1, sag, C.at(0.7), r)
		var i := 0
		var px := x1 + 4
		while px < x2 - 4:
			var t := (px - x1) / (x2 - x1)
			var py := y1 + sag * 4.0 * t * (1.0 - t)
			var pc := Themes.c8(lamps[i % lamps.size()]).lerp(C.at(0.75), 0.5)
			Px.box(img, px, py + 1, 4, 1, pc)
			Px.box(img, px + 1, py + 2, 2, 1, pc)
			Px.dot(img, int(px + 1), int(py + 3), pc)
			px += 8
			i += 1
	img = mid.img
	w = mid.w
	C = mid.rp
	var fruit := [Color8(200, 60, 50), Color8(230, 140, 40), Color8(220, 200, 60), Color8(110, 170, 60)]
	x = r.randf() * 50
	while x < w:
		var sw := 70 + r.randf() * 40
		var top := G - 96 - r.randf() * 20
		var c1 := Themes.c8(lamps[int(r.randf() * lamps.size())]).lerp(C.at(0.5), 0.55)
		var c2 := C.at(0.62)
		Px.box(img, x, top, 3, LH, C.at(0.45))
		Px.box(img, x + sw - 3, top, 3, LH, C.at(0.45))
		Px.box(img, x - 2, G - 34, sw + 4, 40, C.at(0.42))
		Px.box(img, x - 2, G - 34, sw + 4, 2, C.at(0.6))
		for k in range(4, int(sw), 10):
			Px.box(img, x + k, G - 30, 1, 34, C.at(0.38))
		for k in range(0, int(sw) + 8, 8):  # striped awning, scalloped edge
			var sc := c1 if (k / 8) % 2 == 0 else c2
			Px.box(img, x - 4 + k, top - 14, 8, 14, sc)
			Px.ell(img, x + k, top, 4, 3, sc)
		Px.box(img, x - 4, top - 15, sw + 8, 1, C.at(0.7))
		var fx := x + 3
		while fx < x + sw - 8:  # produce piled on the counter
			var fc: Color = fruit[int(r.randf() * 4)].lerp(C.at(0.5), 0.35)
			for j in 2 + int(r.randf() * 3):
				for i in range(0, 8 - j * 2, 2):
					Px.box(img, fx + j + i, G - 36 - j * 2, 2, 2, fc)
			fx += 10 + r.randf() * 4
		var bx := x + sw / 2
		Px.box(img, bx, top, 1, 10, C.at(0.3))
		Px.box(img, bx - 1, top + 10, 3, 3, Color8(255, 220, 150))
		mid.lights.append({"x": bx, "y": top + 12, "r": 26.0, "a": 0.2, "col": Color8(255, 200, 120), "flick": r.randf() < 0.15})
		if r.randf() < 0.6:  # price board
			Px.box(img, x + 8, G - 52, 16, 11, C.at(0.2))
			Px.box(img, x + 8, G - 52, 16, 1, C.at(0.5))
			Px.box(img, x + 11, G - 48, 8, 1, C.at(0.85))
			Px.box(img, x + 11, G - 45, 5, 1, C.at(0.85))
		x += sw + 24 + r.randf() * 50
	img = near.img
	w = near.w
	C = near.rp
	x = r.randf() * 60
	while x < w:
		var t := r.randf()
		if t < 0.5:
			var y := G + 4.0
			for k in 1 + int(r.randf() * 3):
				var cw := 22 + r.randf() * 8
				var cx := x + r.randf() * 6 - 3
				Px.box(img, cx, y - 16, cw, 16, C.at(0.3))
				Px.box(img, cx, y - 16, cw, 1, C.at(0.46))
				Px.box(img, cx, y - 9, cw, 1, C.at(0.24))
				Px.line(img, cx + 1, y - 15, cx + cw - 2, y - 2, C.at(0.26))
				y -= 16
		elif t < 0.8:
			for k in 2 + int(r.randf() * 2):
				Px.ell(img, x + k * 11, G - 6, 7, 9, C.at(0.32))
				Px.box(img, x + k * 11 - 2, G - 15, 4, 2, C.at(0.24))
		else:
			Px.box(img, x, G - 18, 34, 12, C.at(0.28))
			Px.box(img, x, G - 18, 34, 1, C.at(0.42))
			Px.ell(img, x + 8, G - 3, 5, 5, C.at(0.22))
			Px.ell(img, x + 26, G - 3, 5, 5, C.at(0.22))
			Px.line(img, x + 34, G - 18, x + 46, G - 34, C.at(0.28))
		x += 80 + r.randf() * 110


## Las alcantarillas: brick walls with tunnel mouths, pipes and valves, grates, caged bulbs, pillars and the channel.
static func _bg_alcantarillas(lv: Level, r: RandomNumberGenerator, far: Dictionary, mid: Dictionary, near: Dictionary, G: float, LH: float) -> void:
	var img: Image = far.img
	var w: float = far.w
	var C: Px.Ramp = far.rp
	Px.box(img, 0, 0, w, LH, C.at(0.78))
	for y in range(0, int(LH), 6):
		Px.box(img, 0, y, w, 1, C.at(0.75))
		for xx in range(((y / 6) % 2) * 7, int(w), 14):
			Px.box(img, xx, y, 1, 6, C.at(0.75))
	var x := r.randf() * 80
	while x < w:
		var aw := 60 + r.randf() * 40
		var ay := G - 110 - r.randf() * 30
		Px.ell(img, x + aw / 2, ay, aw / 2, aw * 0.4, C.at(0.7))
		Px.box(img, x, ay, aw, G - ay + 36, C.at(0.7))
		Px.ell(img, x + aw / 2, ay + 8, aw / 2 - 8, aw * 0.4 - 6, C.at(0.66))
		Px.box(img, x + 8, ay + 8, aw - 16, G - ay + 28, C.at(0.66))
		for k in 13:
			var t := k / 12.0 * PI
			Px.box(img, x + aw / 2 - cos(t) * aw / 2 - 1, ay - sin(t) * aw * 0.4 - 1, 3, 3, C.at(0.82))
		Px.box(img, x + 10, G - 8, aw - 20, 2, C.at(0.85))
		far.lights.append({"x": x + aw / 2, "y": G - 8, "r": 18.0, "a": 0.1, "col": Color8(120, 255, 170)})
		x += aw + 90 + r.randf() * 90
	img = mid.img
	w = mid.w
	C = mid.rp
	for k in 3:
		var py := 40 + k * 55 + r.randf() * 20
		var ph := 6 + int(r.randf() * 4)
		Px.box(img, 0, py, w, ph, C.at(0.5))
		Px.box(img, 0, py, w, 1, C.at(0.66))
		Px.box(img, 0, py + ph - 1, w, 1, C.at(0.4))
		var jx := r.randf() * 40
		while jx < w:
			Px.box(img, jx, py - 1, 4, ph + 2, C.at(0.58))
			Px.box(img, jx, py - 1, 1, ph + 2, C.at(0.7))
			if r.randf() < 0.25:
				Px.drips(img, jx, py + ph, 4, r, C, 0.45, 0.05, 0.6, 14)
			jx += 40 + r.randf() * 30
	x = r.randf() * 60
	while x < w:
		var t := r.randf()
		if t < 0.4:  # a pipe down to the floor, with a valve wheel
			Px.box(img, x, 0, 7, LH, C.at(0.48))
			Px.box(img, x + 1, 0, 1, LH, C.at(0.62))
			var vy := G - 60 - r.randf() * 60
			Px.ell(img, x + 3, vy, 7, 7, C.at(0.56))
			Px.ell(img, x + 3, vy, 5, 5, C.at(0.44))
			Px.box(img, x - 3, vy, 13, 1, C.at(0.6))
			Px.box(img, x + 3, vy - 6, 1, 13, C.at(0.6))
		elif t < 0.7:  # a grate up high, letting in a cold beam
			var gy := 20 + r.randf() * 30
			Px.box(img, x, gy, 26, 12, C.at(0.3))
			for k in range(2, 26, 4):
				Px.box(img, x + k, gy, 1, 12, C.at(0.62))
			mid.lights.append({"x": x + 13, "y": gy + 6, "r": 22.0, "a": 0.16, "col": Color8(180, 220, 255)})
		else:  # a caged bulb on a bracket
			Px.box(img, x, G - 120, 10, 2, C.at(0.4))
			Px.box(img, x + 8, G - 118, 3, 4, Color8(255, 210, 130))
			Px.box(img, x + 7, G - 119, 5, 1, C.at(0.5))
			mid.lights.append({"x": x + 9, "y": G - 116, "r": 30.0, "a": 0.22, "col": Color8(255, 200, 120), "flick": r.randf() < 0.3})
		x += 70 + r.randf() * 90
	img = near.img
	w = near.w
	C = near.rp
	x = r.randf() * 80
	while x < w:
		var pw := 24 + r.randf() * 14
		Px.box(img, x, 0, pw, LH, C.at(0.3))
		Px.box(img, x, 0, 1, LH, C.at(0.42))
		Px.box(img, x + pw - 1, 0, 1, LH, C.at(0.22))
		for y in range(0, int(LH), 8):
			Px.box(img, x, y, pw, 1, C.at(0.25))
		Px.drips(img, x, G - 140 + r.randf() * 40, int(pw), r, C, 0.55, 0.04, 0.25, 30)
		x += 150 + r.randf() * 150
	x = r.randf() * 100
	while x < w:
		var ln := 30 + r.randf() * 70
		for y in range(0, int(ln), 4):
			Px.box(img, x, y, 2, 3, C.at(0.32))
		Px.box(img, x - 2, ln, 6, 3, C.at(0.36))
		x += 90 + r.randf() * 150
	Px.box(img, 0, G + 2, w, 34, C.at(0.2))  # murky water: seen through the pits
	for k in int(w / 6):
		Px.box(img, r.randf() * w, G + 4 + r.randf() * 20, 3 + r.randf() * 6, 1, C.at(0.42))


## La azotea: night sky, stars and moon over the skyline, water towers, chimneys and neon boards, AC units and railings.
static func _bg_azotea(lv: Level, r: RandomNumberGenerator, far: Dictionary, mid: Dictionary, near: Dictionary, G: float, LH: float) -> void:
	var img: Image = far.img
	var w: float = far.w
	var C: Px.Ramp = far.rp
	for y in int(LH):
		Px.box(img, 0, y, w, 1, C.at(0.62 + 0.2 * y / LH))
	for k in int(w * 0.06):
		Px.dot(img, int(r.randf() * w), int(r.randf() * (G - 120)), C.at(0.95 if r.randf() < 0.3 else 0.85))
	var mx := 120 + r.randf() * 200
	Px.ell(img, mx, 46, 17, 17, C.at(0.97))
	Px.ell(img, mx - 5, 42, 4, 3, C.at(0.9))
	Px.ell(img, mx + 6, 52, 3, 2, C.at(0.9))
	far.lights.append({"x": mx, "y": 46, "r": 60.0, "a": 0.16, "col": Color8(200, 210, 255)})
	var lamps: Array = lv.th.lamps
	var x := -10.0
	while x < w:
		var bw := 30 + r.randf() * 50
		var bh := 60 + r.randf() * 120
		Px.box(img, x, G - bh, bw, bh + 36, C.at(0.72))
		Px.box(img, x, G - bh, bw, 1, C.at(0.78))
		for wy in range(int(G - bh + 6), int(G), 8):
			for wx in range(int(x + 3), int(x + bw - 3), 6):
				if r.randf() < 0.12:
					Px.box(img, wx, wy, 2, 3, Themes.c8(lamps[0]).lerp(C.at(0.8), 0.45))
		if r.randf() < 0.35:  # an antenna with a red beacon
			var ah := 14 + r.randf() * 26
			Px.box(img, x + bw / 2, G - bh - ah, 1, ah, C.at(0.74))
			Px.box(img, x + bw / 2 - 1, G - bh - ah - 2, 3, 2, Color8(255, 70, 60))
			far.lights.append({"x": x + bw / 2, "y": G - bh - ah - 1, "r": 7.0, "a": 0.3, "col": Color8(255, 60, 60), "flick": true})
		x += bw + r.randf() * 14
	img = mid.img
	w = mid.w
	C = mid.rp
	x = r.randf() * 100
	while x < w:
		if r.randf() < 0.45:  # a water tower on legs
			var ty := G - 120 - r.randf() * 30
			Px.box(img, x, ty, 30, 34, C.at(0.5))
			for k in range(4, 30, 6):
				Px.box(img, x + k, ty, 1, 34, C.at(0.44))
			Px.box(img, x - 2, ty - 2, 34, 2, C.at(0.58))
			for k in 8:
				Px.box(img, x + 15 - k * 2, ty - 10 + k, 1 + k * 4, 1, C.at(0.55))
			Px.line(img, x + 3, ty + 34, x - 2, G + 6, C.at(0.42))
			Px.line(img, x + 27, ty + 34, x + 32, G + 6, C.at(0.42))
			Px.line(img, x + 3, ty + 34, x + 32, G + 6, C.at(0.4))
			Px.line(img, x + 27, ty + 34, x - 2, G + 6, C.at(0.4))
		else:  # a chimney
			var ch := 30 + r.randf() * 40
			Px.box(img, x, G - ch, 14, ch + 36, C.at(0.46))
			Px.box(img, x - 2, G - ch - 4, 18, 4, C.at(0.56))
			for y in range(int(G - ch), int(G), 5):
				Px.box(img, x, y, 14, 1, C.at(0.42))
		x += 90 + r.randf() * 120
	var signs := ["HAMBURGUESAS", "24 HORAS", "DON GRASA"]
	x = 140 + r.randf() * 100
	var si := 0
	while x < w - 120:
		var s: String = signs[si % 3]
		var y := Px.ri(G - 150 - r.randf() * 30)
		var sw := PixelFont.width(s, 2) + 12
		var nc := Color8(255, 90, 150) if si % 2 else Color8(90, 220, 255)
		x = Px.ri(x)
		Px.box(img, x - 6, y - 6, sw, 22, C.at(0.26))
		Px.box(img, x - 6, y + 16, 2, G - y, C.at(0.36))
		Px.box(img, x + sw - 10, y + 16, 2, G - y, C.at(0.36))
		Px.text(img, s, x, y, nc, 2)
		mid.lights.append({"x": x + sw / 2.0 - 6, "y": y + 5, "r": maxf(26, sw * 0.6), "a": 0.24, "col": nc, "flick": si == 1})
		x += 420 + r.randf() * 260
		si += 1
	img = near.img
	w = near.w
	C = near.rp
	x = r.randf() * 60
	while x < w:
		var t := r.randf()
		if t < 0.4:  # an AC unit
			Px.box(img, x, G - 26, 40, 30, C.at(0.32))
			Px.box(img, x, G - 26, 40, 1, C.at(0.46))
			Px.ell(img, x + 14, G - 12, 9, 9, C.at(0.22))
			for k in range(-8, 9, 3):
				Px.box(img, x + 6, G - 12 + k, 17, 1, C.at(0.3))
			for k in range(28, 38, 2):
				Px.box(img, x + k, G - 22, 1, 20, C.at(0.26))
		elif t < 0.75:  # a railing
			var rw := 70 + r.randf() * 50
			Px.box(img, x, G - 30, rw, 2, C.at(0.36))
			Px.box(img, x, G - 18, rw, 1, C.at(0.32))
			for k in range(0, int(rw) + 1, 14):
				Px.box(img, x + k, G - 30, 2, 36, C.at(0.32))
		else:  # a satellite dish
			Px.ell(img, x + 12, G - 40, 12, 7, C.at(0.34))
			Px.ell(img, x + 12, G - 41, 9, 4, C.at(0.42))
			Px.line(img, x + 12, G - 36, x + 14, G + 4, C.at(0.3))
			Px.line(img, x + 12, G - 42, x + 20, G - 52, C.at(0.36))
		x += 90 + r.randf() * 110
