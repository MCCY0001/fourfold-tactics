shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The quad centres live in the rig's 3D space. Only their painted profiles
// face the lens. Never override the depth test or alter the framing bounds.
uniform vec4 pigment : source_color;
uniform vec4 accent : source_color;
uniform bool glory;
uniform bool board;

const int STAR = 0;
const int FEATHER = 1;
const int GEAR = 2;
const int SPARK = 3;
const int BUTTERFLY = 4;
const int LEAF = 5;
const int BLAZE = 6;
const int CLAW = 7;
const int FOX = 8;
const int FLAKE = 9;
const int SHARD = 10;
const int MOON = 11;
const int SOUL = 12;
const int SUN = 13;
const int WOLF = 14;

varying flat int motif;
varying flat vec3 ink;
varying flat float opacity;
varying flat float phase;
varying flat float facing;
varying vec2 point;

void vertex(){
    motif = int(round(INSTANCE_CUSTOM.x * 255.));
    float seed = INSTANCE_CUSTOM.y;
    float turn = (INSTANCE_CUSTOM.z - .5) * TAU;
    float t = TIME + seed*TAU;
    phase = t;
    ink = mix(pigment.rgb, accent.rgb, INSTANCE_CUSTOM.w);
    vec3 centre = MODELVIEW_MATRIX[3].xyz;
    float unit = length(MODELVIEW_MATRIX[2].xyz);
    vec2 span = vec2(length(MODELVIEW_MATRIX[0].xyz), length(MODELVIEW_MATRIX[1].xyz));
    float view = normalize(MODELVIEW_MATRIX[0].xyz).x;
    float side = view < 0. ? -1. : 1.;
    facing = -sign(turn)*side;
    float spin = sin(t*1.9);
    float fade = 1.;
    vec2 drift = vec2(0.);
    if (motif==SUN) {
        turn = t*.19;
        fade = .69+.17*spin;
    } else if (motif==WOLF) {
        float beat = fract(TIME*.54-.14);
        float shout = smoothstep(.0,.16,beat)*(1.-smoothstep(.17,.73,beat));
        span *= .80+.27*shout;
        fade = .58+.42*shout;
        drift.y = 7.*shout;
    } else if (motif==STAR) {
        float beat = .5+.5*sin(TIME*3.6+seed*37.);
        fade = .12+.88*beat*beat;
        span *= .48+.59*beat;
        drift = vec2(sin(t*2.2)*7.,14.*spin);
    } else if (motif==SPARK) {
        float age = fract(TIME*.67+seed);
        drift = vec2(sin(t*3.)*6.+sin(turn)*(-age*30.),age*98.);
        fade = sin(age*PI);
        span *= (1.2-.83*age);
    } else if (motif==FEATHER) {
        turn *= 1.+.092*sin(TIME*2.+seed*9.);
        drift.y = 6.*sin(TIME*2.+seed*9.);
    } else if (motif==GEAR) {
        turn += t*(INSTANCE_CUSTOM.w>.5 ? .83 : -1.21);
        span *= .96+.05*spin;
    } else if (motif==BUTTERFLY) {
        drift = vec2(14.*sin(t*2.3),18.*spin+3.*sin(t*11.));
        span.x *= .74+.26*sin(t*10.);
        turn += .37*sin(t*2.3);
    } else if (motif==LEAF || motif==FLAKE) {
        bool leaf = motif==LEAF;
        turn += t*(leaf ? 1.65 : .76);
        float fall = fract(TIME*(leaf ? .31 : .26)+seed);
        if (leaf || span.x < 17.*unit) {
            drift = vec2(11.*sin(t*3.),(.5-fall)*(leaf ? 199. : 90.));
            fade = sin(fall*PI);
        } else {
            drift = vec2(5.*sin(t*1.65),11.*spin);
        }
    } else if (motif==CLAW) {
        float beat = fract(TIME*.54-seed);
        float slash = smoothstep(.0,.12,beat)*(1.-smoothstep(.24,.9,beat));
        span *= .72+.32*slash;
        fade = .46+.54*slash;
        drift.y = 18.*(1.-smoothstep(.0,.15,beat));
    } else if (motif==SHARD || motif==MOON) {
        drift.y = 5.*spin;
        turn += .046*spin;
    } else {
        // Figure-eight drift, with a separate depth component. A flame
        // can disappear behind a wing when the turntable is rotated.
        float travel = motif==BLAZE ? 4. : 14.;
        drift = travel*vec2(.83*sin(2.*t),sin(1.6*TIME+seed*TAU));
        centre.z += unit*travel*cos(2.*t);
        turn += .13*spin;
        span.y *= 1.+.068*sin(4.7*t);
    }
    // The crest is smaller in battle, especially beside the health badge.
    // Keep the core and remove fine dust before reducing the outer profile.
    if (board) {
        span *= motif==STAR || motif==FLAKE ? 1.1 : .81;
        drift *= .60;
    }
    // As a flank turns across the face, taper its projection instead
    // of flipping the two sides abruptly at a profile view.
    if (motif!=STAR && motif!=SPARK && motif!=LEAF) {
        float profile = smoothstep(.0,.54,abs(view));
        if (motif==SUN) profile *= smoothstep(.49,.87,abs(view));
        fade *= mix(motif==FOX || motif==SOUL ? .38 : .0,1.,profile);
        span.x *= mix(.52,1.,profile);
    }
    opacity = fade*(glory ? 1. : .88)*(board ? .82 : 1.);
    vec2 q = VERTEX.xy*span;
    float a = turn*side;
    centre.xy += drift*unit + mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*q;
    POSITION = PROJECTION_MATRIX*vec4(centre,1.);
    point = VERTEX.xy;
}

