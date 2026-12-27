shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float wind = 0.;
// Orthographic depth of the immutable world, baked along the sun ray.
// This texture is local to the landscape, never to a hidden unit.
// All realms use the same 26-unit sun field, including the grove's
// interactive bell and dial. The forest's water reflection is separate.
uniform vec3 sun_axis = vec3(-.52,.82,.28);
uniform sampler2D sky_depth : filter_nearest, repeat_disable;
float visibility(vec3 position) {
    vec2 uv = (position.xz - position.y * sun_axis.xz / sun_axis.y + vec2(13.,18.))/26.;
    if (any(lessThan(uv,vec2(.002))) || any(greaterThan(uv,vec2(.998)))) return 1.;
    float shade=0.;
    for(int i=0;i<4;i++){
        vec2 d=vec2(float(i%2),float(i/2))-.5;
        float roof=texture(sky_depth,uv+d/1024.).r;
        shade+=smoothstep(.034,.14,roof-position.y);
    }
    return 1.-.25*shade;
}
uniform int biome = 0;
uniform float depth = 4.5;
varying vec3 pos;
varying vec3 n;
varying flat float substrate;
void vertex() {
    pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
    substrate = round(UV.x);
    if (substrate == 11.) { VERTEX.y += .36*sin(wind*1.1+pos.x); }
    if (substrate == 12.) {
        VERTEX.x += 1.94*sin(wind*.26 + pos.z*.28);
        VERTEX.y += .069*sin(wind*1.61+pos.z);
    }
    if (substrate == 13.) {
        VERTEX.x += .57*sin(wind*.77+pos.y*.7);
        VERTEX.y += .36*sin(wind*1.3+pos.x*.47);
    }
    if (substrate == 14.) { VERTEX.z += .23*sin(wind*1.4+pos.z*.76); }
    if (substrate == 15.) { VERTEX.x += .47*(1.74-pos.y)*sin(wind*1.51); }
    if (substrate == 16.) {
        float a=sign(pos.x)*wind*.68;
        vec2 hub=vec2(sign(pos.x)*6.16,.53);
        VERTEX.xy=hub+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(pos.xy-hub);
    }
    if (substrate == 9.) { VERTEX.z += .83+.83*sin(wind*.52); }
    if (substrate == 10.) { VERTEX.y += .82*sin(wind*.92); }
    if (substrate == 7.) {
        VERTEX.z += .105*sin(pos.x*4.4 + wind*4.);
        VERTEX.y += .055*sin(pos.x*5.8 + wind*4.);
    }
    if (substrate == 2. || substrate == 6.) {
        float sway = sin(pos.x * 1.5 + wind * 1.68 + pos.z) + .39*sin(wind*3.1+pos.z*4.);
        VERTEX.x += .022*sway;
        VERTEX.z += .013*cos(wind*1.3+pos.y*3.);
    }
}
float hash(vec2 a){ return fract(sin(dot(a,vec2(74.17,35.49)))*41123.6); }
float noise(vec2 a){
    vec2 p=floor(a), f=fract(a);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(p),hash(p+vec2(1.,0.)),f.x),mix(hash(p+vec2(0.,1.)),hash(p+1.),f.x),f.y);
}
void fragment(){
    float t=wind;
    vec2 uv=pos.xz;
    vec3 light=normalize(sun_axis);
    float grain=noise(uv*15.+pos.y*7.);
    float dist=max(abs(pos.x)-4.5,abs(pos.z)-depth);
    float fog=smoothstep(1.7,8.,dist);
    vec3 col=COLOR.rgb;
    float key=clamp(.39+.68*dot(n,light),0.,1.);
    vec3 ambient=mix(vec3(.48,.52,.66),vec3(1.13,1.06,.98),key);
    if (substrate==1.) {
        float eddy=noise(uv*vec2(1.6,2.9)+vec2(t*.22,t*-.49));
        float wave=noise(uv*vec2(3.2,15.)+vec2(eddy*1.7,t*.89));
        float line=sin(uv.y*23.+eddy*10.+t*2.);
        float caustic=smoothstep(.78,.97,line)*smoothstep(.44,.76,wave);
        col*=.69+.42*eddy+.2*wave;
        col+=mix(vec3(.32,.76,.83),vec3(.96,.65,.31),float(biome==2))*(caustic*.58+pow(wave,9.)*.52);
        col*=1.-.47*(1.-smoothstep(.5,1.61,dist));
    }else if(substrate==5.){
        float thread=noise(pos.xz*17.+vec2(pos.y*2.2+t*5.9));
        float white=noise(vec2(pos.x*33.+pos.z*17.,pos.y*2.+t*4.3));
        col=mix(col,vec3(.86,.98,1.),.45*thread+.43*white);
    }else if(substrate==4.){
        col*=.86+.14*sin(t*6.+pos.x*16.+pos.z*18.);
    }else{
        col*=ambient*(.95+grain*.107);
        col*=mix(.68,1.,smoothstep(-1.3,.2,pos.y));
        col+=vec3(.98,.81,.54)*.17*pow(max(0.,dot(n,normalize(vec3(-.4,.74,-.58)))),10.);
        if(substrate==2. || substrate==6.){
            col*=1.14+.17*noise(uv*3.+vec2(.64*t,pos.y));
        }else if(substrate==3.){
            float flash=pow(max(0.,sin(pos.y*7.+pos.z*3.+t*2.)),6.);
            col=COLOR.rgb*(.86+.39*key)+vec3(.36,.59,.71)*flash*.51;
        }
    }
    vec3 haze=biome==0?vec3(.19,.30,.22):biome==1?vec3(.52,.69,.84):biome==2?vec3(.74,.38,.22):vec3(.18,.16,.41);
    float edge=smoothstep(.3,5.,dist);
    if(substrate==1.){
        float rim=smoothstep(.67,1.1,dist)*(1.-smoothstep(1.4,2.8,dist));
        col*=.81+.19*rim;
    }
    vec3 mist = biome == 0 ? vec3(.48,.79,.74) : biome==1 ? vec3(.62,.84,.99) : biome==2 ? vec3(1.,.75,.42) : vec3(.34,.31,.78);
    if(biome==2) {
        haze=vec3(.52,.16,.19); mist=vec3(.78,.28,.16);
        if(substrate==1.) col=mix(vec3(.28,.045,.055),vec3(1.,.59,.07),smoothstep(.2,.82,grain*.28+noise(uv*2.8+t*.21)));
    }
    if(biome==4){ haze=vec3(.4,.51,.66);mist=vec3(.73,.8,.95); }
    if(biome==5){ haze=vec3(.41,.25,.16);mist=vec3(.81,.54,.32); }
    if(biome==6){ haze=vec3(.57,.31,.17);mist=vec3(.88,.63,.43); }
    if(biome==7){ haze=vec3(.43,.27,.54);mist=vec3(.81,.52,.7); }
    if(substrate==0. && pos.y<-.3){
        col *= 1.-.31*smoothstep(.0,1.2,-pos.y);
    }
    if(substrate!=8. && substrate!=3. && substrate!=5.){
        float sun=visibility(pos+n*.021);
        col*=mix(vec3(.65,.72,.83),vec3(1.),sun);
        if(substrate==1.){
            float glitter=pow(max(0.,sin(uv.y*26.+t*2.+grain*3.)),8.);
            col+=vec3(1.,.8,.49)*sun*glitter*.21*noise(uv*3.+t*.3);
        }
        if(biome==2 || biome==5){
            float hearth=1.-smoothstep(.05,1.8,pos.y+.53);
            col+=vec3(.36,.086,.014)*hearth*(.77+.23*sin(pos.z*3.+wind*3.));
        }
        if(biome==7 || biome==3){
            float lantern = 1.-smoothstep(.0,2.2,abs(abs(pos.x)-6.38));
            col+=lantern*(biome==3?vec3(.03,.23,.24):vec3(.35,.08,.072))*(.18+.51*grain)*exp(-abs(pos.y+.27));
        }
    }
    float north=smoothstep(depth+.82,depth+12.,-pos.z);
    col=mix(col,haze,.19*fog);
    col=mix(col,mist, (biome==3 ? .23 : .50)*north);
    if(biome==3 && substrate==1.){
        float lane=exp(-pow(abs(pos.x-3.9+.34*sin(uv.y*11.+t))*.46,2.));
        float glint=smoothstep(.52,.85,noise(uv*vec2(2.,15.)+vec2(.22*t,.75*t)));
        col=mix(col,vec3(.05,.37,.52),.49*north)+vec3(.43,.88,.95)*(glint*lane+.08*glint);
    }
    if(substrate==8.){
        col=mix(mist,vec3(.84,.93,.98),.13+.2*noise(pos.xy*.32+vec2(t*.027,0.)));
    }
    if(biome==3 && substrate==8.) {
        col=mix(vec3(.44,.52,.83),vec3(.08,.09,.31),smoothstep(-1.6,2.5,pos.y));
        float moon=length(vec2(pos.x-4.26,pos.y-.41));
        col+=vec3(.36,.53,.69)*exp(-moon*.96);
        col=mix(col,vec3(.96,1.,.95),1.-smoothstep(1.,1.035,moon));
    }
    if((biome==2 || biome>=4) && substrate==8.){
        float height=smoothstep(-2.4,4.5,pos.y);
        float curl=noise(vec2(pos.x*.24+.028*t,pos.y*.62));
        col=mix(mist*1.3,mist*.64,height)+vec3(.17,.12,.06)*smoothstep(.32,.72,curl);
    }
    if(biome==1 && substrate==8.){
        float band=sin(.48*pos.x+.5*t)+.46*cos(pos.x*.77+t*.25);
        col+=vec3(-.22,.15,.07)*exp(-abs(pos.y-band)*.74);
    }
    if(biome==3 && substrate==8.) {
        vec2 sky = vec2(pos.x + pos.z*.09, pos.y - pos.z*.42)*2.9;
        float id = hash(floor(sky));
        vec2 d = abs(fract(sky)-.5);
        float shine = .5+.5*sin(4.*t+id*93.);
        float star = (1.-smoothstep(.0,.17,length(d)))*smoothstep(.83,.97,id);
        col+=vec3(.77,.95,1.)*shine*star*north;
    }
    ALBEDO=clamp(col*(1.-.18*edge*(1.-north)),vec3(0.),vec3(1.));
}
