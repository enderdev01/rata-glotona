extends Node
## Scripted gameplay shots for the trailer, recorded with Godot's movie maker (real game, real rules; the rat is
## driven by the demo bot or by held keys, and is unhurt so a take never ends early). One shot per run:
##   godot --path . --write-movie out/f.png --fixed-fps 30 --quit-after <frames> -- --shot=<name> --track=out/track.json
## track.json logs where the rat is on screen every frame, so the vertical cut can follow it.

var g
var shot := ""
var t := 0
var o := {}
var track: Array = []
var track_path := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--track="):
			track_path = a.substr(8)
	g.save_path = "user://trailer_save.cfg"
	g.music_vol = 0.0  # effects only: the trailer has its own music bed
	g.apply_volumes()
	for k in g.TIPS:
		g.seen[k] = true
	g.cam_center = true
	g.blind = true
	g.hero_light = true
	g.immune = true
	call_deferred("_setup")


func _exit_tree() -> void:
	if track_path != "":
		var f := FileAccess.open(track_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(track))


func _process(_d: float) -> void:
	if g.lv != null:
		var cx: float = g.P.x + g.P.w / 2
		var cy: float = g.P.y + g.P.h / 2
		if o.get("mid", false) and g.lv.boss != null:  # boss shots: keep both fighters in the vertical window
			cx = (cx + g.lv.boss.x + g.lv.boss.w / 2) / 2
		track.append([snappedf(cx - g._fcx, 0.1), snappedf(cy - g._fcy, 0.1)])


func goto(n: int, seed_: int, hud := false) -> Level:
	g.run_seed = seed_
	g.begin(n)
	g.banner_t = 0
	g.P.inv = 0
	g.hud.visible = hud
	return g.lv


func place(x: float, y := -1.0) -> void:
	g.P.x = x
	g.P.y = (23 * 12 - g.P.h) if y < 0 else y
	g.P.vx = 0
	g.P.vy = 0
	g.upd_cam(true)


## First tile x of a stretch of solid floor `width` tiles long with `clear` empty rows above it.
func open_floor(lv: Level, from: int, width: int, clear := 8) -> int:
	for x in range(maxi(20, from), lv.w - width - 4):
		var ok := true
		for k in width:
			if lv.tile(x + k, 23) != Level.C_HASH:
				ok = false
				break
			for y in range(23 - clear, 23):
				if lv.tile(x + k, y) != Level.C_DOT:
					ok = false
					break
			if not ok:
				break
		if ok:
			return x
	return -1


func burger_at(x: float, y: float) -> void:
	g.lv.burgers.append({"x": x, "y": y, "ph": x * 0.1, "got": false})
	g.lv.total += 1


func _find(n_from: int, n_to: int, seeds: int, test: Callable) -> bool:
	for n in range(n_from, n_to + 1):
		if n % 5 == 0:
			continue
		for s in seeds:
			var lv := goto(n, 1000 + n * 97 + s)
			if test.call(lv):
				return true
	return false


