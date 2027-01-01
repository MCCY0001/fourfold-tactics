shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
uniform bool is_card=false;
uniform vec3 base : source_color=vec3(1.);
uniform float polish=.6;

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
	ALBEDO=color*light+polish*(shine+vec3(.46,.29,.1)*edge);
}
