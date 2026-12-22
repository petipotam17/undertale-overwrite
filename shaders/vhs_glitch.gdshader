shader_type canvas_item;
// Full-screen VHS / timeline corruption post-process.
// Driven by Glitch.get_intensity() through scripts/glitch_layer.gd.
// Pass P1: intensity is 0 everywhere except near a violet fragment, and at
// intensity 0 this shader is an exact identity pass (no grain, no split).

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float intensity : hint_range(0.0, 1.6) = 0.0;
uniform float time = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = floor(time * 24.0) / 24.0;

	// Horizontal tearing bands (only a few, and only when unstable).
	float band = floor(uv.y * 36.0 + t * 4.0);
	float tear = step(0.93, hash(vec2(band, floor(t * 3.0)))) * intensity;
	uv.x += (hash(vec2(band, t)) - 0.5) * 0.055 * tear;

	// Occasional whole-frame vertical jump when corruption is high.
	float jump = step(0.975, hash(vec2(floor(t * 6.0), 3.7))) * intensity;
	uv.y = fract(uv.y + jump * 0.012);

	// Chromatic aberration (RGB split): none at intensity 0.
	float ca = 0.0042 * intensity + 0.008 * tear;
	float r = texture(screen_texture, uv + vec2(ca, 0.0)).r;
	float g = texture(screen_texture, uv).g;
	float b = texture(screen_texture, uv - vec2(ca, 0.0)).b;
	vec3 col = vec3(r, g, b);

	// Scanlines.
	float scan = step(0.5, fract(uv.y * 240.0));
	col *= 1.0 - 0.07 * intensity * scan;

	// Grain.
	float n = hash(floor(uv * vec2(640.0, 480.0)) + vec2(t * 91.0, t * 37.0));
	col += (n - 0.5) * (0.14 * intensity);

	// Faint red corruption tint when the timeline is unstable.
	col.r += 0.04 * intensity * hash(vec2(floor(uv.y * 90.0), t));

	// Vignette.
	float d = distance(uv, vec2(0.5));
	col *= 1.0 - 0.25 * intensity * smoothstep(0.42, 0.88, d);
	if (intensity <= 0.0001) {
		col = texture(screen_texture, SCREEN_UV).rgb;
	}

	COLOR = vec4(col, 1.0);
}
