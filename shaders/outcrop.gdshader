shader_type spatial;
render_mode unshaded, cull_disabled;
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
	vec3 n = normalize(face);
	vec3 light = normalize(sun_axis);
	vec2 st=(point.xz-point.y*light.xz/light.y+vec2(13.,18.))/26.;
	float exposure=1.-smoothstep(.04,.164,texture(sky_depth,st).r-point.y);
	float sun=clamp(dot(n,light),0.,1.)*(.31+.69*exposure);
	vec3 base = COLOR.rgb;
	float grit = grain(point*56.);
	float soil = smoothstep(.0,.19,point.y);
	float ao = mix(.56,1.,soil);
	vec3 albedo;
	if (biome == 0) {
		// The approved forest's moss, flowers, pebbles and limestone.
		base *= UV.x < .5 ? vec3(.79,.86,.94) : vec3(.68,.82,.76);
		base += vec3(.017,.043,.061)*(1.-sun);
		float fleck = grain(point*23.);
		albedo = base * (vec3(.67,.62,.74) + sun * vec3(.51,.5,.39) + n.y*.08);
		if (UV.x < .5) {
			albedo *= .895 + grit*.12 + fleck*.09;
			if (fleck > .82 && n.y > .26) albedo = mix(albedo, vec3(.60,.69,.38), .32);
		} else {
			albedo *= .90 + grit*.18 + .06*fleck;
		}
	} else {
		// Material ids are shared with tools/realms/architect.gd.
		vec3 half_ray = normalize(normalize(CAMERA_POSITION_WORLD-point)+light);
		float spec = max(0.,dot(n,half_ray));
		vec2 material_uv=carving>.5?point.xy:UV;
		vec2 uv = .014+abs(fract(material_uv*1.28)*2.-1.)*.472;
		vec3 fill = vec3(.62,.65,.73)+n.y*.086;
		if (biome==2 || biome==5 || biome==6) fill+=vec3(.069,-.021,-.066);
		float gloss = .043;
		if (finish_id == 2.) {
			vec3 wood=texture(paint,uv+.5).rgb;
			base*=.69+.65*wood.r;
		} else if (finish_id==5. || finish_id==20.) {
			vec3 metal=texture(finishes,uv+vec2(.5,0.)).rgb;
			base*=.84+.56*metal.g;
			gloss=.34;
		} else if (finish_id==19.) {
			base*=.74+.39*texture(finishes,uv).b;
			base+=vec3(.041,.107,.14)*smoothstep(.16,.41,point.y);
			gloss=.52;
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
		albedo=base*(fill+sun*vec3(.473,.46,.41))+gloss*pow(spec,22.)*exposure;
		if (finish_id==7.) albedo = base*vec3(1.015,.946,.777);
	}
	ALBEDO = clamp(albedo * ao,vec3(0.),vec3(1.));
}
