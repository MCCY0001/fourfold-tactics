shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D meadow : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mask : filter_nearest;
uniform float blue_turn=1.0;
uniform float alert=0.;
uniform vec2 impact=vec2(-1.);
uniform float age=5.;
uniform float focus=0.;
uniform float grid_alpha=0.32;
uniform vec2 bounds=vec2(4.5);
uniform sampler2D rocks : filter_nearest;
uniform int biome=0;
uniform vec2 step_size=vec2(1.);
uniform bool animated=true;
uniform float wind=0.;
varying vec2 coords;
varying float elevation;

void vertex(){
 vec3 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 coords=world_pos.xz;
 elevation=world_pos.y;
}
float glow(vec2 p,vec2 c,float r) {
 vec2 d=(p-c)*vec2(1.778,1.)/r;
 return exp(-dot(d,d));
}
float rand2(vec2 p){
 return fract(sin(dot(p,vec2(47.31,139.215)))*37783.5);
}
void fragment(){
 vec2 uv=UV;
 float t=wind;
 // Use the anchored landscape UVs on the high terrace and lower riverbank.
 vec2 sampler_uv=1.0-abs(1.0-abs(uv));
 vec2 edges=abs(coords)-bounds;
 float outside=max(edges.x,edges.y);
 float depth_haze=smoothstep(.32,2.6,outside);
 float fringe=smoothstep(-.02,.15,max(abs(uv.x-.5),abs(uv.y-.5))-.5);
 vec3 col=texture(meadow,sampler_uv,depth_haze*1.25+fringe*4.).rgb;
 // Keep the distant landscape subordinate to the carved miniature.
 col*=1.-depth_haze*.26;
 vec3 bounce=biome==0?vec3(.12,.20,.045):(biome==1?vec3(.32,.52,.70):(biome==2?vec3(.49,.20,.06):vec3(.21,.095,.37)));
 col=mix(col,bounce,depth_haze*.19);
 col*=1.-.38*smoothstep(-.12,.24,outside)*(1.-smoothstep(.37,1.65,outside));
 vec2 v=vec2(uv.x,uv.y);
 // Animated specular trails, falling foam and light on the water.
 float pulse=.85+.1*sin(t*2.1);
 float flash=exp(-4.*age);
 if(animated){
  float margin=smoothstep(.135,.52,length((uv-vec2(.50,.37))*vec2(1.34,1.2)));
  float rim=smoothstep(.225,.401,abs(v.x-.5));
  float shore=smoothstep(.04,.21,col.b-col.r)*smoothstep(.0,.16,col.g-col.r)*max(rim,smoothstep(.77,.94,v.y));
  vec2 st=floor(v*vec2(580.,335.));
  float wave=sin(st.x*.41+st.y*2.11+t*3.8+sin(st.y*.18+t)*4.);
  float flow=sin(st.y*.58-t*12.+sin(st.x*.9)*2.);
  float streak=sin(uv.x*15.+uv.y*6.-t*.64+sin(v.y*18.+t*.42));
  float gust=sin(uv.y*74.+uv.x*9.+sin(uv.x*17.-t)*2.+t*.84);
  if(biome==0){
   col+=vec3(.31,.68,.78)*shore*(.18*smoothstep(.8,1.,wave)+.19*flow);
   float shafts=uv.x*1.778-uv.y*.82+.021*sin(.55*t);
   float leaves=sin(shafts*17.+.3*sin(t*.64))+sin(shafts*33.+t*.5)+cos(uv.y*29.+t*.38+sin(uv.x*49.));
   col*=1.-.125*margin-.094*smoothstep(-1.,2.,leaves);
   col+=vec3(1.,.81,.36)*(.14+.055*sin(shafts*108.+t*.3))*(1.-smoothstep(.01,.68,abs(shafts)))*smoothstep(.0,1.1,1.-uv.y)*smoothstep(-.6,1.6,leaves);
  }else if(biome==1){
   float drift=smoothstep(.26,.9,streak+.17*gust);
   col=mix(col,vec3(.87,.96,1.),(.04+margin*.25)*drift);
   col+=shore*vec3(.09,.09,.1)*wave;
   col+=vec3(.1,.16,.23)*pow(max(0.,sin(v.x*91.+v.y*42.+t*.8)),32.)*smoothstep(.73,.98,col.b)*.6;
  }else if(biome==2){
   float gusts=sin(uv.x*5.5-t*1.55+sin(uv.y*5.1+t*.7));
   float dust=smoothstep(.15,1.35,gusts*.75+.4*gust+.44*streak);
   col=mix(col,vec3(1.,.83,.58),(.16+margin*.36)*dust);
   col*=1.-.1*margin*(.5+.5*streak);
  }else{
   float stars=pow(max(0.,cos(uv.x*15.+sin(uv.y*15.+t)*.55+t*.52)),5.);
   col+=vec3(.025,.14,.23)*margin*stars;
   col+=vec3(.078,.033,.16)*smoothstep(.15,.4,col.b-col.r)*(.65+.35*streak);
   col+=vec3(.19,.09,.26)*pow(max(0.,sin(length((uv-vec2(.5,.35))*vec2(1.65,1.))*42.-t*1.25)),11.)*.29;
  }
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
 float line=1.-smoothstep(.003,edge_width+.012,bar);
 float bevel=smoothstep(.012,.022,bar)*(1.-smoothstep(.022,.036,bar));
 float facing=(local.x<.5 && d.x<d.y || local.y>.5 && d.y<=d.x)?1.:-1.;
 float vertex_mark=1.-smoothstep(.019,.045,length(d));
 if (abs(elevation)<.001 && grid_alpha>=0. && abs(coords.x)<bounds.x && abs(coords.y)<bounds.y) {
  float a=grid_alpha+.11*focus;
  col=mix(col,bounce,.1+edge_fade*(.05+.07*grain));
  col*=.97+stone*.04+grain*.017;
  col+=vec3(.31,.28,.19)*bevel*facing*a*.44;
  bool boulder=texture(rocks,(tile+.5)/9.).r>.5;
  if (boulder){
   vec2 delta=local-vec2(.57,.59);
   col*=1.-.56*(1.-smoothstep(.23,.52,length(delta)));
  }
  col*=1.-(0.028+0.028*focus)*mod(tile.x+tile.y,2.);
  col=mix(col,biome==3?vec3(.83,.81,1.):vec3(.095,.112,.085),line*a*(1.-.46*edge_fade));
  col=mix(col,vec3(.98,.96,.606),vertex_mark*(.24+focus*.32));
  vec4 flags=texture(mask,(tile+.5)/9.);
  if(flags.a>.005) {
   float rim=1.-smoothstep(.009,.029,bar);
   float corners=(1.-smoothstep(.095,.205,max(d.x,d.y)))*rim;
   col=mix(col,flags.rgb,flags.a*(.49+.19*pulse)*(.82+.18*smoothstep(.0,.28,bar)));
   col=mix(col,mix(flags.rgb,vec3(1.),.26),rim*.79+corners*.21);
   col+=vec3(.47,.38,.19)*corners;
   col+=flags.rgb*.09*(1.-smoothstep(.02,.15,bar));
  }
 }
 if (abs(elevation)<.001 && grid_alpha>=0. && abs(coords.x)<bounds.x+.07 && abs(coords.y)<bounds.y+.07) {
  float penumbra=exp(-4.4*abs(max(abs(coords.x)-bounds.x,abs(coords.y)-bounds.y)));
  col*=1.-0.11*penumbra;
 }
 float r=distance(impact,coords);
 if(abs(elevation)<.001) col+=vec3(1.,.67,.28)*exp(-18.*abs(r-age*3.15))*flash*.78;
 ALBEDO=mix(col,vec3(.025,.035,.067),fringe*.68);
}
