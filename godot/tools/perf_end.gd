extends Node
## Runs after every other node each tick, so tools/perf.gd can time the game's own update.

var perf


func _physics_process(_d: float) -> void:
	perf.add("physics", Time.get_ticks_usec() - perf.t_phys)


func _process(_d: float) -> void:
	perf.add("process", Time.get_ticks_usec() - perf.t_proc)
