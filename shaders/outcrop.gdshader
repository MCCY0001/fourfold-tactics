shader_type spatial;
render_mode unshaded, cull_disabled;
uniform int biome;
varying vec3 point;
varying vec3 face;

void vertex() {
	point = VERTEX;
	face = NORMAL;
}

float grain(vec3 p) {
	vec3 i = fract(floor(p) * vec3(.1031,.1030,.0973));
	i += dot(i, i.yzx + 33.33);
	return fract((i.x+i.y)*i.z);
}

void fragment() {
	vec3 light = normalize(vec3(biome == 2 ? .53 : -.55, .87, .31));
	vec3 n = normalize(face);
	float sun = clamp(dot(n,light),0.,1.);
	vec3 base = COLOR.rgb;
	if (biome == 0) {
		base *= UV.x < .5 ? vec3(.79,.86,.94) : vec3(.68,.82,.76);
		base += vec3(.017,.043,.061)*(1.-sun);
	}
	float grit = grain(point*56.);
	float fleck = grain(point*23.);
	float soil = smoothstep(.0,.19,point.y);
	float ao = mix(.56,1.,soil);
	vec3 albedo = base * (vec3(.67,.62,.74) + sun * vec3(.51,.5,.39) + n.y*.08);
	if (UV.x < .5) {
		// Granite flecks and wind-scoured curved sediment beds.
		albedo *= .895 + grit*.12 + fleck*.09;
		if (biome == 2) {
			float bed = point.y + .031*sin(point.x*9.+point.z*4.) + .013*sin(point.z*19.);
			float band = fract(bed*21.5 + .058*grit);
			albedo *= mix(.76,1.09,smoothstep(.09,.25,band));
			albedo += vec3(.14,.08,.025)*step(.88,band)*max(0.,1.-abs(n.y));
		}
		if (biome == 0 && fleck > .82 && n.y > .26)
			albedo = mix(albedo, vec3(.60,.69,.38), .32);
	} else if (UV.x < 1.5) {
		// Snow and moss have a soft broken edge.
		albedo *= .90 + grit*.18 + .06*fleck;
		if (biome == 1) albedo = albedo * vec3(.83,.86,.91) + step(.982,grit)*.14;
	} else {
		vec3 v = normalize(CAMERA_POSITION_WORLD - point);
		float glint = pow(max(0.,dot(n,normalize(v+light))),18.);
		float edge = pow(1.-abs(dot(v,n)),3.);
		albedo += base*.12 + vec3(.66,.84,1.)*(glint*.55+edge*.28);
		albedo += vec3(.69,.76,1.)*smoothstep(.69,.94,UV.y)*.32;
	}
	ALBEDO = clamp(albedo * ao,vec3(0.),vec3(1.));
}
