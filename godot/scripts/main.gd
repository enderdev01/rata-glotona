extends Node2D
## Rata Glotona: game loop, simulation and world drawing. Port of the HTML prototype (../index.html);
## the logic keeps its per-tick units (60 ticks per second) so the feel matches.

var W := 480  # play-area width: 480 on 16:9, wider on long phones (set by fit_screen)
const H := 270
const TS := 12
const FL := 23
const JUMP := [KEY_SPACE, KEY_UP, KEY_W, KEY_Z, KEY_K]
const LEFT := [KEY_LEFT, KEY_A]
const RIGHT := [KEY_RIGHT, KEY_D]
const RUN := [KEY_SHIFT, KEY_X, KEY_J]
const DOWN := [KEY_DOWN, KEY_S]
const OUTLINE := Color8(19, 14, 11)
const CONE_C := 0.5
const CONE_H := 0.6
# touch thumb zones, in game pixels: left 45% = floating stick, right = jump, top-right corner = pause
const ST_DEAD := 5.0
const ST_RUN := 22.0
const ST_MAX := 30.0
const ST_DOWN := 14.0

var lv: Level
var P := Player.new()
var state := "title"
var tick := 0
var score := 0
var run_burgers := 0
var over_t := 0
var trans_t := 0
var best_lv := 0
var best_score := 0
var new_best_score := false
var vibrate := true
var music_vol := 0.75
var sfx_vol := 1.0
var music: Music
var settings_from := "title"
var step_acc := 0.0
# trailer capture hooks (scripts/trailer.gd, `-- --shot=<name>`): bot plays a real run, camera centred, workers blind
var trailer_bot := false
var blind := false
var cam_center := false
var dark_mul := 1.0  # trailer only: deepens the darkness once the lamps are out
var hero_light := false
var immune := false  # trailer only: no damage and, unlike P.inv, no hit-blink  # trailer only: a key light on the rat so the hero reads at phone size
var save_path := "user://save.cfg"
# streak: every scoring action within 4 s keeps it alive; 5 in a row = x2, 10 = x3, up to x5. A hit breaks it.
var combo := 0
var combo_t := 0
const COMBO_TIME := 240
# daily challenge: the same seeded levels for everyone on the same day
var daily := false
var daily_key := ""
var daily_best := 0
var new_daily := false
var summary := {}  # last finished level, shown during the transition
# first time each hazard or helper comes on screen, a short card explains it (then never again)
var seen := {}
var tip := {}
const TIPS := {
	"trap": ["Ratonera", "Sáltala: se cierra al pisarla."],
	"steam": ["Vapor", "Cuando la rejilla se pone roja, sale el chorro. Espera."],
	"pit": ["Foso", "Si caes, pierdes un corazón y vuelves atrás."],
	"roach": ["Cucaracha", "Písala desde arriba. De lado, muerde."],
	"worker": ["Empleado", "Te ve con su linterna. Escóndete en la sombra o písale la cabeza."],
	"cook": ["Cocinero", "Lanza hamburguesas. Esquívalas y písalo."],
	"crate": ["Caja agrietada", "Cae fuerte encima para romperla."],
	"grill": ["Plancha caliente", "No la pises."],
	"fan": ["Ventilador", "Te eleva. Úsalo para subir."],
	"blower": ["Soplador", "Te empuja. Cuando parpadea, va a soplar."],
	"belt": ["Cinta", "Te arrastra hacia un lado."],
}
## Tutorial signs (level 0): [touch lines, keyboard lines], and the first-encounter tip each one replaces.
const TUT := {
	"move": [["Pulgar izquierdo:", "desliza para moverte"], ["Flechas para moverte"]],
	"jump": [["Pulgar derecho:", "toca para saltar"], ["Espacio para saltar"]],
	"high": [["Mantén el pulgar", "para saltar más alto"], ["Mantén Espacio", "para saltar más alto"]],
	"run": [["Desliza más lejos para correr", "y salta el hueco"], ["Shift para correr", "y salta el hueco"]],
	"trap": [["Ratonera: sáltala"], ["Ratonera: sáltala"]],
	"worker": [["En la sombra no te ve: mira el ojo", "O salta sobre su cabeza"], ["En la sombra no te ve: mira el ojo", "O salta sobre su cabeza"]],
	"wall": [["Salta contra la pared", "para trepar"], ["Salta contra la pared", "para trepar"]],
	"crate": [["Cae fuerte sobre la caja", "para romperla"], ["Cae fuerte sobre la caja", "para romperla"]],
	"gate": [["La puerta pide hamburguesas", "Mira el contador"], ["La puerta pide hamburguesas", "Mira el contador"]],
}
const TUT_TIP := {"run": "pit", "trap": "trap", "worker": "worker", "crate": "crate"}
var new_best := false
var run_seed := 1
var shk := 0.0
var flash := 0
var hitstop := 0
var msg_t := 0
var msg_txt := ""
var banner_t := 0
var boss_ban := 0
var hp_shake := 0
var lightning := 0
var thunder_at := -1
var cam := Vector2.ZERO
var cam_lx := 36.0
var K := {}
var PR := {}
var TP := {"stick": null, "jump": null, "used": false}
var MENU := {"sel": 0, "press": "", "kb": false, "hover": false}
# menu background: the game plays itself, silent and unhurt, cycling levels of all three themes
var DEMO := {"i": randi() % 9, "stuck": 0, "best": 0.0, "hold": 0, "jump": false, "run": false, "fade": 0}
const DEMO_LV := [2, 3, 4, 7, 8, 9, 12, 13, 14]
const CAUSE := {"sweep": "¡Te barrieron!", "grill": "¡Rata a la plancha!", "pit": "Te tragó el foso", "roach": "Ganaron las cucarachas", "shot": "¡Te dieron de lleno!", "trap": "¡Ratonera!", "steam": "Vapor hirviendo", "wave": "¡La onda te alcanzó!", "gas": "¡Te fumigaron!"}
var parts: Array = []
var pops: Array = []
var fx: Array = []
var debris: Array = []
var spr := {}
var sfx: Sfx
var hud: Node2D
var rain: Array = []
var motes: Array = []
var layer_nodes: Array = []
var dark_mat: ShaderMaterial
var rad_tex: ImageTexture  # soft radial light, white with linear alpha falloff
var vignette: ImageTexture
var mask_vp: SubViewport
var SL := 0.0  # safe-area insets in game pixels (notch, rounded corners): HUD stays inside them
var SR := 0.0


class Player extends Body:
	var coy := 0
	var buf := 0
	var wdir := 0
	var wcoy := 0
	var wlast := 1
	var lock := 0
	var inv := 0
	var sq := 0
	var dead := false
	var dead_t := 0
	var prev_b := 0.0
	var hidden := false
	var spr := false
	var hurt_t := 0
	var eat_t := 0
	var skid := false
	var trail: Array = []
	var lit := true
	var push := 0.0
	var was_spr := false
	var safe := Vector2.ZERO
	var last_src := ""


func _ready() -> void:
	for k in SpriteMeta.META:
		var m: Dictionary = SpriteMeta.META[k].duplicate()
		m.tex = load("res://assets/sprites/%s.png" % k)
		for v in ["_w", "_e"]:
			if ResourceLoader.exists("res://assets/sprites/%s%s.png" % [k, v]):
				m["tex" + v] = load("res://assets/sprites/%s%s.png" % [k, v])
		if m.has("names"):
			m.idx = {}
			for i in m.names.size():
				m.idx[m.names[i]] = i
		spr[k] = m
	for nm in ["Music", "SFX", "Amb"]:
		if AudioServer.get_bus_index(nm) < 0:
			AudioServer.add_bus()
			var bi := AudioServer.bus_count - 1
			AudioServer.set_bus_name(bi, nm)
			AudioServer.set_bus_send(bi, "Master")
	sfx = Sfx.new()
	add_child(sfx)
	music = Music.new()
	add_child(music)
	_build_layers()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = Node2D.new()
	hud.set_script(load("res://scripts/hud.gd"))
	hud.game = self
	layer.add_child(hud)
	fit_screen()
	get_viewport().size_changed.connect(fit_screen)
	for i in 120:
		rain.append(Vector2(randf() * (W + 60), randf() * H))
	for i in 50:
		motes.append({"x": randf() * W * 2, "y": randf() * H * 2, "a": randf() * 6})
	var cfg := ConfigFile.new()
	daily_key = today_key()
	if cfg.load(save_path) == OK:
		best_lv = cfg.get_value("run", "best", 0)
		best_score = cfg.get_value("run", "best_score", 0)
		sfx.set_muted(cfg.get_value("audio", "muted", false))
		vibrate = cfg.get_value("input", "vibrate", true)
		music_vol = cfg.get_value("audio", "music", 0.75)
		sfx_vol = cfg.get_value("audio", "sfx", 1.0)
		for k in cfg.get_value("tutorial", "seen", []):
			seen[k] = true
		if cfg.get_value("daily", "day", "") == daily_key:
			daily_best = cfg.get_value("daily", "best", 0)
	apply_volumes()
	to_title()
	# dev flags for captures: godot --path . -- --lv=5 --x=400 --walk
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lv="):
			begin(int(a.substr(5)))
		elif a.begins_with("--x="):
			P.x = float(a.substr(4))
			P.y = FL * TS - P.h - 40
			upd_cam(true)
		elif a == "--walk":
			K[KEY_RIGHT] = true
		elif a == "--god":
			P.inv = 1 << 30
		elif a.begins_with("--safe="):  # simulate a notch on desktop
			SL = float(a.substr(7))
			SR = SL
			hud.SL = SL
			hud.SR = SR
		elif a == "--perf":
			var pf := Node.new()
			pf.set_script(load("res://tools/perf.gd"))
			pf.g = self
			add_child(pf)
		elif a.begins_with("--shot="):
			var tr := Node.new()
			tr.set_script(load("res://scripts/trailer.gd"))
			tr.g = self
			tr.shot = a.substr(7)
			add_child(tr)


func _build_layers() -> void:
	var ri := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x + 0.5 - 32, y + 0.5 - 32).length() / 32.0
			ri.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0, 1)))
	rad_tex = ImageTexture.create_from_image(ri)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var vp := SubViewport.new()
	mask_vp = vp
	vp.size = Vector2i(W, H)
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var mask := _layer("mask", vp)
	mask.material = add
	mask.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_layer("world", self)
	var dark := _layer("dark", self)
	dark_mat = ShaderMaterial.new()
	dark_mat.shader = load("res://shaders/darkness.gdshader")
	dark_mat.set_shader_parameter("mask", vp.get_texture())
	dark.material = dark_mat
	_layer("glow", self).material = add
	_layer("over", self)


## The height is fixed at 270 (stretch aspect keep_height), so a long phone gets a wider view instead of black bars.
## Also reads the safe area, so the HUD clears the notch and the rounded corners.
func fit_screen() -> void:
	W = clampi(int(get_viewport().get_visible_rect().size.x), 480, Level.WMAX)
	SL = 0.0
	SR = 0.0
	if OS.has_feature("mobile"):  # on desktop the safe area is the screen's, not the window's
		var ws := DisplayServer.window_get_size()
		var sa := DisplayServer.get_display_safe_area()
		if ws.y > 0 and sa.size.x > 0:
			var k := float(H) / ws.y
			SL = clampf(roundf(sa.position.x * k), 0, 48)
			SR = clampf(roundf((ws.x - sa.end.x) * k), 0, 48)
	mask_vp.size = Vector2i(W, H)
	dark_mat.set_shader_parameter("px", Vector2(W, H))
	var vi := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var d := Vector2(x - W / 2.0, y - H / 2.0).length()
			vi.set_pixel(x, y, Color(0, 0, 0, clampf((d - H * 0.35) / (H * 0.6), 0, 1) * 0.55))
	vignette = ImageTexture.create_from_image(vi)
	hud.W = W
	hud.SL = SL
	hud.SR = SR


func _layer(kind: String, parent: Node) -> Node2D:
	var n := Node2D.new()
	n.set_script(load("res://scripts/layer.gd"))
	n.game = self
	n.kind = kind
	parent.add_child(n)
	layer_nodes.append(n)
	return n


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "best", best_lv)
	cfg.set_value("run", "best_score", best_score)
	cfg.set_value("audio", "muted", sfx.muted)
	cfg.set_value("input", "vibrate", vibrate)
	cfg.set_value("audio", "music", music_vol)
	cfg.set_value("audio", "sfx", sfx_vol)
	cfg.set_value("daily", "day", daily_key)
	cfg.set_value("daily", "best", daily_best)
	cfg.set_value("tutorial", "seen", seen.keys())
	cfg.save(save_path)


## Shows the card for the first unseen hazard that is on screen.
func check_tips() -> void:
	if lv.n == 0:  # the tutorial teaches with its signs; passing one counts as seeing its tip
		for sg in lv.signs:
			if P.x > sg.x - 40 and TUT_TIP.has(sg.t):
				seen[TUT_TIP[sg.t]] = true
		return
	if not tip.is_empty() and tip.t < 220:
		return
	tip = {}
	var x0 := cam.x + W * 0.15
	var x1 := cam.x + W * 0.85
	var cand := {"trap": lv.traps, "steam": lv.steams, "roach": lv.roaches.filter(func(r): return r.alive), "worker": lv.workers, "cook": lv.cooks,
		"crate": lv.crates.filter(func(c): return not c.broken), "grill": lv.hot, "fan": lv.fans, "blower": lv.blowers, "belt": lv.belts}
	for k in cand:
		if seen.has(k):
			continue
		for o in cand[k]:
			var ox: float = o.tx * TS + 6 if k == "crate" else (o.x + o.w / 2 if o is Body else o.x + 6)
			var oy: float = o.ty * TS if k == "crate" else (o.y if o is Body else o.y - 8)
			if ox > x0 and ox < x1 and absf(oy - cam.y - H / 2) < H / 2:
				_show_tip(k, ox, oy)
				return
	if not seen.has("pit"):
		for pt in lv.pits:
			var ox: float = (pt.x0 + pt.x1) / 2.0
			if ox > x0 and ox < x1:
				_show_tip("pit", ox, FL * TS)
				return


func _show_tip(k: String, x: float, y: float) -> void:
	tip = {"k": k, "x": x, "y": y, "t": 0}
	seen[k] = true
	sfx.play("tip", -2)
	save()


func apply_volumes() -> void:
	music.volume = music_vol
	for nm in ["SFX", "Amb"]:
		var i := AudioServer.get_bus_index(nm)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(sfx_vol, 0.0001)))
		AudioServer.set_bus_mute(i, sfx_vol <= 0.0)


## Which track and how intense: theme music, the boss theme while a boss fights, the full arrangement on a streak or a raging boss.
func upd_music() -> void:
	var B = lv.boss
	var fighting: bool = B != null and B.st != "wait" and B.st != "down"
	if state in ["title", "howto", "settings"] and settings_from != "pause":
		music.play("title")
		music.set_intensity(true)
	elif state != "over":
		music.play("boss" if fighting else lv.tk)
		music.set_intensity((fighting and B.phase > 1) or (state == "play" and mult() > 1))
	else:
		music.set_intensity(false)


func today_key() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]


## Adds points through the streak multiplier and pops the amount where it happened.
func add_score(base: int, x: float, y: float, label := "") -> void:
	combo += 1
	combo_t = COMBO_TIME
	var m := mult()
	var pts := base * m
	score += pts
	pop(("%s +%d" % [label, pts]) if label != "" else "+%d" % pts, x, y, "#ffd36a" if m > 1 else "#efd27a")
	if combo % 5 == 0 and m > 1:
		pop("¡Racha x%d!" % m, P.x + P.w / 2, P.y - 26, "#ff9a5a")
		sfx.play("combo", 0, 1.0 + (m - 2) * 0.06)


func mult() -> int:
	return mini(5, 1 + combo / 5)


func vibe(ms: int) -> void:
	if vibrate and not sfx.silent:
		Input.vibrate_handheld(ms)


## Web build only: calls the online ranking in web/public/rata.js. Other platforms stay offline.
## A call that can open the ranking dialog drops held keys and touches: the dialog takes focus and swallows their release.
func web_call(js: String, opens_dialog := false) -> void:
	if not OS.has_feature("web"):
		return
	if opens_dialog:
		K.clear()
		TP.stick = null
		TP.jump = null
	JavaScriptBridge.eval("window.rata && rata." + js)


# ---------------------------------------------------------------- input

