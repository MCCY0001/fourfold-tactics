shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface.gdshaderinc"
#include "res://shaders/grove_light.gdshaderinc"
#include "res://shaders/realm_light.gdshaderinc"
#include "res://shaders/region_light.gdshaderinc"
uniform sampler2D mask : filter_nearest;
uniform sampler2D targets : filter_nearest, repeat_disable, hint_default_transparent;
uniform sampler2D walk_mask : filter_nearest, repeat_disable, hint_default_black;
uniform bool show_walk = false;
uniform bool seal_glint = true;
uniform float blue_turn=1.0;
uniform float alert=0.;
uniform vec2 impact=vec2(-1.);
// Direction, weight, playback rate. A vertical landing has no horizontal axis.
uniform vec4 shock=vec4(0.);
uniform sampler2D frost_mask : filter_nearest, repeat_disable;
uniform int element=-1;
uniform float age=5.;
uniform float focus=0.;
uniform float grid_alpha=0.32;
uniform vec2 bounds=vec2(4.5);
uniform sampler2D rocks : filter_nearest;
uniform vec4 shadow_tint : source_color = vec4(.62,.68,.79,1.);
uniform bool cast_enabled=false;
uniform sampler2D cast_image : filter_linear, repeat_disable;
uniform vec3 cast_x;
uniform vec3 cast_y;
// Distance to the boundary of the whole region, in board-cell units.
// At a concave corner only the diagonal tile is empty. Join the two
// adjoining edges with a quarter circle instead of leaving a gap.
float walk_edge(vec2 uv, vec2 cell_pos, vec2 edge_dist){
 vec2 dir = mix(vec2(-1.), vec2(1.), step(vec2(.5), cell_pos)) / 11.;
 bool near_x = texture(walk_mask, uv + vec2(dir.x, 0.)).r > .5;
 bool near_y = texture(walk_mask, uv + vec2(0., dir.y)).r > .5;
 if(near_x && near_y){
  return texture(walk_mask, uv + dir).r > .5 ? 1. : length(edge_dist);
 }
 return min(near_x ? 1. : edge_dist.x, near_y ? 1. : edge_dist.y);
}

varying vec2 penumbra_offset;

// Keep the core fixed under the feet. Drift and diffuse the outer shadow
// without rendering the light camera every frame while the army is idle.
float cast_at(vec3 p){
 vec2 uv=vec2(.5)+vec2(dot(p,cast_x),dot(p,cast_y));
 vec2 mid=uv+penumbra_offset*.48;
 vec2 far_uv=uv+penumbra_offset;
 vec2 d=vec2(.0021);
 vec2 r=vec2(.0049,0.);
 float core=texture(cast_image,uv).a;
 float near_ring=texture(cast_image,mid+d).a+texture(cast_image,mid-d).a
                +texture(cast_image,mid+vec2(d.x,-d.y)).a+texture(cast_image,mid-vec2(d.x,-d.y)).a;
 float halo=texture(cast_image,far_uv+r).a+texture(cast_image,far_uv-r).a
           +texture(cast_image,far_uv+r.yx).a+texture(cast_image,far_uv-r.yx).a;
 return .24*core+.12*near_ring+.07*halo;
}
uniform sampler2D heraldry : filter_linear, repeat_disable;
uniform int home_race=0;
float crest_ink(vec2 pos){
 vec3 pigment=texture(heraldry,pos).rgb;
 return smoothstep(.43,.9,min(pigment.r,pigment.g));
}
uniform int biome=0;
uniform int chapter=0;
uniform vec2 step_size=vec2(1.);
uniform bool animated=true;
uniform float wind=0.;
varying vec2 coords;
varying float elevation;

