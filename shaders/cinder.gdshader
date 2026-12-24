shader_type canvas_item;
uniform float progress = 0.;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise(vec2 p) {
	vec2 i=floor(p), a=fract(p);
	a=a*a*(3.-2.*a);
	return mix(mix(hash(i),hash(i+vec2(1,0)),a.x),mix(hash(i+vec2(0,1)),hash(i+1.),a.x),a.y);
}
void fragment() {
	if (progress > 0.) {
		vec2 p=(SCREEN_UV-.5)*vec2(1600.,900.)/vec2(252.,336.)+.5;
		float speed=progress*4.;
		float charcoal=.12*noise(p*7.)+.06*noise(p*14.)+.018*noise(p*48.);
		float edge=p.y+charcoal+.16*pow(abs(2.*p.x-1.),3.)+progress*1.75-1.49;
		float tongues=noise(p*vec2(15.,6.)+vec2(0.,speed*2.8))+.48*noise(p*vec2(29.,9.)+speed*4.);
		float heat=1.-smoothstep(.0,.035+.138*pow(tongues,2.),abs(edge));
		vec3 ember=mix(vec3(.14,.012,.001),vec3(1.,.18,.008),smoothstep(.04,.68,heat));
		ember=mix(ember,vec3(1.,.96,.51),smoothstep(.68,.97,heat));
		COLOR.rgb=mix(COLOR.rgb,ember,smoothstep(-.13,-.03,edge));
		COLOR.a*=1.-smoothstep(.002,.017+.036*tongues,edge);
	}
}