func _input(e: InputEvent) -> void:
	if e is InputEventKey and not e.echo:
		var code: int = e.physical_keycode
		if e.pressed:
			if not K.get(code, false):
				PR[code] = true
			K[code] = true
		else:
			K[code] = false
	elif e is InputEventScreenTouch:
		var p: Vector2 = e.position
		if is_menu():
			_menu_pointer(p, e.pressed, false)
			return
		if e.pressed:
			if state == "play" and p.x > W - 40 - SR and p.y < 40:
				pause_game()
				return
			if state == "trans":
				PR[KEY_ENTER] = true
			if state != "play":
				return
			if p.x < W * 0.45:
				if TP.stick == null:
					TP.stick = {"id": e.index, "ox": p.x, "oy": p.y, "x": p.x, "y": p.y, "dn": false}
			elif TP.jump == null:
				TP.jump = {"id": e.index, "x": p.x, "y": p.y}
				if not K.get(KEY_SPACE, false):
					PR[KEY_SPACE] = true
				K[KEY_SPACE] = true
		else:
			if TP.stick != null and TP.stick.id == e.index:
				TP.stick = null
			if TP.jump != null and TP.jump.id == e.index:
				TP.jump = null
				K[KEY_SPACE] = false
	elif e is InputEventScreenDrag:
		var s = TP.stick
		if s == null or s.id != e.index:
			return
		s.x = e.position.x
		s.y = e.position.y
		var dx: float = s.x - s.ox
		if absf(dx) > ST_MAX:
			s.ox = s.x - signf(dx) * ST_MAX  # the origin trails the thumb, so reversing is instant
		if touch_dir() != 0:
			TP.used = true
		var dy: float = s.y - s.oy
		if not s.dn and dy > ST_DOWN:
			s.dn = true
			PR[KEY_DOWN] = true
		elif s.dn and dy < ST_DOWN * 0.4:
			s.dn = false
	elif e is InputEventMouseMotion and is_menu():
		var i := _btn_at(e.position)
		MENU.hover = i >= 0
		if i >= 0:
			MENU.sel = i
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if is_menu():
			_menu_pointer(e.position, e.pressed, true)
		elif state != "play":
			if e.pressed:
				PR[KEY_ENTER] = true
		elif e.pressed:
			if not K.get(KEY_SPACE, false):
				PR[KEY_SPACE] = true
			K[KEY_SPACE] = true
		else:
			K[KEY_SPACE] = false


func _btn_at(p: Vector2) -> int:
	var bs := menu_buttons()
	for i in bs.size():
		var b: Dictionary = bs[i]
		if p.x >= b.x - 3 and p.x < b.x + b.w + 3 and p.y >= b.y - 3 and p.y < b.y + b.h + 3:
			return i
	return -1


func _menu_pointer(p: Vector2, pressed: bool, mouse: bool) -> void:
	var i := _btn_at(p)
	if pressed:
		MENU.press = menu_buttons()[i].id if i >= 0 else ""
		if i >= 0:
			MENU.sel = i
		if not mouse:
			MENU.kb = false
	elif MENU.press != "":
		var id: String = MENU.press
		MENU.press = ""
		if i >= 0 and menu_buttons()[i].id == id:
			activate(id)


func held(a: Array) -> bool:
	for k in a:
		if K.get(k, false):
			return true
	return false


func hit(a: Array) -> bool:
	for k in a:
		if PR.get(k, false):
			return true
	return false


func touch_dx() -> float:
	return TP.stick.x - TP.stick.ox if TP.stick != null else 0.0


func touch_dir() -> int:
	var d := touch_dx()
	return 0 if absf(d) < ST_DEAD else int(signf(d))


func _notification(what: int) -> void:
	var away := what == NOTIFICATION_APPLICATION_PAUSED or (what == NOTIFICATION_APPLICATION_FOCUS_OUT and Engine.get_write_movie_path() == "")
	if away and state == "play":
		pause_game()


# ---------------------------------------------------------------- physics

func solid_rect(x: float, y: float, w: float, h: float) -> bool:
	for ty in range(floori(y / TS), floori((y + h - 0.01) / TS) + 1):
		for tx in range(floori(x / TS), floori((x + w - 0.01) / TS) + 1):
			if Level.is_s(lv.tile(tx, ty)):
				return true
	return false


## Returns true when blocked. step = how many px the body may climb (ledge assist).
func move_x(b: Body, dx: float, step := 0) -> bool:
	if dx == 0.0:
		return false
	var nx := b.x + dx
	if not solid_rect(nx, b.y, b.w, b.h):
		b.x = nx
		return false
	for k in range(1, step + 1):
		if not solid_rect(nx, b.y - k, b.w, b.h):
			b.x = nx
			b.y -= k
			return false
	b.x = floorf((nx + b.w - 0.01) / TS) * TS - b.w if dx > 0 else (floorf(nx / TS) + 1) * TS
	return true


func move_y(b: Body) -> void:
	var pb := b.y + b.h
	b.y += b.vy
	b.ground = false
	var x0 := floori(b.x / TS)
	var x1 := floori((b.x + b.w - 0.01) / TS)
	if b.vy >= 0:
		var ty := floori((b.y + b.h) / TS)
		var top := ty * TS
		for tx in range(x0, x1 + 1):
			var c := lv.tile(tx, ty)
			if Level.is_s(c) or (c == Level.C_EQ and b.drop == 0 and pb <= top + 0.01):
				b.y = top - b.h
				b.vy = 0
				b.ground = true
				break
	else:
		var ty := floori(b.y / TS)
		for tx in range(x0, x1 + 1):
			if Level.is_s(lv.tile(tx, ty)):
				b.y = (ty + 1) * TS
				b.vy = 0
				break


func on_one_way() -> bool:
	var ty := floori((P.y + P.h) / TS)
	var ow := false
	for tx in range(floori(P.x / TS), floori((P.x + P.w - 0.01) / TS) + 1):
		var c := lv.tile(tx, ty)
		if Level.is_s(c):
			return false
		if c == Level.C_EQ:
			ow = true
	return ow


func blocked_ahead(e: Body) -> bool:
	var fx_ := e.x + e.w + 1 if e.face > 0 else e.x - 2
	if solid_rect(fx_, e.y, 1, e.h - 1):
		return true
	var c := lv.tile(floori(fx_ / TS), floori((e.y + e.h + 1) / TS))
	return not (Level.is_s(c) or c == Level.C_EQ) or c == Level.C_G


func los(x0: float, y0: float, x1: float, y1: float) -> bool:
	var dx := x1 - x0
	var dy := y1 - y0
	var n := int(sqrt(dx * dx + dy * dy) / 4)
	for i in range(1, n):
		var t := float(i) / n
		if Level.is_s(lv.tile(floori((x0 + dx * t) / TS), floori((y0 + dy * t) / TS))):
			return false
	return true


func ground_below(x: float, y: float) -> float:
	var yy := y
	while yy < y + 90:
		var c := lv.tile(floori(x / TS), floori(yy / TS))
		if Level.is_s(c) or c == Level.C_EQ:
			return floorf(yy / TS) * TS
		yy += 3
	return -1.0


func overlap(x: float, y: float, w: float, h: float, b) -> bool:
	return x < b.x + b.w and x + w > b.x and y < b.y + b.h and y + h > b.y


# ---------------------------------------------------------------- effects

func col(t: float) -> Color:
	return lv.rp.at(t)


func burst(x: float, y: float, n: int, cols: Array, sp: float) -> void:
	for i in n:
		parts.append({"x": x, "y": y, "vx": (randf() - 0.5) * sp * 2, "vy": -randf() * sp * 1.6, "g": 0.16, "life": 30 + randf() * 25, "c": Color(cols[i % cols.size()])})


func dust(x: float, y: float, n: int) -> void:
	for i in n:
		parts.append({"x": x + (randf() - 0.5) * 8, "y": y - 1, "vx": (randf() - 0.5) * 1.1, "vy": -randf() * 0.7, "g": -0.006, "life": 18 + randf() * 12, "c": col(0.65)})


func pop(txt: String, x: float, y: float, c: String) -> void:
	pops.append({"txt": txt, "x": x, "y": y, "c": Color(c), "t": 55})


func msg(t: String, d: int) -> void:
	if sfx.silent:
		return
	msg_txt = t
	msg_t = d


func puff(x: float, y: float, dir: float, s := 1.0) -> void:
	fx.append({"k": "puff", "x": x, "y": y, "dir": dir, "s": s, "t": 0, "d": 16 + s * 4})


func ring(x: float, y: float, c: Variant, s := 1.0, flat := false, vert := false) -> void:
	fx.append({"k": "ring", "x": x, "y": y, "c": Color(c), "s": s, "flat": flat, "vert": vert, "t": 0, "d": 14})


func star(x: float, y: float, c: String, s := 1.0) -> void:
	fx.append({"k": "star", "x": x, "y": y, "c": Color(c), "s": s, "t": 0, "d": 12})


func spark(x: float, y: float, c: String) -> void:
	fx.append({"k": "spark", "x": x, "y": y, "c": Color(c), "t": 0, "d": 18})


## Sprite-stacked debris: tumbles through its baked angles, bounces twice, settles and blinks out.
func chunks(x: float, y: float, set_: String, n: int, sp := 2.0) -> void:
	for i in n:
		debris.append({"x": x + (randf() - 0.5) * 6, "y": y, "vx": (randf() - 0.5) * sp * 2, "vy": -1 - randf() * sp * 1.4, "a": randf() * 8,
			"va": (-1 if randf() < 0.5 else 1) * (0.25 + randf() * 0.35), "set": "deb_" + set_, "life": int(55 + randf() * 30), "b": 0})


func upd_debris() -> void:
	for i in range(debris.size() - 1, -1, -1):
		var d: Dictionary = debris[i]
		d.vy = minf(d.vy + 0.25, 6)
		d.x += d.vx
		d.y += d.vy
		d.a += d.va
		var c := lv.tile(floori(d.x / TS), floori(d.y / TS))
		if d.vy > 0 and (Level.is_s(c) or c == Level.C_EQ):
			d.y = floorf(d.y / TS) * TS - 0.1
			d.b += 1
			if d.b <= 2:
				d.vy *= -0.42
				d.vx *= 0.6
				d.va *= 0.6
			else:
				d.vy = 0
				d.vx *= 0.7
				d.va *= 0.5
		d.life -= 1
		if d.life <= 0:
			debris.remove_at(i)
	if debris.size() > 90:
		debris = debris.slice(debris.size() - 90)


# ---------------------------------------------------------------- player

func reset_player(sp: Vector2, hp := 5) -> void:
	P = Player.new()
	P.x = sp.x - 2
	P.y = sp.y - 10
	P.w = 16
	P.h = 10
	P.hp = hp
	P.safe = Vector2(P.x, P.y)


func hurt(dir: float, src: String) -> void:
	if P.inv > 0 or P.dead or demo_on() or immune:
		return
	P.last_src = src
	if combo >= 5:
		pop("Racha perdida", P.x + 8, P.y - 22, "#e3796a")
	combo = 0
	combo_t = 0
	vibe(70)
	music.duck()
	P.hp -= 1
	P.inv = 100
	P.vx = dir * 3.4
	P.vy = -4.2
	P.lock = 16
	P.hurt_t = 22
	P.flash_t = 6
	hitstop = 8
	shk = 6
	flash = 10
	hp_shake = 20
	sfx.play("hit")
	if src == "grill":
		sfx.play("sizzle")
	star(P.x + P.w / 2, P.y + P.h / 2, "#fff1d0", 1.3)
	burst(P.x + 8, P.y + 5, 12, ["#e8d9b0", "#c4483e", "#7a3b34"], 2.4)
	pop("-1", P.x + 8, P.y - 10, "#e3796a")
	if P.hp <= 0:
		P.dead = true
		P.dead_t = 0
		P.vy = -5
		sfx.play("die")


func wall_at(x: float) -> bool:
	return solid_rect(x, P.y + 2, 1, P.h - 4)


func light_at(x: float, y: float) -> float:
	var s := 0.0
	for L in lv.lamps:
		if L.off:
			continue
		var dx: float = x - L.lx
		var dy: float = y - L.ly
		if absf(dx) > 160:
			continue
		var ca := cos(L.ang)
		var sa := sin(L.ang)
		var al := dx * ca + dy * sa
		var pe := absf(-dx * sa + dy * ca)
		if al > -6 and al < L.len + 14 and pe < al * 0.45 + 10:
			s += 1 - al / (L.len * 1.8)
		elif dx * dx + dy * dy < 900:
			s += 0.5
	for hh in lv.hot:
		if absf(x - hh.x - 6) < 34 and absf(y - hh.y) < 40:
			s += 0.35
	return s


func update_player() -> void:
	P.prev_b = P.y + P.h
	if P.dead:
		P.dead_t += 1
		P.vy = minf(P.vy + 0.4, 6)
		P.y += P.vy
		P.x += P.vx * 0.5
		return
	var bot := demo_on() or trailer_bot
	var kd := 1 if bot else (1 if held(RIGHT) else 0) - (1 if held(LEFT) else 0)
	var dir := kd if kd != 0 else touch_dir()
	var jh: bool = DEMO.hold > 0 if bot else held(JUMP)
	if DEMO.jump if bot else hit(JUMP):
		P.buf = 8
	elif P.buf > 0:
		P.buf -= 1
	var sprint: bool = dir != 0 and (DEMO.run if bot else (held(RUN) or (kd == 0 and absf(touch_dx()) > ST_RUN)))
	if P.lock > 0:
		P.lock -= 1
	if dir != 0 and P.lock == 0:
		P.face = dir
	if P.lock == 0:
		var acc := (0.36 if sprint else 0.42) if P.ground else 0.26
		P.vx += clampf(dir * (3.45 if sprint else 2.0) - P.vx, -acc, acc)
	if not bot and hit(DOWN):
		if P.ground and on_one_way():
			P.drop = 14
			P.y += 1
		elif not P.ground:
			P.vy = maxf(P.vy, 5)
	P.skid = P.ground and dir != 0 and signf(P.vx) == -dir and absf(P.vx) > 1.6
	if P.skid and tick % 3 == 0:
		dust(P.x + (P.w if P.vx > 0 else 0.0), P.y + P.h, 1)
		if tick % 9 == 0:
			sfx.play("skid")
	if sprint and not P.was_spr and P.ground:
		puff(P.x + P.w / 2 - P.face * 8, P.y + P.h, -P.face, 1.2)
		sfx.play("dash")
	P.was_spr = sprint
	P.spr = sprint
	# environment pushes: conveyors, wind, fan updraft
	P.push = 0
	if P.ground:
		var c := lv.tile(floori((P.x + P.w / 2) / TS), floori((P.y + P.h + 1) / TS))
		if c == Level.C_GT:
			P.push = 1.2
		elif c == Level.C_LT:
			P.push = -1.2
	for b in lv.blowers:
		if b.on and overlap(b.zx, b.zy, b.zw, b.zh, P):
			P.push += b.dir * b.force
	var lift := 0.0
	for f in lv.fans:
		var in_c: bool = f.on and overlap(f.x + 2, f.top, f.w - 4, f.y - f.top, P)
		if in_c and not f.inside:
			sfx.play("whoosh")
		f.inside = in_c
		if in_c:
			lift = maxf(lift, clampf((P.y + P.h - f.top) / 48.0, 0, 1) + 0.01)
	var g_a := 0.285 if (P.vy < 0 and jh) else 0.5
	P.vy += g_a
	if lift > 0:
		P.vy -= g_a + 0.55 * lift
		P.vy *= 0.94
		P.vy = maxf(P.vy, -4.2)
		P.coy = 0
		if tick % 4 == 0:
			parts.append({"x": P.x + randf() * P.w, "y": P.y + P.h, "vx": 0.0, "vy": -1.5, "g": 0.0, "life": 10.0, "c": Color(0.88, 0.94, 0.97, 0.5)})
	P.wdir = 0
	if not P.ground and lift == 0:
		if wall_at(P.x - 1):
			P.wdir = -1
		elif wall_at(P.x + P.w):
			P.wdir = 1
	if P.wdir != 0:
		P.wcoy = 7
		P.wlast = P.wdir
	elif P.wcoy > 0:
		P.wcoy -= 1
	if P.wdir != 0 and dir == P.wdir and P.vy > 1:
		P.vy = 1
		if tick % 5 == 0:
			dust(P.x + (P.w if P.wdir > 0 else 0.0), P.y + 5, 1)
	P.vy = minf(P.vy, 6.9)
	if P.buf > 0:
		if P.ground or P.coy > 0:
			P.vy = -5.85
			P.buf = 0
			P.coy = 0
			sfx.play_v("jump")
			puff(P.x + 3, P.y + P.h, -1, 0.8)
			puff(P.x + P.w - 3, P.y + P.h, 1, 0.8)
			ring(P.x + P.w / 2, P.y + P.h, col(0.8), 1, true)
		elif P.wcoy > 0:
			var wx := P.x + (P.w if P.wlast > 0 else 0.0)
			if dir == P.wlast:  # climb hop: keep facing the wall and go up
				P.vy = -5.3
				P.vx = -P.wlast * 1.25
				P.lock = 5
				P.face = P.wlast
			else:
				P.vy = -5.5
				P.vx = -P.wlast * 3.4
				P.lock = 10
				P.face = -P.wlast
			P.buf = 0
			P.wcoy = 0
			sfx.play_v("wj")
			puff(wx, P.y + 5, -P.wlast, 0.9)
			ring(wx, P.y + 5, col(0.8), 0.8, false, true)
	if P.drop > 0:
		P.drop -= 1
	if P.vy < 0 and solid_rect(P.x, P.y + P.vy, P.w, P.h):
		for k in range(1, 6):
			if not solid_rect(P.x + k, P.y + P.vy, P.w, P.h) and not solid_rect(P.x + k, P.y, P.w, P.h):
				P.x += k
				break
			if not solid_rect(P.x - k, P.y + P.vy, P.w, P.h) and not solid_rect(P.x - k, P.y, P.w, P.h):
				P.x -= k
				break
	var was_g := P.ground
	var vyb := P.vy
	if move_x(P, P.vx + P.push, 3 if P.ground else 7):
		P.vx = 0
	move_y(P)
	# landing hard on a crate (a fall or a fast-fall) breaks it
	if P.ground and not was_g and vyb > 4.2:
		var ty := floori((P.y + P.h) / TS)
		var broke := false
		for tx in range(floori(P.x / TS), floori((P.x + P.w - 0.01) / TS) + 1):
			if lv.tile(tx, ty) == Level.C_C:
				break_crate(tx, ty)
				broke = true
		if broke:
			P.ground = false
			P.vy = -3.2
	if P.ground and tick % 6 == 0:
		var ty := floori((P.y + P.h) / TS)
		var a := lv.tile(floori(P.x / TS), ty)
		var b := lv.tile(floori((P.x + P.w - 0.01) / TS), ty)
		if Level.is_s(a) and Level.is_s(b) and a != Level.C_G and b != Level.C_G and a != Level.C_C and b != Level.C_C:
			P.safe = Vector2(P.x, P.y)
	if P.ground:
		P.coy = 6
		if not was_g:
			P.sq = 7
			if vyb > 3:
				sfx.play_v("land")
				var s := clampf(vyb / 5, 0.7, 1.4)
				puff(P.x + 2, P.y + P.h, -1, s)
				puff(P.x + P.w - 2, P.y + P.h, 1, s)
				if vyb > 6:
					shk = maxf(shk, 1.5)
	elif P.coy > 0:
		P.coy -= 1
	if P.sq > 0:
		P.sq -= 1
	P.anim += absf(P.vx)
	if P.ground and absf(P.vx) > 0.4:
		step_acc += absf(P.vx)
		if step_acc > (9.0 if sprint else 13.0):
			step_acc = 0
			sfx.play_v("step", -16 if sprint else -19, 0.12)
	if P.ground and sprint and tick % 4 == 0:
		dust(P.x + (0.0 if P.face > 0 else P.w), P.y + P.h, 1)
	if P.y > lv.ph + 12 and not P.dead:  # a fall costs a heart and returns the rat to the last firm ground
		P.inv = 0
		hurt(0, "pit")
		if not P.dead:
			P.x = P.safe.x
			P.y = P.safe.y
			P.vx = 0
			P.vy = 0
			puff(P.x + P.w / 2, P.y + P.h, 0, 1.2)
		msg("¡Al foso! -1 ♥", 90)
		return
	if tick % 3 == 0:
		if sprint and absf(P.vx) > 2.6:
			P.trail.push_front({"x": P.x + P.w / 2, "y": P.y + P.h, "face": P.face, "k": rat_key()})
			if P.trail.size() > 3:
				P.trail.pop_back()
		elif not P.trail.is_empty():
			P.trail.pop_back()
	if P.inv > 0: P.inv -= 1
	if P.hurt_t > 0: P.hurt_t -= 1
	if P.flash_t > 0: P.flash_t -= 1
	if P.eat_t > 0: P.eat_t -= 1
	if P.ground:
		var ty := floori((P.y + P.h) / TS)
		for tx in range(floori(P.x / TS), floori((P.x + P.w - 0.01) / TS) + 1):
			if lv.tile(tx, ty) == Level.C_G:
				hurt(1 if P.x + 8 >= tx * TS + 6 else -1, "grill")
				break
	P.lit = light_at(P.x + P.w / 2, P.y + P.h / 2) > 0.3


