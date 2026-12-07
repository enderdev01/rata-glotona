extends Node
## Frame-time benchmark: the demo bot plays one level per world plus a boss, and each frame's cost is logged.
##   godot --path . -- --perf            (windowed: real rendering; prints a table and quits)
## Times are this machine's; a phone is slower, so read them against the 16.6 ms budget with margin.

const LEVELS := [1, 4, 7, 3]  # one level per world, then the first boss level
const FRAMES := 600

var g
var li := -1
var f := 0
var acc := {}   # pass -> Array of usec per frame
var cur := {}
var t_phys := 0
var t_proc := 0
var end_node: Node


func add(k: String, us: int) -> void:
	cur[k] = cur.get(k, 0) + us


func _ready() -> void:
	name = "Perf"
	DisplayServer.window_set_size(Vector2i(1266, 584))  # widest phone shape (19.5:9): the most to draw
	process_priority = -1000
	process_physics_priority = -1000
	end_node = Node.new()
	end_node.set_script(load("res://tools/perf_end.gd"))
	end_node.perf = self
	end_node.process_priority = 1000
	end_node.process_physics_priority = 1000
	get_parent().call_deferred("add_child", end_node)
	g.save_path = "user://perf_save.cfg"
	for k in g.TIPS:
		g.seen[k] = true
	g.immune = true
	for n in g.layer_nodes:
		var kind: String = n.kind
		n.set_script(load("res://tools/perf_layer.gd"))
		n.game = g
		n.kind = kind
	for vp in [get_viewport().get_viewport_rid()]:
		RenderingServer.viewport_set_measure_render_time(vp, true)
	call_deferred("_next")


func _next() -> void:
	li += 1
	if li >= LEVELS.size():
		_report()
		get_tree().quit()
		return
	g.run_seed = 1234
	g.begin(LEVELS[li])
	g.state = "play"
	g.banner_t = 0
	g.trailer_bot = true
	f = 0


func _physics_process(_d: float) -> void:
	t_phys = Time.get_ticks_usec()


func _process(_d: float) -> void:
	t_proc = Time.get_ticks_usec()
	if li < 0 or li >= LEVELS.size():
		return
	var vp := get_viewport().get_viewport_rid()
	cur["render_cpu"] = int(RenderingServer.viewport_get_measured_render_time_cpu(vp) * 1000)
	cur["render_gpu"] = int(RenderingServer.viewport_get_measured_render_time_gpu(vp) * 1000)
	var dsum := 0
	for k in ["world", "mask", "dark", "glow", "over"]:
		dsum += cur.get(k, 0)
	cur["draw_total"] = dsum
	if f > 30:  # skip the level's first half second (loading, banner)
		var key := "L%d" % LEVELS[li]
		if not acc.has(key):
			acc[key] = {}
		for k in cur:
			if not acc[key].has(k):
				acc[key][k] = []
			acc[key][k].append(cur[k])
	cur = {}
	f += 1
	if f >= FRAMES or g.state != "play":
		_next()


func _report() -> void:
	print("level pass          avg     p95     max   (usec, draw calls as count)")
	for key in acc:
		for k in acc[key]:
			var a: Array = acc[key][k].duplicate()
			a.sort()
			var s := 0
			for v in a:
				s += v
			print("%-4s %-12s %7d %7d %7d" % [key, k, s / a.size(), a[int(a.size() * 0.95)], a[-1]])
	var worst := []
	for key in acc:
		var a: Array = acc[key].get("physics", [])
		for i in a.size():
			if a[i] > 4000:
				worst.append("%s@%d=%d" % [key, i + 31, a[i]])
	print("physics spikes >4ms: ", worst.slice(0, 20))
	print("static mem MB %.1f  objects %d" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT)])
