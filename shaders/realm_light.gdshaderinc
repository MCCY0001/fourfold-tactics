// Broad pools of light in world space. The same falloff crosses the paving
// and the architecture. The scene clock stops when ambient motion is off.
float soft_pool(vec2 delta) {
	return 1. / (1. + dot(delta, delta));
}

vec3 realm_light(int id, vec2 p, float time) {
	float drift = .43 * sin(time * .36 + p.y * .47);
	if (id == 0) {
		// Broken sunlight through the western canopy.
		float opening = p.x + .63 * p.y + drift;
		float shafts = exp(-.49 * opening * opening) + .59 * exp(-1.4 * pow(abs(opening + 3.65), 2.));
		return vec3(.86,.95,.99) + vec3(.44,.25,.08) * shafts;
	}
	if (id == 1) {
		// A strip of polar sky on the ice and lamplight below the beacon.
		float sky = smoothstep(-1., 1., cos(.81 * p.x - .54 * p.y + drift + .39 * time));
		return vec3(.83,.92,1.02) + vec3(.19,.19,.14) * sky
			+ vec3(.62,.24,.04) * soft_pool((p - vec2(-6.7,-.48)) * .62);
	}
	if (id == 2) {
		// Twin braziers around a cool obsidian centre.
		float flame = soft_pool((vec2(abs(p.x),p.y) - vec2(5.6,-.53)) * vec2(.56,.34));
		return vec3(.94,.91,1.1) + vec3(.56,.28,.065) * flame * (1. + .26 * sin(1.44 * time + p.x*.56) + .12 * sin(time*2.17 + p.y));
	}
	if (id == 3) {
		// The sunset continues the reflection across the landing.
		float dusk = soft_pool((p - vec2(-2.1 + drift,-3.2)) * vec2(.44,.26));
		float reflection = sin(2.13*p.y + .8*p.x + .84*time + sin(p.x-time*.63));
		return vec3(.91,.91,1.09) + vec3(.66,.31,.055) * dusk + vec3(.096,.062,.043)*reflection*(.45+dusk);
	}
	if (id == 4) {
		// Warm marble between blue tower shadows.
		float court = 1. - smoothstep(.85,5.45,abs(p.x - .47 * p.y + 1.95*drift));
		return vec3(.84,.91,1.02) + vec3(.29,.15,.016) * court;
	}
	if (id == 5) {
		// Cooler steel in the east, furnace and copper spill in the west.
		float heat = soft_pool((p - vec2(-6.35,-.45)) * vec2(.39,.33));
		float steam = smoothstep(-.72,.84,sin(p.x*1.47+p.y*.6-time*.54+.53*sin(p.y-time*.39)));
		return mix(vec3(.79,.89,1.05),vec3(.98,1.06,1.19),steam) + vec3(.81,.34,.035) * heat * (1. + .29 * sin(time * .92 + p.y*.74));
	}
	if (id == 6) {
		// A low shaft of amber between the canyon walls.
		float gap = 1. - smoothstep(.35,3.8,abs(p.y + .39 * p.x + .6 + drift + .63*sin(.51*time)));
		float dust = smoothstep(-.63,.91,sin(p.x*1.1+p.y*.85-time*.62+.67*drift));
		return mix(vec3(.83,.78,.98),vec3(1.01,.96,1.1),dust) + vec3(.26,.24,.08) * gap;
	}
	// Silvery moon path on the water garden, beside the paper lanterns.
	float moon = soft_pool(vec2((p.x + .83 + .32 * p.y + drift) * .69, p.y * .16));
	float paper = soft_pool((p - vec2(-6.85,1.21)) * .52);
	float ripple = sin(p.y*3.2 + .8*time + .74*sin(p.x*2.19 - time*.56));
	return vec3(.85,.96,1.05) + vec3(.25,.28,.24) * moon * (1.+.32*ripple) + vec3(.7,.27,.045) * paper;
}