func rat_key() -> String:
	if P.dead or P.hurt_t > 0:
		return "hurt"
	if P.eat_t > 0 and P.ground:
		return "eat"
	if not P.ground:
		if P.wdir != 0 and P.face == P.wdir and P.vy > 0:
			return "wall"
		return "jump" if P.vy < 0 else "fall"
	if P.sq > 3:
		return "squash"
	if P.skid:
		return "skid"
	if absf(P.vx) > 0.3:
		if P.spr and absf(P.vx) > 2.4:
			return "run%d" % (int(P.anim / 9) % 4)
		return "walk%d" % (int(P.anim / 7) % 4)
	return "idle1" if (tick >> 5) % 2 else "idle0"


func break_crate(tx: int, ty: int) -> void:
	var y := ty
	while y >= 0 and lv.tile(tx, y) == Level.C_C:
		lv.set_tile(tx, y, Level.C_DOT)
		for c in lv.crates:
			if c.tx == tx and c.ty == y:
				c.broken = true
		chunks(tx * TS + 6, (y + 1) * TS - 2, "wood", 6, 2)
		dust(tx * TS + 6, (y + 1) * TS, 3)
		add_score(20, tx * TS + 6, y * TS - 6)
		if lv.n == 0 or randf() < 0.35:  # the tutorial's crates always pay
			lv.burgers.append({"x": tx * TS + 1, "y": y * TS + 2, "ph": tx, "got": false})
			lv.total += 1
			star(tx * TS + 6, y * TS + 6, "#f6d27a", 0.8)
		y -= 1
	sfx.play_v("snap")
	shk = maxf(shk, 2.5)
	vibe(25)


# ---------------------------------------------------------------- enemies

func mk_worker(x: float, y: float, i: int, d: float) -> Body:
	var b := Body.new()
	b.x = x; b.y = y - 36; b.w = 15; b.h = 36; b.face = -1 if i % 2 else 1; b.st = "patrol"; b.pal = i % 3; b.d = d
	return b


func headlamp(wk: Body) -> Vector3:
	return Vector3(wk.x + wk.w / 2 + wk.face * 7, wk.y + wk.h - 39, CONE_C if wk.face > 0 else PI - CONE_C)


func sees(wk: Body, range_: float) -> bool:
	if P.dead or blind:
		return false
	var hl := headlamp(wk)
	var ey := hl.y + 4
	var dx := P.x + P.w / 2 - hl.x
	var dy := P.y + P.h / 2 - ey
	var d := sqrt(dx * dx + dy * dy)
	if not P.lit:
		range_ *= 0.55
	if d > range_:
		return false
	if d < 26:
		return true
	if dx * wk.face < 0:
		return false
	var a := atan2(dy, absf(dx))
	if a < CONE_C - CONE_H or a > CONE_C + CONE_H:
		return false
	return los(hl.x, ey, P.x + P.w / 2, P.y + P.h / 2)


func alert_w(wk: Body) -> void:
	wk.st = "alert"
	wk.t = int(26 - 10 * wk.d)
	wk.vx = 0
	sfx.play("alert")
	ring(wk.x + 7, wk.y - 8, "#ff6a4a", 1.1)
	var s := int(signf(P.x + 8 - (wk.x + 7)))
	wk.face = s if s != 0 else wk.face


func stompable(e: Body, top: float) -> bool:
	return not P.dead and P.vy > 0 and overlap(e.x - 1, top - 10, e.w + 2, 14, P) and P.prev_b <= top + 4


func update_worker(wk: Body) -> void:
	wk.vy = minf(wk.vy + 0.45, 6.75)
	if wk.flash_t > 0:
		wk.flash_t -= 1
	var d := wk.d
	var hunting := wk.st == "chase" or wk.st == "search"
	var see := sees(wk, (190.0 if hunting else 140.0) + d * 30)
	var dx := P.x + P.w / 2 - (wk.x + wk.w / 2)
	var dy := P.y + P.h - (wk.y + wk.h)
	match wk.st:
		"patrol":
			wk.vx = wk.face * (0.62 + 0.3 * d)
			if blocked_ahead(wk):
				wk.vx = 0
				wk.st = "idle"
				wk.t = int(50 + randf() * 40)
			if see: alert_w(wk)
		"idle":
			wk.vx = 0
			wk.t -= 1
			if wk.t <= 0:
				wk.face *= -1
				wk.st = "patrol"
			if see: alert_w(wk)
		"alert":
			wk.vx = 0
			wk.t -= 1
			if wk.t <= 0:
				wk.st = "chase"
				wk.lost = 0
		"chase":
			if see: wk.lost = 0
			else: wk.lost += 1
			if absf(dx) > 6: wk.face = int(signf(dx))
			if absf(dx) < 30 and dy > -22 and dy < 9 and not P.dead:
				wk.st = "windup"
				wk.t = int(22 - 6 * d)
				wk.vx = 0
			else:
				wk.vx = 0.0 if blocked_ahead(wk) else wk.face * (2 + 0.6 * d)
				if wk.lost > 150:
					wk.st = "search"
					wk.t = 80
		"windup":
			wk.vx = 0
			wk.t -= 1
			if wk.t <= 0:
				wk.st = "sweep"
				wk.t = 10
				sfx.play("sweep")
		"sweep":
			wk.vx = 0.0 if blocked_ahead(wk) else wk.face * 0.9
			var hx := wk.x + wk.w - 3 if wk.face > 0 else wk.x - 24
			if not P.dead and overlap(hx, wk.y + wk.h - 14, 27, 14, P):
				hurt(wk.face, "sweep")
			wk.t -= 1
			if wk.t <= 0:
				wk.st = "recover"
				wk.t = 26
		"recover":
			wk.vx = 0
			wk.t -= 1
			if wk.t <= 0:
				if see:
					wk.st = "chase"
					wk.lost = 0
				else:
					wk.st = "search"
					wk.t = 80
		"search":
			wk.vx = 0
			if wk.t % 24 == 0: wk.face *= -1
			if see:
				wk.st = "alert"
				wk.t = 10
				sfx.play("alert")
			else:
				wk.t -= 1
				if wk.t <= 0: wk.st = "patrol"
		"stun":
			wk.vx = 0
			wk.t -= 1
			if wk.t <= 0:
				wk.st = "search"
				wk.t = 60
	move_x(wk, wk.vx)
	move_y(wk)
	wk.anim += absf(wk.vx)
	if wk.st != "stun" and stompable(wk, wk.y):
		P.vy = -5.4
		P.y = wk.y - P.h - 2
		wk.st = "stun"
		wk.t = 120
		wk.flash_t = 8
		burst(wk.x + 7, wk.y - 4, 8, ["#cfb676", "#efd27a", "#fff1c0"], 1.8)
		sfx.play_v("stomp")
		shk = 2.5
		add_score(50, wk.x + 7, wk.y - 18)
		lv.kills += 1
		vibe(30)
		star(wk.x + 7, wk.y - 6, "#efd27a")
		ring(wk.x + 7, wk.y - 4, "#efd27a", 1.2, true)


func mk_cook(x: float, y: float, d: float) -> Body:
	var c := Body.new()
	c.x = x; c.y = y - 36; c.w = 15; c.h = 36; c.face = -1; c.st = "idle"; c.cool = 60; c.d = d
	return c


func throw_at(x: float, y: float, k: String, spread := 0.0) -> void:
	var T := 46 + randf() * 8
	var tx := P.x + P.w / 2 + P.vx * T * 0.4 + spread
	var ty := P.y + P.h / 2
	var g := 0.22
	lv.shots.append({"x": x, "y": y, "vx": (tx - x) / T, "vy": (ty - y - 0.5 * g * T * T) / T, "g": g, "k": k, "life": 240, "spin": 0.0})
	sfx.play("throw")


func update_cook(c: Body) -> void:
	c.vy = minf(c.vy + 0.45, 6)
	move_y(c)
	if c.flash_t > 0:
		c.flash_t -= 1
	if c.st == "stun":
		c.t -= 1
		if c.t <= 0:
			c.st = "idle"
		return
	var dx := P.x + P.w / 2 - (c.x + c.w / 2)
	var dist := Vector2(dx, P.y - c.y).length()
	var vis := not P.dead and dist < 240 * (1.0 if P.lit else 0.6) and los(c.x + c.w / 2, c.y + 6, P.x + P.w / 2, P.y + P.h / 2)
	if vis and dx != 0:
		c.face = int(signf(dx))
	if c.st == "wind":
		c.t -= 1
		if c.t <= 0:
			throw_at(c.x + c.w / 2 + c.face * 10, c.y + 6, "patty")
			c.st = "throw"
			c.t = 14
	elif c.st == "throw":
		c.t -= 1
		if c.t <= 0:
			c.st = "idle"
	else:
		c.cool -= 1
		if c.cool <= 0 and vis:
			c.st = "wind"
			c.t = 20
			c.cool = int(110 - 50 * c.d + randf() * 40)
	if stompable(c, c.y):
		P.vy = -5.4
		P.y = c.y - P.h - 2
		c.st = "stun"
		c.t = 150
		c.flash_t = 8
		burst(c.x + 7, c.y - 4, 8, ["#e2ddcd", "#cfcec6"], 1.8)
		sfx.play_v("stomp")
		shk = 2.5
		add_score(50, c.x + 7, c.y - 18)
		lv.kills += 1
		vibe(30)
		star(c.x + 7, c.y - 6, "#efd27a")


func mk_roach(x: float, y: float, d: float) -> Body:
	var r := Body.new()
	r.x = x + 1; r.y = y - 6; r.w = 10; r.h = 6; r.face = 1 if int(x) % 24 else -1; r.d = d
	return r


func update_roach(r: Body) -> void:
	if not r.alive:
		return
	r.vy = minf(r.vy + 0.45, 6)
	if r.ground and blocked_ahead(r):
		r.face *= -1
	if move_x(r, r.face * (0.7 + 0.6 * r.d)):
		r.face *= -1
	move_y(r)
	r.anim += 1
	if not P.dead and overlap(r.x, r.y, r.w, r.h, P):
		if P.vy > 0 and P.prev_b <= r.y + 3:
			r.alive = false
			lv.decals.append(Vector2(roundf(r.x + 5), roundf(r.y + 6)))
			P.vy = -4.8
			add_score(30, r.x + 5, r.y - 10)
			lv.kills += 1
			vibe(20)
			sfx.play_v("squish")
			star(r.x + 5, r.y + 3, "#d8b07a", 0.7)
			burst(r.x + 5, r.y + 3, 8, ["#43240f", "#6b3a1a", "#a7c25a"], 1.3)
		else:
			var s := signf(P.x + P.w / 2 - (r.x + 5))
			hurt(s if s != 0 else 1.0, "roach")


func mk_boss(o: Dictionary) -> Body:
	var b := Body.new()
	b.x = o.x * TS - 5; b.w = 22; b.h = 46; b.face = -1; b.st = "wait"
	if o.kind == 5:  # El Gato: long and low
		b.w = 40; b.h = 28
	b.y = FL * TS - b.h
	b.hp = o.hp; b.max_hp = o.hp; b.kind = o.kind; b.title = o.name; b.ax0 = o.ax0 * TS; b.ax1 = o.ax1 * TS
	return b


func start_boss() -> void:
	var ag: Dictionary = lv.agate
	for y in range(ag.top, FL):
		lv.set_tile(ag.tx, y, Level.C_D)
	ag.open = false
	lv.boss.st = "intro"
	lv.boss.t = 110
	sfx.play("roar")
	shk = 6
	boss_ban = 170
	banner_t = 0


## The attack pool grows with the boss kind and with phase 2 (half health).
## The first three grow one rule at a time; the later three each have their own style:
## La Frutera throws fruit and drops crates, La Exterminadora gasses the floor, El Gato pounces.
func pick_attack(b: Body) -> void:
	var k := b.kind
	var p2 := b.phase > 1
	var o := ["charge", "charge"]
	var few_roaches := lv.roaches.filter(func(r): return r.tmp and r.alive).size() < 2
	match k:
		3:
			o = ["charge", "charge", "throw", "throw", "rain"]
			if p2: o.append("slam")
		4:
			o = ["charge", "charge", "fire", "fire", "slam"]
			if p2 and few_roaches: o.append("summon")  # the gas drives the roaches out
		5:
			o = ["charge", "charge", "slam"]  # a charge into the wall is what leaves it dizzy
			if p2: o.append("rain")  # knocks flowerpots off the ledges
		_:
			if k >= 1 or p2: o.append("slam")
			if k != 1: o.append("throw")
			if k >= 1 and few_roaches: o.append("summon")
			if k == 2 or (k == 1 and p2): o.append("rain")
			if p2 and k != 1: o.append("fire")
	var a: String = o.pick_random()
	if a == b.last:
		a = o.pick_random()
	b.last = a
	var q := 0.75 if p2 else 1.0
	if a == "charge":
		b.st = "wind"
		b.t = int((40 - mini(k, 3) * 6) * q)  # the later bosses keep a readable wind-up
		b.bounces = 1 if p2 else 0
		sfx.play("alert")
	elif a == "slam":
		b.st = "crouch"
		b.t = int(24 * q)
		b.tx = clampf(P.x + P.w / 2, b.ax0 + 24, b.ax1 - 24)
	else:
		b.st = a
		b.t = {"throw": 50, "summon": 50, "rain": 64, "fire": 44}[a]


