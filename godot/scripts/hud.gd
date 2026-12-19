extends Node2D
## HUD and overlays drawn above the world (unaffected by the world's lighting).

var W := 480  # set by the game: wider on long phones
const H := 270
const HEART := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
const EYE := ["0111110", "1100011", "1101011", "1100011", "0111110"]
const EYEC := ["0000000", "0000000", "1111111", "0111110", "0000000"]

var game
var SL := 0.0  # safe-area insets (notch, rounded corners), in game pixels
var SR := 0.0
var _a := 1.0  # alpha multiplier for fading banners


func _t(s: String, x: float, y: float, c: String, sc := 1, al := 0, sh := "") -> void:
	var cc := Color(c)
	cc.a *= _a
	var shc := Color(sh) if sh != "" else Color(0, 0, 0, 0)
	shc.a *= _a
	PixelFont.draw(self, s, x, y, cc, sc, al, shc)


func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	c.a *= _a
	draw_rect(Rect2(x, y, w, h), c)


func _icon(x: float, y: float, rows: Array, c: Color) -> void:
	for j in rows.size():
		for i in rows[j].length():
			if rows[j][i] == "1":
				draw_rect(Rect2(x + i, y + j, 1, 1), c)


func _dim(a: float) -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.04, 0.03, 0.02, a))


