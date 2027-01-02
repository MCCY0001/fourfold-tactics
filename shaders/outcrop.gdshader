shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface.gdshaderinc"
uniform int biome;
uniform vec3 sun_axis = vec3(-.55,.87,.31);
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D finishes : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D sky_depth : filter_nearest, repeat_disable;
uniform sampler2D heraldry : filter_linear, repeat_disable;
uniform int home_race=0;
varying flat float carving;
varying vec3 point;
varying vec3 face;
varying flat float finish_id;

void vertex() {
	point = VERTEX;
	face = NORMAL;
	finish_id = round(UV2.x);
	carving=UV2.y;
}

float grain(vec3 p) {
	vec3 i = fract(floor(p) * vec3(.1031,.1030,.0973));
	i += dot(i, i.yzx + 33.33);
	return fract((i.x+i.y)*i.z);
}

void fragment() {
	NORMAL = visible_normal(NORMAL, VIEW);
	vec3 n = normalize(face);
	vec3 light = normalize(sun_axis);
	vec2 st=(point.xz-point.y*light.xz/light.y+vec2(13.,18.))/26.;
	float exposure=1.-smoothstep(.04,.164,texture(sky_depth,st).r-point.y);

	vec3 base = COLOR.rgb;
	float grit = grain(point*56.);
	float soil = smoothstep(.0,.19,point.y);
	float ao = mix(.56,1.,soil);
	if (biome == 0) {
		// The approved forest's moss, flowers, pebbles and limestone.
		base *= UV.x < .5 ? vec3(.79,.86,.94) : vec3(.68,.82,.76);
		base += vec3(.017,.043,.061)*(1.-exposure);
		float fleck = grain(point*23.);
		if (UV.x < .5) {
			base *= .895 + grit*.12 + fleck*.09;
			if (fleck > .82 && n.y > .26) base = mix(base, vec3(.60,.69,.38), .32);
		} else {
			base *= .90 + grit*.18 + .06*fleck;
		}
	} else {
		// Material ids are shared with tools/realms/architect.gd.
		vec2 material_uv=carving>.5?point.xy:UV;
		vec2 uv = .014+abs(fract(material_uv*1.28)*2.-1.)*.472;
		if (finish_id == 2.) {
			vec3 wood=texture(paint,uv+.5).rgb;
			base*=.69+.65*wood.r;
		} else if (finish_id==5. || finish_id==20.) {
			vec3 metal=texture(finishes,uv+vec2(.5,0.)).rgb;
			base*=.84+.56*metal.g;
		} else if (finish_id==19.) {
			base*=.74+.39*texture(finishes,uv).b;
			base+=vec3(.041,.107,.14)*smoothstep(.16,.41,point.y);
		} else {
			base*=.873+.093*grit+.12*texture(paint,uv+vec2(.5,.0)).r;
		}
		if(carving>.5 && (biome==1 || max(abs(point.x),abs(point.z))<.61)) {
			vec2 a=abs(UV);
			if(a.x+max(a.y-14.,0.)*.64<27.3 && a.y<28.4){
				vec2 mark=(vec2(40.+80.*float(home_race),43.)+UV)/vec2(640.,96.);
				vec3 ink=texture(heraldry,mark).rgb;
				base=mix(base,biome==1?vec3(.79,.96,1.):vec3(.51,.211,.082),smoothstep(.43,.9,min(ink.r,ink.g)));
			}
		}
	}
	vec2 finish_data = terrain_surface(finish_id);
	ALBEDO = base * .82;
	METALLIC = finish_data.x;
	ROUGHNESS = finish_data.y;
	AO = ao * (.65+.35*exposure);
	AO_LIGHT_AFFECT = .8;
	EMISSION = edge_light(NORMAL,VIEW)*.14 + base * (finish_id==7. ? .7 : .19 + .26*finish_data.x);
}
