shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 shade : source_color = vec3(.10,.07,.15);
void fragment(){
	vec2 p = (UV-.5)*2.;
	float r = dot(p,p);
	float core = 1.-smoothstep(.0,.53,r);
	float penumbra = 1.-smoothstep(.06,1.,r);
	ALBEDO = shade;
	ALPHA = .23*core+.31*penumbra;
}
