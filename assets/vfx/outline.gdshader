shader_type canvas_item;
// Draws only a one-pixel line around the sprite, in the node's modulate color.
// Put it on a copy of the sprite behind the real one.

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float around = 0.0;
	around = max(around, texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
	around = max(around, texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a);
	around = max(around, texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
	around = max(around, texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a);
	COLOR.rgb = tint.rgb;
	COLOR.a = tint.a * step(0.5, around) * (1.0 - step(0.5, texture(TEXTURE, UV).a));
}