func boss_down(b: Body) -> void:
	b.st = "down"
	b.vx = 0
	add_score(1000, b.x + b.w / 2, b.y - 44)
	lv.kills += 1
	vibe(150)
	shk = 12
	hitstop = 24
	flash = 6
	sfx.play("crash")
	sfx.play("exit")
	pop("¡K.O.!", b.x + b.w / 2, b.y - 30, "#efd27a")
	# "a El Gato" contracts to "al Gato"
	msg("¡Venciste %s!" % (("al " + b.title.substr(3)) if b.title.begins_with("El ") else ("a " + b.title)), 170)
	burst(b.x + b.w / 2, b.y + 10, 20, ["#efd27a", "#c4483e", "#86a83e", "#fff1c0", "#c48542"], 3)
	for k in ["bun", "cheese", "meat", "leaf"]:
		chunks(b.x + b.w / 2, b.y + 16, k, 3, 2.6)
	ring(b.x + b.w / 2, b.y + 20, "#ffe08a", 2.2)
	ring(b.x + b.w / 2, b.y + 20, "#ff6a3a", 1.4)
	lv.fires.clear()
	lv.drops.clear()
	for r in lv.roaches:
		if r.tmp and r.alive:
			r.alive = false
			burst(r.x + 5, r.y + 3, 6, ["#43240f", "#6b3a1a"], 1.2)
	for i in 3:
		lv.burgers.append({"x": b.x + b.w / 2 - 5 + (i - 1) * 20, "y": FL * TS - 40 - i * 8, "ph": i, "got": false})
	lv.total += 3
	for gt in lv.gates:
		if gt.boss:
			open_gate(gt)


func update_boss(b: Body) -> void:
	if b.flash_t > 0:
		b.flash_t -= 1
	b.vy = minf(b.vy + 0.45, 8)
	if b.st == "wait" or b.st == "down":
		move_y(b)
		return
	var dx := P.x + P.w / 2 - (b.x + b.w / 2)
	var spd := 1.0 + (0.3 if b.phase > 1 else 0.0) + mini(b.kind, 3) * 0.1
	var top := -12.0 if lv.th.out else 26.0
	if b.phase > 1 and tick % 10 == 0:
		parts.append({"x": b.x + b.w / 2 + (randf() - 0.5) * 12, "y": b.y - 18, "vx": (randf() - 0.5) * 0.4, "vy": -0.8, "g": -0.01, "life": 24.0, "c": Color(0.92, 0.92, 0.92, 0.5)})
	var face_p := func() -> void:
		var s := int(signf(dx))
		b.face = s if s != 0 else b.face
	match b.st:
		"intro":
			b.vx = 0
			if b.t % 30 == 0 and b.ground: b.vy = -3
			b.t -= 1
			if b.t <= 0:
				b.st = "idle"
				b.t = 50
		"enrage":
			b.vx = 0
			if b.t % 12 == 0:
				shk = 4
				burst(b.x + b.w / 2, b.y - 8, 5, ["#ff6a3a", "#ffd36a"], 1.8)
			b.t -= 1
			if b.t <= 0:
				b.st = "idle"
				b.t = 20
		"idle":
			b.vx = 0
			face_p.call()
			b.t -= 1
			if b.t <= 0: pick_attack(b)
		"wind":
			b.vx = 0
			if b.t % 6 == 0: dust(b.x + b.w / 2, b.y + b.h, 2)
			b.t -= 1
			if b.t <= 0:
				b.st = "charge"
				sfx.play("dash")
		"charge":
			b.vx = b.face * 3.7 * spd
			if tick % 3 == 0: dust(b.x + b.w / 2 - b.face * 10, b.y + b.h, 1)
		"dizzy":
			b.vx = 0
			b.t -= 1
			if b.t <= 0:
				b.st = "idle"
				b.t = 30
		"crouch":
			b.vx = 0
			b.t -= 1
			if b.t <= 0:
				b.vy = -7.65
				b.vx = clampf((b.tx - (b.x + b.w / 2)) / 34, -4.5, 4.5)
				b.st = "air"
		"throw":
			b.vx = 0
			face_p.call()
			if b.t == 42 or b.t == 28 or (b.kind > 1 and b.t == 14):
				throw_at(b.x + b.w / 2 + b.face * 14, b.y + 12, {2: "pan", 3: "fruit"}.get(b.kind, "patty"), (randf() - 0.5) * 50)
			b.t -= 1
			if b.t <= 0:
				b.st = "rec"
				b.t = 30
		"summon":
			b.vx = 0
			if b.t == 30:
				for sx in [b.ax0 + TS * 2, b.ax1 - TS * 3]:
					var r := mk_roach(sx, FL * TS, 1)
					r.tmp = true
					r.face = 1 if sx < b.x else -1
					lv.roaches.append(r)
					burst(sx + 5, FL * TS - 4, 8, ["#43240f", "#6b3a1a"], 1.4)
					ring(sx + 5, FL * TS - 4, "#d8b07a")
			b.t -= 1
			if b.t <= 0:
				b.st = "rec"
				b.t = 26
		"rain":
			b.vx = 0
			if b.t == 52 or b.t == 36 or b.t == 20:
				shk = 4
				sfx.play("slam")
				puff(b.x, b.y + b.h, -1, 1.2)
				puff(b.x + b.w, b.y + b.h, 1, 1.2)
				for i in (3 if b.phase > 1 else 2):
					var x := b.ax0 + TS * 1.5 + randf() * (b.ax1 - b.ax0 - TS * 3) if i > 0 else P.x + P.w / 2
					lv.drops.append({"x": x, "t": 54, "k": "pan" if b.kind == 2 else "box", "top": top})
			b.t -= 1
			if b.t <= 0:
				b.st = "rec"
				b.t = 30
		"fire":
			b.vx = 0
			if b.t == 24:
				sfx.play("roar")
				var seg := (b.ax1 - b.ax0 - 2 * TS) / 3
				var i := clampi(floori((P.x - b.ax0 - TS) / seg), 0, 2)
				lv.fires.append({"x0": b.ax0 + TS + i * seg, "x1": b.ax0 + TS + (i + 1) * seg, "t": 0, "gas": b.kind == 4})
			b.t -= 1
			if b.t <= 0:
				b.st = "rec"
				b.t = 30
		"rec", "hurt":
			b.vx = 0
			b.t -= 1
			if b.t <= 0:
				b.st = "idle"
				b.t = maxi(18, int((55 - (b.max_hp - b.hp) * 10) * (0.7 if b.phase > 1 else 1.0)))
	var wall := move_x(b, b.vx)
	var was_air := not b.ground
	move_y(b)
	b.anim += absf(b.vx)
	if b.st == "charge" and wall:
		if b.bounces > 0:
			b.bounces -= 1
			b.face *= -1
			shk = 5
			sfx.play("crash")
			star(b.x + (b.w if b.face < 0 else 0.0), b.y + 16, "#fff1d0", 1)
		else:
			b.st = "dizzy"
			b.t = 130 - mini(b.kind, 3) * 20
			shk = 7
			sfx.play("crash")
			star(b.x + (b.w if b.face > 0 else 0.0), b.y + 16, "#fff1d0", 1.4)
			burst(b.x + b.w / 2, b.y + 10, 6, ["#c9c3ae", "#7d5f3f"], 2)
			chunks(b.x + (b.w if b.face > 0 else 0.0), b.y + 14, "stone", 5, 2)
	if b.st == "air" and b.ground and was_air:
		b.st = "rec"
		b.t = 45
		b.vx = 0
		shk = 7
		sfx.play("slam")
		for v in [-3.4, 3.4]:
			lv.waves.append({"x": b.x + b.w / 2, "y": FL * TS, "vx": v, "life": 80})
		chunks(b.x + b.w / 2, FL * TS - 1, "stone", 6, 2.4)
		puff(b.x, b.y + b.h, -1, 1.6)
		puff(b.x + b.w, b.y + b.h, 1, 1.6)
	if P.dead:
		return
	var pad := 30.0 if b.kind == 5 else 14.0  # the cat is low: landing on the shelf above it counts, as it does over the others
	var stomp := P.vy > 0 and overlap(b.x, b.y - pad, b.w, pad + 6, P) and P.prev_b <= b.y + 6
	if stomp:
		P.vy = -6.6
		P.y = minf(P.y, b.y - 14 - P.h)
		if b.st == "dizzy":
			b.hp -= 1
			b.flash_t = 14
			sfx.play("bossHit")
			shk = 8
			hitstop = 10
			add_score(200, b.x + b.w / 2, b.y - 44)
			vibe(50)
			star(b.x + b.w / 2, b.y - 8, "#ffe08a", 1.6)
			ring(b.x + b.w / 2, b.y - 6, "#ffe08a", 1.6, true)
			if b.hp <= 0:
				boss_down(b)
			elif b.phase == 1 and b.hp <= ceili(b.max_hp / 2.0):
				b.phase = 2
				b.st = "enrage"
				b.t = 90
				flash = 6
				sfx.play("roar")
				msg("¡%s se enfurece!" % b.title, 150)
			else:
				b.st = "hurt"
				b.t = 40
		else:
			sfx.play("clang")
			star(b.x + b.w / 2, b.y - 10, "#c9d2d8", 0.8)
			pop("¡Clang!", b.x + b.w / 2, b.y - 30, "#c9d2d8")
			if not b.hint:
				b.hint = true
				msg("Solo le duele cuando está mareado", 140)
	elif overlap(b.x, b.y, b.w, b.h, P) and b.st != "dizzy" and b.st != "hurt":
		var s := signf(P.x + P.w / 2 - (b.x + b.w / 2))
		hurt(s if s != 0 else 1.0, "boss")


# ---------------------------------------------------------------- world

func next_gate():
	for gt in lv.gates:
		if not gt.boss:
			return gt
	return null


func open_gate(gt: Dictionary) -> void:
	for y in range(gt.top, FL):
		lv.set_tile(gt.tx, y, Level.C_DOT)
	gt.open = true
	sfx.play("gate")
	shk = 3
	dust(gt.x + 6, FL * TS, 6)


func upd_lamps() -> void:
	for L in lv.lamps:
		var a: float = sin(tick * 0.022 + L.ph) * 0.3 if L.swing else 0.0
		var cl: float = L.y0 - L.ay
		L.lx = L.ax + sin(a) * cl
		L.ly = L.ay + cos(a) * cl
		L.ang = PI / 2 - a
		L.off = L.get("dead", false) or L.flick and (randf() < 0.035 or ((tick + int(L.ph * 40)) >> 3) % 43 == 0)


func world() -> void:
	for t in lv.traps:
		if t.snap > 0:
			t.snap -= 1
			continue
		var near: bool = absf(P.x + P.w / 2 - t.x - 6) < 46 and absf(P.y + P.h - t.y) < 30
		t.warn = near
		if near and not t.get("warned", false):
			sfx.play("tick", -4, 0.7)
			t.warned = true
		elif absf(P.x + P.w / 2 - t.x - 6) > 90:
			t.warned = false
		if not P.dead and overlap(t.x + 2, t.y - 4, 8, 4, P):
			t.snap = 150
			sfx.play_v("snap")
			burst(t.x + 6, t.y - 4, 4, ["#c9c3ae", "#a07d55"], 1.4)
			chunks(t.x + 6, t.y - 3, "wood", 2, 1.2)
			hurt(-1 if P.x + P.w / 2 < t.x + 6 else 1, "trap")
	if not lv.hot.is_empty() and tick % 3 == 0:
		var hh: Dictionary = lv.hot.pick_random()
		parts.append({"x": hh.x + randf() * TS, "y": hh.y - 1, "vx": (randf() - 0.5) * 0.3, "vy": -0.5 - randf() * 0.6, "g": -0.006, "life": 30 + randf() * 24, "c": Color("#e8843f") if randf() < 0.5 else Color("#ffc46a"), "glow": true})
	for f in lv.fans:
		if f.cyc:
			f.t = (f.t + 1) % 320
			f.on = f.t < 210
		f.spin += (0.22 if f.cyc and f.t > 180 else 0.6) if f.on else 0.0
		if f.on and tick % 2 == 0:
			parts.append({"x": f.x + 3 + randf() * (f.w - 6), "y": f.y - 4, "vx": 0.0, "vy": -3.2 - randf() * 1.5, "g": 0.0, "life": (f.y - f.top) / 4.0, "c": Color(0.84, 0.92, 0.96, 0.4), "h": 3})
	for b in lv.blowers:
		b.t = (b.t + 1) % 260
		b.on = b.t < 170
		b.warn = b.t >= 225
		if b.t == 228 and absf(b.x - P.x) < W:
			sfx.play("whoosh", -6, 0.6)
		b.spin += 0.5 if b.on else 0.04
		if b.on and tick % 2 == 0:
			parts.append({"x": b.x - 2 if b.dir < 0 else b.x + 2 * TS, "y": b.zy + 4 + randf() * (b.zh - 8), "vx": b.dir * (3.5 + randf() * 2), "vy": 0.0, "g": 0.0, "life": b.zw / 4.5, "c": Color(0.86, 0.92, 0.94, 0.38), "w": 5})
	for s in lv.steams:
		var c := int(tick + s.ph) % 150
		if c == 64 and absf(s.x - P.x) < W * 0.7:
			sfx.play("sizzle", -10, 0.6)
		if c == 100 and absf(s.x - P.x) < W:
			sfx.play("steam")
		if c >= 104 and not P.dead and overlap(s.x + 2, s.y - 48, 8, 46, P):
			hurt(-1 if P.x + P.w / 2 < s.x + 6 else 1, "steam")
	for gt in lv.gates:
		if gt.open:
			gt.a = minf(1, gt.a + 0.035)
			continue
		if gt.boss:
			continue
		if lv.eaten >= gt.need or demo_on():
			if P.x + P.w > gt.x - 60:
				open_gate(gt)
		elif not P.dead and P.x + P.w > gt.x - 3 and P.y + P.h > gt.top * TS and tick - gt.bump > 90:
			gt.bump = tick
			var f: int = gt.need - lv.eaten
			sfx.play("locked")
			shk = maxf(shk, 1.5)
			msg("Falta 1 hamburguesa para abrir" if f == 1 else "Faltan %d hamburguesas para abrir" % f, 110)
	var ag = lv.agate
	var B = lv.boss
	if ag != null:
		if ag.open and B != null and B.st == "wait" and P.x > ag.x + 3 * TS and not P.dead:
			start_boss()
		ag.a = minf(1, ag.a + 0.05) if ag.open else maxf(0, ag.a - 0.08)
	for i in range(lv.shots.size() - 1, -1, -1):
		var s: Dictionary = lv.shots[i]
		s.vy += s.g
		s.x += s.vx
		s.y += s.vy
		s.spin += 0.35
		if tick % 2 == 0:
			parts.append({"x": s.x, "y": s.y, "vx": 0.0, "vy": 0.2, "g": 0.05, "life": 12.0, "c": Color("#7a4426") if s.k == "patty" else (Color("#8a6a40") if s.k == "box" else Color("#5a5a62"))})
		s.life -= 1
		if s.life <= 0 or Level.is_s(lv.tile(floori(s.x / TS), floori(s.y / TS))):
			sfx.play_v("splat")
			if s.k == "box": sfx.play_v("snap")
			elif s.k == "pan": sfx.play("clang")
			burst(s.x, s.y, 4, ["#4a4a50", "#8a8a90"] if s.k == "pan" else ["#5b3421", "#8a5a36", "#c4483e"], 1.4)
			chunks(s.x, s.y, "metal" if s.k == "pan" else ("wood" if s.k == "box" else "meat"), 6 if s.k == "box" else 4, 1.8)
			lv.shots.remove_at(i)
			continue
		if not P.dead and overlap(s.x - 4, s.y - 3, 8, 6, P):
			var sg := signf(s.vx)
			hurt(sg if sg != 0 else 1.0, "shot")
			lv.shots.remove_at(i)
	for i in range(lv.drops.size() - 1, -1, -1):
		var d: Dictionary = lv.drops[i]
		d.t -= 1
		if d.t <= 0:
			lv.shots.append({"x": d.x, "y": d.top, "vx": 0.0, "vy": 1.0, "g": 0.35, "k": d.k, "life": 200, "spin": 0.0})
			lv.drops.remove_at(i)
	for i in range(lv.fires.size() - 1, -1, -1):
		var f: Dictionary = lv.fires[i]
		f.t += 1
		var gas: bool = f.get("gas", false)
		if f.t > 60 and tick % 2 == 0:
			var pc := (Color("#9ad870") if randf() < 0.5 else Color("#5aa050")) if gas else (Color("#ffb040") if randf() < 0.5 else Color("#ff6020"))
			parts.append({"x": f.x0 + randf() * (f.x1 - f.x0), "y": FL * TS - 2, "vx": (randf() - 0.5) * 0.4, "vy": -1 - randf(), "g": -0.01, "life": 20.0, "c": pc, "glow": not gas})
		if f.t > 60 and f.t < 170 and not P.dead and overlap(f.x0, FL * TS - (22 if gas else 14), f.x1 - f.x0, 22 if gas else 14, P):
			hurt(-1 if P.x + P.w / 2 < (f.x0 + f.x1) / 2 else 1, "gas" if gas else "grill")
		if f.t >= 170:
			lv.fires.remove_at(i)
	for i in range(lv.waves.size() - 1, -1, -1):
		var wv: Dictionary = lv.waves[i]
		wv.x += wv.vx
		if tick % 2 == 0:
			dust(wv.x, wv.y, 1)
		wv.life -= 1
		if wv.life <= 0 or solid_rect(wv.x + signf(wv.vx) * 6, wv.y - 10, 1, 8):
			lv.waves.remove_at(i)
			continue
		if not P.dead and overlap(wv.x - 5, wv.y - 12, 10, 12, P):
			hurt(signf(wv.vx), "wave")
	if P.dead:
		return
	for b in lv.burgers:
		if not b.got and overlap(b.x - 3, b.y - 4, 16, 14, P):
			b.got = true
			lv.eaten += 1
			add_score(100, b.x + 5, b.y - 8, "¡Ñam!")
			vibe(12)
			lv.heal += 1
			if lv.heal % 4 == 0 and P.hp < 5:
				P.hp += 1
				pop("+1 ♥", b.x + 5, b.y - 18, "#e3796a")
				fx.append({"k": "heart", "x": b.x + 5, "y": b.y - 6, "t": 0, "d": 56})
				sfx.play("check")
			P.eat_t = 10
			sfx.play_v("eat")
			burst(b.x + 5, b.y + 4, 6, ["#c48542", "#86a83e", "#5b3421", "#f0bd3e"], 1.7)
			chunks(b.x + 5, b.y + 4, "bun", 3, 1.6)
			chunks(b.x + 5, b.y + 4, "cheese", 1, 1.4)
			chunks(b.x + 5, b.y + 4, "leaf", 1, 1.4)
			ring(b.x + 5, b.y + 4, "#f6d27a")
			spark(b.x, b.y, "#fff3c4")
			spark(b.x + 10, b.y + 7, "#fff3c4")
			var ng = next_gate()
			if ng != null and lv.eaten == ng.need:
				sfx.play("unlock")
				msg("¡Cuota completa! Ve a la puerta", 130)
	if P.x > lv.end_x and not demo_on():
		level_done()


