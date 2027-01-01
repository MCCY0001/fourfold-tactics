shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

// A tile-sized billboard. Keep the whole silhouette in the scene depth test.
uniform vec4 tint : source_color;
uniform float phase;

void fragment() {
	vec2 p = (UV - 0.5) * 0.84;
	float aa = max(fwidth(p.x), 0.003);
	vec2 ground = (p - vec2(0.0, 0.226)) * vec2(1.0, 2.25);
	float radius = length(ground);
	float orbit = 0.68 + 0.29 * sin(atan(ground.y,ground.x) * 3.0 + phase);
	float ring = 1.0 - smoothstep(0.007, 0.007 + aa * 1.8, abs(radius - 0.319));
	vec3 color = tint.rgb;
	float opacity = ring * orbit + 0.18 * (1.0 - smoothstep(0.0, 0.32, radius));

	p.x = abs(p.x);
	p.y += 0.031 * cos(phase * 3.0);
	float tip = clamp((-p.y - 0.071) / 0.24, 0.0, 1.0);
	float ear = p.x - 0.10 - tip * 0.105;
	float edge = max(abs(ear) - 0.078 * (1.0 - tip), max(p.y + 0.071, -0.311 - p.y));
	float ears = 1.0 - smoothstep(-aa, aa, edge);
	color = mix(color, tint.rgb * (ear > 0.0 ? 0.74 : 1.14), ears);
	opacity = max(opacity, 0.94 * ears);
	float face = 1.0 - smoothstep(0.168 - aa, 0.168 + aa, length(p));
	float rim = smoothstep(0.08, 0.18, length(p));
	color = mix(color, vec3(0.078,0.075,0.23) + 0.15 * rim * tint.rgb, face);
	opacity = max(opacity, face * 0.94);
	vec2 eye = p - vec2(0.081,0.0);
	vec2 slash = vec2(0.045,-0.05);
	float d = length(eye - slash * clamp(dot(eye,slash) / dot(slash,slash), 0.0, 1.0));
	color += tint.rgb * 0.98 * exp(-d*d*370.0);
	color = mix(color, vec3(0.91,1.0,1.0), 1.0 - smoothstep(0.006,0.008 + aa,d));
	ALBEDO = color;
	ALPHA = opacity;
}
