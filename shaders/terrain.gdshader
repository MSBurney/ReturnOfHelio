shader_type canvas_item;
// Tile sheet with 4-frame animated slots. A red modulate below 0.75 marks an animated tile.
varying float anim;
void vertex() { anim = COLOR.r < 0.75 ? 1.0 : 0.0; }
void fragment() {
	vec2 uv = UV;
	if (anim > 0.5) { uv.x += floor(mod(TIME * 6.0, 4.0)) * 32.0 * TEXTURE_PIXEL_SIZE.x; }
	COLOR = texture(TEXTURE, uv);
}
