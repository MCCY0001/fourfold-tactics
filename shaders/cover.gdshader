shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.;
uniform bool active = false;

// Artwork coordinates, measured from the top left. Keep the pole fixed,
// traveling crests move progressively farther as they reach the pennant tip.
vec2 pennant(vec2 p, vec2 pole, float length_px) {
	vec2 d = p - pole;
	float s = clamp(d.x / length_px, 0., 1.);
	float edge = 1. - smoothstep(.29, .53, abs(d.y) / length_px);
	float gust = clock * 3.8 + pole.x * .09;
	float bend = sin(gust - s * 5.) + .29 * sin(gust * 2. - s * 9.);
	float weight = edge * (1. - smoothstep(.98, 1.34, d.x / length_px)) * s;
	return vec2(1.6 * cos(gust - 3. * s), length_px * .11 * bend) * weight;
}

// Hinged details follow their own suspension point. Feather the surrounding
// paint outside the prop's outline. Never move a face, the map or the HUD.
vec2 hinge(vec2 p, vec2 joint, vec2 size, float tilt, float rate) {
	vec2 v = p - joint;
	float r = length(v / size - vec2(0.,.23));
	float a = tilt * (sin(clock * rate + joint.y) + .18 * sin(clock * rate * 2. - joint.x));
	return vec2(-v.y, v.x) * a * (1. - smoothstep(.48,1.,r));
}

void fragment() {
	vec2 scale = vec2(1672.,941.);
	vec2 p = UV * scale;
	if (active) {
		vec2 d = vec2(0.);
		if (p.y < 310. && p.x > 1200.) {
			d += pennant(p, vec2(1522., 52.), 34.);
			d += pennant(p, vec2(1554., 83.), 34.);
			d += pennant(p, vec2(1627., 129.), 29.);
			d += pennant(p, vec2(1352., 186.), 20.);
			d += pennant(p, vec2(1234., 217.), 14.);
			d += pennant(p, vec2(1571., 289.), 25.);
			d += pennant(p, vec2(1619., 272.), 21.);
		}
		if (p.y > 240. && p.x > 425.) {
			d += hinge(p, vec2(658., 488.), vec2(88., 200.), .029, 2.08);
			d += hinge(p, vec2(1032., 395.), vec2(101., 155.), .026, 1.85);
			d += hinge(p, vec2(1251., 441.), vec2(34., 43.), .093, 2.33);
			d += hinge(p, vec2(1590., 452.), vec2(100., 193.), .031, 1.69);
			d += hinge(p, vec2(613., 743.), vec2(96., 156.), .031, 2.21);
			d += hinge(p, vec2(948., 650.), vec2(44., 53.), .096, 2.58);
			d += hinge(p, vec2(1294., 718.), vec2(74., 95.), .068, 2.81);
			d += hinge(p, vec2(1510., 665.), vec2(86., 139.), .052, 2.42);
		}
		vec4 art = texture(TEXTURE, UV - d / scale);
		float sun = 1. - smoothstep(10., 173., length(p - vec2(994.,207.)));
		art.rgb += vec3(1.,.77,.35) * sun * (.032 + .03 * sin(clock * 1.21));
		COLOR = art;
	}
}
