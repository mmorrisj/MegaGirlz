shader_type canvas_item;
// Gently moving water for a horizontally tiling texture: each band of rows
// slides from side to side on its own rhythm. Whole pixels only, so the
// pixel art never blurs or shimmers.

// How far a band slides, in pixels.
uniform float sway = 3.0;
// Height of a band, in pixels.
uniform float band = 2.0;
uniform float speed = 0.9;

// Node modulate alone: in fragment(), COLOR already includes the texture.
varying vec4 modulate;

void vertex() {
	modulate = COLOR;
}

void fragment() {
	float row = floor(UV.y / TEXTURE_PIXEL_SIZE.y / band);
	// The second wave keeps neighboring bands from moving in lockstep.
	float slide = sin(TIME * speed + row * 1.7) + 0.5 * sin(TIME * speed * 0.6 + row * 0.6);
	float x = fract(UV.x + round(slide * sway) * TEXTURE_PIXEL_SIZE.x);
	COLOR = texture(TEXTURE, vec2(x, UV.y)) * modulate;
}