func common() -> void:
	for i in range(parts.size() - 1, -1, -1):
		var p: Dictionary = parts[i]
		p.vy += p.g
		p.x += p.vx
		p.y += p.vy
		p.life -= 1
		if p.life <= 0:
			parts.remove_at(i)
	if parts.size() > 500:
		parts = parts.slice(parts.size() - 500)
	for i in range(pops.size() - 1, -1, -1):
		pops[i].y -= 0.4
		pops[i].t -= 1
		if pops[i].t <= 0:
			pops.remove_at(i)
	for i in range(fx.size() - 1, -1, -1):
		fx[i].t += 1
		if fx[i].t >= fx[i].d:
			fx.remove_at(i)
	upd_debris()
	upd_cam(false)
	shk *= 0.85
	if flash > 0: flash -= 1
	if banner_t > 0: banner_t -= 1
	if msg_t > 0: msg_t -= 1
	if boss_ban > 0: boss_ban -= 1
	if hp_shake > 0: hp_shake -= 1


func upd_cam(snap: bool) -> void:
	var B = lv.boss
	var lock: bool = B != null and B.st != "wait" and B.st != "down" and not P.dead
	cam_lx += ((0.0 if cam_center else P.face * 36.0) - cam_lx) * (0.2 if cam_center else 0.04)
	var tx := P.x + P.w / 2 - W / 2.0 + cam_lx
	var ty := P.y - H / 2.0 - 10
	if lock:
		tx = (B.ax0 + B.ax1) / 2 - W / 2.0
	if snap:
		cam = Vector2(tx, ty)
	cam.x += (tx - cam.x) * (0.3 if cam_center else 0.12)
	cam.y += (ty - cam.y) * (0.2 if cam_center else 0.09)
	cam.x = clampf(cam.x, 0, lv.pw - W)
	cam.y = clampf(cam.y, 0, lv.ph - H)


func begin(n: int, hp := 5) -> void:
	lv = Level.new()
	lv.load_level(n, run_seed + n * 7919)
	for o in lv.objs:
		match o.k:
			"worker": lv.workers.append(mk_worker(o.x * TS - 2, o.y * TS, lv.workers.size(), o.d))
			"cook": lv.cooks.append(mk_cook(o.x * TS - 2, o.y * TS, o.d))
			"roach": lv.roaches.append(mk_roach(o.x * TS, o.y * TS, o.d))
	if lv.boss_def != null:
		lv.boss = mk_boss(lv.boss_def)
	reset_player(lv.spawn, hp)
	cam_lx = 36
	upd_cam(true)
	banner_t = 150
	msg_t = 0
	boss_ban = 0
	parts.clear()
	pops.clear()
	fx.clear()
	debris.clear()
	state = "play"
	sfx.ambience(lv.tk)


func start_run(is_daily := false) -> void:
	score = 0
	run_burgers = 0
	combo = 0
	combo_t = 0
	daily = is_daily
	daily_key = today_key()
	run_seed = hash("rata-glotona-" + daily_key) if daily else randi()
	begin(1 if daily or seen.has("tutorial") else 0)  # a new player starts with the tutorial
	web_call("run(%s, '%s')" % [daily, daily_key])


## Level bonus, time bonus (faster than 90 s) and a clean-sweep bonus; the breakdown shows during the transition.
func level_done() -> void:
	var secs := int(lv.time / 60.0)
	var level_pts := 250 * lv.n
	var time_pts := maxi(0, 90 - secs) * 10
	var sweep_pts := 500 if lv.eaten >= lv.total and lv.total > 0 else 0
	score += level_pts + time_pts + sweep_pts
	summary = {"n": lv.n, "eaten": lv.eaten, "total": lv.total, "kills": lv.kills, "secs": secs, "level": level_pts, "time": time_pts, "sweep": sweep_pts, "boss": lv.boss != null}
	run_burgers += lv.eaten
	if lv.n == 0:
		seen["tutorial"] = true
		save()
	state = "trans"
	trans_t = 0
	sfx.play("exit")
	vibe(40)


func game_over() -> void:
	state = "over"
	over_t = 0
	MENU.sel = 0
	MENU.press = ""
	new_best = lv.n > best_lv
	new_best_score = score > best_score
	new_daily = daily and score > daily_best
	if new_best:
		best_lv = lv.n
	if new_best_score:
		best_score = score
	if new_daily:
		daily_best = score
	save()
	web_call("over(%d, %d)" % [score, lv.n], true)


func pause_game() -> void:
	state = "pause"
	MENU.sel = 0
	MENU.press = ""
	TP.stick = null
	TP.jump = null
	K[KEY_SPACE] = false


func to_title() -> void:
	state = "title"
	MENU.sel = 0
	MENU.press = ""
	demo_level()


func demo_on() -> bool:
	return state == "title" or state == "howto" or (state == "settings" and settings_from == "title")


func demo_level() -> void:
	var keep: String = state if state in ["howto", "settings"] else "title"
	DEMO.i = (DEMO.i + 1) % DEMO_LV.size()
	run_seed = randi()
	begin(DEMO_LV[DEMO.i])
	state = keep
	DEMO.stuck = 0
	DEMO.best = P.x
	DEMO.fade = 30
	banner_t = 0


## The demo rat: runs right, hops walls, gaps and threats, climbs walls; the level resets if it gets stuck.
func demo_bot() -> void:
	var fr := P.x + P.w
	var foot := P.y + P.h
	var near := func(list: Array, r: float) -> bool:
		for e in list:
			var ew: float = e.w if e is Body else 12.0
			var eh: float = e.h if e is Body else 0.0
			if e.x + ew > P.x and e.x - fr < r and absf(e.y + eh - foot) < 26:
				return true
		return false
	var wall := solid_rect(fr + 1, P.y - 2, 10, P.h - 1)
	var gc := lv.tile(floori((fr + 8) / TS), floori((foot + 3) / TS))
	var gap := P.ground and not Level.is_s(gc) and gc != Level.C_EQ
	var threat: bool = near.call(lv.workers.filter(func(w): return w.st != "stun"), 36) or near.call(lv.traps.filter(func(t): return t.snap == 0), 20) \
		or near.call(lv.roaches.filter(func(r): return r.alive), 24) or lv.steams.any(func(q): return q.x + 12 > P.x and q.x - fr < 18)
	DEMO.run = not threat and not wall
	DEMO.jump = false
	if DEMO.hold > 0:
		DEMO.hold -= 1
	if (P.ground and (wall or gap or threat or (not trailer_bot and randf() < 0.006))) or (not P.ground and P.wdir == 1 and tick % 8 == 0):
		DEMO.jump = true
		DEMO.hold = 9 if threat and not wall and not gap else 18
	if P.x > DEMO.best + 3:
		DEMO.best = P.x
		DEMO.stuck = 0
	else:
		DEMO.stuck += 1


func is_menu() -> bool:
	return state in ["title", "howto", "settings", "pause", "over"]


func pct(v: float) -> String:
	return "%d%%" % roundi(v * 100)


func vib_label() -> String:
	return "Vibración: sí" if vibrate else "Vibración: no"


func snd_label() -> String:
	return "Sonido: no" if sfx.muted else "Sonido: sí"


func menu_buttons() -> Array:
	var c := W / 2.0
	match state:
		"title":
			return [{"id": "play", "label": "Jugar", "x": c - 154, "y": 98, "w": 150, "h": 36, "pri": true}, {"id": "daily", "label": "Reto de hoy", "x": c + 4, "y": 98, "w": 150, "h": 36, "alt": true}] \
				+ _row([{"id": "howto", "label": "Cómo se juega", "w": 120}, {"id": "settings", "label": "Ajustes", "w": 100}] + ([{"id": "board", "label": "Ranking", "w": 90}] if OS.has_feature("web") else []), 152)
		"settings":
			var items: Array = [{"id": "music", "label": "Música: " + pct(music_vol), "x": c - 75, "y": 70, "w": 150, "h": 36}, {"id": "fx", "label": "Efectos: " + pct(sfx_vol), "x": c - 75, "y": 112, "w": 150, "h": 36}]
			if DisplayServer.is_touchscreen_available():
				items.append({"id": "vibe", "label": vib_label(), "x": c - 75, "y": 154, "w": 150, "h": 36})
			items.append({"id": "done", "label": "Listo", "x": c - 60, "y": H - 52, "w": 120, "h": 36, "pri": true})
			return items
		"howto": return [{"id": "back", "label": "Entendido", "x": c - 126, "y": H - 50, "w": 120, "h": 36, "pri": true}, {"id": "tutorial", "label": "Tutorial", "x": c + 6, "y": H - 50, "w": 120, "h": 36}]
		"pause":
			return [{"id": "resume", "label": "Seguir", "x": c - 75, "y": 110, "w": 150, "h": 36, "pri": true}] + _row([{"id": "settings", "label": "Ajustes", "w": 100}, {"id": "menu", "label": "Salir al menú", "w": 120}], 154)
		"over":
			if over_t > 50:
				if OS.has_feature("web"):
					return [{"id": "again", "label": "Otra vez", "x": c - 75, "y": 156, "w": 150, "h": 36, "pri": true}] + _row([{"id": "menu", "label": "Menú", "w": 100}, {"id": "board", "label": "Ranking", "w": 100}], 200)
				return [{"id": "again", "label": "Otra vez", "x": c - 75, "y": 156, "w": 150, "h": 36, "pri": true}, {"id": "menu", "label": "Menú", "x": c - 50, "y": 200, "w": 100, "h": 36}]
	return []


## Centres a row of secondary buttons with 8 px gaps.
func _row(items: Array, y: float) -> Array:
	var total := -8.0
	for it in items:
		total += it.w + 8
	var x := (W - total) / 2.0
	for it in items:
		it.x = x
		it.y = y
		it.h = 36
		x += it.w + 8
	return items


func activate(id: String) -> void:
	sfx.play("back" if id in ["back", "done", "resume"] else "ui")
	vibe(8)
	MENU.press = ""
	match id:
		"play": start_run()
		"tutorial":
			seen.erase("tutorial")
			start_run()
		"daily": start_run(true)
		"again": start_run(daily)
		"vibe":
			vibrate = not vibrate
			save()
			vibe(40)
		"settings":
			settings_from = state
			state = "settings"
			MENU.sel = 0
		"music", "fx":
			var v: float = music_vol if id == "music" else sfx_vol
			v = 1.0 if v <= 0.0 else snappedf(v - 0.25, 0.25)  # 100 -> 75 -> 50 -> 25 -> 0 -> 100
			if id == "music":
				music_vol = v
			else:
				sfx_vol = v
			apply_volumes()
			save()
			if id == "fx":
				sfx.play("eat")
		"done":
			state = settings_from
			MENU.sel = 1 if state == "title" else 1
		"howto":
			state = "howto"
			MENU.sel = 0
		"back":
			state = "title"
			MENU.sel = 1
		"sound": toggle_mute()
		"board": web_call("board(%s)" % daily, true)
		"resume": state = "play"
		"menu": to_title()


func menu_keys() -> void:
	var bs := menu_buttons()
	if bs.is_empty():
		return
	if hit([KEY_DOWN, KEY_RIGHT, KEY_S, KEY_D]):
		MENU.sel = (MENU.sel + 1) % bs.size()
		MENU.kb = true
		sfx.play("tick")
	elif hit([KEY_UP, KEY_LEFT, KEY_W, KEY_A]):
		MENU.sel = (MENU.sel + bs.size() - 1) % bs.size()
		MENU.kb = true
		sfx.play("tick")
	MENU.sel = mini(MENU.sel, bs.size() - 1)
	if hit([KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z, KEY_K]):
		activate(bs[MENU.sel].id)
	elif hit([KEY_ESCAPE, KEY_P]):
		if state == "pause":
			activate("resume")
		elif state == "howto":
			activate("back")
		elif state == "settings":
			activate("done")


func death_title() -> String:
	if P.last_src == "boss" and lv.boss != null:
		return "¡%s te aplastó!" % lv.boss.title
	return CAUSE.get(P.last_src, "¡Te atraparon!")


func toggle_mute() -> void:
	sfx.set_muted(not sfx.muted)
	save()
	msg("Sonido apagado" if sfx.muted else "Sonido encendido", 70)


