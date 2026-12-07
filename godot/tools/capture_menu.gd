extends SceneTree
## Screenshots of the menu and settings: godot --path . -s tools/capture_menu.gd -- <out_dir>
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


func _process(_d: float) -> bool:
	f += 1
	match f:
		120: root.get_texture().get_image().save_png(out + "/menu.png")
		121: g.activate("settings")
		160:
			root.get_texture().get_image().save_png(out + "/settings.png")
			return true
	return false
