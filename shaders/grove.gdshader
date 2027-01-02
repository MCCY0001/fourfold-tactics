shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface.gdshaderinc"
#include "res://shaders/grove_light.gdshaderinc"
#include "res://shaders/realm_light.gdshaderinc"

uniform float wind = 0.;
uniform bool animated = true;
varying vec3 p;
varying vec3 surface;
varying flat float finish;
varying float weight;

void vertex() {
	finish = round(UV2.x);
	weight = UV2.y;
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	if (animated) {
		float breeze = sin(wind*1.32+p.x*.96+p.z*.76) + .45*sin(wind*1.91+p.z*3.2);
		if (finish == 9.) {
			VERTEX.x += breeze*.041*weight;
			VERTEX.z += cos(p.x*1.4+wind*1.28)*.023*weight;
		}
		if (finish == 10.) VERTEX.x += breeze*.008;
		if (finish == 8.) {
			VERTEX.z += .083*weight*sin(wind*1.88+p.x*5.+p.y*2.7);
			VERTEX.x += .065*weight*breeze;
		}
		if (finish == 17.) {
			float phase=fract(weight+wind*(.099+.023*cos(weight*4.)));
			float swing=phase*9.42+weight*6.2;
			vec3 drift=vec3(.32*cos(swing),-phase*3.3+.09*sin(swing*2.),.43*sin(swing));
			VERTEX+=drift+vec3(.056*UV.y*sin(swing),.027*UV.x*cos(swing),.027*UV.x*sin(swing*2.));
			p=(MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
			weight=phase;
		}
		if (finish == 12.) {
			VERTEX += vec3(.143*sin(wind*1.17+weight),.32*sin(.66*wind+p.z),.186*cos(wind*.83+p.y));
		}
	}
	surface = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

vec3 tree_colour(vec3 base, vec2 st) {
	vec3 brush = pigment(st,vec2(0.));
	return base * (.36+brush*vec3(1.31,1.88,2.16)) + brush*.054;
}

float lantern(vec3 pt, vec3 center) {
	vec3 d = pt-center;
	return .20 / (1.+dot(d,d)*13.);
}

void fragment() {
	NORMAL = visible_normal(NORMAL, VIEW);
	vec3 n=normalize(surface);
	vec3 light=SUN_DIR;
	vec3 col = COLOR.rgb;
	float ao = .525+.475*COLOR.a;
	float lambert = dot(n,light);
	float shade = sunlight(p+n*.026);
	float patterned = canopy(p.xz + vec2(.66,-.24)*p.y,wind);
	float warm = smoothstep(4.,7.,-p.x)*(1.-smoothstep(1.,9.,-p.z));
	float sun = (shade+.31*warm*(1.-shade))*(1.-.39*patterned);
	float leaf = 0.;

	if (finish <= 1.) {
		vec3 mineral = pigment(UV,vec2(1.,0.));
		col *= vec3(.207)+mineral*vec3(1.034,1.083,1.204);
		if (finish == 1.) {
			float ledge = p.y*1.32+p.z*.17+p.x*.27+mineral.g*.94;
			float strata = abs(fract(ledge)-.5);
			col *= .92+.12*smoothstep(.075,.21,strata);
			col += .048*smoothstep(.092,.204,strata)*(1.-smoothstep(.204,.251,strata));
			float cover = smoothstep(.58,.91,n.y+mineral.g*.36-.13);
			col=mix(col,pigment(UV*1.886,vec2(0.,1.))*.89,cover*.57);
		}
		if (finish == 0. && abs(p.x)>1.) {
			float stain=smoothstep(.57,.72,mineral.g+mineral.r*.156+.062*sin(p.y*4.63+p.x));
			float edge=smoothstep(.32,.96,n.y)+.23;
			col=mix(col,pigment(UV*2.16,vec2(0.,1.))*.82,stain*.31*edge);
		}
	} else if (finish == 2.) {
		vec3 paint = pigment(UV,vec2(1.,1.));
		col *= vec3(.38)+paint*vec3(.92,1.06,1.45);
	} else if (finish == 3.) {
		col=tree_colour(col,UV);
		// The living tree carries the same split leaf as the gate. Two cuts
		// alongside it record a return journey. Project only onto the front bark.
		if (p.z>4.64 && p.z<5.66 && abs(p.y-1.33)<.54 && abs(p.x+7.14)<.61 && n.z>.38) {
			vec2 v = p.xy+vec2(7.139,-1.32);
			v.x+=.34*v.y;
			float bud=abs(abs(v.x)+abs(v.y)*.571-.18);
			float vein=max(abs(v.x),abs(v.y)-.28);
			float bar=max(abs(abs(v.x)-.226)-.093,abs(v.y-abs(v.x)*.51+.297));
			float cut=min(min(bud,vein),bar);
			vec3 sapwood=vec3(.951,.759,.377)*(.83+.31*col.r);
			col*=.54+.46*smoothstep(.015,.038,cut);
			col=mix(col,sapwood,(1.-smoothstep(.006,.018,cut))*.82);
		}
	} else if (finish == 4.) {
		vec3 paint=pigment(UV*1.7,vec2(0.,1.));
		col=col*.33+paint*vec3(.69,.75,.79);
		leaf=.57;
	} else if (finish == 5.) {

		col*=.75+.29*max(.0,n.y)+.13*pigment(UV,vec2(1.,0.)).r;
	} else if (finish == 6.) {
		col*=.58+pigment(UV*1.38,vec2(1.,0.)).g*.74;
	} else if (finish == 8.) {
		float hem = (UV.x-.5)*.79;
		float bud = abs(length(vec2(hem,(UV.y-.401)*1.14))-.09);
		float vine = min(abs(hem),abs(abs(hem)+.58*(UV.y-.57)));
		float motif=(1.-smoothstep(.006,.02,min(bud,vine)))*smoothstep(.12,.25,UV.y)*(1.-smoothstep(.56,.73,UV.y));
		col = mix(col,vec3(1.,.92,.71),motif);
		vec3 thread = pigment(UV*2.4,vec2(1.,0.));
		col *= .843+.137*sin(9.47*UV.x+.55*sin(wind)+UV.y*3.6)+thread.g*.12;
		col *= .914+.086*smoothstep(.0,.15,min(UV.x,1.-UV.x));
	} else if (finish == 9.) {
		vec4 sprig = texture(grove_leaves,UV);
		if (sprig.a<.37) discard;
		col *= sprig.rgb;
		leaf=1.;

		ao = mix(.70,1.,COLOR.a);
	} else if (finish == 16.) {
		float grain = pigment(UV*5.9,vec2(1.,0.)).r;
		col *= .813+.39*grain;
	} else if (finish == 10.) {
		leaf=1.;

	}

	vec3 lit = col + col*vec3(.013,.061,.064)*(1.-smoothstep(-1.42,.22,p.y));
	lit += col*vec3(.16,.15,.026)*leaf*sun;
	if (finish==7.) lit=col*1.15+vec3(.065,.113,.041)*(.84+.16*sin(wind*1.7));
	if (finish==17.) {
		if (!animated || abs(UV.x)+.35*abs(UV.y)>smoothstep(.0,.096,min(weight,1.-weight))) discard;
		lit=col*mix(.74,1.13,sun)+vec3(.08,.057,.014)*(1.-smoothstep(.0,.12,abs(UV.x)));
	}
	if (finish==12.) {
		if(!animated) discard;
		lit=mix(vec3(.78,.92,.34),vec3(1.,.99,.61),.5+.5*sin(wind+weight*5.));
		if (length(UV)> .6+.32*sin(wind*1.67+weight*9.)) discard;
	}
	float halo = lantern(p,vec3(sign(p.x)*4.93,.77,.58)) + lantern(p,vec3(sign(p.x)*7.23,.77,.58));
	lit += halo*vec3(1.,.515,.086);
	// Soft light from the water and the west lookout's open side.
	float bounce_w = warm * (.5+.5*max(0.,n.z))*(1.-.75*leaf);
	lit += (col*vec3(.244,.242,.234)+vec3(.012,.023,.025))*bounce_w;
	float quay = smoothstep(5.92,6.84,p.z)*(1.-smoothstep(8.6,10.,p.z))*smoothstep(-6.45,-5.27,p.x);
	lit += vec3(.099,.082,.051)*quay*max(0.,n.y)*smoothstep(-1.36,-.82,p.y);
	float doorway = smoothstep(4.92,6.036,p.x)*(1.-smoothstep(6.82,7.81,p.x))*smoothstep(1.76,4.15,-p.z);
	// The arch shades the near landing. Sunlight returns behind the arch.
	float threshold = smoothstep(-4.35,-2.65,p.z)*(1.-smoothstep(-1.25,.32,p.z))
		*smoothstep(4.96,5.76,p.x)*(1.-smoothstep(7.32,7.98,p.x));
	lit *= mix(vec3(1.),vec3(.65,.78,.90),threshold*(1.-smoothstep(.12,1.68,p.y)));
	lit += vec3(.27,.204,.106)*doorway*max(.0,n.y);
	if (finish==8.) lit = mix(lit,col,.58);
	float bank = 1.-smoothstep(-1.59,-.32,p.y);
	lit = mix(lit,lit*vec3(.48,.66,.79)+vec3(.0,.042,.036),bank);
	float north = smoothstep(5.1,21.,-p.z);
	float far = smoothstep(7.9,15.,abs(p.x));
	float haze = max(.76*north,.47*far);
	float mist = (1.-smoothstep(-2.,3.1,p.y))*north;
	vec3 sky = mix(vec3(.416,.679,.771),vec3(.879,.895,.718),smoothstep(-5.,9.,-p.x));
	sky=mix(sky,vec3(.787,.904,.893),.25);
	lit=mix(lit,sky,min(1.,haze+.203*mist));
	if (p.z < -14. && finish==1.) {
		vec3 distant = mix(vec3(.168,.385,.521),vec3(.896,.797,.56),max(0.,lambert)*.41);
		float fog = smoothstep(13.,28.,-p.z) + (1.-smoothstep(-1.6,2.3,p.y))*.13;
		lit=mix(distant,sky*.964,min(.87,.14+.71*fog));
	}
	lit=mix(lit,vec3(.14,.366,.369),.096*(1.-sun));
	if (finish==11.) {
		float tracts=pigment(p.xy*vec2(.058,.224)+vec2(.0061*wind,.0),vec2(1.,0.)).g;
		lit = mix(sky,vec3(1.,.968,.88),.21+.64*smoothstep(.613,.806,tracts));
		lit = mix(lit,vec3(.37,.668,.786),.58*smoothstep(-1.,6.,p.y));
	}

	vec2 finish_data = terrain_surface(finish);
	bool luminous = finish==7. || finish==11. || finish==12. || finish==17.;
	float painted = luminous ? 1. : mix(.21, .92, haze);
	// Luminous windows, sky and distant haze retain their painted values.
	// Project through the canopy along the sun ray, so the same moving
	// leaf pattern runs across the upright piers, vines and the path below.
	vec2 canopy_uv = p.xz + vec2(.6667,-.2381)*p.y;
	float sprigs = canopy(canopy_uv*1.76+vec2(.42,.79),wind*1.21);
	float dapple = smoothstep(.18,.78,.63*patterned+.37*sprigs);
	float opening = (1.-dapple) * (.54+.46*shade);
	vec3 light_pool = mix(vec3(.63,.77,.90),vec3(1.41,1.22,.98),opening);
	float grazed = smoothstep(-.29,.85,lambert);
	light_pool += vec3(.25,.19,.084)*opening*grazed;
	lit *= mix(vec3(1.), light_pool * realm_light(0, canopy_uv, wind), 1.-painted);
	lit += vec3(.12,.095,.047)*opening*(.37+.63*grazed)*(1.-painted);
	// The sliver of sky between the crowns picks out the doorway carving.
	float ray = canopy_uv.x - 7.42 + .31*canopy_uv.y + .59*sin(.62*wind);
	lit += vec3(.31,.234,.112)*exp(-2.15*ray*ray)*(.89-.49*sprigs)*(1.-painted);
	ALBEDO = lit * (1.-painted);
	METALLIC = finish_data.x;
	ROUGHNESS = finish_data.y;
	SPECULAR = luminous ? 0. : .27;
	AO = ao * (.64+.36*sun);
	AO_LIGHT_AFFECT = .68;
	EMISSION = lit * (painted + .29*finish_data.x) + edge_light(NORMAL,VIEW)*.14*(1.-painted);
}