func _draw() -> void:
	var g = game
	if g == null or g.lv == null:
		return
	var lv: Level = g.lv
	var P = g.P
	if g.demo_on():
		_title(g)
		return
	var x := 6.0 + SL
	var y := 6.0
	var ng = g.next_gate()
	var need: int = ng.need if ng != null else 0
	var ok: bool = lv.eaten >= need
	draw_rect(Rect2(x + 32, y, 96, 32), Color(0.05, 0.04, 0.03, 0.38))
	draw_rect(Rect2(x, y, 30, 30), Color("#0e0c09"))
	draw_rect(Rect2(x + 1, y + 1, 28, 28), Color("#7d6948"))
	draw_rect(Rect2(x + 1, y + 19, 28, 10), Color("#5f4f36"))
	var m: Dictionary = g.spr.rat
	var fi: int = m.idx.get("hurt" if P.hurt_t > 0 else ("idle1" if (g.tick >> 5) % 2 else "idle0"), 0)
	draw_texture_rect_region(m.tex, Rect2(x + 1, y + 6, 28, 23), Rect2(fi * m.w + 2, 1, 28, 23))
	var hs := roundf(sin(g.hp_shake * 1.7) * 2) if g.hp_shake > 0 else 0.0
	_icon(x + 35 + hs, y + 2, HEART, Color("#c4483e"))
	for i in 5:
		draw_rect(Rect2(x + 45 + i * 9 + hs, y + 3, 7, 5), Color("#c4483e") if i < P.hp else Color("#3a1e1b"))
		if i < P.hp:
			draw_rect(Rect2(x + 45 + i * 9 + hs, y + 3, 7, 1), Color("#e3796a"))
	_t("TUTORIAL" if lv.n == 0 else "NIVEL %d" % lv.n, x + 36, y + 11, "#efd27a", 1, 0, "#100d0a")
	_icon(x + 93, y + 11, EYE if P.lit else EYEC, Color("#d8cba8") if P.lit else Color("#8fe07a"))
	var bm: Dictionary = g.spr.burg
	draw_texture(bm.tex, Vector2(x + 34, y + 19))
	_t(("%d/%d" % [lv.eaten, need]) if ng != null else str(lv.eaten), x + 50, y + 22, "#8fe07a" if ok else "#ddd0b2", 1, 0, "#100d0a")
	if not P.lit:
		_t("en la sombra", x + 104, y + 12, "#8fe07a", 1, 0, "#100d0a")
	_t("%06d" % g.score, W - 6 - SR, 6, "#ddd0b2", 2, 2, "#100d0a")
	_t(lv.th.name, W - 6 - SR, 20, "#9d927a", 1, 2, "#100d0a")
	var sw := 140.0
	var sx := roundf((W - sw) / 2.0)
	draw_rect(Rect2(sx, 9, sw, 1), Color(0.91, 0.86, 0.75, 0.35))
	draw_rect(Rect2(sx + sw - 1, 7, 2, 5), Color("#8fe07a") if ok or ng == null else Color("#c4483e"))
	draw_rect(Rect2(roundf(sx + clampf(P.x / lv.end_x, 0, 1) * sw) - 1, 8, 3, 3), Color("#efd27a"))
	if g.combo > 0 and g.combo_t > 0:
		var mu: int = g.mult()
		var cc := "#ff9a5a" if mu > 1 else "#bfae86"
		_t("Racha x%d" % mu if mu > 1 else "Racha %d" % g.combo, x, y + 30, cc, 1, 0, "#100d0a")
		var bw2 := 44.0
		draw_rect(Rect2(x, y + 37, bw2, 2), Color(0.1, 0.08, 0.06, 0.7))
		draw_rect(Rect2(x, y + 37, roundf(bw2 * g.combo_t / float(g.COMBO_TIME)), 2), Color(cc))
		for i in 4:  # pips: progress to the next multiplier
			draw_rect(Rect2(x + 48 + i * 4, y + 31, 3, 3), Color(cc) if (g.combo % 5) > i else Color(0.25, 0.2, 0.15))
	if g.daily:
		_t("Reto de hoy", W / 2.0, 14, "#ffd36a", 1, 1, "#100d0a")
	var B = lv.boss
	if B != null and B.st != "wait" and B.st != "down":
		var bw := 170.0
		var bx := (W - bw) / 2
		var by := H - 18.0
		_t(B.title + " ¡furioso!" if B.phase > 1 else B.title, W / 2.0, by - 9, "#ff7a5a" if B.phase > 1 else "#efe2c0", 1, 1, "#120f0b")
		draw_rect(Rect2(bx - 1, by - 1, bw + 2, 7), Color("#0e0c09"))
		var w: float = (bw - (B.max_hp - 1) * 2.0) / B.max_hp
		for i in B.max_hp:
			draw_rect(Rect2(bx + i * (w + 2), by, w, 5), Color("#c4483e") if i < B.hp else Color("#3a1e1b"))
			if i < B.hp:
				draw_rect(Rect2(bx + i * (w + 2), by, w, 1), Color("#e3796a"))
	_touch_ui()
	var st: String = g.state
	if st == "play":
		if g.banner_t > 0 and B == null:
			var a := minf(1, minf(g.banner_t / 25.0, (150 - g.banner_t) / 15.0))
			var n := "Tutorial" if lv.n == 0 else "Nivel %d" % lv.n
			var sub: String = "Tu primer turno: sigue los letreros" if lv.n == 0 else ((lv.th.name + ". " + lv.th.sub) if lv.n % 5 == 1 else "Esta puerta pide %d hamburguesas" % need)
			var bw := maxi(PixelFont.width(n, 3), PixelFont.width(sub)) + 30
			var bx := roundf((W - bw) / 2.0)
			_a = a
			_r(bx, 56, bw, 40, Color(0.05, 0.05, 0.04, 0.6))
			_r(bx, 56, bw, 1, Color(0.91, 0.86, 0.75, 0.45))
			_r(bx, 95, bw, 1, Color(0.91, 0.86, 0.75, 0.45))
			_t(n, W / 2.0, 63, "#efe4c6", 3, 1, "#14110c")
			_t(sub, W / 2.0, 84, "#bfae86", 1, 1)
			_a = 1
		if g.boss_ban > 0 and B != null:
			_a = minf(1, minf(g.boss_ban / 20.0, (170 - g.boss_ban) / 10.0))
			_r(0, 88, W, 54, Color(0.05, 0.04, 0.03, 0.66))
			_t("¡Jefe!", W / 2.0, 94, "#d65a4a", 2, 1, "#120a08")
			_t(B.title, W / 2.0, 108, "#efe2c0", 2, 1, "#120a08")
			_t("Esquiva sus ataques y salta encima cuando esté mareado", W / 2.0, 126, "#bfae86", 1, 1, "#120a08")
			_a = 1
		if not g.tip.is_empty() and g.tip.t < 220:
			_tip_card(g)
		if g.msg_t > 0:
			_a = minf(1, g.msg_t / 20.0)
			_t(g.msg_txt, W / 2.0, 48, "#efd27a", 2, 1, "#120f0b")
			_a = 1
	elif st == "pause":
		_dim(0.62)
		_t("Pausa", W / 2.0, 62, "#efe2c0", 3, 1, "#120f0b")
		_t(("Nivel %d: %d de %d hamburguesas" % [lv.n, lv.eaten, need]) if ng != null else "Nivel %d" % lv.n, W / 2.0, 86, "#bfae86", 1, 1, "#120f0b")
		_buttons(g)
	elif st == "settings":
		_dim(0.62)
		_settings(g)
	elif st == "trans":
		var tt: int = g.trans_t
		var p: float = tt / 24.0 if tt < 24 else (1.0 if tt < 1000 else maxf(0, (1020 - tt) / 20.0))
		var hw := ceilf(W / 2.0 * p)
		draw_rect(Rect2(0, 0, hw, H), Color("#0b0907"))
		draw_rect(Rect2(W - hw, 0, hw, H), Color("#0b0907"))
		if tt >= 24 and tt < 1000:
			_summary(g, tt)
		elif p > 0.85:
			_t("Tutorial" if lv.n == 0 else "Nivel %d" % lv.n, W / 2.0, 110, "#efd27a", 3, 1, "#120f0b")
	elif st == "over":
		_dim(minf(0.72, g.over_t / 30.0))
		if g.over_t > 15:
			_t(g.death_title(), W / 2.0, 40, "#d65a4a", 3, 1, "#120a08")
			_t("Llegaste al nivel %d" % lv.n, W / 2.0, 72, "#efd27a", 2, 1, "#120a08")
			_t("%d puntos y %d hamburguesas" % [g.score, g.run_burgers + lv.eaten], W / 2.0, 94, "#e6dabd", 1, 1, "#120a08")
			var rec := "Tu récord: nivel %d, %d puntos" % [g.best_lv, g.best_score]
			if g.new_best_score:
				rec = "¡Nuevo récord de puntos!"
			elif g.new_best:
				rec = "¡Nuevo récord de nivel!"
			_t(rec, W / 2.0, 108, "#8fe07a" if g.new_best or g.new_best_score else "#bfae86", 1, 1, "#120a08")
			if g.daily:
				_t("¡Tu mejor marca de hoy!" if g.new_daily else "Reto de hoy: tu mejor es %d" % g.daily_best, W / 2.0, 122, "#ffd36a", 1, 1, "#120a08")
			_buttons(g)


