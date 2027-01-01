shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
uniform bool is_card=false;
uniform vec3 base : source_color=vec3(1.);
uniform float polish=.6;
uniform vec3 inspection=vec3(0.);
uniform vec4 pivot=vec4(0.);

// Give the inspected card its own vanishing point. The rest of the row
// stays orthographic, including the cards at the very edge of the screen.
void vertex(){
	vec4 world=MODEL_MATRIX*vec4(VERTEX,1.);
	vec4 pos=PROJECTION_MATRIX*VIEW_MATRIX*world;
	if(pivot.w>0.){
		vec4 center=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pivot.xyz,1.);
		float w=1.-(world.z-pivot.z)*pivot.w;
		pos.xy+=center.xy*(w-1.);
		pos.zw*=w;
	}
	POSITION=pos;
}

void fragment(){
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(n.z<0.) n=-n;
	vec3 key=normalize(vec3(-.44,.66,.73));
	vec3 color=is_card ? texture(art,UV).rgb : base;
	float light=.78+.37*dot(key,n);
	float glint=pow(max(0.,dot(n,normalize(key+VIEW))),24.);
	float edge=pow(1.-abs(n.z),2.);
	float band=pow(max(0.,1.-abs(UV.x+.31*UV.y+n.x*2.1-.55)),9.);
	vec3 shine=vec3(1.,.89,.58)*glint*.38+vec3(.75,.89,1.)*band*.26;
	if(is_card && inspection.z>0.001){
		vec2 cursor=inspection.xy/max(inspection.z,0.001)*.5+.5;
		vec2 delta=(UV-cursor)*vec2(1.,1.333);
		float spot=exp(-9.*dot(delta,delta));
		vec2 inset=min(UV,1.-UV);
		float rim=1.-smoothstep(.015,.06,min(inset.x,inset.y));
		float gleam=exp(-24.*abs(delta.x+.4*delta.y));
		shine+=inspection.z*(spot*(.32+rim*.95)*vec3(.88,.95,1.)+gleam*.19*vec3(1.,.94,.71));
	}
	ALBEDO=color*light+polish*(shine+vec3(.46,.29,.1)*edge);
}