void vertex(){
 vec3 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 coords=world_pos.xz;
 elevation=world_pos.y;
 float pace=biome==2 ? 1.14 : (biome==5 ? .82 : (biome==4 ? .28 : .52));
 float t=wind*pace;
 vec2 sway=vec2(sin(t)+.29*sin(1.71*t),.52*sin(.73*t));
 if(biome==3 || biome==7) sway=sway.yx;
 penumbra_offset=sway*(biome==0 ? .0046 : .0034);
}
float rand2(vec2 p){
 return fract(sin(dot(p,vec2(47.31,139.215)))*37783.5);
}
// Signed distances in tile coordinates, so ice and cracks stay attached to
// the ground while panning. The models and their shadows occlude these marks.
float vein(vec2 p, vec2 a, vec2 b){
 vec2 d=b-a;
 return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
}
vec3 frost(vec3 base, vec2 p, float team, float grain, float t){
 float sector=1.04719755;
 float polar=mod(atan(p.y,p.x+.00001)+sector*.5,sector)-sector*.5;
 vec2 v=length(p)*vec2(cos(polar),abs(sin(polar)));
 float stem=vein(v,vec2(0.),vec2(.35,0.));
 float arm=min(vein(v,vec2(.12,0.),vec2(.219,.076)),vein(v,vec2(.22,0.),vec2(.311,.082)));
 float rune=1.-smoothstep(.006,.021,min(stem,arm));
 float dist=max(abs(p.x),abs(p.y));
 float edge=smoothstep(.334,.49,dist+.033*grain);
 float gleam=pow(max(0.,sin((p.x+p.y*.64)*16.+t*2.1)),17.);
 float facets=step(.0,sin(floor(p.x*12.)*1.73+floor(p.y*9.)*.94));
 vec3 ice=mix(vec3(.035,.246,.56),vec3(.25,.813,.96),.36*grain+.27*facets+.37*gleam);
 ice=mix(ice,vec3(.82,.99,1.),rune*.97+.16*edge);
 vec3 rim=team>.75?vec3(.34,.98,1.):vec3(1.,.32,.29);
 ice=mix(ice,rim,smoothstep(.405,.454,dist));
 return mix(base,ice,(.71+.24*max(rune,edge))*(1.-smoothstep(.467,.49,dist)));
}
vec3 fracture(vec3 base, vec2 p, float time, bool frozen, bool stone){
 float r=length(p);
 float extent=stone?1.19:(frozen?.78:.91);
 float fade=1.-smoothstep(.35,1.21,time);
 float front=extent*smoothstep(-.04,.29,time);
 if(r>front || fade<.001) return base;
 float arc=6.2831853/(stone?10.:7.);
 float theta=atan(p.y,p.x+.00001)+2.;
 float ray=floor(theta/arc+.5);
 float jitter=rand2(vec2(ray,1.));
 float a=theta-ray*arc+(jitter-.5)*.32;
 float x=r*cos(a);
 float y=r*sin(a)+.04*sin(floor(x*13.)*1.56+jitter*7.);
 float y2=y-max(0.,x-.29)*(.48+jitter*.15);
 float cut=min(abs(y),abs(y2)*1.73);
 float width=(stone?.043:.023)*(1.-r/extent*.72);
 float split_line=1.-smoothstep(width*.17,width+.011,cut);
 float alpha=fade*(1.-smoothstep(.61,1.,r/front));
 vec3 core=frozen?vec3(.64,1.,1.):vec3(1.,.39,.052);
 vec3 wall=frozen?vec3(.075,.36,.79):vec3(.095,.032,.021);
 vec3 col=mix(base,wall,(stone?.41:.6)*(1.-smoothstep(.1,.75,r)));
 col=mix(col,wall,split_line);
 col+=core*(1.-smoothstep(.0,width*.56,cut))*(frozen?.97:exp(-time*3.5));
 return mix(base,col,alpha);
}
float rock(vec2 v){
 vec2 p=floor(v), f=fract(v);
 f=f*f*(3.-2.*f);
 return mix(mix(rand2(p),rand2(p+vec2(1.,0.)),f.x),mix(rand2(p+vec2(0.,1.)),rand2(p+1.),f.x),f.y);
}
// Low target alpha bytes are HUD.Glyph values, measured in tile units.
// The board projection, lighting and depth buffer apply to the whole symbol.
vec3 ground_symbol(vec3 base, vec2 p, vec3 ink, int symbol, float aa, float t){
 vec2 a=abs(p);
 float pulse=seal_glint ? .5+.5*sin(4.*t) : .5;
 float dist=a.x+a.y-.063;
 if(symbol==2){
  dist=min(a.x+.39*a.y,.39*a.x+a.y)-.091;
 }else if(symbol>=3 && symbol<=6){
  vec2 dir=symbol==3 ? vec2(1.,0.) : (symbol==4 ? vec2(0.,1.) : (symbol==5 ? vec2(-1.,0.) : vec2(0.,-1.)));
  float along=dot(dir,p)-.032*pulse-(symbol==6 ? .18 : .045);
  float side=abs(dot(dir.yx,p));
  // The source model covers the middle of the tile behind it. Leave
  // the centre free and put the upward chevrons on its two shoulders.
  if(symbol==6) side=abs(side-.317)*1.84;
  float chevron=along+.78*side-.06;
  dist=max(side-.182,abs(abs(chevron)-.088)-.041);
 }else if(symbol==7){
  dist=max(max(a.x,a.y)-.14,abs(a.x-a.y)-.043);
 }else if(symbol==8){
  dist=max(.11-p.y,abs(length(p)-.27)-.021);
 }
 float halo=1.-smoothstep(.018,.125,dist);
 vec3 col=mix(base,ink,(.25+.12*pulse)*halo);
 if(symbol>=3 && symbol<=6) col=mix(col,ink,.20*(1.-smoothstep(.33,.48,max(a.x,a.y))));
 col=mix(col,vec3(.012,.039,.058),.86*(1.-smoothstep(.012,.023+aa,dist)));
 return mix(col,mix(ink,vec3(1.,.995,.83),.18*pulse),1.-smoothstep(-aa*.45,aa*.62,dist));
}