func _setup() -> void:
	match shot:
		"hook", "tension":
			_find(1, 9, 16, func(lv: Level) -> bool:
				var x := open_floor(lv, 20, 14, 4)
				if x < 0:
					return false
				o.x = (x + 6) * 12.0
				return lv.lamps.any(func(L): return absf(L.ax - o.x) < 200))
			place(o.x)
			g.P.face = 1
			if shot == "hook":
				burger_at(o.x + 44, 23 * 12 - 12)
				var wk: Body = g.mk_worker(o.x + 70, 23 * 12, 1, 0.0)
				wk.face = 1
				g.lv.workers.append(wk)
				o.lamps = g.lv.lamps.filter(func(L): return absf(L.ax - o.x) < 260)
				o.lamps.sort_custom(func(a, b): return a.ax > b.ax)
			else:
				for L in g.lv.lamps:
					if absf(L.ax - o.x) < 120:
						L.dead = true
				var wk: Body = g.mk_worker(o.x + 60, 23 * 12, 0, 0.0)
				wk.face = -1
				g.lv.workers.append(wk)
				g.hero_light = false
		"bite":
			_find(1, 9, 16, func(lv: Level) -> bool:
				var x := open_floor(lv, 20, 40, 3)
				o.x = x * 12.0
				return x >= 0)
			place(o.x)
			for i in 3:
				burger_at(o.x + 70 + i * 38, 23 * 12 - 12)
			g.K[KEY_RIGHT] = true
			g.K[KEY_SHIFT] = true
		"gate":
			_find(1, 4, 12, func(lv: Level) -> bool:
				var gt = g.next_gate()
				if gt == null:
					return false
				for k in range(2, 14):
					if lv.tile(int(gt.x / 12) - k, 23) != Level.C_HASH or lv.tile(int(gt.x / 12) - k, 22) != Level.C_DOT:
						return false
				return true)
			var gt = g.next_gate()
			place(gt.x - 84)
			g.lv.end_x = 1e9  # no level summary: the shot is about the gate opening
			g.lv.eaten = gt.need - 1
			burger_at(gt.x - 56, 23 * 12 - 12)
			g.trailer_bot = true
		"stomp":
			_find(1, 9, 16, func(lv: Level) -> bool:
				var x := open_floor(lv, 20, 16, 5)
				o.x = (x + 1) * 12.0
				return x >= 0)
			o.d = _solve_stomp()
			_stomp_reset()
		"climb":
			_find(3, 9, 16, func(lv: Level) -> bool:
				for x in range(24, lv.w - 6):
					if Level.is_s(lv.tile(x, 22)) and Level.is_s(lv.tile(x, 12)) and Level.is_s(lv.tile(x, 8)):
						var ok := true
						for k in range(1, 7):
							if lv.tile(x - k, 23) != Level.C_HASH or lv.tile(x - k, 22) != Level.C_DOT:
								ok = false
						if ok:
							o.wx = x * 12.0
							return true
				return false)
			place(o.wx - 60)
			g.trailer_bot = true
		"crate":
			_find(2, 6, 16, func(lv: Level) -> bool:
				for c in lv.crates:
					var clear := true
					for k in range(1, 9):
						if lv.tile(c.tx - k, 23) != Level.C_HASH or Level.is_s(lv.tile(c.tx - k, 22)) or Level.is_s(lv.tile(c.tx - k, 21)):
							clear = false
					if clear and lv.tile(c.tx, c.ty - 1) != Level.C_C and not Level.is_s(lv.tile(c.tx - 1, c.ty - 1)):
						o.c = c
						return true
				return false)
			g.lv.workers = g.lv.workers.filter(func(w): return absf(w.x - o.c.tx * 12.0) > 320)
			g.lv.traps = g.lv.traps.filter(func(t): return absf(t.x - o.c.tx * 12.0) > 200)
			o.d = _solve_crate()
			place(o.c.tx * 12.0 - 96)
			o.jumped = false
			o.hold = 0
		"streak":
			_find(1, 9, 16, func(lv: Level) -> bool:
				var x := open_floor(lv, 20, 26, 2)
				o.x = x * 12.0
				return x >= 0)
			var gt = g.next_gate()
			if gt != null:
				gt.need = 99  # keeps the quota message out of this shot
			var path := _streak_path()
			for i in range(14, path.size(), 7):
				if g.lv.burgers.size() > 400:
					break
				burger_at(path[i].x - 5, path[i].y - 4)
			place(o.x)
			o.k = 0
		"bgato":
			# El Gato charges into the wall under the rat's shelf, gets dizzy, the rat drops on it: K.O.
			var a := _arena(30, 4242)
			o.a = a
			place((a + 6) * 12.0, 19 * 12.0 - g.P.h)
			g.P.face = -1
			var b: Body = g.lv.boss
			b.max_hp = 3
			b.hp = 1
			b.phase = 2
		"bfrutera":
			# La Frutera throws a volley of tomatoes, then drops crates; the rat hops through it
			var a := _arena(20, 4243)
			place((a + 10) * 12.0)
			g.P.face = 1
			o.mid = true
		"bexterm":
			# La Exterminadora gasses the rat's third of the floor; the rat jumps up to the shelf
			var a := _arena(25, 4244)
			o.a = a
			place((a + 9.5) * 12.0)
			g.P.face = -1
			o.mid = true
		"claim":
			_find(26, 29, 12, func(lv: Level) -> bool:
				var x := open_floor(lv, 20, 30, 6)
				o.x = x * 12.0
				return x >= 0)
			place(o.x)
			g.trailer_bot = true
		"wcocina", "walmacen", "wcallejon", "wmercado", "walcant", "wazotea":
			var r: Array = {"wcocina": [1, 4], "walmacen": [6, 9], "wcallejon": [11, 14], "wmercado": [16, 19], "walcant": [21, 24], "wazotea": [26, 29]}[shot]
			_find(r[0], r[1], 16, func(lv: Level) -> bool:
				var x := open_floor(lv, 20, 14, 3)
				o.x = x * 12.0
				return x >= 0)
			place(o.x)
			g.trailer_bot = true
		"endbg":
			_find(1, 3, 12, func(lv: Level) -> bool:
				var x := open_floor(lv, 20, 34)
				o.x = (x + 17) * 12.0
				return x >= 0 and lv.lamps.any(func(L): return absf(L.ax - o.x) < 160))
			place(o.x)
			g.P.hidden = true


