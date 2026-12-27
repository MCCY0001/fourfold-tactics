shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 pos;
void vertex(){
	pos = VERTEX;
}
void fragment(){
	vec3 n = normalize(NORMAL);
	if(n.z < 0.) n=-n;
	vec3 v = normalize(VIEW);
	vec3 key = normalize(vec3(-.4,.57,.82));
	float facing = max(0., dot(v,n));
	float rim = pow(1.-facing, 2.3);
	float spec = pow(max(dot(n,key),0.),36.);
	vec3 base = COLOR.rgb;
	float light = .53+.57*dot(key,n);
	vec3 rgb = base*max(.24,light)+vec3(1.,.9,.68)*spec*.87;
	if(UV.x>.5){
		float a = atan(pos.y,pos.x);
		float radiance = .55+.45*cos(14.*a+.35*length(pos.xy));
		rgb = base*(.76+.34*radiance+.3*n.y);
		rgb += base*max(.0,-n.y)*.87+vec3(.7,.92,1.)*rim*.92;
		rgb += vec3(.76,.95,1.)*spec;
		rgb += vec3(.8,.9,1.)*.45*smoothstep(.964,.986,dot(n,normalize(vec3(.24,.69,.72))));
		if(UV.x>2.5) rgb+=.19+.23*max(0.,n.y);
	}else{
		rgb+=vec3(1.,.66,.26)*rim*.53;
	}
	ALBEDO=rgb;
}