// Continuous perimeter coordinate, including each turn around a square corner.
vec3 ready_frame(vec3 col,vec2 local,vec2 tile,float inset,float aa,float t){
 vec2 p=local-.5;
 p/=max(.001,max(abs(p.x),abs(p.y)));
 float edge=abs(p.x)>abs(p.y) ? (p.x>0. ? 3.+p.y : 7.-p.y) : (p.y>0. ? 5.-p.x : 1.+p.x);
 float phase=6.2831853*(edge*.125+dot(tile,vec2(.17,.31)))-2.16*t;
 float flow=seal_glint ? .5+.5*cos(phase) : .48;
 float crest=seal_glint ? smoothstep(.72,1.,cos(phase*2.+.42*sin(phase))) : .0;
 float ripple=seal_glint ? .004*sin(phase*3.+t*1.2) : .0;
 float band=abs(inset-.054-ripple);
 float core=1.-smoothstep(.009,.016+aa,band);
 float halo=1.-smoothstep(.01,.127,band);
 vec3 mint=mix(vec3(.08,.85,.45),vec3(.42,1.,.59),flow);
 col=mix(col,vec3(.018,.22,.14),.66*(1.-smoothstep(.022,.052,band)));
 col=mix(col,mint,halo*(.30+.18*flow+.14*crest));
 col=mix(col,mix(mint,vec3(.91,1.,.81),crest*.92),core);
 float seam=abs(inset-.068-ripple);
 return mix(col,vec3(.87,1.,.81),(.21+.64*crest)*(1.-smoothstep(.002,.006+aa,seam)));
}

