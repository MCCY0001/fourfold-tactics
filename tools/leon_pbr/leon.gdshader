shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

varying flat float pigment;
varying vec3 point;

void vertex() {
	pigment = floor(UV2.y * 0.5);
	point = VERTEX;
}

void fragment() {
	// Match the sculpt library's linear vertex dyes in the compatibility renderer.
	vec3 dye = pow(COLOR.rgb, vec3(1.0 / 2.2));
	float cavity = clamp(UV2.y - 2.0 * pigment, 0., 1.);
	float edge = pow(1. - abs(NORMAL.z), 3.);
	float fine = 1. - smoothstep(.65, 2.2, length(fwidth(point)));
	float grain = sin(point.y * 2.7 + sin(point.x * .5)) * sin(point.z + point.x * .82) * fine;
	float rough = .62;
	float metal = 0.;
	float shine = .28;
	vec3 accent = vec3(0.);
	bool steel = pigment == 12. || pigment == 1.;
	bool gold = pigment == 13. || pigment == 2.;
	if (steel || gold) {
		float seam = min(min(UV.x, UV.y), UV2.x) * 64.;
		float bevel = 1. - smoothstep(.02, .45 + .28 * min(fwidth(seam), 1.), seam);
		metal = gold ? .9 : .86;
		rough = (gold ? .28 : .35) + .009 * grain + .12 * cavity - .07 * bevel;
		dye = mix(dye, gold ? vec3(1.,.72,.26) : vec3(.70,.82,1.), .22 + .14 * bevel);
		shine = .5;
		accent = dye * (.118 + .12 * edge + .105 * bevel);
		// Cast a soft highlight across the edge fields baked into the armour.
		vec2 slope = vec2(dFdx(seam), dFdy(seam));
		NORMAL = normalize(NORMAL + vec3(-slope / max(length(slope), .001),0.) * bevel * .24);
	} else if (pigment == 7.) {
		rough = .49 + .06 * grain;
		shine = .36;
	} else if (pigment == 8.) {
		rough = .86;
		dye *= .86 + .012 * grain;
		accent = dye * .22 * edge;
	} else if (pigment == 11.) {
		rough = .64;
		dye *= vec3(.80,.85,.94);
		float curl = pow(max(0., 1. - abs(NORMAL.y - .24 * NORMAL.x - .49)), 6.);
		accent = vec3(.18,.078,.046) * edge + vec3(.09,.051,.029) * curl;
	} else if (pigment == 14.) {
		accent = dye * vec3(.74,.57,.54) + vec3(.09,.025,.01) * edge;
		dye *= vec3(.33,.38,.39);
		rough = .72;
		shine = .18;
	} else if (pigment == 3.) {
		rough = .23;
		shine = .56;
		accent = dye * .28;
	} else if (pigment == 4. || pigment == 5. || pigment == 6.) {
		// Preserve the painted eyes, eyebrows and luminous inlays.
		accent = dye;
		cavity = 0.;
		dye = vec3(0.);
		shine = 0.;
	}
	ALBEDO = dye;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = shine;
	AO = 1. - cavity * .58;
	AO_LIGHT_AFFECT = .46;
	EMISSION = accent * (1. - .45 * cavity);
}