func _ring(x: float, y: float, r: float, c: Color) -> void:
	var n := ceili(r * 6)
	for i in n:
		var a := float(i) / n * TAU
		draw_rect(Rect2(roundf(x + cos(a) * r), roundf(y + sin(a) * r), 1, 1), c)


## Thumb ghosts under the fingers, a first-level hint, and the pause button (touch screens only).
func _touch_ui() -> void:
	var g = game
	if not DisplayServer.is_touchscreen_available() or (g.state != "play" and g.state != "pause"):
		return
	draw_rect(Rect2(W - 17 - SR, 30, 2, 7), Color(0.94, 0.89, 0.75, 0.55))
	draw_rect(Rect2(W - 12 - SR, 30, 2, 7), Color(0.94, 0.89, 0.75, 0.55))
	if g.state != "play":
		return
	var s = g.TP.stick
	var j = g.TP.jump
	if s != null:
		var dx := clampf(s.x - s.ox, -18, 18)
		var dy := clampf(s.y - s.oy, -10, 12)
		var run: bool = absf(s.x - s.ox) > 22.0
		_ring(s.ox, s.oy, 16, Color(1, 0.94, 0.82, 0.4))
		draw_circle(Vector2(s.ox + dx, s.oy + dy), 5, Color(0.94, 0.82, 0.48, 0.45) if run else Color(1, 0.94, 0.82, 0.4))
	if j != null:
		_ring(j.x, j.y, 11, Color(1, 0.94, 0.82, 0.32))
	if g.lv.n == 1 and g.lv.time < 480 and not g.TP.used:
		_a = 0.55 + 0.2 * sin(g.tick * 0.1)
		var lx := roundf(W * 0.22)
		var rx := roundf(W * 0.73)
		_t("Desliza para moverte", lx, H - 38, "#efe2c0", 1, 1, "#120f0b")
		_t("Más lejos para correr", lx, H - 28, "#bfae86", 1, 1, "#120f0b")
		_t("Toca para saltar", rx, H - 38, "#efe2c0", 1, 1, "#120f0b")
		_t("Mantén para saltar más alto", rx, H - 28, "#bfae86", 1, 1, "#120f0b")
		var yy := H - 60
		while yy < H - 8:
			_r(roundf(W * 0.45), yy, 1, 2, Color("#efe2c0"))
			yy += 4
		_a = 1


