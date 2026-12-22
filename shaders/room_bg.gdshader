shader_type canvas_item;
// After-Neutral room background: takes the aged 1280x960 capture (assets/backgrounds)
// and adds the living corruption. Pass P1: `corrupt` is driven only by the
// proximity of a violet fragment (Glitch.proximity, 0 everywhere else), and
// `sat` comes back as reality stability rises. Nearest sampling keeps pixels crisp.

uniform sampler2D bg_tex : source_color, filter_nearest, repeat_disable;
uniform float corrupt = 0.0;
uniform float sat = 1.0;
uniform float t = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	// Horizontal tear bands: rows slide sideways, more of them as corruption rises.
	float tick = floor(t * 9.0);
	float band = floor(uv.y * 32.0 + tick * 0.37 + seed);
	float hb = hash(vec2(band, tick + seed));
	float tear = step(0.90 - 0.30 * corrupt, hb) * clamp(corrupt * 2.2, 0.0, 1.0);
	uv.x += (hash(vec2(band, seed + 3.1)) - 0.5) * 0.06 * tear;

	// Missing blocks: fixed by seed, plus flickering ones when corruption is high.
	vec2 cell = floor(uv * vec2(40.0, 30.0));
	float missing = step(hash(cell + seed * 1.7), 0.002 + corrupt * 0.045);
	vec2 cell2 = floor(uv * vec2(40.0, 30.0) + vec2(tick * 7.0, tick * 3.0));
	float flick = step(hash(cell2 + seed * 2.3), max(0.0, corrupt - 0.6) * 0.09);
	missing = max(missing, flick);

	// Chromatic split: none when no violet fragment is near.
	float ca = 0.0045 * corrupt + 0.010 * tear;
	vec3 col;
	col.r = texture(bg_tex, uv + vec2(ca, 0.0)).r;
	col.g = texture(bg_tex, uv).g;
	col.b = texture(bg_tex, uv - vec2(ca, 0.0)).b;

	// Colour: drained when unstable, fuller and brighter when stability rises.
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, clamp(sat, 0.0, 1.4));
	col = (col - 0.5) * (0.86 + 0.24 * sat) + 0.5;
	col = max(col, vec3(0.0)) * (0.86 + 0.22 * sat);

	// Scanlines on real pixel rows (2x2 texels per viewport pixel).
	vec2 px = floor(FRAGCOORD.xy * 0.5);
	float scan = step(0.5, fract(px.y * 0.5));
	col *= 1.0 - (0.045 + 0.10 * corrupt) * scan + 0.03;

	// Film grain.
	float n = hash(px + vec2(floor(t * 24.0) * 13.0, floor(t * 24.0) * 7.0));
	col += (n - 0.5) * (0.012 + 0.15 * corrupt);

	// Red channel bleed on a moving row.
	float red_row = step(0.985, hash(vec2(floor(uv.y * 120.0), tick)));
	col.r += red_row * 0.35 * corrupt;

	// Vignette grows with corruption.
	float d = distance(uv, vec2(0.5));
	col *= 1.0 - (0.22 + 0.36 * corrupt) * smoothstep(0.36, 0.86, d);

	// Missing blocks become black holes with a faint red rim.
	if (missing > 0.5) {
		vec2 sub = fract(uv * vec2(40.0, 30.0));
		float rim = step(0.86, max(sub.x, sub.y)) * 0.5;
		col = vec3(0.012, 0.010, 0.018) + vec3(0.45, 0.04, 0.08) * rim;
	}

	COLOR = vec4(col, 1.0);
}
