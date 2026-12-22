shader_type canvas_item;
// Checkerboard of isometric diamonds that grow until the screen is covered.
uniform float amount : hint_range(0.0, 1.0) = 0.0;
varying vec2 px;
void vertex() { px = VERTEX; }
void fragment() {
	vec2 p = floor(px);
	vec2 cell = vec2(p.x / 32.0 + p.y / 16.0, p.y / 16.0 - p.x / 32.0);
	vec2 f = abs(fract(cell) - 0.5) * 2.0;
	float delay = (p.x + p.y) / 666.0 * 0.5;
	COLOR = vec4(0.0, 0.0, 0.0, max(f.x, f.y) < (amount * 1.55 - delay) * 1.02 ? 1.0 : 0.0);
}
