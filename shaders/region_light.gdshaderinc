// Finishes atlas: glacial ice, hammered copper, stretched hide, volcanic glass.
// Share the forest's stone / timber atlas and the baked field's comparison tap.
uniform sampler2D province_finish : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 sun_axis = vec3(-.4,.86,.31);

vec3 province_paint(vec2 uv,vec2 cell) {
	vec2 st=abs(fract(uv*.5)*2.-1.);
	return texture(province_finish,cell*.5+.012+st*.476).rgb;
}

float exposure_at(vec3 p) {
	vec2 uv=(p.xz-p.y*sun_axis.xz/sun_axis.y+vec2(13.,18.))/26.;
	if (any(lessThan(uv,vec2(.002))) || any(greaterThan(uv,vec2(.998)))) return 1.;
	vec2 d=vec2(.00081,.00081);
	float block=shade_tap(uv,p.y)*2.+shade_tap(uv+d,p.y)+shade_tap(uv-d,p.y);
	block+=shade_tap(uv+vec2(d.x,-d.y),p.y)+shade_tap(uv+vec2(-d.x,d.y),p.y);
	return 1.-block/6.;
}