## Menu buttons: press highlight, keyboard/hover ring, primary button in grease red.
func _buttons(g) -> void:
	var ring: bool = g.MENU.kb or g.MENU.hover
	var bs: Array = g.menu_buttons()
	for i in bs.size():
		var b: Dictionary = bs[i]
		var dn: bool = g.MENU.press == b.id
		var x: float = roundf(b.x)
		var y: float = roundf(b.y) + (1.0 if dn else 0.0)
		var pri: bool = b.get("pri", false)
		var alt: bool = b.get("alt", false)  # gold secondary: the daily challenge
		var w: float = b.w
		var h: float = b.h
		draw_rect(Rect2(x, y, w, h), Color("#0e0b08"))
		var fill := (Color("#a8362e") if dn else Color("#c4483e")) if pri else ((Color("#2e2410") if dn else Color("#3a2d12")) if alt else (Color("#221c14") if dn else Color("#2b241b")))
		draw_rect(Rect2(x + 1, y + 1, w - 2, h - 3), fill)
		draw_rect(Rect2(x + 1, y + 1, w - 2, 1), Color("#e3796a") if pri else (Color("#c9a040") if alt else Color("#4a3f30")))
		draw_rect(Rect2(x + 1, y + h - 3, w - 2, 2), Color("#7a2620") if pri else Color("#17120d"))
		if ring and i == g.MENU.sel:
			var c := Color("#efd27a")
			draw_rect(Rect2(x - 3, y - 3, w + 6, 1), c)
			draw_rect(Rect2(x - 3, y + h + 2, w + 6, 1), c)
			draw_rect(Rect2(x - 3, y - 3, 1, h + 6), c)
			draw_rect(Rect2(x + w + 2, y - 3, 1, h + 6), c)
		var sc := 3 if pri else 2
		_t(b.label, x + w / 2, y + roundf((h - 2 - 5 * sc) / 2.0), "#fff1dc" if pri else ("#ffd36a" if alt else "#efe2c0"), sc, 1, "#5a1a16" if pri else "#100d0a")