func _physics_process(_delta: float) -> void:
	tick += 1
	upd_music()
	if hit([KEY_M]):
		toggle_mute()
	if lv.th.rain and state != "pause" and randf() < 0.0012:
		lightning = 10
		thunder_at = tick + 30 + randi() % 40
	if tick == thunder_at:
		sfx.play("thunder")
	if lightning > 0 and state != "pause":
		lightning -= 1
	match state:
		"title", "howto", "settings":
			if state == "settings" and settings_from == "pause":
				menu_keys()
				PR.clear()
				return
			menu_keys()
			if demo_on():
				sfx.silent = true
				demo_bot()
				upd_lamps()
				update_player()
				DEMO.jump = false
				for wk in lv.workers: update_worker(wk)
				for c in lv.cooks: update_cook(c)
				for r in lv.roaches: update_roach(r)
				world()
				common()
				sfx.silent = false
				if DEMO.fade > 0:
					DEMO.fade -= 1
				if P.x > lv.end_x - 24 or DEMO.stuck > 200:
					demo_level()
		"play":
			if hit([KEY_P, KEY_ESCAPE]):
				pause_game()
			elif hit([KEY_R]):
				start_run()
			elif hitstop > 0:
				hitstop -= 1
			else:
				if not P.dead:
					lv.time += 1
					if not tip.is_empty():
						tip.t += 1
					if tick % 10 == 0 and boss_ban == 0 and banner_t == 0:
						check_tips()
					if combo_t > 0:
						combo_t -= 1
						if combo_t == 0:
							combo = 0
				upd_lamps()
				if trailer_bot:
					demo_bot()
				update_player()
				DEMO.jump = DEMO.jump and not trailer_bot
				for wk in lv.workers: update_worker(wk)
				for c in lv.cooks: update_cook(c)
				for r in lv.roaches: update_roach(r)
				if lv.boss != null: update_boss(lv.boss)
				world()
				common()
				if P.dead and P.dead_t > 60:
					game_over()
		"pause":
			menu_keys()
		"trans":
			trans_t += 1
			common()
			if trans_t == 24:
				begin(lv.n + 1, P.hp)
				state = "trans"
			elif trans_t > 24 and trans_t < 1000 and (trans_t >= 210 or (trans_t > 60 and hit(JUMP + [KEY_ENTER]))):
				trans_t = 1000
			if trans_t >= 1020 and state == "trans":
				state = "play"
		"over":
			over_t += 1
			menu_keys()
	PR.clear()


func _process(_delta: float) -> void:
	if lv == null:
		return
	frame_cam()
	var da: float = minf(0.95, lv.th.da * dark_mul) * (1.0 - lightning / 10.0)
	dark_mat.set_shader_parameter("dark", Themes.c8(lv.th.dark))
	dark_mat.set_shader_parameter("da", da)
	for n in layer_nodes:
		n.queue_redraw()
	hud.queue_redraw()


# ---------------------------------------------------------------- drawing

var _cx := 0.0
var _cy := 0.0
var _fcx := 0.0  # this frame's camera, shake included, shared by every layer
var _fcy := 0.0
var _ci: CanvasItem


func frame(name: String, i: int, x: float, y: float, flip := false, variant := "", mod := Color.WHITE) -> void:
	var m: Dictionary = spr[name]
	var tex: Texture2D = m["tex" + variant] if variant != "" else m.tex
	var fw: float = m.w
	var fh: float = m.h
	var dst := Rect2(roundf(x - _cx), roundf(y - _cy), fw, fh)
	if flip:
		_ci.draw_set_transform(Vector2(dst.position.x + fw, dst.position.y), 0, Vector2(-1, 1))
		_ci.draw_texture_rect_region(tex, Rect2(0, 0, fw, fh), Rect2(i * fw, 0, fw, fh), mod)
		_ci.draw_set_transform(Vector2.ZERO)
	else:
		_ci.draw_texture_rect_region(tex, dst, Rect2(i * fw, 0, fw, fh), mod)


func rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	_ci.draw_rect(Rect2(roundf(x - _cx), roundf(y - _cy), roundf(w), roundf(h)), c)


func pcirc(x: float, y: float, r: float, c: Color, dz := 0) -> void:
	var R := ceili(r)
	var cx := roundi(x)
	var cy := roundi(y)
	if dz == 0:  # solid: one rect per row (same pixels as the loop below, a fraction of the draw calls)
		for j in range(-R, R + 1):
			if j * j > r * r:
				continue
			var hw := floori(sqrt(r * r - j * j))
			rect(cx - hw, cy + j, hw * 2 + 1, 1, c)
		return
	for j in range(-R, R + 1):
		for i in range(-R, R + 1):
			if i * i + j * j > r * r:
				continue
			var px := cx + i
			var py := cy + j
			if dz == 1 and (px + py) & 1:
				continue
			if dz == 2 and ((px & 1) or (py & 1)):
				continue
			rect(px, py, 1, 1, c)


func human_frame(set_: String, e: Body, fr: String, variant := "", mod := Color.WHITE) -> void:
	var m: Dictionary = spr[set_]
	var i: int = m.idx.get(fr, m.idx.get("idle", m.idx.get("idle0", 0)))
	var ax: float = m.ax if e.face > 0 else m.w - m.ax
	frame(set_, i, roundf(e.x + e.w / 2) - ax, roundf(e.y + e.h) - m.h, e.face < 0, variant, mod)


func draw_tail(x0: float, y0: float, face: int, k: String, air: bool, t: int, s: float, tint) -> void:
	var run := k.begins_with("run")
	var cA := Color("#b08072")
	var cB := Color("#7c564c")
	var cO := Color("#140e0b")
	if tint != null:
		cA = tint
		cB = tint
		cO = tint
	for i in 15:
		var y: float
		if run:
			y = -i * 0.14 + sin(t * 0.4 + i * 0.6) * 0.6
		elif air:
			y = i * 0.22 + sin(t * 0.25 + i * 0.5) * 0.9
		else:
			y = -(i / 15.0) * (i / 15.0) * 6 + sin(t * 0.12 + i * 0.55) * 0.8
		var x := x0 - face * i * s
		var yy := y0 + roundf(y) * s
		var th := 2 if i < 5 else 1
		rect(x, yy - s, s, (th + 2) * s, cO)
		rect(x, yy, s, s, cA)
		if th > 1:
			rect(x, yy + s, s, s, cB)


func draw_rat(cx: float, by: float, face: int, k: String, air: bool, dead := false, white := false, tint = null, alpha := 1.0) -> void:
	var m: Dictionary = spr.rat
	var ax: float = m.ax if face > 0 else m.w - m.ax
	var dx := roundf(cx - ax)
	var dy := roundf(by - m.h)
	var i: int = m.idx.get(k, 0)
	if dead:
		_ci.draw_set_transform(Vector2(dx - _cx, dy + m.h - _cy), 0, Vector2(1, -1))
		_ci.draw_texture_rect_region(m.tex, Rect2(0, 0, m.w, m.h), Rect2(i * m.w, 0, m.w, m.h))
		_ci.draw_set_transform(Vector2.ZERO)
		return
	var mod := Color(1, 1, 1, alpha)
	var tc = Color("#fff6e6") if white else tint
	draw_tail(dx + 5 if face > 0 else dx + m.w - 6, dy + 20, face, k, air, tick, 1, tc)
	if tc != null:
		frame("rat", i, dx, dy, face < 0, "_w", Color(tc.r, tc.g, tc.b, alpha))
	else:
		frame("rat", i, dx, dy, face < 0, "", mod)


func w_frame(wk: Body) -> String:
	var s := wk.st
	if s in ["alert", "windup", "sweep", "stun"]:
		return s
	var ph := int(wk.anim / 7) % 4
	if absf(wk.vx) > 0.1:
		return ("run%d" if s == "chase" else "walk%d") % ph
	return "run1" if s == "chase" else "idle"


func b_frame(b: Body) -> String:
	match b.st:
		"wind": return "wind"
		"charge": return "run1" if int(b.anim / 10) % 2 else "run0"
		"dizzy": return "dizzy"
		"down": return "down"
		"crouch": return "crouch"
		"air": return "air"
		"throw": return "throw"
		"hurt": return "hurt"
		"summon", "fire": return "call"
		"rain": return "crouch" if b.t % 16 < 8 else "call"
		"enrage": return "enrage" if (tick >> 2) % 2 else "call"
	return "idle1" if (tick >> 4) % 2 else "idle0"


func shadow(x: float, y_f: float, w: float) -> void:
	var gy := ground_below(x, y_f)
	if gy < 0:
		return
	var s := 1 - clampf((gy - y_f) / 90, 0, 0.8)
	var rx := w * 0.5 * s
	var ry := 1.6 * s + 0.6
	for yy in range(floori(gy - 1 - ry), ceili(gy - 1 + ry) + 1):
		var t := (yy + 0.5 - (gy - 1)) / ry
		if absf(t) > 1:
			continue
		var hw := rx * sqrt(1 - t * t)
		rect(roundf(x - hw), yy, roundf(x + hw) - roundf(x - hw), 1, Color(0, 0, 0, 0.3 * s))


func vis(x: float, m := 60.0) -> bool:
	return x > _cx - m and x < _cx + W + m


func frame_cam() -> void:
	var cx := cam.x
	var cy := cam.y
	if shk > 0.3:
		cx += (randf() - 0.5) * shk
		cy += (randf() - 0.5) * shk
	_fcx = roundf(clampf(cx, 0, lv.pw - W))
	_fcy = roundf(clampf(cy, 0, lv.ph - H))


## Each layer node calls this from its own _draw. Order: world, light mask (sub-viewport), darkness, additive glows, overlays.
func draw_layer(ci: CanvasItem, kind: String) -> void:
	if lv == null:
		return
	_ci = ci
	match kind:
		"world": _draw_world(_fcx, _fcy)
		"mask": _draw_mask(_fcx, _fcy)
		"dark": _ci.draw_rect(Rect2(0, 0, W, H), Color.WHITE)
		"glow": _draw_glow(_fcx, _fcy)
		"over": _draw_over(_fcx, _fcy)


func _draw_world(cx: float, cy: float) -> void:
	_cx = 0
	_cy = 0
	_ci.draw_rect(Rect2(0, 0, W, H), lv.rf.at(0.93))
	for li in 3:
		var L: Dictionary = lv.layers[li]
		var tex: Texture2D = L.tex
		var sx := clampf(roundf(cx * L.f), 0, tex.get_width() - W)
		var sy := clampf(roundf(cy * L.f), 0, tex.get_height() - H)
		_ci.draw_texture_rect_region(tex, Rect2(0, 0, W, H), Rect2(sx, sy, W, H))
		if li == 0:
			_bg_anim(0.15, cx, cy)
			_ci.draw_rect(Rect2(0, 0, W, H), Color(lv.rf.at(0.92), 0.18))
			for s in lv.shafts:
				var x: float = s.x - cx * 0.3
				if x + s.w + s.sk < 0 or x > W:
					continue
				var c := Color(lv.rf.at(1), 0.06 + 0.03 * sin(tick * 0.012 + s.ph))
				_ci.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + s.w, 0), Vector2(x + s.w + s.sk, H), Vector2(x + s.sk, H)]), c)
		elif li == 1:
			_bg_anim(0.4, cx, cy)
			_ci.draw_rect(Rect2(0, 0, W, H), Color(lv.rm.at(0.9), 0.12))
	var mc := Color(lv.rf.at(0.92), 0.06)
	for m in lv.mist:
		m.x += m.sp
		if m.x - m.rx > lv.pw:
			m.x = -m.rx
		var x: float = m.x - cx * 0.85
		var y: float = m.y - cy
		if x + m.rx < 0 or x - m.rx > W:
			continue
		for k in range(1, 4):
			_ci.draw_set_transform(Vector2(x, y), 0, Vector2(1, m.ry / m.rx))
			_ci.draw_circle(Vector2.ZERO, m.rx * k / 3.0, mc)
	_ci.draw_set_transform(Vector2.ZERO)
	_ci.draw_texture_rect_region(lv.tiles, Rect2(0, 0, W, H), Rect2(cx, cy, W, H))
	_cx = cx
	_cy = cy
	for L in lv.lamps:
		if vis(L.lx):
			_draw_lamp(L)
	for hh in lv.hot:
		if not vis(hh.x):
			continue
		for i in TS:
			rect(hh.x + i, hh.y, 1, 1, Color("#ffcf6a") if randf() < 0.3 else (Color("#e0703a") if (i + (tick >> 2)) % 2 else Color("#b54a26")))
		rect(hh.x, hh.y + 1, TS, 1, Color("#6e2a19"))
	for b in lv.belts:
		if not vis(b.x):
			continue
		var o: int = floori(tick * 1.2) * b.dir
		for i in TS:
			rect(b.x + i, b.y, 1, 2, Color("#5d584c") if ((b.x + i - o) >> 2) & 1 else Color("#2e2b25"))
	for f in lv.fans:
		if vis(f.x):
			rect(f.x - 2, f.y - 2, f.w + 4, 2, Color("#24221e"))
			frame("fstack", floori(f.spin * 1.3) % 6, f.x + f.w / 2 - 15, f.y - 26)
			rect(f.x + f.w / 2 - 1, f.y - 1, 2, 1, Color("#7fd3e8") if f.on else Color("#3a4a50"))
	for b in lv.blowers:
		if vis(b.x):
			_draw_blower(b)
	for s in lv.steams:
		if vis(s.x):
			_draw_steam(s)
	for gt in lv.gates:
		if vis(gt.x):
			_draw_gate(gt, gt.boss)
	if lv.agate != null and lv.agate.a < 1:
		_draw_gate(lv.agate, true)
	for sg in lv.signs:
		if vis(sg.x, 40):
			_draw_sign_post(sg)
	for d in lv.decals:
		if not vis(d.x, 8):
			continue
		rect(d.x - 3, d.y - 1, 7, 1, Color("#3a2410"))
		rect(d.x - 1, d.y - 2, 3, 1, Color("#5a3a18"))
		rect(d.x + 3, d.y - 1, 1, 1, Color("#7a9a3a"))
	for f in lv.fires:
		_draw_fire(f)
	for d in lv.drops:
		_draw_drop(d)
	for t in lv.traps:
		if vis(t.x):
			_draw_trap(t)
	for c in lv.crates:
		if not c.broken and vis(c.tx * TS):
			frame("cstack", 0, c.tx * TS - 6, (c.ty + 1) * TS - 24)
			var bx: float = c.tx * TS
			var by: float = c.ty * TS
			for q in [[3, 2], [4, 3], [4, 4], [5, 5], [6, 5], [7, 6], [7, 7], [8, 8], [5, 6], [4, 7]]:  # a crack says "breakable"
				rect(bx + q[0], by + q[1], 1, 1, Color("#24170c"))
	for pt in lv.pits:
		for ex in [pt.x0 - TS, pt.x1]:
			if vis(ex):
				for i in range(0, TS, 2):
					rect(ex + i, FL * TS, 2, 2, Color("#e0b040") if (int(ex + i) >> 1) % 2 else Color("#1a140e"))
	for b in lv.burgers:
		if not b.got and vis(b.x):
			frame("bstack", int(floorf(tick / 4.0 + b.ph * 5)) % 16, b.x + 5 - 11, b.y + roundf(sin(tick * 0.08 + b.ph) * 1.5) + 4 - 12)
	for s in lv.shots:
		if s.k == "fruit":  # a tomato, drawn: it spins too fast to need a stacked sprite
			pcirc(s.x, s.y, 3.5, Color("#c43a2a"))
			pcirc(s.x - 1, s.y - 1, 1.5, Color("#ee6a4a"))
			rect(s.x - 1, s.y - 5, 3, 1, Color("#5a8a3a"))
			continue
		var set_ := "cstack" if s.k == "box" else ("pstack" if s.k == "pan" else "mstack")
		var m: Dictionary = spr[set_]
		frame(set_, int(floorf(s.spin * 0.9)) % m.n, s.x - m.w / 2.0, s.y - m.h * 0.66)
	for d in debris:
		if d.life < 16 and d.life % 4 < 2:
			continue
		var m: Dictionary = spr[d.set]
		frame(d.set, posmod(int(floorf(d.a)), m.n), d.x - m.w / 2.0, d.y - m.h + 3)
	for e in lv.workers + lv.cooks:
		if vis(e.x):
			shadow(e.x + e.w / 2, e.y + e.h, e.w + 4)
	if lv.boss != null and vis(lv.boss.x):
		shadow(lv.boss.x + lv.boss.w / 2, lv.boss.y + lv.boss.h, lv.boss.w + 8)
	if not P.hidden and not P.dead:
		shadow(P.x + P.w / 2, P.y + P.h, P.w + 4)
	for r in lv.roaches:
		if r.alive and vis(r.x):
			frame("roach", (int(r.anim) >> 2) & 1, r.x + 5 - 9, r.y + 6 - 9, r.face < 0)
	for wk in lv.workers:
		if vis(wk.x):
			_draw_worker(wk)
	for c in lv.cooks:
		if vis(c.x):
			human_frame("cook", c, c.st, "_w" if c.flash_t > 0 and (c.flash_t >> 1) % 2 else "")
			if c.st == "stun":
				for i in 3:
					var an := tick * 0.15 + i * 2.1
					rect(c.x + 7 + cos(an) * 7, c.y - 6 + sin(an) * 2, 2, 2, Color("#efd27a"))
	if lv.boss != null and vis(lv.boss.x, 80):
		_draw_boss(lv.boss)
	for wv in lv.waves:
		for i in 11:
			var hh := roundf(maxf(0, 6 - absi(i - 5)) * 1.8 + sin(tick * 0.6 + i))
			rect(wv.x - 5 + i, wv.y - hh, 1, hh, Color("#d8c9a0") if i % 2 else Color("#a89870"))
	if not P.hidden:
		if P.spr and absf(P.vx) > 2.6 and not P.dead:
			for i in 4:
				var yy := roundf(P.y + 1 + ((i * 7 + tick * 3) % 9))
				var ln := 8 + ((i * 13 + tick) % 10)
				var xx := roundf(P.x) - ln - 4 - i * 3 if P.face > 0 else roundf(P.x + P.w) + 4 + i * 3
				rect(xx, yy, ln, 1, Color(0.92, 0.88, 0.78, 0.22 + 0.1 * (i % 2)))
		var gc := col(0.88)
		for i in P.trail.size():
			var t: Dictionary = P.trail[i]
			draw_rat(t.x, t.y, t.face, t.k, false, false, false, gc, 0.3 - 0.08 * i)
		if not (P.inv > 0 and not P.dead and P.flash_t <= 0 and (P.inv >> 2) % 2):
			draw_rat(roundf(P.x + P.w / 2), roundf(P.y + P.h), P.face, rat_key(), not P.ground, P.dead, P.flash_t > 0)
	for f in fx:
		_draw_fx(f, false)
	for p in parts:
		if not p.get("glow", false):
			rect(p.x, p.y, p.get("w", 1), p.get("h", 1), p.c)
	_cx = 0
	_cy = 0
	if lv.th.rain:
		var rc := Color(lv.rm.at(0.95), 0.38)
		for i in rain.size():
			var d: Vector2 = rain[i]
			d.y += 6.5
			d.x -= 1.8
			if d.y > H:
				d = Vector2(randf() * (W + 60), -6)
			rain[i] = d
			_ci.draw_rect(Rect2(roundf(d.x), roundf(d.y), 1, 4), rc)


