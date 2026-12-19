extends SceneTree
## Touch flow with real window-space events (needs a window): godot --path . -s tests/touch_test.gd

var g
var f := 0
var ok := true
var log_: Array = []


func _initialize() -> void:
	seed(99)
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)


func check(name: String, cond: bool, info := "") -> void:
	print(("PASS " if cond else "FAIL ") + name + ("  " + info if info != "" else ""))
	ok = ok and cond


func touch(i: int, p: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = root.get_final_transform() * p  # game pixels -> window pixels
	e.pressed = pressed
	Input.parse_input_event(e)


func drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = root.get_final_transform() * p
	Input.parse_input_event(e)


func _process(_d: float) -> bool:
	f += 1
	match f:
		10: touch(0, Vector2(161, 118), true)  # Jugar
		12: touch(0, Vector2(161, 118), false)
		20: check("tap on Jugar starts the run", g.state == "play", g.state)
		30:
			g.P.inv = 1 << 30
			touch(1, Vector2(80, 200), true)
		32: drag(1, Vector2(92, 200))
		60: check("left thumb slide walks", g.P.vx > 1.5 and g.TP.stick != null, "vx=%.2f" % g.P.vx)
		61: drag(1, Vector2(140, 200))
		90: check("far slide runs", g.P.vx > 3.0, "vx=%.2f" % g.P.vx)
		91:
			var lv: Level = g.lv
			for x in range(3, lv.w - 20):  # open floor with clear air above, so the jump has room
				var clear := true
				for k in 8:
					for y in range(12, 23):
						if lv.tile(x + k, y) != Level.C_DOT:
							clear = false
					if lv.tile(x + k, 23) != Level.C_HASH:
						clear = false
				if clear:
					g.P.x = x * 12
					g.P.y = 23 * 12 - g.P.h
					g.P.vy = 0
					break
		92: touch(2, Vector2(400, 180), true)
		96: check("right thumb jumps while the left keeps moving", g.P.vy < 0 and not g.P.ground and g.P.vx > 1.5, "vy=%.2f vx=%.2f" % [g.P.vy, g.P.vx])
		98:
			touch(2, Vector2(400, 180), false)
			touch(1, Vector2(140, 200), false)
		100: check("releasing both thumbs clears the zones", g.TP.stick == null and g.TP.jump == null and not g.K.get(KEY_SPACE, false))
		110: touch(3, Vector2(472, 20), true)
		112:
			touch(3, Vector2(472, 20), false)
			check("top-right corner pauses", g.state == "pause", g.state)
		120: touch(4, Vector2(240, 128), true)
		122: touch(4, Vector2(240, 128), false)
		126: check("Seguir resumes", g.state == "play", g.state)
		130:
			print("ALL PASS" if ok else "SOME FAILED")
			return true
	return false
