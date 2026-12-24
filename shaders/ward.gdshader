shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

// Preserve the face inside the shell. Only its rim, the moving band and a few
// facets catch the light. Time comes from the battle's animation preference.
uniform float phase = 0.;
varying vec3 sphere;

void vertex(){
	sphere = normalize(VERTEX);
}

void fragment(){
	vec3 p = normalize(sphere);
	float facing = clamp(dot(normalize(NORMAL),VIEW),0.,1.);
	float rim = pow(1.-facing,1.6);
	float y = p.y+.18*sin(phase*1.74)+p.x*.103;
	float belt = 1.-smoothstep(.012,.04,abs(y+.33));
	vec2 uv = vec2(atan(p.x,p.z+.00001)*2.205,p.y*3.9);
	vec2 cell = vec2(1.,1.73205);
	vec2 a=mod(uv,cell)-.5*cell;
	vec2 b=mod(uv+.5*cell,cell)-.5*cell;
	vec2 q=abs(dot(a,a)<dot(b,b)?a:b);
	float seams=smoothstep(.44,.49,max(q.x,dot(q,vec2(.5,.866025))));
	float sweep=pow(.5+.5*cos(p.y*5.-phase*2.5+p.x*2.),4.);
	float spark=pow(max(0.,dot(normalize(NORMAL),normalize(vec3(-.61,.68,.43)))),60.);
	vec3 gold=mix(vec3(1.,.51,.064),vec3(1.,.98,.68),sweep*.57+rim*.43);
	ALBEDO=mix(gold,vec3(1.,1.,.96),max(belt,spark));
	ALPHA=min(.96,.048+rim*.92+belt*.42+seams*(.07+.28*sweep)+spark*.69);
}
