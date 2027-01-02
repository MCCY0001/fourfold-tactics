shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface.gdshaderinc"
#include "res://shaders/grove_light.gdshaderinc"
#include "res://shaders/realm_light.gdshaderinc"
#include "res://shaders/region_light.gdshaderinc"

uniform sampler2D seasons : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D reflections : source_color, filter_linear, repeat_disable;
uniform int biome = 4;
uniform vec4 horizon : source_color;
uniform vec4 high_sky : source_color;
uniform vec4 fill_light : source_color;
uniform vec4 lamp_color : source_color;
uniform vec3 west;
uniform vec3 east;
uniform float strength;
uniform bool animated = true;
uniform float wind = 0.;
varying vec3 pos;
varying vec3 normal_w;
varying flat float kind;
varying float phase;

mat2 rotate2(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex(){
	kind=round(UV2.x);
	phase=UV2.y;
	vec3 pt=VERTEX;
	vec3 n=NORMAL;
	if (animated) {
		float b=sin(wind*1.52+pt.x*.71+pt.z*.87)+.36*sin(wind*2.71+pt.z*3.9);
		if(kind==9. || kind==18.) {
			float gust=(biome==6?.103:.05)*phase;
			VERTEX.x+=gust*b;
			VERTEX.z+=gust*.6*sin(wind*1.5+pt.y);
		}
		if((kind==8. || kind==31.) && phase>=0.) {
			VERTEX.z+=phase*(.082*sin(wind*2.46+pt.x*5.6+pt.y*2.4)+.039*b);
			VERTEX.x+=.065*phase*b;
			VERTEX.y+=.025*phase*cos(pt.x*4.7+wind*2.27);
		}
		if(kind==10.) VERTEX.x+=.012*b;
		if(kind==23.) {
			// The foundry gear hubs are fixed in the XY plane; each tooth
			// stays on its axle, including at a disabled weather clock.
			float left=step(.5,phase);
			vec2 hub=mix(vec2(-5.98,.20),vec2(-7.36,.84),left);
			mat2 rot=rotate2(wind*mix(-.417,.278,left));
			VERTEX.xy=hub+rot*(pt.xy-hub);
			n.xy=rot*n.xy;
		}
		if(kind==25.) {
			float life=fract(wind*.58+phase);
			float lift=.72;
			VERTEX+=vec3(b*.081+life*life*.07,life*lift,.061*cos(life*5.+phase));
			phase=life;
		}
		if(kind==26.) {
			mat2 rot=rotate2(.101*sin(wind*1.21));
			vec2 pivot=vec2(-6.7,2.63);
			VERTEX.xy=pivot+rot*(pt.xy-pivot);
			n.xy=rot*n.xy;
		}
		if(kind==27.) VERTEX.z+=.028*sin(wind*13.3)*smoothstep(.8,1.,sin(wind*2.81))*max(.0,1.-length(UV));
		if(phase < -1. && biome==3) {
			VERTEX.y+=.033*sin(wind*.91+.092*pt.z);
			VERTEX.x+=.046*sin(wind*.583+.131*pt.z);
		}
		if(kind==29.) VERTEX.x+=1.763*sin(wind*.44);
	}
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	NORMAL=n;
	normal_w=normalize(MODEL_NORMAL_MATRIX*n);
}

float flame(vec3 p,vec3 source) {
	vec3 delta=p-source;
	return 1./(1.+dot(delta,delta)*1.21);
}

float band(float value,float span) {
	return 1.-smoothstep(span,span+.009,abs(value));
}

// Small heraldic inlays on woven fabric. The crest is lifted into the hem.
float embroidery(vec2 st) {
	vec2 q=vec2(abs(st.x-.5),st.y-.423);
	float trim=band(q.x-.423,.011)+band(st.y-.922,.012);
	float mark=0.;
	if(biome==4){
		float edge=max(q.x-.254,abs(q.y+.057)-.178);
		float jaw=abs(q.y+.64*q.x-.263);
		float crown=abs(q.y+.083-.38*q.x+.073*sin(18.5*q.x));
		mark=max(band(edge,.013),band(jaw,.013)*step(q.x,.27));
		mark+=band(crown,.023)*step(q.x,.181);
		mark+=band(q.x-.063,.02)*step(.014,q.y)*step(q.y,.12);
	} else if (biome==6) {
		float trail=abs(q.x-.28*abs(sin(q.y*7.)))-.016;
		mark=(1.-smoothstep(.0,.023,trail))*step(abs(q.y),.318);
	} else if (biome==2) {
		float k=abs(length(vec2(q.x-.079,(q.y-.087)*.89))-.145);
		mark=band(k,.018)+band(abs(q.y+.177)-q.x*1.31,.014)*step(q.x,.16);
	} else if (biome==1) {
		mark=band(abs(q.y)-q.x,.018)*step(q.x,.214)+band(q.x,.021)*step(abs(q.y),.298);
	} else {
		mark=band(length(q)-.21,.014)+band(q.x+abs(q.y)*.53-.144,.016);
	}
	return clamp(trim+mark,0.,1.);
}

void fragment() {
	NORMAL = visible_normal(NORMAL, VIEW);
	vec3 p=pos;
	vec3 n=normalize(normal_w);
	vec3 light=normalize(sun_axis);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	vec3 ink=COLOR.rgb;
	float ao=.486+.514*COLOR.a;
	float lambert=dot(n,light);
	float leaf=0.;
	float t=wind;
	float sun=exposure_at(p+n*.026);
	vec3 emission=vec3(0.);
	float edge=1.-clamp(abs(dot(n,eye)),0.,1.);
	if(kind<1.5){
		vec3 mineral=pigment(UV,vec2(1.,0.));
		ink*=vec3(.25)+mineral*vec3(1.01,1.055,1.19);
		if(kind==1.){
			float bed=p.y*1.4+.22*p.x+.12*p.z+mineral.r*.37;
			float strata=abs(fract(bed)-.5);
			ink*=.887+.165*smoothstep(.013,.167,strata);
			if(biome==6 || biome==2 || biome==5) {
				vec3 bas=province_paint(UV*1.28,vec2(1.));
				ink*=.719+bas.rrg*.946;
				ink+=vec3(.116,.052,.028)*band(strata-.126,.018);
				if(biome==6){
					float dust=pigment(UV*.83,vec2(0.,1.)).r;
					ink*=.811+.393*dust;
					ink=mix(ink,vec3(.169,.087,.162),.223*(1.-smoothstep(-1.3,.91,p.y)));
				}
			}
		}
		if(biome==4 && kind==0. && abs(n.y)<.44 && p.y>-.08) {
			vec2 bed=vec2((abs(n.x)>.625?p.z:p.x)*2.16,p.y*3.264);
			bed.x+=.48*floor(bed.y);
			vec2 d=abs(fract(bed)-.5);
			float joint=smoothstep(.442,.5,max(d.x,d.y));
			ink*=.958+.064*mineral.r-.14*joint;
		}
		float flecks=smoothstep(.73,.94,mineral.r+.07*sin(p.y*6.33+2.*p.x));
		ink*=1.-.103*flecks;
	} else if(kind==2. || kind==3. || kind==29.){
		vec3 paint=pigment(UV,kind==3.?vec2(0.):vec2(1.));
		ink*=vec3(.376)+paint*vec3(1.05,1.22,1.65);
		if(biome==6)ink*=vec3(.84,.823,.875);
	} else if(kind==4.){
		ink=mix(ink,pigment(UV*1.53,vec2(0.,1.)),.61);
		leaf=.44;
	} else if(kind==5. || kind==20. || kind==23. || kind==26.){
		vec3 metal=province_paint(UV*1.12,vec2(1.,0.));
		bool copper=kind!=5.;
		ink*=copper?vec3(.32)+metal*vec3(.87,1.46,1.97):vec3(.722+.61*metal.g);
		float oxide=smoothstep(-.08,.09,metal.g-metal.r);
		if(copper)ink=mix(ink,vec3(.156,.437,.437),oxide*.59);
		emission+=high_sky.rgb*max(.0,n.y)*.073;
	} else if(kind==6.){
		if(biome==4 && abs(n.y)>.35) {
			float y=fract(p.y*5.);
			ink*=.81+.19*smoothstep(.0,.218,y);
		}
		ink*=.62+.692*pigment(UV*1.32,vec2(1.,0.)).g;
	} else if(kind==8. || kind==31.){
		float mark=embroidery(UV);
		ink=mix(ink,vec3(.996,.81,.451),mark*.968);
		ink*=.911+.119*sin(13.8*UV.x+.6*sin(wind)+UV.y*4.1);
		ao=.88;
	} else if(kind==9. || kind==18.){
		vec4 brush = kind==9.?texture(grove_leaves,UV):texture(seasons,UV);
		if(brush.a<.39)discard;
		ink*=brush.rgb;
		if(kind==18. && UV.x<.5 && UV.y<.47) ink=mix(ink*vec3(.85,.81,.882),vec3(.627,.314,.589),.196);
		if(kind==18. && UV.x>.5 && UV.y<.47) ink=mix(ink,vec3(.586,.323,.113),.28)*.914;
		leaf=1.;
		ao=.78+.22*COLOR.a;
	} else if(kind==10.) {
		leaf=1.;
	} else if(kind==16. || kind==27.) {
		vec3 leather=province_paint(UV*.87,vec2(0.,1.));
		ink*=vec3(.377)+leather*vec3(.86,1.15,1.57);
		if (kind==27.) {
			float r=length(UV);
			float signet=band(r-.812,.022)+band(r-.72,.011);
			signet+=band(abs(UV.x)+.71*abs(UV.y)-.31,.046);
			signet+=.691*band(abs(UV.x)+.71*abs(UV.y)-.22,.017);
			signet+=.852*step(.58,r)*step(r,.717)*step(.71,cos(atan(UV.y,UV.x+.00001)*24.));
			signet+=step(.41,r)*step(r,.682)*band(abs(UV.y)-.66*abs(UV.x),.051);
			ink=mix(ink,vec3(.49,.155,.092),clamp(signet,0.,1.));
		}
	} else if(kind==19. || kind==22.) {
		vec3 ice=province_paint(UV*1.32,vec2(.0));
		if(kind==19.) {
			ink*=vec3(.38)+ice*vec3(.953,.77,.703);
			ink+=edge*edge*vec3(.127,.198,.234);
			emission=vec3(.024,.16,.216)*smoothstep(-1.46,.73,p.y);

		}else{
			ink*=.662+.224*ice.b;
			ink*=vec3(.949,.99,1.);
			float dust=.8*ice.r+.38*ice.g;
			ink+=vec3(.077,.112,.139)*smoothstep(.733,.977,dust);

			ao=.81+.19*COLOR.a;
		}
	} else if(kind==21.){
		ink*=.46+province_paint(UV*1.7,vec2(1.))*1.48;
	} else if(kind==24.) {
		vec2 q=UV;
		float radial=length(q);
		vec2 v=q+.038*sin(q.yx*6.+t*.86);
		vec3 garden=texture(reflections,projection_uv(p.xz+v*3.6)).rgb;
		emission=mix(vec3(.069,.283,.416),garden,.286);
		emission+=vec3(.192,.406,.385)*smoothstep(-.41,.95,q.y);
		emission+=vec3(.54,.79,.88)*(.26*band(radial-.687,.012)+.74*band(radial-.943,.019));
		float halfmoon=1.-smoothstep(.249,.267,length(v-vec2(.13,.11)));
		halfmoon*=smoothstep(.258,.273,length(v-vec2(.213,.178)));
		emission+=vec3(.653,.741,.742)*halfmoon;
		emission+=vec3(.065,.079,.122)*sin(v.y*7.3+v.x*5.41+t*.47);
		ink*=.095;
	} else if(kind==35.) {
		vec2 delta=p.xz-vec2(3.044,-5.766);
		float sand=length(delta)+.034*sin(delta.x*3.);
		ink*=vec3(.85,.87,.96)*(.93+.071*cos(sand*39.)+.067*pigment(UV,vec2(1.,0.)).g);
	} else if(kind==36.) {
		ink*=vec3(.69,.81,.99)*(.733+.53*pigment(UV,vec2(1.,0.)).g);
	} else if(kind==25.) {
		if(!animated) discard;
		float trail=sin(phase*3.14159);
		float rim=length(UV)+.13*sin(UV.x*11.+UV.y*7.+phase*13.);

		if(rim>trail*.89)discard;
		emission=mix(vec3(1.,.88,.26),vec3(.917,.177,.038),phase);
		ink*=.053;
	}
	float pool=1.-smoothstep(-1.51,-.076,p.y);
	float clouds=.5+.5*sin(p.x*.573+p.z*.31+.33*sin(p.y*.73)+t*.148);
	vec3 lit=ink*mix(vec3(1.),fill_light.rgb+.42,.44)*(.94+.06*clouds);
	lit+=ink*vec3(.11,.102,.05)*leaf*sun+emission;
	if(kind==26.) {
		lit*=vec3(.866,.896,1.);
		float trim=band(p.y-1.548,.029)+band(p.y-1.962,.021);
		lit+=trim*vec3(.127,.098,.037);
	}
	if(kind==8. || kind==31.)lit=mix(lit,ink,.393);
	if(biome==1){
		float wash=smoothstep(1.,4.,-p.z)*(.5+.5*sin(p.z*.68+wind*.195));
		lit+=vec3(.014,.076,.065)*wash;
		vec3 delta=p-vec3(-6.691,2.633,-.486);
		lit+=vec3(.45,.194,.056)/(1.+dot(delta,delta)*2.5);
		// Keep face planes visible on sunlit snow and blue ice.
		if(kind==19. || kind==22.) {
			lit*=vec3(1.086,1.058,1.054);
			vec3 hot=max(lit-vec3(.758),vec3(.0));
			lit=lit-hot+hot/(1.+hot*2.1);
		}
	}
	if(kind==30. && biome==5){
		float flame0 = sin(p.x*7.47+t*2.18)*.07+.07;
		float firelight=pigment(vec2(p.x*1.37,p.y+t*.84),vec2(.0)).r;
		lit=vec3(1.,.316,.04)+vec3(0.,.677,.191)*(firelight+flame0);
	} else if(kind==7. || kind==30.) {
		lit=ink*vec3(1.08,1.11,1.)+vec3(.056,.086,.046)*(.75+.25*sin(wind*1.72+pos.z));
	}
	lit+=lamp_color.rgb*(flame(p,west)+flame(p,east))*strength*(.64+.36*max(n.y,0.));
	if(biome==2 || biome==5) {
		float hearth=biome==2?exp(-max(0.,p.y+1.14)*1.39):flame(p,west);
		lit+=vec3(.62,.174,.055)*hearth*(.875+.125*sin(wind*2.+p.z*1.3));
	} else {
		lit=mix(lit,lit*vec3(.57,.73,.81)+vec3(.0,.039,.061),pool*.69);
	}
	float north=smoothstep(4.61,20.2,-p.z);
	float banks=smoothstep(8.6,16.,abs(p.x));
	float distance_fog=max(north,banks*.691);
	float mist=.214*(1.-smoothstep(-1.,3.3,p.y))*distance_fog;
	vec3 sky=mix(horizon.rgb,high_sky.rgb,smoothstep(-1.,9.,p.y));
	lit=mix(lit,sky,min(.942,distance_fog*.79+mist));
	if(biome==2)lit=mix(lit,vec3(.21,.15,.304),.38*distance_fog);
	if(biome==4 && (max(-p.z-4.,abs(p.x))>8.6))lit=mix(lit,vec3(.426,.577,.698),.37*smoothstep(8.6,13.,max(abs(p.x),-p.z)));
	if(p.z<-15. && (kind==1. || kind==22.)){
		float fade=smoothstep(15.,32.,-p.z);
		vec3 ridge=mix(ink*vec3(.66,.73,.97),sky,.37+.426*fade);
		lit=ridge*(.819+.321*max(0.,lambert));
	}
	// Distant folds keep the silhouette, with a thinner wash on the snow line.
	if (kind==40. || kind==41.) {
		float far_weight = smoothstep(16.5,29.,-p.z);
		float wash = 1.-smoothstep(-2.4,1.62,p.y);
		float tooth = pigment(p.xy*vec2(.23,.52),vec2(1.,0.)).r;
		float key = smoothstep(.03,.94,lambert);
		vec3 rock = ink*(.773+.22*key+.14*tooth);
		if (kind==41.) {
			float frost = smoothstep(.42,1.32,p.y+.79*n.y+.96*tooth+.114*sin(6.73*p.x)-(biome==5 ? 2.11 : .67));
			vec3 ice = mix(vec3(.508,.66,.822),vec3(1.,1.,.976),key);
			rock = mix(rock,ice,.79*frost);
		} else if (biome==6) {
			rock *= .963+.061*sin(13.22*p.y+.251*p.x+tooth);
		}
		float tint_air = .351+.366*far_weight+.197*wash;
		if(biome==5) tint_air += .071;
		lit = mix(rock,sky,tint_air);
	}
	if(kind==11.) {
		float cloud=pigment(p.xy*vec2(.064,.224)+vec2(wind*.004,0.),vec2(1.,0.)).r;
		lit=mix(sky,horizon.rgb,.44*smoothstep(.61,.82,cloud));
	}
	if(biome==7) {
		// Silver light over dark eaves; the two interior screens keep their amber light.
		float night=smoothstep(6.8,18.,-p.z);
		float fill=smoothstep(-3.,8.,p.y);
		float pool_light=.5+.5*sin(p.z*.51+sin(p.x*.442));
		vec3 haze=mix(vec3(.111,.201,.287),vec3(.261,.363,.46),fill);
		float aperture=pow(max(0.,1.-abs(p.x+.663)*.163),2.);
		if(kind!=24. && kind!=34. && kind!=7.){
			lit*=vec3(.743,.86,.932)*(.893+.073*pool_light);
			lit+=vec3(.047,.122,.147)*pow(max(0.,lambert),2.)*ao;
			lit=mix(lit,haze,night*.327);
			lit+=vec3(.146,.194,.179)*aperture*night;
			lit+=vec3(.296,.122,.041)*flame(p,vec3(4.368,1.076,-8.014));
			lit+=vec3(.234,.109,.026)*flame(p,vec3(-5.612,.874,3.839));
			if(kind==4.){
				lit=lit*vec3(.629,.571,.634)+vec3(.026,.051,.072)*ao;
				lit+=vec3(.01,.052,.031)*smoothstep(.13,.73,pigment(UV*1.02,vec2(.0,1.)).r)*sun;
			}
			if(kind==9.)lit*=vec3(.81,.85,.859);
			if(kind==36.){
				float ridge=pow(clamp(n.y,.0,1.),2.);
				lit=mix(lit,vec3(.071,.136,.189)+vec3(.073,.083,.091)*ridge,.434);
			}
			lit+=vec3(.623,.32,.104)*flame(p,vec3(-7.129,.891,-.591));
			lit+=vec3(.474,.176,.063)*flame(p,vec3(-5.637,.582,.731));
			lit+=vec3(.471,.183,.06)*flame(p,vec3(-6.69,.767,3.923));
			lit+=vec3(.548,.262,.097)*flame(p,vec3(2.174,.732,-5.984));
			if(kind>36.5){
				float layer=(kind-37.);
				lit=mix(vec3(.219,.324,.427),vec3(.068,.159,.223),layer*.5);
				lit+=vec3(.074,.103,.132)*(1.-smoothstep(.0,3.973,p.y));
			}
			if(kind==18. && UV.y < .47)lit=mix(lit,vec3(.671,.593,.654)*(.6+.4*sun),.473);
		}
		if(kind==34.){
			float paper=pigment(UV*1.51,vec2(1.,0.)).g;
			float height=smoothstep(.07,1.531,p.y);
			float window=.861+.079*cos(p.x*4.+p.z*1.4);
			lit=mix(vec3(1.,.584,.234),vec3(1.,.904,.617),height)*window*(.958+.103*paper);
			lit+=vec3(.094,.033,.01);
		}
		if(kind==24.)lit=mix(lit,lit*vec3(.492,.691,.789)+vec3(.046,.074,.093),.8);
		if(kind==11.) {
			vec2 cell=floor(p.xy*3.);
			float star=fract(sin(dot(cell,vec2(23.4,71.31)))*13758.21);
			lit=mix(vec3(.158,.267,.387),vec3(.027,.051,.156),smoothstep(-2.,11.,p.y));
			lit+=vec3(.263,.333,.346)*step(.954,star)*(1.-smoothstep(.017,.067,length(fract(p.xy*3.)-.5)));
			float cloud=pigment(p.xy*vec2(.037,.22)+vec2(wind*.002,0.),vec2(1.,0.)).r;
			lit+=vec3(.102,.142,.154)*smoothstep(.68,.882,cloud);
		}
	}
	if(biome==3) {
		float dusk=smoothstep(4.3,16.5,-p.z);
		vec3 violet=mix(vec3(.156,.173,.323),vec3(.636,.368,.424),smoothstep(3.,15.,-p.z));
		if(kind!=7.)lit=mix(lit,violet,.189*dusk+.166*pool);
		float glimmer=1./(1.+4.*dot(p-vec3(-6.7,1.544,-.541),p-vec3(-6.7,1.544,-.541)));
		lit+=glimmer*vec3(.514,.221,.077);
	}
	if((biome==3 || biome==7) && kind!=33. && p.z<-12.){
		vec3 cloudlight=biome==3?vec3(1.,.581,.329):vec3(.673,.762,.947);
		float bloom=exp(-.337*length(p.xy-vec2(-.663,1.739)));
		lit+=cloudlight*bloom*.326;
	}
	if(kind==33.) {
		vec2 luna=(p.xy-vec2(-.663,1.739))/1.352;
		float shade=pigment(luna*.936+vec2(.677,.51),vec2(1.,0.)).r;
		float relief=province_paint(luna*1.97,vec2(1.)).r;
		lit=mix(vec3(.609,.747,.914),vec3(.996,.959,.813),smoothstep(.212,.963,.68*shade+.552*relief+.272*luna.y));
		if(biome==7)lit=mix(vec3(.714,.846,.898),vec3(1.,.986,.816),.33+.37*shade+.19*relief+.17*luna.y);
		if(biome==3)lit=mix(vec3(1.,.56,.286),vec3(1.,.954,.733),.42+.317*luna.y+.246*relief);
		lit+=vec3(.106,.112,.122)*smoothstep(.826,1.,length(luna));
	}

	vec2 finish_data = terrain_surface(kind);
	bool luminous = kind==7. || kind==11. || kind==25. || kind==30. || kind==33. || kind==34.;
	float painted = luminous ? 1. : mix(.21, .92, distance_fog);
	// Luminous windows, sky and distant haze retain their painted values.
	// Project moving light onto wall faces as well as roofs. Recesses
	// receive coloured bounce while exposed planes catch the moving key.
	vec2 plane = p.xz - p.y*sun_axis.xz/sun_axis.y;
	vec3 local_light = realm_light(biome, plane, wind);
	float facing = smoothstep(-.32,.68,lambert);
	float direct = sun*(.32+.68*facing);
	vec3 return_light = mix(fill_light.rgb,vec3(1.),.37);
	vec3 side_light = mix(return_light, vec3(1.19,1.14,1.08),direct);
	if (biome==1 || biome==2 || biome==6) {
		// Wind-driven ice haze, firelight and dust wash over vertical surfaces.
		float sweep = plane.x*.91 + plane.y*.72 - wind*(biome==2 ? 1.27 : .53);
		float wash = sin(sweep+.56*sin(plane.y*1.6+wind*.67));
		side_light *= mix(vec3(.72,.79,.89),vec3(1.14,1.1,1.03),smoothstep(-.85,.82,wash));
	}
	if (biome==3 || biome==7 || biome==4) {
		float leaf_shadow = canopy(plane*.83,wind*(biome==4 ? .81 : .56));
		side_light *= mix(vec3(1.17,1.11,1.04), vec3(.71,.81,.95), leaf_shadow);
	}
	if (biome==2 || biome==5 || biome==3 || biome==7) {
		float glow = flame(p,west)*(1.+.19*sin(wind*1.47)) + flame(p,east)*(1.+.15*sin(wind*1.79));
		lit += lamp_color.rgb * glow * .32 * (1.-painted);
	}
	lit *= mix(vec3(1.),local_light*side_light,1.-painted);
	ALBEDO = lit * (1.-painted);
	METALLIC = finish_data.x;
	ROUGHNESS = finish_data.y;
	SPECULAR = luminous ? 0. : .27;
	AO = ao * (.64+.36*sun);
	AO_LIGHT_AFFECT = .68;
	EMISSION = lit * (painted + .29*finish_data.x) + edge_light(NORMAL,VIEW)*.14*(1.-painted);
}
