shader_type canvas_item;
// Tile sheet with 4-frame animated slots. A red modulate below 0.75 marks an animated tile,
// green says how high the tile lies: (blocks + 4) / 64, see terrain.gd.
uniform float eye = 0.0;                 // blocks; the ground the heroes stand on keeps its colors
uniform float depth = 0.0;               // 0 off, 1 full
uniform vec3 shade : source_color = vec3(0.4, 0.5, 0.75);
uniform vec3 light : source_color = vec3(1.0, 1.0, 0.75);
varying float anim;
varying float level;
void vertex() {
	anim = COLOR.r < 0.75 ? 1.0 : 0.0;
	level = COLOR.g * 64.0 - 4.0;
}
void fragment() {
	vec2 uv = UV;
	if (anim > 0.5) { uv.x += floor(mod(TIME * 6.0, 4.0)) * 32.0 * TEXTURE_PIXEL_SIZE.x; }
	vec4 c = texture(TEXTURE, uv);
	float up = level > 50.0 ? 0.0 : level - eye;
	c.rgb *= mix(vec3(1.0), shade, clamp(-up / 2.5, 0.0, 1.0) * depth);
	c.rgb = mix(c.rgb, light, clamp(up * 0.08, 0.0, 0.22) * depth);
	COLOR = c;
}
