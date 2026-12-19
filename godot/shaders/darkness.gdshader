shader_type canvas_item;
// Darkness over the play area: the light mask (sub-viewport, additive white lights) is inverted,
// quantised into 5 steps and Bayer 4x4 dithered, like the prototype's pixel darkness.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec3 dark = vec3(0.03, 0.05, 0.12);
uniform float da = 0.6;
uniform vec2 px = vec2(480.0, 270.0); // play-area size in game pixels: the dither stays one game pixel wide

float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = y * 4 + x;
	int v[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(v[i]) + 0.5) / 16.0;
}

void fragment() {
	float light = texture(mask, UV).r;
	float a = 1.0 - clamp(light, 0.0, 1.0);
	float q = min(5.0, floor(a * 5.0 + bayer(floor(UV * px))));
	COLOR = vec4(dark, q * da / 5.0);
}
