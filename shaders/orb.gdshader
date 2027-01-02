shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface.gdshaderinc"
varying vec3 pos;
void vertex(){
	pos = VERTEX;
}
void fragment(){
	vec3 n = normalize(NORMAL);
	if(n.z < 0.) n=-n;
	vec3 v = normalize(VIEW);
	float rim = pow(1.-clamp(dot(v,n),0.,1.), 2.3);
	bool gem = UV.x>.5;
	vec2 finish = gem ? CRYSTAL : GILT;
	NORMAL = n;
	ALBEDO = COLOR.rgb;
	METALLIC = finish.x;
	ROUGHNESS = finish.y;
	EMISSION = COLOR.rgb*.14 + vec3(1.,.66,.26)*rim*.36;
	if(gem){
		float ray = .55+.45*cos(14.*atan(pos.y,pos.x)+.35*length(pos.xy));
		EMISSION = COLOR.rgb*(.32+.34*ray)+vec3(.7,.92,1.)*rim*.82;
		if(UV.x>2.5) EMISSION+=.19+.23*max(0.,n.y);
	}
}
