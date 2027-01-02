shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface.gdshaderinc"
#include "res://shaders/grove_light.gdshaderinc"
#include "res://shaders/region_light.gdshaderinc"

uniform int biome;
uniform vec4 horizon : source_color;
uniform vec4 high_sky : source_color;
uniform vec4 key_light : source_color;
uniform vec4 fill_light : source_color;
uniform vec4 inlet : source_color;
uniform vec4 shoal : source_color;
uniform sampler2D reflections : source_color, filter_linear, repeat_disable;
uniform float wind = 0.;
uniform float reach = 4.5;
varying vec3 point;
varying flat float kind;
void vertex() {
	kind=round(UV2.x);
	if(kind!=13. && abs(VERTEX.x)<4.35)VERTEX.z+=sign(VERTEX.z)*(reach-4.5);
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	NORMAL = visible_normal(NORMAL, VIEW);
	float t=wind*(biome==3?.369:(biome==7?.488:1.));
	vec2 p=point.xz;
	vec2 q=p*vec2(.293,1.13);
	vec3 a=pigment(q+vec2(.046*t,.161*t),vec2(0.));
	vec3 b=pigment(q.yx*vec2(.71,1.96)+vec2(.076*t,-.056*t),vec2(0.));
	vec2 shift=vec2(a.r,b.r)-.583;
	NORMAL=normalize(NORMAL+vec3(shift*.18,0.));
	vec2 uv=projection_uv(p+shift*vec2(.237,.43));
	vec4 image=texture(reflections,uv);
	float wet=texture(reflections,projection_uv(p+shift*.109)).a;
	float bank=texture(reflections,projection_uv(p+shift*.218-vec2(.0,.116))).a;
	float edge=max(.0,bank-wet);
	float glitter=pow(clamp(.74*b.r+.58*a.r,0.,1.),8.);
	float sun=exposure_at(point);
	float lane=.39+.29*sin(p.x*1.34+.9*sin(p.y*.86))+.24*a.r;
	vec3 col=mix(inlet.rgb,shoal.rgb,lane)*(.726+.41*sun);
	float chart_edge=1.-smoothstep(9.4,11.87,max(abs(p.x),abs(p.y)));
	float glass=(biome==3 || biome==7?.54:.31)*chart_edge;
	edge*=chart_edge;
	col=mix(col,image.rgb*vec3(.729,.87,.871),glass);
	col+=min(.59,glitter)*key_light.rgb*(.19+.53*sun);
	col+=vec3(.71,.811,.76)*edge*(.184+.32*b.r);
	if(biome==2 || biome==5) {
		vec3 crust=province_paint(p*.49+shift*.216+vec2(.031*t,-.023*t),vec2(1.));
		float hearth=clamp(.46+.44*sin(p.x*1.8+.42*t+p.y*.67+a.r)+.4*crust.r,0.,1.);
		float crack=smoothstep(.32,.56,crust.g*.71+b.r*.42+.089*hearth);
		vec3 stream=mix(vec3(.267,.045,.091),vec3(.937,.227,.032),hearth*.82+crack*.28);
		stream=mix(stream,vec3(1.,.752,.175),crack*crack);
		if(biome==2){
			float rock=province_paint(p*.287+shift*.106+vec2(-.017*t,.023*t),vec2(1.)).r;
			float vein=smoothstep(.384,.632,crust.g*.49+.61*rock+.151*hearth);
			col=mix(vec3(.182,.052,.105)+crust*vec3(.46,.187,.235),stream,vein);
			col=mix(col,vec3(.149,.094,.19),smoothstep(5.,14.,-p.y)*.47);
		}
		else col+=vec3(1.,.328,.045)*(.203+.76*glitter)*exp(-abs(p.x+6.43+shift.x*.73));
	} else if(biome==1){
		vec3 ice=province_paint(p*.57,vec2(0.));
		float shelf=smoothstep(.43,.806,ice.g+.17*sin(p.x*1.49)+.077*sin(p.y*2.9)+.074*shift.x);
		col=mix(col,ice*vec3(.69,.914,1.03)*(.646+.354*sun),shelf*.73);
	} else if(biome==3 || biome==7) {
		float track=exp(-abs(p.x-(biome==3?-2.1:-.73)+shift.y*1.91)*1.19);
		float ring=abs(fract(length(p-vec2(-6.2,.37))*.92-t*.48+shift.x*.346)-.52);
		col+=horizon.rgb*(.149+.793*glitter)*track;
		if(biome==3){
			float wake=exp(-abs(p.x+.89+shift.x*1.6)*.627)*smoothstep(6.,11.,-p.y);
			col=mix(col,vec3(.177,.136,.286),.386);
			col+=vec3(.978,.473,.143)*(.12*glitter+(.386+.851*glitter)*wake);
		}
		if(biome==7) {
			col+=vec3(.246,.403,.417)*(1.-smoothstep(.027,.072,ring))*.517;
			col+=vec3(.723,.781,.841)*track*smoothstep(4.9,12.1,-p.y)*(.283+.821*glitter);
			col*=vec3(.816,.90,.946);
		}
	}
	float recede=smoothstep(6.,22.,-p.y);
	col=mix(col,horizon.rgb,(biome==3?.49:.841)*recede);
	// At the edge of the river the lantern reflections give way to the sky.
	if(biome==3) col=mix(col,horizon.rgb,smoothstep(22.,31.,-p.y));
	if (biome==3 || biome==7) {
		vec3 sky_glint=biome==3?vec3(.963,.543,.327):vec3(.776,.969,.988);
		float ray=exp(-abs(p.x+.691+shift.y*1.71)*.943);
		float ripple=.17+.833*pow(clamp(b.r*.973+a.r*.582,0.,1.),5.);
		col+=sky_glint*ray*ripple*.65*smoothstep(5.831,12.89,-p.y);
	}
	if(biome==7){
		// Calm pond. Wind disturbs the reflected lattice very slightly. The
		// moon path is the intersection of the camera reflection and its plane.
		vec2 off=shift*vec2(.092,.143);
		vec2 at=p+off;
		float lapping=.5+.5*sin(p.y*32.+t*1.69+p.x*1.9+sin(p.x*5.7+.97*t)+3.*b.g);
		vec3 reflect_tint=texture(reflections,projection_uv(at)).rgb;
		float shelf=.5+.5*sin(p.x*.83+.64*sin(.73*p.y));
		vec3 still=mix(vec3(.029,.102,.144),vec3(.086,.296,.309),.269+.51*shelf+.11*a.g);
		still*=.76+.37*sun;
		still=mix(still,reflect_tint*vec3(.498,.629,.67),.492*chart_edge);
		vec3 ray_dir=reflect(normalize(point-CAMERA_POSITION_WORLD),vec3(0.,1.,0.));
		vec3 projected=point+ray_dir*max(0.,(point.z+17.287)/max(.001,-ray_dir.z));
		vec2 moon=projected.xy-vec2(-.663,1.739)+vec2(.52*shift.x,.81*shift.y+.136*lapping);
		float shine=1.-smoothstep(.76,1.536,length(moon));
		float moon_track=exp(-abs(moon.x)*1.324)*smoothstep(4.91,10.,-p.y);
		still+=vec3(.589,.727,.794)*(shine*(.283+.347*lapping)+moon_track*(.062+.39*glitter+.136*lapping));
		float lights=exp(-.58*length((p-vec2(-6.677,1.074))*vec2(1.51,1.)))
			+exp(-.576*length((p-vec2(4.731,-6.87))*vec2(1.,.71)));
		still+=vec3(.536,.246,.071)*lights*(.283+.487*lapping+.216*a.r);
		vec2 ring_pos=p-vec2(1.368,6.163);
		float phase=fract(t*.226);
		float wave=abs(length(ring_pos)-phase*2.114+.11*shift.x);
		still+=vec3(.21,.426,.479)*(1.-smoothstep(.006,.027,wave))*phase*(1.-phase)*1.48;
		still+=vec3(.152,.213,.193)*edge*.283;
		still+=vec3(.094,.127,.156)*glitter;
		still+=vec3(.883,.412,.092)*(.26+.58*lapping)*exp(-length((p-vec2(-4.977,6.982))*vec2(2.88,1.24)));
		still+=vec3(.763,.351,.081)*(.38+.44*lapping)*exp(-length((p-vec2(2.152,-5.093))*vec2(2.51,1.811)));
		col=mix(still,vec3(.192,.315,.397),smoothstep(9.,19.,-p.y)*.731);
	}
	if(kind==14.) {
		float core=abs(UV.x-.5);
		vec3 bands=pigment(vec2(UV.x*1.73,UV.y*.55-t*.634),vec2(.0));
		float flow=.42+.358*sin(UV.y*5.69+bands.r*6.8-t*6.+UV.x*34.)+.28*bands.g;
		if(core>.393+.039*flow+.068*bands.r) discard;
		if(biome==2 || biome==5)col=mix(vec3(.92,.151,.028),vec3(1.,.931,.353),clamp(.617*flow+.72*bands.r-.463*core,0.,1.));
		else col=mix(shoal.rgb,vec3(.883,.977,1.),.41*flow+.38*bands.r);
	}

	float glow = biome==2 || biome==5 ? .85 : .32;
	ALBEDO = col*(1.-glow);
	METALLIC = WATER.x;
	ROUGHNESS = kind==13. ? WATER.y : .53;
	SPECULAR = .27;
	EMISSION = col*glow;
}
