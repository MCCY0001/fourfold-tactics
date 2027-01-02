shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

varying vec3 grain;

void vertex(){
	// Normalized age, phase and particle type from the deployment batch.
	grain=INSTANCE_CUSTOM.xyz;
}

void fragment(){
	vec2 p=2.*UV-1.;
	float phase=grain.y*6.2831853;
	float t=grain.x;
	vec3 tint=COLOR.rgb;
	float alpha=COLOR.a;
	if(grain.z>.5){
		// Small, tumbling chips retain sharper edges than the dust.
		float a=phase+5.*t;
		vec2 q=abs(mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p);
		alpha*=1.-smoothstep(.55,.77,max(q.x,q.y));
		tint*=.67+.49*step(p.y,.0);
	}else{
		// Roll the bright crest over a darker base as each puff thins.
		float roll=phase+2.7*t;
		vec2 curl=vec2(sin(roll),cos(roll))*.27;
		float d=length(p);
		d=min(d,length(p-vec2(-.41,-.10)-curl*.55)+.24);
		d=min(d,length(p-vec2(.32,-.18)+curl*.8)+.21);
		d+=.063*sin(p.x*8.+roll)*sin(p.y*7.-phase);
		float sun=1.-smoothstep(-.61,.51,p.y+.23*p.x+.36*(d-.5));
		tint=mix(tint*vec3(.61,.55,.52),tint*1.1+vec3(.06,.048,.03),sun);
		alpha*=1.-smoothstep(.39-.27*t,1.,d);
	}
	ALBEDO=tint;
	ALPHA=alpha;
}
