shader_type sky;

// The soft boxes light the polished edges independently of the visible backdrop.
void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(vec3(.13,.10,.13),vec3(.45,.57,.79),smoothstep(-.35,.85,d.y));
	c += vec3(.52,.38,.24) * smoothstep(.74,.96,dot(d,normalize(vec3(-.2,-.8, .5))));
	c += vec3(1.7,1.52,1.32) * smoothstep(.72,.92,dot(d,normalize(vec3(-.68,.75,.29))));
	c += vec3(.67,1.,1.5) * smoothstep(.92,.99,dot(d,normalize(vec3(.88,.24,-.36))));
	c += vec3(1.2,1.15,1.05) * smoothstep(.89,.98,dot(d,normalize(vec3(.34,.28,1.))));
	COLOR = c;
}