## Enters a boss level with the HUD on and the boss intro skipped: the arena gate at tile `a + 1`.
func _arena(n: int, seed_: int) -> int:
	goto(n, seed_, true)
	g.lv.boss.max_hp = 3
	g.lv.boss.hp = 3
	return g.lv.agate.tx - 1


## Starts the fight on the spot (gate shut, no name banner) and hands the boss its first move.
func _fight(st: String, bt: int) -> void:
	if g.lv.boss.st == "wait":
		g.start_boss()
	g.boss_ban = 0
	g.lv.boss.st = st
	g.lv.boss.t = bt


func _stomp_reset() -> void:
	place(o.x)
	g.P.face = 1
	g.lv.workers = g.lv.workers.filter(func(w): return absf(w.x - o.x) > 400)
	var wk: Body = g.mk_worker(o.x + 150, 23 * 12, 0, 0.0)
	wk.face = -1
	g.lv.workers.append(wk)
	o.wk = wk
	o.jumped = false
	o.hold = 0


## Plays the approach silently for each jump distance and keeps the first that lands on the worker's head.
func _solve_stomp() -> float:
	g.sfx.silent = true
	var found := 70.0
	for d in range(30, 130, 4):
		_stomp_reset()
		var ok := false
		for k in 160:
			_stomp_input(d)
			g.update_player()
			g.update_worker(o.wk)
			g.PR.clear()
			if o.wk.st == "stun":
				ok = true
				break
		if ok:
			found = d
			break
	g.parts.clear()
	g.pops.clear()
	g.fx.clear()
	g.combo = 0
	g.combo_t = 0
	g.score = 0
	g.sfx.silent = false
	return found


func _stomp_input(d: float) -> void:
	g.K[KEY_RIGHT] = true
	if not o.jumped and o.wk.x - g.P.x <= d:
		o.jumped = true
		o.hold = 16
		g.PR[KEY_SPACE] = true
	if o.hold > 0:
		o.hold -= 1
	g.K[KEY_SPACE] = o.hold > 0


func _crate_input(d: float) -> void:
	g.K[KEY_RIGHT] = true
	if not o.jumped and o.c.tx * 12.0 - (g.P.x + g.P.w) <= d:
		o.jumped = true
		o.hold = 18
		g.PR[KEY_SPACE] = true
	if o.hold > 0:
		o.hold -= 1
	g.K[KEY_SPACE] = o.hold > 0


## Tries jump distances silently until the landing breaks the crate (the grid is restored after each try).
func _solve_crate() -> float:
	g.sfx.silent = true
	var grid: PackedByteArray = g.lv.g.duplicate()
	var burgers: Array = g.lv.burgers.duplicate(true)
	var found := 30.0
	for d in range(4, 80, 3):
		g.lv.g = grid.duplicate()
		for c in g.lv.crates:
			c.broken = false
		place(o.c.tx * 12.0 - 96)
		o.jumped = false
		o.hold = 0
		var ok := false
		for k in 120:
			_crate_input(d)
			g.update_player()
			g.PR.clear()
			if o.c.broken:
				ok = true
				break
		if ok:
			found = d
			break
	g.lv.g = grid.duplicate()
	for c in g.lv.crates:
		c.broken = false
	g.lv.burgers = burgers
	g.lv.total = burgers.size()
	g.lv.eaten = 0
	g.combo = 0
	g.combo_t = 0
	g.score = 0
	g.debris.clear()
	g.parts.clear()
	g.fx.clear()
	g.pops.clear()
	g.K.clear()
	g.sfx.silent = false
	return found


