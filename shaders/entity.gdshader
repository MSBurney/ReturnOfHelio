shader_type canvas_item;
// Draws every sprite in the world and hides the pixels that are behind taller terrain.
// The vertex colour carries draw context instead of a tint (see Sprites.ctx):
//   r = height of the sprite's feet, g = its depth (x + y), a = opacity,
//   b = effect id + 16 * kind. Things of a kind (Sprites.Reveal) stay faintly visible behind walls.
// The screen is a fixed isometric view, so the line of sight through a pixel is a straight walk
// across the height map: one unit further along +x and +y for every 8 px of height.
uniform sampler2D heightmap : filter_nearest, repeat_disable;
uniform vec2 room = vec2(1.0);
uniform float max_height = 0.0;
uniform bool see_through = true;       // Options > See Through Walls
uniform vec2 hero_a = vec2(-9999.0);   // on screen, in world pixels
uniform vec2 hero_b = vec2(-9999.0);
varying vec2 world;
varying flat vec4 ctx;

// Height of the ground at f (0..1) inside a cell of the height map.
float surface(vec2 cell, vec2 f) {
	float z = cell.x, r = cell.y;          // r: 0 = flat, otherwise ramp direction + 1
	if (r > 0.5) { z += 8.0 * (r < 1.5 ? 1.0 - f.y : r < 2.5 ? f.x : r < 3.5 ? f.y : 1.0 - f.x); }
	return z;
}
// One way out and one look at the map per step: browsers take far longer to prepare anything more tangled.
bool hidden(vec2 px, float feet, float depth) {
	px = floor(px) + 0.5;
	float z = max(depth * 4.0 - px.y, feet + 1.0);
	float s = (px.y + z) / 4.0;
	float d = px.x / 8.0;
	vec2 p = vec2(s + d, s - d) * 0.5;
	bool found = false;
	for (int i = 0; i < 40; i++) {
		if (found || z >= max_height) { break; }
		vec2 c = floor(p * 0.5);
		vec2 edge = (c + 1.0) * 2.0 - p;
		float t = max(min(edge.x, edge.y), 0.001);
		if (all(greaterThanEqual(c, vec2(0.0))) && all(lessThan(c, room))) {
			vec2 f0 = p * 0.5 - c;
			vec2 cell = round(texelFetch(heightmap, ivec2(c), 0).rg * 255.0) * vec2(8.0, 1.0) - vec2(1024.0, 0.0);
			found = surface(cell, f0) > z + 0.5 || surface(cell, min(f0 + t * 0.5, vec2(1.0))) > z + t * 8.0 + 0.5;
		}
		p += t + 0.0005;
		z += t * 8.0;
	}
	return found;
}
vec3 kind_color(float kind) {
	return kind < 1.5 ? vec3(0.973, 0.345, 0.596)      // enemies
		: kind < 2.5 ? vec3(0.973, 0.722, 0.0)         // treasure
		: kind < 3.5 ? vec3(0.345, 0.973, 0.596)       // ways on: doors, gates, goals
		: kind < 4.5 ? vec3(0.643, 0.894, 0.988)       // springs, platforms and other helpers
		: vec3(0.988, 0.627, 0.267);                   // hazards
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	ctx = COLOR;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.5) { discard; }
	float raw = round(ctx.b * 16.0);
	float kind = floor(raw / 16.0);
	float fx = raw - kind * 16.0;
	float a = ctx.a;
	vec2 g = floor(world);
	float check = mod(g.x + g.y, 2.0);
	if (hidden(world, ctx.r * 1024.0 - 256.0, ctx.g * 1024.0)) {
		bool mark = fx > 11.5;                                    // landing marks shine through walls
		if (mod(fx, 2.0) > 0.5) {                                 // odd effects belong to heroes: show a silhouette
			bool line = dot(c.rgb, vec3(0.3, 0.55, 0.15)) < 0.1;  // dark outline, or it would be lost on ice
			if (!line && check < 0.5) { discard; }
			c = line ? vec4(0.0, 0.05, 0.45, 1.0) : vec4(0.235, 0.737, 0.988, 1.0);
		} else if (fx > 13.5) {                                   // floor marks: light and dark dots, for any background
			float dots = mod(g.x, 4.0);
			if (dots > 2.5) { discard; }
			if (dots > 1.5) { c.rgb = vec3(0.0, 0.05, 0.45); }
		} else if (mark) {
			if (check < 0.5) { discard; }
		} else if (kind > 0.5 && see_through) {                   // outline in the colour of its kind, the rest thinned out
			vec3 tint = kind_color(kind);
			float far = min(distance(world, hero_a), distance(world, hero_b));
			if (dot(c.rgb, vec3(0.3, 0.55, 0.15)) < 0.1) {
				if (far > 80.0 && check < 0.5) { discard; }
				c.rgb = tint * (far > 80.0 ? 0.8 : 1.0);
			} else {
				if (check < 0.5 || (far > 80.0 && mod(g.y, 2.0) < 0.5)) { discard; }
				c.rgb = mix(c.rgb, tint * 0.8, 0.35);
			}
		} else { discard; }
	} else {
		if (fx > 13.5) { discard; }                               // only meant for behind walls
		float k = floor(fx * 0.5);
		if (k == 1.0) { c.rgb = vec3(0.988); }                                       // hit flash
		else if (k == 2.0) { c.rgb = mix(c.rgb, vec3(0.64, 0.9, 0.99), 0.5); }      // frozen
		else if (k == 3.0) { c.rgb = mod(floor(TIME * 12.0), 2.0) < 1.0 ? c.rgb : c.bgr; } // invincible
		else if (k == 4.0) { c = vec4(0.0, 0.0, 0.0, 1.0); if (check > 0.5) { discard; } } // shadow
		else if (k == 5.0) { c.rgb = vec3(dot(c.rgb, vec3(0.3, 0.55, 0.15)) * 0.72); }  // turn already taken
	}
	if (a < 0.99 && mod(g.x + g.y * 2.0, 4.0) >= a * 4.0) { discard; }               // dithered fade
	COLOR = c;
}
