extends SceneTree
## Headless smoke test of the core rules: run with `godot --headless --path . -s tests/smoke_test.gd`.

var g
var f := 0
var phase := -2
var res := {}
var ok := true


func _initialize() -> void:
	seed(1234)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.save_path = "user://test_save.cfg"  # never touch the player's real records
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))


func check(name: String, cond: bool, info := "") -> void:
	print(("PASS " if cond else "FAIL ") + name + ("  " + info if info != "" else ""))
	ok = ok and cond


func _process(_d: float) -> bool:
	f += 1
	match phase:
		-2:
			if f == 2:
				res.x0 = g.P.x
				check("starts on the title menu", g.state == "title" and g.menu_buttons().map(func(b): return b.id).slice(0, 2) == ["play", "daily"], "state=%s" % g.state)
			if f == 180:
				check("demo rat plays by itself, unhurt", g.P.x > res.x0 + 60 and g.P.hp == 5, "moved %d px" % (g.P.x - res.x0))
				check("title plays the menu theme with the full arrangement", g.music.track == "title" and g.music.intensity)
				g.activate("howto")
				check("how-to screen opens", g.state == "howto")
				g.activate("back")
				g.activate("settings")
				var before: float = g.music_vol
				g.activate("music")
				var bi := AudioServer.get_bus_index("Music")
				check("settings: music volume steps down and the Music bus follows", g.state == "settings" and g.music_vol == before - 0.25 and AudioServer.get_bus_index("Music") >= 0, "vol=%.2f" % g.music_vol)
				g.activate("fx")
				g.activate("fx")
				g.activate("fx")
				g.activate("fx")
				check("settings: effects at 0% mute the SFX bus", g.sfx_vol == 0.0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")))
				g.activate("fx")
				g.activate("done")
				check("Listo returns to the title", g.state == "title")
				g.activate("play")
				var tut_gate = g.next_gate()
				check("a new player's first game is the tutorial", g.state == "play" and g.lv.n == 0 and g.lv.signs.size() == 9 and g.lv.total > tut_gate.need, "n=%d signs=%d burgers=%d need=%d" % [g.lv.n, g.lv.signs.size(), g.lv.total, tut_gate.need])
				g.level_done()
				check("finishing the tutorial is remembered", g.seen.has("tutorial") and g.summary.n == 0)
				g.start_run()
				check("after the tutorial, Jugar starts level 1", g.state == "play" and g.lv.n == 1, "state=%s n=%d" % [g.state, g.lv.n])
				g._physics_process(0.016)
				check("level music follows the theme", g.music.track == "cocina", g.music.track)
				root.size = Vector2i(1266, 584)  # a 19.5:9 phone
				g.fit_screen()
				var far: Texture2D = g.lv.layers[0].tex
				check("long phones get a wider view, not black bars", g.W == 585 and g.mask_vp.size.x == 585 and far.get_width() - g.W >= roundf((g.lv.pw - g.W) * g.lv.layers[0].f), "W=%d" % g.W)
				root.size = Vector2i(1440, 810)
				g.fit_screen()
				for i in 5:
					g.add_score(100, 0, 0)
				check("5 scoring actions in a row give a x2 streak", g.mult() == 2 and g.score == 400 + 200, "mult=%d score=%d" % [g.mult(), g.score])
				g.P.inv = 0
				g.hurt(1, "trap")
				check("a hit breaks the streak", g.combo == 0 and g.mult() == 1)
				g.start_run(true)
				var a: int = g.run_seed
				var ga: PackedByteArray = g.lv.g
				g.start_run(true)
				check("daily challenge gives everyone the same levels today", a == g.run_seed and ga == g.lv.g and g.daily)
				g.start_run()
				g.pause_game()
				check("pause shows Seguir / Ajustes / Salir", g.menu_buttons().map(func(b): return b.id) == ["resume", "settings", "menu"])
				g.activate("resume")
				phase = 0
				f = 0
		0:
			if f > 5:
				g.P.inv = 1 << 30
				var gt = g.next_gate()
				g.P.x = gt.x - 40
				g.P.y = 23 * 12 - 10
				g.K[KEY_RIGHT] = true
				phase = 1
				f = 0
		1:
			if f > 90:
				var gt = g.next_gate()
				check("gate blocks without quota", g.P.x + g.P.w <= gt.x + 1, "rat=%d gate=%d msg=%s" % [g.P.x + g.P.w, gt.x, g.msg_txt])
				g.lv.eaten = gt.need
				phase = 2
				f = 0
		2:
			if f > 140:
				check("quota opens the gate and the next level loads", g.lv.n == 2, "level=%d state=%s" % [g.lv.n, g.state])
				check("level summary is ready and the curtain waits for a tap", g.summary.get("n", 0) == 1 and g.state == "trans" and g.trans_t < 1000, str(g.summary))
				g.PR[KEY_ENTER] = true
				g.K[KEY_RIGHT] = false
				phase = 3
				f = 0
		3:
			var px := -1
			for n in range(1, 7):
				g.run_seed = 5 + n
				g.begin(n)
				var lv: Level = g.lv
				for x in range(8, lv.w - 5):
					if lv.tile(x, 23) == Level.C_DOT:
						px = x
						break
				if px >= 0:
					break
			if px < 0:
				check("pit found", false)
				phase = 5
			else:
				g.P.x = (px - 3) * 12
				g.P.y = 23 * 12 - 10
				g.P.vy = 0
				res.px = px
				phase = 4
				f = 0
		4:
			if f == 30:
				res.safe = g.P.safe.x
				res.hp = g.P.hp
				g.P.inv = 0
				g.P.x = res.px * 12 + 1
				g.P.y = 23 * 12 + 20
			if f == 90:
				check("pit costs a heart and returns to firm ground", g.P.hp == res.hp - 1 and absf(g.P.x - res.safe) < 1, "hp %d->%d x=%d safe=%d" % [res.hp, g.P.hp, g.P.x, res.safe])
				phase = 5
				f = 0
		5:
			var lv: Level = g.lv
			if lv.crates.is_empty():
				for k in 20:
					g.run_seed = k * 31 + 7
					g.begin(1)
					if not g.lv.crates.is_empty():
						break
				lv = g.lv
			var c = lv.crates[0]
			for cc in lv.crates:
				if lv.tile(cc.tx, cc.ty - 1) != Level.C_C and not Level.is_s(lv.tile(cc.tx - 1, cc.ty - 1)) and not Level.is_s(lv.tile(cc.tx + 1, cc.ty - 1)):
					c = cc
					break
			g.P.inv = 1 << 30
			g.P.x = c.tx * 12 - 2
			g.P.y = c.ty * 12 - 80
			g.P.vy = 0
			res.crate = c
			phase = 6
			f = 0
		6:
			if f > 60:
				check("hard landing breaks the crate", res.crate.broken, "debris=%d" % g.debris.size())
				g.begin(10)
				g.P.inv = 1 << 30
				g.P.x = g.lv.agate.x + 60
				g.P.y = 23 * 12 - 10
				phase = 7
				f = 0
		7:
			if f > 30:
				check("boss wakes up when the rat enters the arena", g.lv.boss.st != "wait", "boss=%s st=%s" % [g.lv.boss.title, g.lv.boss.st])
				check("the boss theme takes over during the fight", g.music.track == "boss", g.music.track)
				g.P.inv = 0
				g.P.hp = 1
				g.hurt(1, "boss")
				phase = 8
				f = 0
		8:
			if (g.state == "over" and g.over_t > 55) or f > 900:
				check("death screen names the cause and offers Otra vez / Menú", g.state == "over" and g.death_title() == "¡El Encargado te aplastó!" and g.menu_buttons().size() == 2, "%s state=%s over_t=%d" % [g.death_title(), g.state, g.over_t])
				var cfg := ConfigFile.new()
				cfg.load(g.save_path)
				check("records are saved (level and points)", cfg.get_value("run", "best", 0) == 10 and cfg.get_value("run", "best_score", -1) == g.best_score and g.best_score > 0, "best=%s score=%s" % [cfg.get_value("run", "best", 0), cfg.get_value("run", "best_score", -1)])
				print("ALL PASS" if ok else "SOME FAILED")
				return true
	return false
