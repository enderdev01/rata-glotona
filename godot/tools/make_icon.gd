extends SceneTree
## Builds the app icon (1024x1024, no alpha, as the App Store requires) from the stacked burger sprite.
## Run: godot --headless --path . -s tools/make_icon.gd

func _initialize() -> void:
	var S := 1024
	var img := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	var bg_in := Color("#5a3418")
	var bg_out := Color("#120b08")
	for y in S:
		for x in S:
			var d := Vector2(x - S * 0.5, y - S * 0.42).length() / (S * 0.72)
			var t := clampf(d, 0, 1)
			# 6 hard steps instead of a smooth gradient: reads as pixel art at small sizes
			t = floorf(t * 6.0) / 6.0
			img.set_pixel(x, y, bg_in.lerp(bg_out, t))
	var sheet: Image = (load("res://assets/sprites/bstack.png") as Texture2D).get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	var fw := 22
	var frame := sheet.get_region(Rect2i(2 * fw, 0, fw, fw))
	var sc := 38
	frame.resize(fw * sc, fw * sc, Image.INTERPOLATE_NEAREST)
	var ox := (S - fw * sc) / 2
	var oy := (S - fw * sc) / 2 - 30
	img.convert(Image.FORMAT_RGBA8)
	img.blend_rect(frame, Rect2i(0, 0, fw * sc, fw * sc), Vector2i(ox, oy))
	img.convert(Image.FORMAT_RGB8)
	img.save_png("res://icon.png")
	print("icon written")
	quit()
