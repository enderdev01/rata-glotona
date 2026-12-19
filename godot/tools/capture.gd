extends SceneTree
## Saves screenshots of key screens for review: godot --path . -s tools/capture.gd -- <out_dir>

var g
var f := 0
var out := "user://"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.save_path = "user://capture_save.cfg"


func shot(name: String) -> void:
	root.get_texture().get_image().save_png(out + "/" + name + ".png")


func _process(_d: float) -> bool:
	f += 1
	match f:
		90: shot("title")
		91:
			g.start_run()
			g.P.inv = 1 << 30
		150:
			for i in 7:
				g.add_score(100, g.P.x + 8, g.P.y - 8, "¡Ñam!")
		170: shot("streak")
		171:
			g.lv.time = 50 * 60
			g.lv.eaten = g.lv.total
			g.level_done()
		300: shot("summary")
		301:
			g.PR[KEY_ENTER] = true
		360:
			g.P.inv = 0
			g.P.hp = 1
			g.hurt(1, "trap")
		560:
			shot("over")
			return true
	return false