## Main menu over the self-playing demo, and the how-to-play panel.
func _title(g) -> void:
	if g.DEMO.fade > 0:
		draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.016, 0.012, g.DEMO.fade / 30.0))
	if g.state == "howto":
		_howto(g)
		_buttons(g)
		return
	if g.state == "settings":
		_dim(0.66)
		_settings(g)
		return
	_dim(0.4)
	_mascot(g)
	var bs: Dictionary = g.spr.bstack
	for k in 2:
		var fi := int(floorf(g.tick / 4.0 + k * 8)) % 16
		var bx := roundf(W / 2.0) + (-200.0 if k == 0 else 156.0)  # burgers flank the title
		draw_texture_rect_region(bs.tex, Rect2(bx, 14 + roundf(sin(g.tick * 0.08 + k * 2) * 2), 44, 44), Rect2(fi * bs.w, 0, bs.w, bs.h))
	_t("RATA GLOTONA", W / 2.0, 24, "#efe2c0", 6, 1, "#1b140d")
	_t("La cocina cerró. Las hamburguesas siguen ahí.", W / 2.0, 66, "#cdbf9c", 1, 1, "#120f0b")
	_buttons(g)
	_t(_countdown(), W / 2.0 + 79, 139, "#bfae86", 1, 1, "#120f0b")
	if g.best_lv > 0:
		_t("Récord: nivel %d, %d puntos" % [g.best_lv, g.best_score], W / 2.0, 198, "#efd27a", 1, 1, "#120f0b")
	if g.daily_best > 0:
		_t("Tu mejor reto de hoy: %d puntos" % g.daily_best, W / 2.0, 210, "#ffd36a", 1, 1, "#120f0b")
	if not DisplayServer.is_touchscreen_available():
		_t("Flechas para elegir, Enter para aceptar", W / 2.0, H - 14, "#8a8070", 1, 1, "#120f0b")
	if g.msg_t > 0:
		_t(g.msg_txt, W / 2.0, 10, "#efd27a", 1, 1, "#120f0b")


func _howto(g) -> void:
	_dim(0.72)
	var pw := 400.0
	var px := roundf((W - pw) / 2.0)
	draw_rect(Rect2(px, 16, pw, H - 76), Color(0.055, 0.043, 0.031, 0.86))
	draw_rect(Rect2(px, 16, pw, 1), Color(0.91, 0.86, 0.75, 0.4))
	_t("Cómo se juega", W / 2.0, 26, "#efe2c0", 3, 1, "#120f0b")
	var touch := DisplayServer.is_touchscreen_available()
	var L: Array = [["Pulgar izquierdo: desliza para moverte. Más lejos, corres.", "#efd27a"], ["Pulgar derecho: toca para saltar. Mantén para llegar más alto.", "#efd27a"]] if touch \
		else [["Flechas para moverte. Shift para correr.", "#efd27a"], ["Espacio para saltar. Mantenlo para llegar más alto.", "#efd27a"]]
	L.append_array([["Cada puerta pide hamburguesas. Sin la cuota, no se abre.", "#efe2c0"], ["Salta encima de los enemigos para aturdirlos.", "#efe2c0"],
		["En la sombra te ven menos: el ojo del marcador te avisa.", "#efe2c0"], ["En una pared, salta hacia ella para trepar o al otro lado para escapar.", "#efe2c0"],
		["Cae fuerte sobre una caja para romperla. A veces esconde comida.", "#efe2c0"], ["Cada 5 niveles hay un jefe: salta encima cuando esté mareado.", "#e3796a"]])
	for k in L.size():
		var y := 54.0 + k * 18
		draw_rect(Rect2(px + 16, y + 1, 3, 3), Color(L[k][1]))
		_t(L[k][0], px + 26, y, L[k][1], 1, 0, "#100d0a")


## Breakdown of the level just finished, shown while the next one loads behind the curtain.
func _summary(g, tt: int) -> void:
	var sm: Dictionary = g.summary
	if sm.is_empty():
		return
	var cx := W / 2.0
	_t("¡Jefe vencido!" if sm.boss else ("¡Tutorial superado!" if sm.n == 0 else "Nivel %d superado" % sm.n), cx, 50, "#efd27a", 3, 1, "#120f0b")
	var rows := [
		["Hamburguesas", "%d de %d" % [sm.eaten, sm.total], ""],
		["Enemigos aturdidos", str(sm.kills), ""],
		["Tiempo", "%d:%02d" % [sm.secs / 60, sm.secs % 60], "+%d" % sm.time if sm.time > 0 else ""],
		["Nivel", "", "+%d" % sm.level],
	]
	if sm.sweep > 0:
		rows.append(["¡No dejaste ni una!", "", "+%d" % sm.sweep])
	for i in rows.size():
		var y := 86.0 + i * 16
		if tt < 30 + i * 8:  # rows land one by one
			break
		_t(rows[i][0], cx - 130, y, "#bfae86", 1, 0, "#100d0a")
		_t(rows[i][1], cx + 50, y, "#efe2c0", 1, 2, "#100d0a")
		_t(rows[i][2], cx + 130, y, "#8fe07a", 1, 2, "#100d0a")
	if tt > 30 + rows.size() * 8:
		_t("Total: %d puntos" % g.score, cx, 176, "#ffd36a", 2, 1, "#120f0b")
	if tt > 60 and (g.tick >> 5) % 2 == 0:
		_t("Toca para seguir" if DisplayServer.is_touchscreen_available() else "Espacio para seguir", cx, 210, "#8a8070", 1, 1, "#120f0b")