vec3 impact_wave(vec2 p, vec3 hue, float grain, float aa){
 bool landing=dot(shock.xy,shock.xy)<.5;
 float strength=shock.z;
 float u=age*shock.w/(landing ? .65+.11*strength : .42+.16*strength);
 float travel=1.-pow(max(0.,1.-u),landing ? 2.1+1.44*strength : 2.65);
 float radius=(landing ? .78+.33*strength : .73+.38*strength)*travel;
 p-=shock.xy*(.10+.095*strength)*travel;
 float r=length(p);
 vec2 n=p/max(.001,r);
 float forward=dot(n,shock.xy);
 float streak=.5+.5*sin(dot(n,vec2(9.7,6.4))+2.9*sin(n.y*6.-1.5*u)+u);
 float offset=(grain-.5)*.036+(streak-.5)*.038*travel;
 if(landing){
  // The low footfall rolls out in one wave. Foundation edges push a
  // broader, slightly squared front, followed by a broken inner wave.
  float heavy=strength;
  float span=mix(r,max(abs(p.x),abs(p.y)),.42*heavy);
  float gap=span-radius+offset;
  float line=1.-smoothstep(.004,.015+aa+.012*heavy,abs(gap));
  float after=gap+.22*travel+.03*streak;
  float echo=(1.-smoothstep(.006,.018+aa,abs(after)))*smoothstep(.09,.28,u);
  float light=smoothstep(.0,.7,streak+grain*.35-u*.36);
  float fade=(1.-smoothstep(.14,1.,u))*(.66+.34*heavy);
  vec3 dust=mix(vec3(1.,.83,.53),vec3(1.,.56,.18),heavy);
  return fade*(dust*(exp(-13.*abs(gap))*.27+heavy*echo*(1.-light)*.77)
               +vec3(1.,.88,.63)*line*(.17+.69*light));
 }
 float band=r-radius+offset;
 float crest=1.-smoothstep(.004,.016+aa,abs(band));
 float bloom=exp(-16.*abs(band));
 float wake=band+.145*travel+.035*streak;
 float echo=(1.-smoothstep(.002,.011+aa,abs(wake)))*smoothstep(.07,.33,u);
 float power=(.55+.45*strength)*(1.-smoothstep(.12,1.,u));
 float light=smoothstep(.06,.68,streak+.34*forward-.31*u);
 vec3 rim=mix(hue,vec3(1.,.98,.82),.53);
 return power*(hue*(bloom*(.16+.27*light)+.35*echo*(1.-streak))
             +rim*crest*(.13+.73*light)*(.81+.28*forward));
}

