shader_type canvas_item;
// Endless animated backdrop: a strip of four 64x64 frames.
uniform float parallax = 1.0;
uniform vec2 scroll = vec2(0.0);
varying vec2 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec2 p = floor(world - scroll * (1.0 - parallax));
	float frame = floor(mod(TIME * 2.5, 4.0));
	vec2 t = mod(p, 64.0) + 0.5;
	COLOR = texture(TEXTURE, vec2((t.x + frame * 64.0) / 256.0, t.y / 64.0));
}