## First-encounter card: what this hazard is and what to do about it.
func _tip_card(g) -> void:
	var t: int = g.tip.t
	_a = minf(1, minf(t / 12.0, (220 - t) / 20.0))
	var info: Array = g.TIPS[g.tip.k]
	var bw := maxi(PixelFont.width(info[0], 2), PixelFont.width(info[1])) + 24
	var bx := roundf((W - bw) / 2.0)
	var by := 42.0
	_r(bx, by, bw, 30, Color(0.06, 0.045, 0.03, 0.82))
	_r(bx, by, bw, 1, Color("#ffd36a"))
	_r(bx, by + 29, bw, 1, Color(1, 0.83, 0.42, 0.4))
	_t(info[0], W / 2.0, by + 5, "#ffd36a", 2, 1, "#120f0b")
	_t(info[1], W / 2.0, by + 19, "#efe2c0", 1, 1, "#120f0b")
	_a = 1.0


## Time left until tomorrow's challenge (local midnight).
func _countdown() -> String:
	var d := Time.get_datetime_dict_from_system()
	var left: int = 86400 - (d.hour * 3600 + d.minute * 60 + d.second)
	var h: int = left / 3600
	var m: int = (left % 3600) / 60
	return "Nuevo reto en %d h %d min" % [h, m] if h > 0 else "Nuevo reto en %d min" % maxi(1, m)


## The rat, big, bottom-left of the menu: idles, blinks with the idle frames, nibbles now and then.
func _mascot(g) -> void:
	var m: Dictionary = g.spr.rat
	var t: int = g.tick
	var k := "eat" if t % 400 > 370 else ("idle1" if (t >> 5) % 2 else "idle0")
	var i: int = m.idx.get(k, 0)
	var sc := 2.0
	var x0 := 14.0 + SL
	var y0: float = H - 22.0 - m.h * sc
	var cA := Color("#b08072")
	var cB := Color("#7c564c")
	var cO := Color("#140e0b")
	var tx := x0 + 5 * sc
	var ty: float = y0 + 20 * sc
	for j in 15:
		var yy := -(j / 15.0) * (j / 15.0) * 6 + sin(t * 0.12 + j * 0.55) * 0.8
		var x := tx - j * sc
		var y: float = ty + roundf(yy) * sc
		var th := 2 if j < 5 else 1
		draw_rect(Rect2(x, y - sc, sc, (th + 2) * sc), cO)
		draw_rect(Rect2(x, y, sc, sc), cA)
		if th > 1:
			draw_rect(Rect2(x, y + sc, sc, sc), cB)
	draw_texture_rect_region(m.tex, Rect2(x0, y0, m.w * sc, m.h * sc), Rect2(i * m.w, 0, m.w, m.h))


func _settings(g) -> void:
	var px := W / 2.0 - 110
	draw_rect(Rect2(px, 20, 220, H - 40), Color(0.055, 0.043, 0.031, 0.9))
	draw_rect(Rect2(px, 20, 220, 1), Color(0.91, 0.86, 0.75, 0.4))
	_t("Ajustes", W / 2.0, 32, "#efe2c0", 3, 1, "#120f0b")
	_t("Toca para cambiar", W / 2.0, 54, "#8a8070", 1, 1, "#120f0b")
	_buttons(g)
