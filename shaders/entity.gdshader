shader_type canvas_item;
// Draws every sprite in the world and hides the pixels that are behind taller terrain.
// The vertex colour carries draw context instead of a tint (see Sprites.ctx):
//   r = height of the sprite's feet, g = its depth (x + y), b = effect id, a = opacity
// The screen is a fixed isometric view, so the line of sight through a pixel is a straight walk
// across the height map: one unit further along +x and +y for every 8 px of height.
uniform sampler2D heightmap : filter_nearest, repeat_disable;
uniform vec2 room = vec2(1.0);
uniform float max_height = 0.0;
varying vec2 world;
varying flat vec4 ctx;

float surface(ivec2 c, vec2 f) {
	vec4 t = texelFetch(heightmap, c, 0);
	float z = round(t.r * 255.0) * 8.0 - 1024.0;
	float r = round(t.g * 255.0);          // 0 = flat, otherwise ramp direction + 1
	if (r > 0.5) { z += 8.0 * (r < 1.5 ? 1.0 - f.y : r < 2.5 ? f.x : r < 3.5 ? f.y : 1.0 - f.x); }
	return z;
}
bool hidden(vec2 px, float feet, float depth) {
	px = floor(px) + 0.5;
	float z = max(depth * 4.0 - px.y, feet + 1.0);
	float s = (px.y + z) / 4.0;
	float d = px.x / 8.0;
	vec2 p = vec2(s + d, s - d) * 0.5;
	for (int i = 0; i < 40; i++) {
		if (z >= max_height) { return false; }
		vec2 c = floor(p * 0.5);
		vec2 edge = (c + 1.0) * 2.0 - p;
		float t = max(min(edge.x, edge.y), 0.001);
		if (all(greaterThanEqual(c, vec2(0.0))) && all(lessThan(c, room))) {
			vec2 f0 = p * 0.5 - c;
			if (surface(ivec2(c), f0) > z + 0.5) { return true; }
			if (surface(ivec2(c), min(f0 + t * 0.5, vec2(1.0))) > z + t * 8.0 + 0.5) { return true; }
		}
		p += t + 0.0005;
		z += t * 8.0;
	}
	return false;
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	ctx = COLOR;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.5) { discard; }
	float fx = round(ctx.b * 16.0);
	float a = ctx.a;
	vec2 g = floor(world);
	float check = mod(g.x + g.y, 2.0);
	if (hidden(world, ctx.r * 1024.0 - 256.0, ctx.g * 1024.0)) {
		bool mark = fx > 11.5 && fx < 12.5;                       // landing marks shine through walls
		if ((mod(fx, 2.0) < 0.5 && !mark) || check < 0.5) { discard; }   // odd effects belong to heroes: show a silhouette
		if (!mark) { c = vec4(0.235, 0.737, 0.988, 1.0); }
	} else {
		float k = floor(fx * 0.5);
		if (k == 1.0) { c.rgb = vec3(0.988); }                                       // hit flash
		else if (k == 2.0) { c.rgb = mix(c.rgb, vec3(0.64, 0.9, 0.99), 0.65); }      // frozen
		else if (k == 3.0) { c.rgb = mod(floor(TIME * 12.0), 2.0) < 1.0 ? c.rgb : c.bgr; } // invincible
		else if (k == 4.0) { c = vec4(0.0, 0.0, 0.0, 1.0); if (check > 0.5) { discard; } } // shadow
		else if (k == 5.0) { c.rgb = vec3(dot(c.rgb, vec3(0.3, 0.55, 0.15)) * 0.72); }  // turn already taken
	}
	if (a < 0.99 && mod(g.x + g.y * 2.0, 4.0) >= a * 4.0) { discard; }               // dithered fade
	COLOR = c;
}