func _streak_input() -> void:
	# run hard, hop every 34 ticks holding jump for 12: a rhythm of even arcs
	g.K[KEY_RIGHT] = true
	g.K[KEY_SHIFT] = true
	o.k += 1
	if o.k % 34 == 10:
		g.PR[KEY_SPACE] = true
	g.K[KEY_SPACE] = o.k % 34 >= 10 and o.k % 34 < 22


func _streak_path() -> Array:
	g.sfx.silent = true
	place(o.x)
	o.k = 0
	var pts: Array = []
	for i in 160:
		_streak_input()
		g.update_player()
		g.PR.clear()
		pts.append(Vector2(g.P.x + g.P.w / 2, g.P.y + g.P.h / 2))
	g.parts.clear()
	g.fx.clear()
	g.pops.clear()
	g.combo = 0
	g.combo_t = 0
	g.score = 0
	g.sfx.silent = false
	g.K.clear()
	return pts


func _physics_process(_d: float) -> void:
	t += 1
	match shot:
		"hook":
			# the last worker walks out; lamps die one by one on the beat; only the rat's eyes are left
			if not o.has("lamps"):
				return
			var i := int((t - 60) / 30)
			if t >= 60 and (t - 60) % 30 == 0 and i < o.lamps.size():
				o.lamps[i].dead = true
				g.sfx.play("tick", 0, 0.45)
			if t == 60 + 30 * o.lamps.size():
				for L in g.lv.lamps:
					L.dead = true
			if t > 60 + 30 * o.lamps.size():
				g.dark_mul = move_toward(g.dark_mul, 1.5, 0.02)
			# in the dark the rat creeps towards the burger, then freezes, eyes on it
			var out_t: int = 60 + 30 * o.lamps.size()
			g.K[KEY_RIGHT] = t > out_t - 30 and t < out_t + 4
		"stomp":
			if t > 20:
				_stomp_input(o.d)
		"bfrutera":
			if t == 2:
				_fight("throw", 50)
			if t == 36:
				g.lv.boss.st = "rain"
				g.lv.boss.t = 64
			# hop in place through the volley, then run from the crate shadows
			g.K[KEY_SPACE] = (t - 14) % 28 >= 0 and (t - 14) % 28 < 10 and t >= 14 and t < 70
			if t >= 14 and t < 70 and (t - 14) % 28 == 0:
				g.PR[KEY_SPACE] = true
			g.K[KEY_LEFT] = t >= 64 and t < 90
		"bexterm":
			if t == 2:
				_fight("fire", 44)
			if t == 40:
				g.lv.boss.st = "rec"
				g.lv.boss.t = 400  # it watches the gas work
			if t == 56:
				g.PR[KEY_SPACE] = true
			g.K[KEY_SPACE] = t >= 56 and t < 72
			g.K[KEY_LEFT] = t >= 56 and g.P.x > (o.a + 5.5) * 12.0
			if t == 100:
				g.P.face = 1
		"bgato":
			if g.lv.boss == null:
				return
			var b: Body = g.lv.boss
			if t == 4:  # no name banner over the shot; the cat opens with a pounce to mid-arena
				g.boss_ban = 0
				b.st = "crouch"
				b.t = 18
				b.tx = (o.a + 14) * 12.0
			if t == 136:
				b.st = "wind"
				b.face = -1
				b.t = 24
				g.sfx.play("alert")
			if b.st == "dizzy" and not o.get("go", false):
				o.go = true
				g.K[KEY_LEFT] = true
			if b.st == "down":
				if not o.has("ko"):
					o.ko = t
					print("KO tick ", t)
				g.K[KEY_LEFT] = false
				o.down_t = o.get("down_t", 0) + 1
				if o.down_t > 24:  # after the K.O. the rat dashes for the open gate
					g.K[KEY_RIGHT] = true
					g.K[KEY_SHIFT] = true
		"endbg":
			g.P.x = o.x
		"streak":
			if o.has("k"):
				_streak_input()
		"crate":
			if o.has("d") and t > 6:
				_crate_input(o.d)