void fragment(){
 NORMAL = visible_normal(NORMAL, VIEW);
 float t=wind;
 vec2 edges=abs(coords)-bounds;
 float outside=max(edges.x,edges.y);
 float pulse=.85+.1*sin(t*2.1);
 float flash=exp(-4.*age);
 vec3 bounce=biome==0?vec3(.33,.48,.12):(biome==1?vec3(.47,.63,.76):(biome==2?vec3(.68,.32,.12):vec3(.31,.19,.48)));
 float broad=rock(coords*1.42);
 float mineral=rock(coords*8.+broad*2.);
 float vein=rock(coords*vec2(1.48,3.73)+mineral*.27);
 float light=clamp((mat3(INV_VIEW_MATRIX)*NORMAL).y,0.,1.);
 vec3 col=COLOR.rgb*(.94+.24*light+.092*(mineral-.5)+.11*(broad-.5));
 float granules=rock(coords*39.);
 float shard=rock(floor(coords*19.+mineral*.9)*.4);
 col*=.935+.055*granules+.084*shard;
 float chip=1.-smoothstep(.008,.029,abs(vein-.51));
 col*=1.-chip*.12*smoothstep(.43,.71,mineral);
 col+=vec3(.14,.14,.13)*chip*.39*smoothstep(.62,.7,broad);
 float edge=smoothstep(-1.92,.0,outside);
 float pattern=rock(coords*.85+vec2(t*.078,.18*t));
 if(biome==0){
  vec2 slab=coords/step_size+.5;
  vec2 uv=fract(slab)*.677+.22*vec2(rand2(floor(slab)),rand2(floor(slab)+.314));
  vec3 limestone=pigment(uv,vec2(1.,0.));
  vec3 lichens=pigment(coords*.37,vec2(0.,1.));
  float moss=smoothstep(.703,.843,.177*broad+.207*mineral+.144*vein+.41*edge+.071*granules+.13*shard);
  vec3 tile_color=COLOR.rgb*vec3(1.015,1.,.988);
  col=tile_color*(.657+.38*limestone.g+.075*light+.033*(mineral-.5));
  col=mix(col,lichens*vec3(1.13,1.17,1.02),moss*.69);
  float leaf_shade=canopy(coords,t);
  leaf_shade=mix(leaf_shade,canopy(coords*1.76+vec2(.42,.79),t*1.21),.21);
  float sun=sunlight(vec3(coords.x,elevation,coords.y));
  float vignette=smoothstep(1.28,5.4,length(coords*vec2(1.12,.86)));
  float shade=clamp(.32*(1.-sun)+leaf_shade*(.146+.69*vignette)+.07*edge,0.,1.);
  col*=mix(vec3(1.038,1.029,.994),vec3(.664,.767,.869),shade);
  float patches=smoothstep(.45,.699,.6*pattern+.4*rock(coords*1.15+vec2(t*.03,0.)));
  col+=vec3(.144,.103,.047)*vignette*patches*(1.-leaf_shade);
  float aperture = smoothstep(.56,.75,pattern+.168*mineral-.19*canopy(coords*.863+vec2(.61,.81),t));
  col+=vec3(.082,.069,.041)*aperture*(.33+.67*vignette)*(.42+.58*sun);
  col+=vec3(.019,.016,.011)*(1.-.87*edge);
  col*=1.-.035*vignette;
 }else{
  // Paint a finish inside the original tile. Occupancy, team colours,
  // chapter roads, choice strokes and the frost effect all layer above it.
  vec2 slab=coords/step_size+.5;
  vec2 local0=fract(slab)-.5;
  vec2 t0=vec2(rand2(floor(slab)),rand2(floor(slab)+.319));
  vec2 st=.689*local0+.67*t0;
  vec3 wear=pigment(st,vec2(1.,0.));
  float vignette=smoothstep(1.6,5.9,length(coords));
  float occlusion=1.-exposure_at(vec3(coords.x,elevation,coords.y));
  col=COLOR.rgb*(.75+.36*wear.g+.084*light+.035*(mineral-.5));
  if(biome==1) {
   vec3 ice=province_paint(st*.7,vec2(0.));
   col=mix(col,ice,.205);
   float dust=smoothstep(.81,.94,edge*.51+mineral*.32+vein*.29+shard*.137+granules*.131);
   col=mix(col,vec3(.881,.947,.995),dust*.716);
   col+=vec3(.083,.112,.154)*pow(pattern,5.);
  }else if(biome==2){
   vec3 glass=province_paint(st*.89,vec2(1.));
   col=col*(.847+glass.r*.42)+vec3(.039,.004,.017);
   col+=vec3(.192,.041,.012)*edge*pattern;
   col+=vec3(.096,.059,.099)*smoothstep(.482,.537,vein)*vignette;
  }else if(biome==3){
   vec3 wood=pigment((vec2(local0.y,local0.x)+t0)*vec2(1.42,.561),vec2(1.));
   col*=.787+.449*wood.g;
   col+=vec3(.053,.076,.126)*pattern;
   col*=1.-.063*(1.-smoothstep(.008,.024,abs(abs(local0.y)-.167)));
  }else if(biome==4){
   float curb=step(.86,edge);
   float stripe=1.-smoothstep(.008,.022,abs(outside+.296));
   col=mix(col,col*vec3(.727,.798,.974),curb*.76);
   col+=vec3(.113,.089,.043)*(pattern+.32*stripe);
   col*=1.-.105*canopy(coords*.85+vec2(.61,.91),t)*vignette;
   col*=1.-.078*smoothstep(.64,.81,vein+.13*broad)*vignette;
  }else if(biome==5){
   vec2 rivet=abs(local0)-.394;
   vec3 copper=province_paint(st,vec2(1.,0.));
   col*=.776+.524*copper.g;
   col+=vec3(.074,.069,.058)*pow(max(.0,vein),3.);
   col*=1.-.31*(1.-smoothstep(.019,.04,length(rivet)));
   col+=vec3(.377,.258,.147)*(1.-smoothstep(.013,.029,length(rivet+vec2(.004))));
  }else if(biome==6){
   vec3 wood=pigment((vec2(local0.y,local0.x)+t0)*vec2(2.71,.697),vec2(1.));
   col*=vec3(.691)+wood*vec3(.441,.55,.74);
   col*=1.-.104*(1.-smoothstep(.009,.022,abs(abs(local0.y)-.17)));
   col+=vec3(.096,.044,.006)*edge*mineral;
  }else{
   // The courtyard is paved with smoke-grey, hand dressed stone. Keep
   // the moonlight and soft pine shadows away from tactical marks.
   float shimmer=.5+.5*sin(coords.y*3.32+coords.x*.78+t*.23+pattern);
   float dappling=canopy(coords*.91+vec2(.487,.231),t*.47);
   col*=vec3(.877,.939,.987)*(.973+.086*wear.g);
   col+=vec3(.072,.102,.136)*(.32+.67*pattern);
   col+=vec3(.113,.143,.169)*exp(-abs(coords.x+.83+coords.y*.32)*.71)*(.54+.23*shimmer);
   col*=1.-dappling*.286*vignette;
   col=mix(col,vec3(.215,.397,.429),.336*edge);
  }
  col*=mix(vec3(1.025,1.017,1.),vec3(.716,.789,.9),occlusion*.739+.105*vignette);
 }
 // The old road and mountain wind lie under every tactical mark.
 // Geometry and legal cells are identical to the local arena.
 if(chapter>0 && outside<=0. && elevation>-.042){
  vec2 route=coords/step_size;
  if(chapter==1 || chapter==3){
   float lane=1.-smoothstep(.406,.465,abs(route.y));
   float seam=fract(route.x*4.);
   float plank=rand2(vec2(floor(route.x*4.),3.));
   float oak=rock(coords*vec2(57.,2.2));
   vec3 timber=mix(vec3(.26,.122,.062),vec3(.84,.58,.29),.56*plank+.44*oak);
   timber*=.67+.33*smoothstep(0.,.076,min(seam,1.-seam));
   vec2 pin=vec2((seam-.5)*.25,abs(route.y)-.319);
   timber=mix(timber,vec3(.96,.74,.29),1.-smoothstep(.017,.036,length(pin)));
   col=mix(col,timber,.75*lane);
   if(chapter==1)col=mix(col,vec3(.69,.82,.93),.37*edge*mineral);
  }else if(chapter==5){
   float gust=sin(route.y*26.+sin(route.x*1.46)*.66+5.*broad);
   float drift=rock(vec2(coords.x*1.7+t*2.2,coords.y*4.));
   float stream=pow(max(gust,0.),9.)*smoothstep(.33,.81,drift);
   col=mix(col,vec3(.77,.9,.995),.05+.19*edge*vein+.35*stream);
  }else if(chapter==8){
   float wake=sin(9.*route.x+17.*route.y+pattern*3.+t*1.6);
   col+=vec3(.07,.19,.21)*pow(max(wake,0.),8.)*edge;
  }
 }
 // Inset the ivory glyph from the same shield as the cards. Sample just
 // the centre tile in local tile units, before shadows, actions and events.
 vec2 crest_p=coords/step_size;
 if(max(abs(crest_p.x),abs(crest_p.y))<.43 && elevation>-.01){
  vec2 p=crest_p*78.;
  vec2 uv=(vec2(40.+80.*float(home_race),43.)+p)/vec2(640.,96.);
  float mark=crest_ink(uv);
  float left=crest_ink(uv-vec2(1.16,.98)/vec2(640.,96.));
  float right=crest_ink(uv+vec2(1.16,.98)/vec2(640.,96.));
  float cut=1.-smoothstep(26.85,27.95,abs(p.x)+max(p.y-14.,0.)*.64);
  cut*=1.-smoothstep(27.95,29.,abs(p.y));
  // Preserve the grain under darkened bronze, frost silver or warm gilding.
  vec3 metal=vec3(.96,.74,.34);
  if(biome==0)metal=vec3(.47,.52,.18);
  if(biome==1 || biome==7)metal=vec3(.39,.68,.78);
  if(biome==3)metal=vec3(.81,.82,.96);
  if(biome==4)metal=vec3(.66,.41,.15);
  vec3 fill=mix(col*.73,metal,.53);
  if(biome==2 || biome==3 || biome==5 || biome==6)fill=mix(col*1.11,metal,.53);
  col=mix(col,fill,mark*cut*.85);
  col*=1.+cut*(left-right)*.187;
 }
 col*=realm_light(biome,coords,t);
 col*=1.-(biome==0?.027:.062)*edge*edge;
 if (cast_enabled){
  float cover=cast_at(vec3(coords.x,elevation,coords.y));
  col*=mix(vec3(1.),shadow_tint.rgb,cover);
 }
 vec2 q=coords/step_size+4.5;
 vec2 tile=floor(q);
 vec2 local=fract(q);
 float grain=rand2(floor(coords*24.));
 float stone=rand2(tile);
 float edge_fade=smoothstep(-.57,-.04,outside);
 float edge_width=max(.006, fwidth(q.x)*.6 + fwidth(q.y)*.28);
 vec2 d=min(local,1.-local);
 float bar=min(d.x,d.y);
 float line=1.-smoothstep(.002,edge_width+.014,bar);
 float lip=(1.-smoothstep(.014,.031,bar));
 float chamfer=(1.-smoothstep(.045,.061,d.x+d.y));
 float faceSign=(local.y<.5 && d.y<d.x || local.x<.5 && d.x<=d.y)?1.:-1.;
 col*=1.+faceSign*(lip*.116+chamfer*.095)-line*.09;
 float bevel=smoothstep(.012,.022,bar)*(1.-smoothstep(.022,.036,bar));
 float facing=(local.x<.5 && d.x<d.y || local.y>.5 && d.y<=d.x)?1.:-1.;
 float vertex_mark=1.-smoothstep(.019,.045,length(d));
 if (elevation>-.042 && grid_alpha>=0. && abs(coords.x)<bounds.x && abs(coords.y)<bounds.y) {
  float a=grid_alpha+.11*focus;
  if (biome==0) {
   col=mix(col,bounce,.027);
  } else {
   col=mix(col,bounce,.028+edge_fade*(.046+.016*grain));
  }
  col*=.97+stone*.04+grain*.017;
  col+=vec3(.31,.28,.19)*bevel*facing*a*.44;
  bool blocked=texture(rocks,(tile+.5)/9.).r>.5;
  if (blocked){
   // Match the cell-relative centre of the upright obstacle. Let the
   // projected silhouette carry the long shadow instead of a second oval.
   vec2 foot=local-vec2(.5,.635);
   float spread=(biome==3 || biome==7)?.283:.335;
   float contact=1.-smoothstep(.074,spread,length(foot*vec2(.95,1.13)));
   col*=mix(vec3(1.),shadow_tint.rgb*.87,contact);
  }
  col*=1.-(0.028+0.028*focus)*mod(tile.x+tile.y,2.);
  col=mix(col,biome==3?vec3(.83,.81,1.):vec3(.095,.112,.085),line*a*(1.-.46*edge_fade));
  col=mix(col,vec3(.98,.96,.606),vertex_mark*(.24+focus*.32));
  float ice=texture(frost_mask,(tile+.5)/9.).r;
  if(ice>.1) col=frost(col,local-.5,ice,grain,t);
  if(animated && age<1.22 && (element==15 || element==24 || element==16 || element==59)){
   col=fracture(col,(coords-impact)/step_size,age,element==16,element==24);
  }
  vec4 flags=texture(mask,(tile+.5)/9.);
  if(flags.a>.99) {
   if(bar<.19) col=ready_frame(col,local,tile,bar,clamp(edge_width,.006,.025),t);
   if(flags.r>.95) col=mix(col,flags.rgb,1.-smoothstep(.007,.023,bar));
  } else if(show_walk && flags.a>.005 && flags.b>.95 && flags.r<.15) {
   // Only legal movement destinations get the blue fill.
   col=mix(col,flags.rgb,.19);
  } else if(show_walk && flags.a>.005 && flags.r>.95 && flags.g>.56 && flags.g<.76) {
   // A single outline surrounds the range. Tint only playable cells.
   col=mix(col,flags.rgb,.32+.045*pulse);
  } else if(flags.a>.005) {
   float rim=1.-smoothstep(.009,.029,bar);
   float corners=(1.-smoothstep(.095,.205,max(d.x,d.y)))*rim;
   col=mix(col,flags.rgb,flags.a*(.49+.19*pulse)*(.82+.18*smoothstep(.0,.28,bar)));
   col=mix(col,mix(flags.rgb,vec3(1.),.26),rim*.79+corners*.21);
   col+=vec3(.47,.38,.19)*corners;
   col+=flags.rgb*.09*(1.-smoothstep(.02,.15,bar));
  }
  // Keep the blue movement cue subtle and light only the shared perimeter.
  if(show_walk){
   vec2 uv = (tile+1.5)/11.;
   if(texture(walk_mask,uv).r>.5){
    if(bar<.20){
     float inset=walk_edge(uv,local,d);
     float aa=clamp(edge_width,.006,.025);
     float band=abs(inset-.038);
     float phase=seal_glint ? .5+.5*sin(t*2.4-dot(q,vec2(.94,.65))) : .55;
     float core=1.-smoothstep(.010,.015+aa,band);
     float halo=1.-smoothstep(.008,.15,band);
     vec3 gold=vec3(1.,.69,.085);
     col=mix(col,vec3(.25,.10,.015),.54*(1.-smoothstep(.027,.066,band)));
     col=mix(col,gold,halo*(.52+.16*phase));
     col=mix(col,mix(vec3(1.,.84,.20),vec3(1.,.99,.78),phase),core);
    }
   }
  }
  // Render the full seal on the ground so figures occlude the far rim.
  // Alpha below .5 encodes radius. The upper half is landing pulse time.
  vec4 seal=texture(targets,(tile+.5)/9.);
  if(seal.a>.001 && seal.a<.1){
   col=ground_symbol(col,local-.5,seal.rgb,int(round(seal.a*255.)),clamp(edge_width,.008,.028),t);
  }else if(seal.a>.1){
   vec2 p=local-.5;
   float dist=length(p);
   float aa=clamp(edge_width,.006,.024);
   float landing=max(0.,seal.a*2.-1.);
   float radius=seal.a>.49 ? .44-.30*pow(1.-landing,3.) : seal.a;
   float band=abs(dist-radius);
   float axis=min(abs(p.x),abs(p.y));
   float phase=seal_glint ? t*1.85 : .65;
   float sweep=smoothstep(.80,1.,abs(dot(p/max(.001,dist),vec2(cos(phase),sin(phase)))));
   float rim=1.-smoothstep(.009,.012+aa,band);
   float inner=1.-smoothstep(.002,.003+aa,abs(dist-radius+.052));
   float stud=axis*1.55+abs(max(abs(p.x),abs(p.y))-radius);
   vec3 light=vec3(1.,.99,.88);
   vec3 glow=mix(col,seal.rgb,(.35+.23*sweep)*(1.-smoothstep(.0,.084,band)));
   glow=mix(glow,seal.rgb,inner*.78*smoothstep(.01,.11,axis));
   glow=mix(glow,mix(seal.rgb,light,.10+.88*sweep),rim);
   glow=mix(glow,seal.rgb,1.-smoothstep(.053,.053+aa,stud));
   glow=mix(glow,light,1.-smoothstep(.023+.016*sweep,.024+.016*sweep+aa,stud));
   col=mix(col,glow,1.-smoothstep(.2,1.,landing));
  }
 }
 if (elevation>-.042 && grid_alpha>=0. && abs(coords.x)<bounds.x+.07 && abs(coords.y)<bounds.y+.07) {
  float penumbra=exp(-4.4*abs(max(abs(coords.x)-bounds.x,abs(coords.y)-bounds.y)));
  col*=1.-0.11*penumbra;
 }
 vec3 hue=(element==16 || element==77 || element==22)?vec3(.18,.8,1.):vec3(1.,.67,.28);
 if(elevation>-.042){
  if(shock.w>0.){
   vec2 dp=(coords-impact)/step_size;
   if(animated && age*shock.w<.76 && dot(dp,dp)<2.25){
    col+=impact_wave(dp,hue,mineral,edge_width);
   }
  }else{
   col+=hue*exp(-18.*abs(distance(impact,coords)-age*3.15))*flash*.78;
  }
 }
 // Keep tactical paint readable even when the arena sun changes colour.
 ALBEDO=col*.52;
 METALLIC=STONE.x;
 ROUGHNESS=STONE.y;
 SPECULAR=.09;
 EMISSION=col*.66;
}