func _draw_over(cx: float, cy: float) -> void:
	_cx = cx
	_cy = cy
	for f in fx:
		_draw_fx(f, true)
	for wk in lv.workers:
		if vis(wk.x):
			var s: String = wk.st
			var al: bool = s in ["alert", "chase", "windup", "sweep"]
			var gcol := Color("#ff5a44") if al else (Color("#ffd36a") if s == "stun" else Color("#9fb6ff"))
			var a := (0.55 + 0.25 * sin(tick * 0.4)) if al else (0.45 if s == "stun" else 0.22)
			human_frame("worker%d" % wk.pal, wk, w_frame(wk), "_e", Color(gcol, a))
	for c in lv.cooks:
		if vis(c.x):
			var hot_: bool = c.st == "wind" or c.st == "throw"
			human_frame("cook", c, c.st, "_e", Color(Color("#ff5a44") if hot_ else (Color("#ffd36a") if c.st == "stun" else Color("#9fb6ff")), 0.22 if c.st == "idle" else 0.55))
	var BB = lv.boss
	if BB != null and BB.st != "wait" and vis(BB.x, 80):
		var a := 0.6 if BB.st == "dizzy" else ((0.45 + 0.3 * sin(tick * 0.3)) if BB.phase > 1 else 0.4)
		human_frame("boss%d" % BB.kind, BB, b_frame(BB), "_e", Color(Color("#ffd36a") if BB.st == "dizzy" else Color("#ff6a3a"), a))
	_draw_tells()
	for m in lv.moths:
		var L: Dictionary = m.lp
		m.a += m.s + sin(tick * 0.1 + m.r) * 0.03
		if L.off or not vis(L.lx):
			continue
		rect(L.lx + cos(m.a) * m.r, L.ly + 8 + sin(m.a * 1.6) * m.r * 0.5, 1, 1, Color("#fff0c8") if (tick >> 1) % 3 else Color("#bba67a"))
	if not P.hidden and not P.dead and not P.lit:
		rect(roundf(P.x + P.w / 2 + P.face * (9 if P.face > 0 else 8)), roundf(P.y + P.h - 9), 1, 1, Color("#ffe9a8"))
	for sg in lv.signs:
		if vis(sg.x, 160):
			_draw_sign_text(sg)
	for p in pops:
		var c: Color = p.c
		c.a = minf(1, p.t / 20.0)
		PixelFont.draw(_ci, p.txt, p.x - cx, p.y - cy, c, 1, 1, Color(0.07, 0.06, 0.04, c.a))
	_cx = 0
	_cy = 0
	if lv.th.motes:
		for m in motes:
			m.a += 0.02
			m.x += 0.09
			m.y -= 0.045
			var x := fposmod(m.x - cx * 0.9, W + 30) - 15
			var y := fposmod(m.y - cy * 0.9 + sin(m.a) * 6, H + 30) - 15
			_ci.draw_rect(Rect2(roundf(x), roundf(y), 1, 1), Color(lv.rp.at(1), 0.3 + 0.3 * sin(m.a * 1.7)))
	var fgt: Texture2D = lv.fg
	_ci.draw_texture_rect_region(fgt, Rect2(0, 0, W, H), Rect2(clampf(roundf(cx * 1.3), 0, fgt.get_width() - W), 0, W, H))
	if lightning > 6:
		_ci.draw_rect(Rect2(0, 0, W, H), Color(0.84, 0.89, 1, 0.22))
	_ci.draw_texture(vignette, Vector2.ZERO)
	if flash > 0:
		_ci.draw_rect(Rect2(0, 0, W, H), Color(0.75, 0.2, 0.16, flash / 30.0))


func _lighten(x: float, y: float, r: float, a: float) -> void:
	if x < -r or x > W + r or y < -r or y > H + r:
		return
	_ci.draw_texture_rect(rad_tex, Rect2(x - r, y - r, r * 2, r * 2), false, Color(1, 1, 1, a))


func _light_cone(x: float, y: float, ang: float, half: float, ln: float, a: float) -> void:
	if x < -ln or x > W + ln:
		return
	var pts := PackedVector2Array([Vector2(x, y), Vector2(x + cos(ang - half) * ln, y + sin(ang - half) * ln), Vector2(x + cos(ang + half) * ln, y + sin(ang + half) * ln)])
	_ci.draw_polygon(pts, PackedColorArray([Color(1, 1, 1, a), Color(1, 1, 1, a * 0.25), Color(1, 1, 1, a * 0.25)]))


## Light holes in the darkness (port of darkness() in the prototype). Drawn additively into the mask viewport.
## Danger tells drawn above the darkness: red rims on armed traps, roach eyes, crate glints, steam danger zone, tip arrow.
func _draw_tells() -> void:
	var pulse := 0.35 + 0.25 * sin(tick * 0.2)
	for t in lv.traps:
		if t.snap > 0 or not vis(t.x):
			continue
		var a := pulse + (0.35 if t.get("warn", false) else 0.0)
		var c := Color(1, 0.32, 0.24, a)
		rect(t.x - 1, t.y - 4, 14, 1, c)
		rect(t.x - 1, t.y, 14, 1, c)
		rect(t.x - 1, t.y - 4, 1, 4, c)
		rect(t.x + 12, t.y - 4, 1, 4, c)
		if (tick >> 3) % 4 == 0:
			rect(t.x + 5, t.y - 6, 1, 1, Color("#fff6d0"))
	for r in lv.roaches:
		if r.alive and vis(r.x) and (tick + int(r.x)) % 90 > 6:
			var ex: float = r.x + (8 if r.face > 0 else 1)
			rect(ex, r.y + 1, 1, 1, Color("#ffe9a8"))
	for c in lv.crates:
		if c.broken or not vis(c.tx * TS):
			continue
		var ph: int = (tick + c.tx * 37) % 160
		if ph < 12:  # a glint sweeps across the lid now and then
			rect(c.tx * TS + ph - 1, c.ty * TS - 2 + ph / 3, 2, 1, Color(1, 0.97, 0.85, 0.8))
	for s in lv.steams:
		var k := int(tick + s.ph) % 150
		if k >= 80 and k < 104 and vis(s.x) and (tick >> 2) % 2:
			var y: float = s.y - 4
			while y > s.y - 50:
				rect(s.x + 5, y, 2, 2, Color(1, 0.36, 0.26, 0.6))
				y -= 6
	if not tip.is_empty() and tip.t < 170:
		var ax: float = tip.x
		var ay: float = tip.y - 22 + roundf(sin(tick * 0.25) * 2)
		var c := Color("#ffd36a")
		for i in 4:
			rect(ax - 3 + i, ay + i, 7 - i * 2, 1, c)


func _draw_mask(cx: float, cy: float) -> void:
	for L in lv.layers:
		for l in L.lights:
			_lighten(l.x - cx * L.f, l.y - cy * L.f, l.r * 1.7, minf(0.85, l.a * 3.2))
	for L in lv.lamps:
		if L.off:
			continue
		var x: float = L.lx - cx
		var y: float = L.ly - cy
		_lighten(x, y, 30, 0.95)
		_light_cone(x, y, L.ang, 0.42, L.len + 6, 0.85)
		_lighten(x + cos(L.ang) * L.len, y + sin(L.ang) * L.len, 48, 0.7)
	for hh in lv.hot:
		_lighten(hh.x + 6 - cx, hh.y - cy, 34, 0.55)
	for b in lv.burgers:
		if not b.got:
			_lighten(b.x + 5 - cx, b.y + 4 - cy, 18, 0.5)
	for gt in lv.gates:
		if not gt.open:
			_lighten(gt.x + 6 - cx, FL * TS - 60 - cy, 30, 0.75)
	for wk in lv.workers:
		if wk.st == "stun":
			continue
		var hl := headlamp(wk)
		_light_cone(hl.x - cx, hl.y - cy, hl.z, CONE_H, 130, 0.6)
		_lighten(hl.x - cx, hl.y - cy, 10, 0.9)
	for f in lv.fans:
		if f.on:
			_lighten(f.x + 12 - cx, f.y - 4 - cy, 20, 0.4)
	for t in lv.traps:
		if t.snap == 0:
			_lighten(t.x + 6 - cx, t.y - 3 - cy, 16, 0.45)
	for r in lv.roaches:
		if r.alive:
			_lighten(r.x + 5 - cx, r.y + 3 - cy, 12, 0.35)
	for s in lv.steams:
		var k := int(tick + s.ph) % 150
		if k >= 60 and k < 104:
			_lighten(s.x + 6 - cx, s.y - 6 - cy, 20, 0.2 + 0.4 * (k - 60) / 44.0)
	for s in lv.steams:
		if int(tick + s.ph) % 150 >= 100:
			_lighten(s.x + 6 - cx, s.y - 24 - cy, 26, 0.35)
	for f in lv.fires:
		if f.t > 40:
			var x: float = f.x0
			while x < f.x1:
				_lighten(x + 18 - cx, FL * TS - 8 - cy, 44, (0.3 if f.get("gas", false) else 0.7) if f.t > 60 else 0.25)
				x += 36
	if lv.car != null and lv.car.t <= 0:
		_light_cone(lv.car.x + lv.car.dir * 14, lv.ph - 44 - cy * 0.4, 0.0 if lv.car.dir > 0 else PI, 0.2, 120, 0.55)
	if not P.hidden:
		_lighten(P.x + P.w / 2 - cx, P.y + P.h / 2 - cy, 56 if hero_light else 28, 0.8 if hero_light else 0.42)


func _glow(x: float, y: float, r: float, c: Color, a: float) -> void:
	if x < -r or x > W + r or y < -r or y > H + r:  # off screen: four circles are not free on a phone
		return
	for i in range(1, 5):
		_ci.draw_circle(Vector2(x, y), r * i / 4.0, Color(c, a * 0.25))


func _cone(x: float, y: float, ang: float, half: float, ln: float, c: Color, a: float) -> void:
	if x < -ln or x > W + ln:
		return
	_ci.draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + cos(ang - half) * ln, y + sin(ang - half) * ln), Vector2(x + cos(ang + half) * ln, y + sin(ang + half) * ln)]), Color(c, a))


## Additive light over everything (port of glows() in the prototype).
func _draw_glow(cx: float, cy: float) -> void:
	var lc := Themes.c8(lv.th.lamp)
	for L in lv.layers:
		for l in L.lights:
			var x: float = l.x - cx * L.f
			var y: float = l.y - cy * L.f
			if x < -60 or x > W + 60:
				continue
			var a: float = l.a
			if l.get("flick", false) and randf() < 0.12:
				a *= 0.25
			_glow(x, y, l.r, l.get("col", lc), a * 0.8)
	for a in lv.bga:
		if a.k == "beacon" and ((tick + a.ph) >> 4) % 3:
			var x := roundf(a.x - cx * a.f)
			var y := roundf(a.y - cy * a.f)
			if x > -30 and x < W + 30:
				_glow(x + 1, y + 1, 9, a.c, 0.4)
	for L in lv.lamps:
		if L.off:
			continue
		var x: float = L.lx - cx
		var y: float = L.ly - cy
		if x < -100 or x > W + 100:
			continue
		_cone(x, y, L.ang, 0.36, L.len, L.col, 0.06)
		_glow(x, y, 14, L.col, 0.38)
		_glow(x + cos(L.ang) * L.len, y + sin(L.ang) * L.len, 34, L.col, 0.09)
	for f in lv.fires:
		if f.t > 60:
			var x: float = f.x0
			while x < f.x1:
				_glow(x + 18 - cx, FL * TS - 6 - cy, 26, Color8(130, 220, 90) if f.get("gas", false) else Color8(255, 110, 40), 0.1 if f.get("gas", false) else 0.14)
				x += 36
	for hh in lv.hot:
		var x: float = hh.x + 6 - cx
		if x > -40 and x < W + 40:
			_glow(x, hh.y - cy, 18, Color8(255, 120, 50), 0.15 + randf() * 0.05)
	for b in lv.burgers:
		if not b.got:
			_glow(b.x + 5 - cx, b.y + 4 - cy, 12, Color8(255, 190, 90), 0.13)
	for s in lv.steams:
		var k := int(tick + s.ph) % 150
		if k >= 60 and k < 104:
			_glow(s.x + 6 - cx, s.y - 3 - cy, 10, Color8(255, 70, 40), 0.1 + 0.25 * (k - 60) / 44.0)
	for pt in lv.pits:
		var mx: float = (pt.x0 + pt.x1) / 2.0 - cx
		if mx > -80 and mx < W + 80:
			_glow(mx, lv.ph - 4 - cy, (pt.x1 - pt.x0) * 0.6, Color8(200, 40, 30), 0.12 + 0.04 * sin(tick * 0.05))
	for t in lv.traps:
		if t.snap == 0:
			_glow(t.x + 6 - cx, t.y - 4 - cy, 7, Color8(255, 120, 70), 0.12)
	for wk in lv.workers:
		if wk.st == "stun":
			continue
		var al: bool = wk.st in ["chase", "alert", "windup", "sweep"]
		var c := Color8(255, 90, 70) if al else Color8(255, 230, 170)
		var hl := headlamp(wk)
		_cone(hl.x - cx, hl.y - cy, hl.z, CONE_H, 150.0 if al else 120.0, c, 0.09 if al else 0.06)
		_glow(hl.x - cx, hl.y - cy, 5, c, 0.45)
	var car = lv.car
	if car != null and car.t <= 0:
		var y := roundf(lv.ph - 40 - cy * 0.4)
		var x := roundf(car.x)
		_cone(x + car.dir * 14, y - 4, 0.0 if car.dir > 0 else PI, 0.18, 120, Color8(255, 240, 190), 0.14)
		_glow(x - car.dir * 14, y - 4, 6, Color8(255, 60, 60), 0.35)
	for p in parts:
		if p.get("glow", false):
			_ci.draw_rect(Rect2(roundf(p.x - cx), roundf(p.y - cy), 1, 1), p.c)


func _bg_anim(f: float, cx: float, cy: float) -> void:
	var C := lv.rf if f < 0.3 else lv.rm
	_cx = 0
	_cy = 0
	for a in lv.bga:
		if a.f != f:
			continue
		var x := roundf(a.x - cx * f)
		var y := roundf(a.y - cy * f)
		if x < -30 or x > W + 30:
			continue
		if a.k == "fan":
			pcirc(x, y, a.r + 2, C.at(0.42))
			pcirc(x, y, a.r, C.at(0.3))
			var s: float = tick * a.sp
			for k in 4:
				var an := s + k * 1.571
				_ci.draw_line(Vector2(x, y), Vector2(x + cos(an) * (a.r - 1), y + sin(an) * (a.r - 1)), C.at(0.62))
			rect(x - 1, y - 1, 2, 2, C.at(0.75))
		elif a.k == "beacon":
			rect(x, y, 2, 2, a.c if ((tick + a.ph) >> 4) % 3 else C.at(0.35))
	var sc := Color(C.at(0.97), 0.2)
	for q in lv.bgp:
		if q.f != f:
			continue
		var x: float = q.x - cx * f
		if x > -20 and x < W + 20:
			pcirc(x, q.y - cy * f, q.r, sc, 1 if q.life < 60 else 0)
	var c = lv.car
	if f == 0.4 and c != null and c.t <= 0:
		var y := roundf(lv.ph - 40 - cy * 0.4)
		var x := roundf(c.x)
		rect(x - 14, y - 7, 28, 6, C.at(0.16))
		rect(x - 9, y - 11, 16, 4, C.at(0.14))
		rect(x + c.dir * 13, y - 5, 2, 2, Color("#fff2c0"))
		rect(x - c.dir * 14, y - 5, 1, 2, Color("#ff3a3a"))


