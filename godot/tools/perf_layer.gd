extends Node2D
## layer.gd with a stopwatch: tools/perf.gd swaps it in to time each drawing pass.

var game
var kind := "world"


func _draw() -> void:
	if game != null:
		var t0 := Time.get_ticks_usec()
		game.draw_layer(self, kind)
		game.get_node("Perf").add(kind, Time.get_ticks_usec() - t0)