float branch(vec2 p, vec2 a, vec2 b){
    vec2 v = b-a;
    return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}

void fragment(){
    vec2 p = point;
    vec2 q = abs(p);
    float r = length(p);
    float aa = clamp(fwidth(point.x)+fwidth(point.y),.013,.22)*.57;
    float t = phase;
    float d = r;
    float hot = 0.;
    float spread = .19;
    vec3 hue = ink;
    if (motif==SUN) {
        float sun = cos(16.*atan(p.y,p.x));
        float band = abs(r-.706)-.022;
        float rays = (1.-sun)*.51+abs(r-.79)-.154;
        d = min(min(band,abs(r-.638)-.006),max(rays,.746-r));
        hot = .41+.36*sun;
        spread = .063;
    } else if (motif==WOLF) {
        // Chevrons echo the ancestor-mask on the clan's war banner.
        vec2 k = vec2(q.x,p.y);
        float ear = branch(k,vec2(.32,.24),vec2(.62,.77));
        float brow = branch(k,vec2(.09,.07),vec2(.57,.34));
        float fang = branch(k,vec2(.31,-.27),vec2(.24,-.69));
        float cheek = branch(k,vec2(.66,-.08),vec2(.28,-.32));
        float eye = branch(k,vec2(.2,-.027),vec2(.4,.04));
        float crown = branch(k,vec2(0.,.48),vec2(.13,.20));
        d = min(min(ear-.06,brow-.064), min(cheek-.06,fang-.04));
        d = min(d,min(crown-.047,eye-.046));
        hot = .27+.71*(1.-smoothstep(.03,.12,eye));
        spread = .13;
    } else if (motif==STAR || motif==SPARK) {
        d = q.x+q.y+q.x*q.y*(motif==STAR ? 13. : .3)-.77;
        hot = 1.-smoothstep(.0,.62,r);
        spread = .49;
    } else if (motif==FOX || motif==BLAZE) {
        // Curl the rising tips away from the rounded base. Three tongues
        // share a white-hot heart. A second colour lives in the cool fringe.
        float y = p.y+.27;
        float flick = sin(6.*p.y-4.3*t);
        float x = p.x + (.23*sin(4.*y-3.*t)+.09*flick)*max(.0,y);
        float bulb = length(vec2(x,1.23*y))-.45;
        float tongue = abs(x) - .38*max(0.,1.-y*.92);
        tongue = max(tongue,max(-y,y-1.09));
        float lick = abs(abs(x)-.40-.09*flick)-.20*max(.0,1.-y*1.5);
        lick = max(lick,max(-y-.08,y-.57-.14*sin(3.5*t+5.*x)));
        d = min(bulb,min(tongue,lick));
        hot = 1.-smoothstep(.12,.36,length(vec2(x,y*1.04)));
        hot = max(hot,1.-smoothstep(.02,.16,abs(x)+abs(y-.21)*.29));
        vec3 outer = motif==FOX ? vec3(.50,.20,1.) : vec3(.89,.045,.10);
        hue = mix(ink,outer,smoothstep(-.21,.03,d)*.81);
        hue = mix(hue, motif==FOX ? vec3(.86,1.,1.) : vec3(1.,.69,.03),hot*.92);
        hot *= .88;
        spread = .32;
    } else if (motif==FLAKE) {
        // Reflect into one sixth and draw both forks of a snow crystal.
        float a = mod(atan(p.y,p.x+.00001)+PI/6.,PI/3.)-PI/6.;
        vec2 k = r*vec2(cos(a),abs(sin(a)));
        float stem = max(k.y-.034,k.x-.84);
        float veins = min(branch(k,vec2(.35,0.),vec2(.61,.23)),branch(k,vec2(.53,0.),vec2(.74,.17)));
        d = min(stem,min(veins-.032,abs(k.x-.22)-.029));
        hot = .75;
        spread = .18;
    } else if (motif==SHARD) {
        // Hard split facets, a pale glacial edge and a travelling refraction.
        d = q.x*.90 + abs(p.y+.04)*.87 - .74;
        float cut = p.x+.15*p.y;
        hue = mix(ink*.55,ink,step(0.,cut));
        hot = .11 + .49*step(.18,p.y+q.x*.79);
        hot = max(hot,1.-smoothstep(.0,.12,min(abs(d),abs(cut))));
        hot += .33*smoothstep(.66,1.,sin(8.*p.y-t*3.));
        spread = .17;
    } else if (motif==FEATHER || motif==LEAF) {
        float x = p.x + .34*(p.y*p.y-.27);
        float edge = (motif==LEAF ? .6 : .49)*max(0.,1.-pow(q.y,1.52));
        d = max(abs(x)-edge,q.y-.89);
        float rib = fract(4.*p.y-1.43*abs(x));
        if (motif==FEATHER) d += smoothstep(.81,1.,rib)*.27;
        hot = .13+.68*(1.-smoothstep(.02,.15,abs(x)))+.26*step(.0,x);
    } else if (motif==BUTTERFLY) {
        float top = length(vec2(q.x-.47,p.y-.64*q.x)*vec2(1.,1.19))-.39;
        float lower = length(vec2(q.x-.32,p.y+.25)*vec2(1.,.83))-.26;
        d = min(min(top,lower),length(vec2(5.*q.x,p.y))-.33);
        hot = .85-.56*smoothstep(.0,.54,q.x);
        hot += .6*(1.-smoothstep(.02,.096,abs(d)));
        hot += .54*(1.-smoothstep(.034,.115,abs(top+.16)));
    } else if (motif==GEAR) {
        float teeth = cos(12.*atan(p.y,p.x));
        float rim = max(.49-r, r-.67-.16*smoothstep(.0,.25,teeth));
        float axle = min(abs(r-.29)-.036,r-.11);
        float bar = max(min(q.x,q.y)-.026,r-.55);
        d = min(rim,min(axle,bar));
        if (r<.48) hue = pigment.rgb;
        hot = .12+.72*(1.-smoothstep(.0,.054,abs(d)));
        spread = .14;
    } else if (motif==CLAW) {
        float x = p.x+.65*p.y*p.y-.27;
        d = max(q.y-.9,abs(x)-.48*max(0.,1.-q.y*1.13));
        hot = .8*(1.-smoothstep(.0,.22,abs(x)));
        spread = .39;
    } else if (motif==MOON) {
        float sign_x = facing;
        float moon = length(p-vec2(-sign_x*.32,.06));
        d = max(r-.80,.78-moon);
        hot = .12+.68*(1.-smoothstep(.0,.079,abs(d)));
    } else {
        float x = p.x-.35*sin(p.y*4.+t*3.)*smoothstep(.0,.9,-p.y);
        d = min(length(p-vec2(0.,.26))-.37,max(abs(x)-.21*(1.+p.y),abs(p.y+.25)-.56));
        hot = 1.-smoothstep(.07,.33,length(p-vec2(0.,.26)));
        hue = mix(pigment.rgb,ink,smoothstep(-.72,.24,p.y));
        spread = .31;
    }
    float body = 1.-smoothstep(-aa,aa,d);
    float bloom = 1.-smoothstep(.0,spread,max(.0,d));
    float rim = 1.-smoothstep(.0,.68,max(.0,d));
    vec3 core = mix(hue,vec3(1.,1.,.97),clamp(hot,.0,1.));
    ALBEDO = mix(ink,core,body);
    ALPHA = opacity * min(1.,.62*body+.43*bloom+.19*rim)*(1.-smoothstep(.87,.998,max(q.x,q.y)));
}