func _draw_lamp(L: Dictionary) -> void:
	var x := roundf(L.lx)
	var y := roundf(L.ly)
	_ci.draw_line(Vector2(L.ax - _cx, L.ay - _cy), Vector2(x - _cx, y - 4 - _cy), col(0.08))
	rect(x - 2, y - 5, 5, 2, col(0.36))
	rect(x - 4, y - 3, 9, 2, col(0.2))
	rect(x - 5, y - 1, 11, 1, col(0.13))
	if not L.off:
		rect(x - 1, y, 3, 1, L.col.lerp(Color.WHITE, 0.55))


func _draw_blower(b: Dictionary) -> void:
	var cx: float = b.x + TS
	var cy: float = b.y + b.h / 2
	pcirc(cx, cy, 11, Color("#24221e"))
	pcirc(cx, cy, 9, Color("#46423a"))
	for k in 3:
		var a: float = b.spin + k * 2.094
		_ci.draw_line(Vector2(cx - _cx, cy - _cy), Vector2(cx + cos(a) * 8 - _cx, cy + sin(a) * 8 - _cy), Color("#9a9586"))
	rect(cx - 1, cy - 1, 3, 3, Color("#c8c2b0"))
	var ox: float = b.x - 2 if b.dir < 0 else b.x + 2 * TS
	var y: float = b.y + 3
	while y < b.y + b.h - 3:
		rect(ox, y, 2, 2, Color("#5a564c"))
		y += 3
	var led := Color("#7fd3e8") if b.on else Color("#3a4a50")
	if b.get("warn", false):
		led = Color("#ff5a44") if (tick >> 2) % 2 else Color("#5a1a14")  # fast red blink: about to blow
		if tick % 5 == 0:
			var sx: float = ox + b.dir * (30 + randf() * 60)
			parts.append({"x": sx, "y": b.zy + 6 + randf() * (b.zh - 12), "vx": -b.dir * 1.6, "vy": 0.0, "g": 0.0, "life": 14.0, "c": Color(0.86, 0.92, 0.94, 0.3)})
	rect(b.x + 2, b.y + 2, 2, 2, led)


func _draw_steam(s: Dictionary) -> void:
	var c := int(tick + s.ph) % 150
	var x: float = s.x
	var y: float = s.y
	var warn := c >= 60 and c < 104
	var heat := clampf((c - 60) / 40.0, 0, 1) if warn else 0.0
	var rx := x + (1.0 if warn and c > 84 and (tick >> 1) % 2 else 0.0)  # the grate rattles just before it blows
	rect(rx + 1, y - 2, 10, 2, Color("#2e2b26").lerp(Color("#d8402c"), heat))
	for i in range(2, 10, 2):
		rect(rx + i, y - 2, 1, 1, Color("#14120f").lerp(Color("#ff8a50"), heat))
	if warn and tick % 4 == 0:
		parts.append({"x": x + 3 + randf() * 6, "y": y - 3, "vx": (randf() - 0.5) * 0.3, "vy": -0.6 - heat, "g": 0.0, "life": 16.0, "c": Color(0.9, 0.9, 0.86, 0.35 + 0.4 * heat)})
	if c >= 100:
		var hg := minf(1, (c - 100) / 8.0) * 48
		for k in 8:
			var yy := y - 4 - k * 6 - ((tick * 2) % 6)
			if y - yy > hg:
				continue
			pcirc(x + 6 + sin(tick * 0.2 + k * 1.3) * 2, yy, 2.5 + k * 0.55 + sin(tick * 0.3 + k), Color(0.94, 0.94, 0.9, 0.85), 1 if k > 6 else 0)


func _draw_gate(gt: Dictionary, boss_g: bool) -> void:
	var x: float = gt.x
	var top: float = gt.top * TS
	var bot := FL * TS
	var hg := bot - top
	var shown := roundf(hg * (1 - gt.a))
	rect(x - 2, top, 2, hg, col(0.2))
	rect(x + TS, top, 2, hg, col(0.2))
	if shown > 0:
		var y := 0.0
		while y < shown:
			rect(x, top + y, TS, 3, Color("#4d4a44"))
			rect(x, top + y, TS, 1, Color("#77736a"))
			y += 4
		rect(x, top + shown - 2, TS, 2, Color("#2a2824"))
	if gt.open or boss_g:
		return
	var ok: bool = lv.eaten >= gt.need
	var sy := bot - 66
	var t := "%d/%d" % [mini(lv.eaten, gt.need), gt.need]
	var pw := maxi(34, PixelFont.width(t) + 20)
	var px := x + 6 - pw / 2.0
	rect(px, sy, pw, 16, Color("#15110d"))
	rect(px + 1, sy + 1, pw - 2, 14, Color("#2b241b"))
	frame("burg", 0, px + 2, sy + 2)
	PixelFont.draw(_ci, t, px + 16 - _cx, sy + 6 - _cy, Color("#8fe07a") if ok else Color("#efe2c0"))
	rect(x + 3, sy - 5, 6, 3, Color("#8fe07a") if ok else Color("#e05a48"))


## A small chalkboard on a post: the lesson's words float above it (see _draw_sign_text).
func _draw_sign_post(sg: Dictionary) -> void:
	var x: float = sg.x
	var y := FL * TS
	rect(x - 1, y - 18, 2, 18, Color("#3a2a1c"))
	rect(x - 9, y - 30, 18, 13, Color("#5a4029"))
	rect(x - 8, y - 29, 16, 11, Color("#1f2a22"))
	rect(x - 8, y - 29, 16, 1, Color("#33443a"))
	var k: String = sg.t
	var c := Color("#efe2c0")
	match k:  # a chalk doodle hints at the lesson
		"move", "run":
			rect(x - 5, y - 24, 9, 1, c); rect(x + 2, y - 26, 1, 5, c); rect(x + 3, y - 25, 1, 3, c)
		"jump", "high", "wall":
			rect(x, y - 27, 1, 7, c); rect(x - 2, y - 25, 5, 1, c); rect(x - 1, y - 26, 3, 1, c)
		"gate":
			for i in 3: rect(x - 4 + i * 3, y - 27, 1, 7, c)
		_:
			rect(x - 1, y - 27, 2, 4, Color("#efd27a")); rect(x - 1, y - 22, 2, 1, Color("#efd27a"))


## The lesson's words, readable over the darkness; they fade in as the rat comes close.
func _draw_sign_text(sg: Dictionary) -> void:
	var d := absf(P.x + P.w / 2 - sg.x)
	var a := clampf((150.0 - d) / 50.0, 0, 1)
	if a <= 0:
		return
	var lines: Array = TUT[sg.t][0 if DisplayServer.is_touchscreen_available() else 1]
	var y0 := FL * TS - 36 - lines.size() * 9
	var bw := 0
	for l in lines:
		bw = maxi(bw, PixelFont.width(l))
	var bx: float = roundf(sg.x - bw / 2.0 - 4)
	rect(bx, y0 - 3, bw + 8, lines.size() * 9 + 4, Color(0.05, 0.04, 0.03, 0.72 * a))
	for i in lines.size():
		PixelFont.draw(_ci, lines[i], sg.x - _cx, y0 + i * 9 - _cy, Color(Color("#efe2c0") if i == 0 else Color("#efd27a"), a), 1, 1, Color(0.07, 0.06, 0.04, a))


func _draw_trap(t: Dictionary) -> void:
	var x: float = t.x + (1.0 if t.get("warn", false) and t.snap == 0 and (tick >> 1) % 2 else 0.0)  # trembles when the rat is close
	var y: float = t.y
	rect(x, y - 3, 12, 3, Color("#7d5f3f"))
	rect(x, y - 1, 12, 1, Color("#5a4229"))
	rect(x, y - 3, 12, 1, Color("#a07d55"))
	if t.snap > 0:
		rect(x + 2, y - 10, 1, 7, Color("#c9c3ae"))
		rect(x + 2, y - 10, 8, 1, Color("#c9c3ae"))
		rect(x + 9, y - 10, 1, 7, Color("#c9c3ae"))
	else:
		rect(x + 1, y - 4, 10, 1, Color("#c9c3ae"))
		rect(x + 9, y - 5, 1, 1, Color("#c9c3ae"))
		rect(x + 4, y - 6, 4, 2, Color("#e8b83f"))
		rect(x + 4, y - 6, 4, 1, Color("#f6d26a"))


func _draw_fire(f: Dictionary) -> void:
	var y := FL * TS
	if f.get("gas", false):  # La Exterminadora's gas: a green warning line, then a low rolling cloud
		if f.t < 60:
			if (tick >> 2) % 2:
				var x0: float = roundf(f.x0)
				while x0 < f.x1:
					rect(x0, y - 1, 2, 1, Color("#9ad870"))
					x0 += 3
			return
		var a := clampf((170 - f.t) / 20.0, 0, 1) * 0.75
		var x1: float = f.x0 + 4
		while x1 < f.x1 - 2:
			var r := 6.0 + sin(x1 * 0.3 + tick * 0.12) * 2.0
			pcirc(x1, y - 8 + sin(x1 + tick * 0.08) * 2, r, Color(0.45, 0.7, 0.35, a), 1)
			pcirc(x1 + 3, y - 12 + cos(x1 * 0.5 + tick * 0.1) * 2, r * 0.6, Color(0.7, 0.88, 0.55, a), 1)
			x1 += 9
		return
	if f.t < 60:
		if (tick >> 2) % 2:
			var x: float = roundf(f.x0)
			while x < f.x1:
				rect(x, y - 1, 2, 1, Color("#ff7a30"))
				x += 3
		return
	var x: float = roundf(f.x0)
	while x < f.x1:
		var h := 6 + roundf(sin(x * 0.7 + tick * 0.5) * 3 + randf() * 4)
		rect(x, y - h, 2, h, Color("#c43a1a"))
		rect(x, y - h * 0.7, 2, h * 0.7, Color("#ff7a2a"))
		rect(x, y - h * 0.35, 2, h * 0.35, Color("#ffd060"))
		x += 2


func _draw_drop(d: Dictionary) -> void:
	var p: float = 1 - d.t / 54.0
	var y := FL * TS
	var rx := 4 + p * 7
	var ry := 1.5 + p
	var c := Color(0, 0, 0, 0.2 + p * 0.35)
	for yy in range(floori(y - 1 - ry), ceili(y - 1 + ry) + 1):
		var t := (yy + 0.5 - (y - 1)) / ry
		if absf(t) > 1:
			continue
		var hw := rx * sqrt(1 - t * t)
		rect(roundf(d.x - hw), yy, roundf(d.x + hw) - roundf(d.x - hw), 1, c)
	if (tick >> 2) % 2:
		rect(d.x - 1, y - 14 + p * 8, 3, 6, Color("#ff5a44"))
		rect(d.x - 1, y - 5 + p * 3, 3, 2, Color("#ff5a44"))


func _draw_worker(wk: Body) -> void:
	human_frame("worker%d" % wk.pal, wk, w_frame(wk), "_w" if wk.flash_t > 0 and (wk.flash_t >> 1) % 2 else "")
	var cx := roundf(wk.x + wk.w / 2)
	var my := roundf(wk.y + wk.h) - 58
	var s := wk.st
	if s == "alert":
		PixelFont.draw(_ci, "!", cx - 2 - _cx, my + roundf(sin(tick * 0.5) * 1.5) - _cy, Color("#efd27a"), 2, 0, Color("#1a1410"))
	elif s in ["chase", "windup", "sweep"]:
		PixelFont.draw(_ci, "!", cx - 2 - _cx, my - _cy, Color("#d65a4a"), 2, 0, Color("#1a1410"))
	elif s == "search":
		PixelFont.draw(_ci, "?", cx - 2 - _cx, my - _cy, Color("#e6dabd"), 2, 0, Color("#1a1410"))
	elif s == "stun":
		for i in 3:
			var an := tick * 0.15 + i * 2.1
			rect(cx + cos(an) * 7, my + 16 + sin(an) * 2, 2, 2, Color("#efd27a"))
	if s == "sweep":
		var p := minf(1, (1 - wk.t / 10.0) * 1.6 + 0.25)
		var ox := cx + wk.face * 6
		var oy := wk.y + wk.h - 8
		for i in 16:
			var an := -1.2 + i / 15.0 * 1.6 * p
			rect(ox + wk.face * cos(an) * 20, oy + sin(an) * 14, 2, 1, Color(1, 0.95, 0.84, 0.2 + 0.6 * i / 15.0))


func _draw_boss(b: Body) -> void:
	var set_ := "boss%d" % b.kind
	human_frame(set_, b, b_frame(b), "_w" if b.flash_t > 0 and (b.flash_t >> 1) % 2 else "")
	if b.phase > 1 and b.st != "down":
		human_frame(set_, b, b_frame(b), "_w", Color(1, 0.23, 0.16, 0.22 + 0.14 * sin(tick * 0.25)))
	if b.st == "wind" and (tick >> 2) % 2:
		var y := FL * TS - 1
		var end_ := b.ax1 if b.face > 0 else b.ax0 + TS
		var x := b.x + b.w / 2
		while (x < end_) if b.face > 0 else (x > end_):
			rect(x, y, 4, 1, Color("#ff5a44"))
			x += b.face * 8
	if (b.st == "crouch" or b.st == "air") and (tick >> 2) % 2:
		var y := FL * TS - 2
		var x := roundf(b.tx)
		var c := Color("#ff5a44")
		rect(x - 14, y, 4, 1, c); rect(x + 10, y, 4, 1, c); rect(x - 14, y - 3, 1, 3, c); rect(x + 13, y - 3, 1, 3, c); rect(x - 1, y - 2, 3, 2, c)
	if b.st == "dizzy":
		for i in 4:
			var an := tick * 0.16 + i * 1.57
			rect(b.x + b.w / 2 + cos(an) * 12, b.y - 12 + sin(an) * 3, 2, 2, Color("#efd27a"))
	if b.st == "wind":
		PixelFont.draw(_ci, "!", b.x + b.w / 2 - 2 - _cx, b.y - 34 + roundf(sin(tick * 0.6) * 2) - _cy, Color("#d65a4a"), 2, 0, Color("#1a1410"))


func _draw_fx(f: Dictionary, em: bool) -> void:
	var p: float = float(f.t) / f.d
	if f.k == "puff":
		if not em:
			pcirc(f.x + f.dir * p * 10 * f.s, f.y - 1 - p * 5 * f.s, (1.4 + p * 3.4) * f.s, col(0.72), (2 if p > 0.78 else 1) if p > 0.5 else 0)
		return
	if not em:
		return
	match f.k:
		"ring":
			var r: float = (2 + p * 10) * f.s
			var rx := r * 0.4 if f.vert else r
			var ry := r * 0.35 if f.flat else (r * 1.3 if f.vert else r)
			var n := ceili(r * 6)
			for i in n:
				if p > 0.6 and i % 2:
					continue
				var a := float(i) / n * TAU
				rect(roundf(f.x + cos(a) * rx), roundf(f.y + sin(a) * ry), 1, 1, f.c)
		"star":
			var inn: float = p * 9 * f.s
			var out: float = (4 + p * 8) * f.s
			for i in 8:
				var a := i * 0.785
				var L := out * 0.6 if i % 2 else out
				var dd := inn
				while dd < L:
					rect(roundf(f.x + cos(a) * dd), roundf(f.y + sin(a) * dd), 1, 1, f.c)
					dd += 1
			if p < 0.35:
				rect(roundf(f.x) - 2, roundf(f.y) - 2, 5, 5, Color("#fffaf0"))
		"spark":
			var s := roundf((1 - absf(p - 0.5) * 2) * 4)
			rect(roundf(f.x) - s, roundf(f.y), s * 2 + 1, 1, f.c)
			rect(roundf(f.x), roundf(f.y) - s, 1, s * 2 + 1, f.c)
		"heart":  # coin-spin: width follows cos, the back face is darker
			var sx := cos(f.t * 0.22)
			var w := absf(sx)
			var y := roundf(f.y - p * 22)
			var c := Color("#e3584a") if sx > 0 else Color("#9a2e28")
			c.a = (1 - p) * 4 if p > 0.75 else 1.0
			var rows := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
			for j in rows.size():
				for i in 7:
					if rows[j][i] == "1":
						rect(roundf(f.x + (i - 3) * 2 * w), y + j * 2, maxf(1, roundf(2 * w)), 2, c)
