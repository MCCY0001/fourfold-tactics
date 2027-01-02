shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface.gdshaderinc"
#include "res://shaders/grove_light.gdshaderinc"
uniform sampler2D reflections : source_color, filter_linear, repeat_disable;
uniform float grove_extent = 4.5;
uniform float wind = 0.;
varying vec3 pos;
varying flat float kind;
varying float froth;

void vertex() {
	kind=round(UV2.x);
	froth=UV2.y;
	if (kind>=14. && abs(VERTEX.x)<4.2) VERTEX.z+=sign(VERTEX.z)*(grove_extent-4.5);
	if (kind==15.) {
		if (froth>=0.) VERTEX.y+=.026*(1.+sin(wind*2.87+froth*12.));
		else VERTEX.z+=.046*sin(wind*1.6+froth*3.);
	}
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	NORMAL = visible_normal(NORMAL, VIEW);
	vec2 p=pos.xz;
	float t=wind;
	vec3 col=vec3(0.);
	if(kind==13.) {
		vec2 wave=p*vec2(.264,1.28);
		vec3 a=pigment(wave+vec2(.059*t,.142*t),vec2(.0));
		vec3 b=pigment(wave.yx*vec2(.76,1.87)+vec2(t*.091,-t*.069),vec2(.0));
		vec2 v=vec2(a.r,b.r)-.56;
		NORMAL=normalize(NORMAL+vec3(v*.18,0.));
		vec2 uv=projection_uv(p+v*vec2(.27,.44));
		vec4 reflection=texture(reflections,uv);
		float beach=texture(reflections,projection_uv(p+v*.085)).a;
		float edge=texture(reflections,projection_uv(p-vec2(.0,.14)+v*.22)).a;
		float glint=pow(max(0.,b.r*.78+a.r*.55),8.);
		float shift=.36+.287*sin(p.x*1.44+1.57*sin(p.y*.79))+.216*a.g;
		float sun=sunlight(pos);
		vec3 deep=mix(vec3(.016,.145,.203),vec3(.023,.48,.446),shift);
		float pool=1.-smoothstep(.1,2.21,abs(p.x)-5.+(1.-smoothstep(4.,7.,p.y))*2.);
		col=deep*(.684+.52*sun)+vec3(.0,.104,.083)*pool;
		col=mix(col,reflection.rgb*vec3(.54,.793,.741),.41);
		col+=vec3(.82,.89,.61)*min(.733,glint)*(.16+.57*sun);
		col+=vec3(.51,.673,.553)*max(edge-beach,0.)*(.175+.32*b.x);
		col = mix(col,vec3(.511,.728,.711),smoothstep(6.,13.,-p.y)*.87);
		float causeway = exp(-abs(p.x-1.238+.6*sin(p.y*1.17+v.x*2.2)) * 1.31);
		col += vec3(.956,.694,.28)*causeway*smoothstep(.53,.821,a.r)*smoothstep(6.,7.57,p.y);
	} else if (kind==14.) {
		float seam=abs(UV.x-.5);
		vec3 rock=pigment(vec2(UV.x*1.21,UV.y*.58-t*.768),vec2(.0));
		float flow=.5+.5*sin(UV.y*7.+rock.r*5.-t*8.1+UV.x*43.);
		float tendril=.017*sin(UV.y*9.2-t*8.)+.045*flow;
		if (seam>.442+tendril+rock.g*.057) discard;
		float air=smoothstep(.30,.87,rock.r)*.633+.171*flow+.085;
		col=mix(vec3(.022,.34,.385),vec3(.731,.974,.914),air);
		float spray=froth*(.73+smoothstep(.51,.87,rock.g)*.62);
		col=mix(col,vec3(.818,.994,.932),clamp(spray,0.,.95));
		col*=.838+.162*sunlight(pos);
	} else if (froth<0.) {
		float e=sin(UV.x*3.14159);
		float width=.52+.41*sin(froth*5.8+wind*2.15+1.47*UV.x);
		if(abs(UV.y-.5)>.43*e*width) discard;
		col=mix(vec3(.27,.67,.61),vec3(.651,.897,.807),width);
	} else {
		float a=length(UV);
		float shade=.74+.21*cos(wind*3.+froth);
		if (a>shade) discard;
		col=mix(vec3(.32,.756,.768),vec3(.858,.993,.937),.31+.69*(1.-a)*shade);
	}

	float glow = .32;
	ALBEDO = col*(1.-glow);
	METALLIC = WATER.x;
	ROUGHNESS = kind==13. ? WATER.y : .53;
	SPECULAR = .27;
	EMISSION = col*glow;
}
