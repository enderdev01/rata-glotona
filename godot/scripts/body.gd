class_name Body
extends RefCounted
## An axis-aligned box that moves through the tile grid: the rat, people, roaches and bosses.

var x := 0.0
var y := 0.0
var w := 16.0
var h := 10.0
var vx := 0.0
var vy := 0.0
var ground := false
var drop := 0
var face := 1
# actor state
var st := ""
var t := 0
var anim := 0.0
var flash_t := 0
var d := 0.0
var pal := 0
var lost := 0
var cool := 0
var alive := true
var tmp := false
var hp := 0
var max_hp := 0
var kind := 0
var title := ""
var ax0 := 0.0
var ax1 := 0.0
var phase := 1
var bounces := 0
var tx := 0.0
var last := ""
var hint := false


func rect() -> Rect2:
	return Rect2(x, y, w, h)
