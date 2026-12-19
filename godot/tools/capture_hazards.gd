extends SceneTree
## Screenshots of hazard tells for review: godot --path . -s tools/capture_hazards.gd -- <out_dir>

var g
var f := 0
var out := "user://"
var shots := []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.save_path = "user://capture_save.cfg"


func goto_kind(kind: String) -> bool:
	for n in range(1, 15):
		if n % 5 == 0:
			continue
		g.run_seed = 300 + n
		g.begin(n)
		var lv: Level = g.lv
		var list: Array = lv.traps if kind == "trap" else (lv.steams if kind == "steam" else (lv.pits if kind == "pit" else lv.crates))
		if list.is_empty():
			continue
		var o = list[0]
		var x: float = o.x0 - 60.0 if kind == "pit" else (o.tx * 12.0 - 40.0 if kind == "crate" else o.x - 50.0)
		g.P.x = x
		g.P.y = 23 * 12 - 10 - 40
		g.P.inv = 1 << 30
		g.seen.clear()
		g.tip = {}
		g.upd_cam(true)
		return true
	return false


func _process(_d: float) -> bool:
	f += 1
	match f:
		30: g.start_run()
		40: goto_kind("trap")
		120: root.get_texture().get_image().save_png(out + "/hz_trap.png")
		121: goto_kind("steam")
		200: root.get_texture().get_image().save_png(out + "/hz_steam.png")
		201: goto_kind("pit")
		280: root.get_texture().get_image().save_png(out + "/hz_pit.png")
		281: goto_kind("crate")
		360:
			root.get_texture().get_image().save_png(out + "/hz_crate.png")
			return true
	return false
