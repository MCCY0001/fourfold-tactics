shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

// Preserve the face inside the shell. Only its rim, the moving band and a few
// facets catch the light. Time comes from the battle's animation preference.
uniform float phase = 0.;
uniform float rupture = -1.;
uniform vec3 puncture = vec3(1.,0.,0.);
varying vec3 sphere;

void vertex(){
	sphere = normalize(VERTEX);
	if(rupture>=0.){
		float press=1.-smoothstep(.09,.24,rupture);
		float dent=smoothstep(.42,.99,dot(sphere,puncture))*press;
		VERTEX*=1.+.085*smoothstep(.03,.28,rupture)-.28*dent;
	}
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
	vec3 ink=mix(gold,vec3(1.,1.,.96),max(belt,spark));
	float opacity=min(.96,.048+rim*.92+belt*.42+seams*(.07+.28*sweep)+spark*.69);
	if(rupture>=0.){
		// A hole widens across the curved surface, gathering light at its lip.
		float radius=(rupture-.11)*4.55;
		float gap=distance(p,puncture)-radius+.038*sin(14.*p.y+8.*p.z)*cos(17.*p.x);
		float edge=1.-smoothstep(.016,.086,abs(gap));
		float gleam=exp(-6.*abs(gap));
		ink=mix(ink,vec3(1.,.79,.24),gleam);
		ink=mix(ink,vec3(1.,1.,.91),edge);
		opacity=min(1.,opacity+gleam*.65+edge)*smoothstep(-.045,.0,gap);
	}
	ALBEDO=ink;
	ALPHA=opacity;
}
