shader_type sky;

// The soft boxes light the polished edges independently of the visible backdrop.
void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(vec3(.25,.19,.24),vec3(.50,.60,.82),smoothstep(-.24,.74,d.y));
	c += vec3(.46,.31,.21) * smoothstep(.53,.95,dot(d,normalize(vec3(-.2,-.8, .5))));
	c += vec3(1.4,1.23,.98) * smoothstep(.57,.94,dot(d,normalize(vec3(-.68,.75,.29))));
	c += vec3(.66,.86,1.17) * smoothstep(.79,.98,dot(d,normalize(vec3(.88,.24,-.36))));
	c += vec3(1.,.94,.8) * smoothstep(.78,.97,dot(d,normalize(vec3(.34,.28,1.))));
	COLOR = c;
}
