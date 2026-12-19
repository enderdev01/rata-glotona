extends Node2D
## One drawing pass of the game (world, light mask, darkness, glow, overlay); the game draws into it.

var game
var kind := "world"


func _draw() -> void:
	if game != null:
		game.draw_layer(self, kind)
