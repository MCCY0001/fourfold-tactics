shader_type spatial;
render_mode unshaded;

// Beveled heroes and mechanical props share the mesh. The key follows
// the battlefield sun, while the cool fill and metal reflections follow view.
uniform vec3 sun_tint = vec3(1.0);
uniform vec3 light_axis = vec3(-0.47, 0.83, 0.38);
uniform bool isolated = false;
uniform bool prop = false;
varying vec3 ink;
varying vec3 surface;
varying vec3 panel;
varying vec3 rest;
varying vec3 grain;
varying vec3 timber;
varying vec2 finish;
varying float bevel;
varying float fade;
varying float inlay;

void vertex() {
    mat3 m = mat3(MODEL_MATRIX);
    vec3 size = max(vec3(length(m[0]), length(m[1]), length(m[2])), vec3(0.00001));
    mat3 axes = mat3(m[0]/size.x, m[1]/size.y, m[2]/size.z);
    float paint = floor(COLOR.a * 255.0 + 0.5);
    finish = vec2(floor(paint/16.0), mod(paint,16.0)) / 15.0;
    float code = INSTANCE_CUSTOM.w;
    vec2 taper = vec2(mod(code,64.0)-32.0,floor(code/64.0)) / 20.0;
    float narrow = min(size.x, min(size.y, size.z));
    float cut = min(0.012, narrow * (0.16 + 0.06 * finish.y));
    vec3 inset = step(vec3(0.45), abs(VERTEX));
    vec3 p = sign(VERTEX) * (vec3(0.5) - (1.0 - inset) * (cut / size));
    vec2 profile = 1.0 + vec2(taper.y*p.y, dot(taper,p.xy));
    VERTEX = p * vec3(profile.x,1.0,profile.y);
    vec3 n = NORMAL;
    n.x -= taper.x * p.z * size.z / size.x * NORMAL.z;
    n.y -= taper.y * (p.x * size.x * NORMAL.x + p.z * size.z * NORMAL.z) / size.y;
    bevel = step(1.15, dot(abs(NORMAL), vec3(1.0)));
    // A slight crown across a forged surface moves the reflected stripe
    // across the face. The bevel itself keeps its distinct planar normal.
    vec3 tangent = p - dot(NORMAL,p)*NORMAL;
    surface = axes * normalize(n + tangent * (1.0-bevel) * (0.04+0.18*finish.y));
    panel = p;
    inlay = floor(INSTANCE_CUSTOM.x * .25 + .5);
    vec3 center = INSTANCE_CUSTOM.xyz - vec3(inlay * 4., 0., 0.);
    rest = center + p * min(size,vec3(.23));
    grain = center + p*size;
    // Along the longest axis of the plank, in rest space.
    float long_axis = max(size.x,max(size.y,size.z));
    vec3 board = p*size;
    timber = (size.y == long_axis ? board.yxz : (size.z == long_axis ? board.zxy : board)) + center;
    ink = COLOR.rgb;
    fade = smoothstep(.012,.045,narrow);
}

// Short-range contact shadows of the brow, chin, pauldrons and belt.
// Rest-space proxies stay with the character on both teams, also in the
// orthographic wardrobe, without a screen depth texture or a second draw.
float occlusion(vec3 pos) {
    vec3 p = vec3(pos.xy,abs(pos.z));
    vec2 under_head = (p.xz - vec2(.071,.0))*vec2(2.95,3.5);
    float chin = (1.0-smoothstep(.35,1.65,dot(under_head,under_head)))
        * smoothstep(.32,.61,p.y)*(1.0-smoothstep(.625,.724,p.y));
    vec3 delta = (p-vec3(-.013,.445,.241))*vec3(5.0,13.0,5.5);
    float arm = 1.0-smoothstep(.28,1.42,dot(delta,delta));
    delta = (p-vec3(.174,.813,.171))*vec3(7.0,14.0,9.0);
    float brow = 1.0-smoothstep(.31,1.49,dot(delta,delta));
    delta = (p-vec3(0.,.181,.134))*vec3(4.1,17.0,7.8);
    float belt = 1.0-smoothstep(.25,1.58,dot(delta,delta));
    float foot = 1.0-smoothstep(-.015,.15,p.y);
    return clamp(.47*chin+.27*arm+.37*brow+.29*belt+.38*foot,0.,.61);
}

// Block-local grain, stable while an arm swings or the camera rotates.
// The fine marks disappear as the piece shrinks below a few pixels.
float fleck(vec3 cell) {
    vec3 f = fract(floor(cell)*vec3(.1031, .1030, .0973));
    f += dot(f,f.yzx+33.33);
    return fract((f.x+f.y)*f.z)-.5;
}

void fragment() {
    vec3 n = normalize(surface);
    vec3 v = normalize(mat3(INV_VIEW_MATRIX)*VIEW);
    vec3 l = normalize(light_axis + vec3(0.,0.,0.18));
    float direct = max(dot(n,l),0.0);
    float sky = clamp(n.y*.52+.50,0.,1.);
    float occ = isolated ? 0.0 : (prop ? .47 * (1.-smoothstep(.0,.26,rest.y)) : occlusion(rest));
    float edge = clamp(panel.y*.88-panel.x*.21+.5,0.,1.);
    float gloss = finish.y;
    float pixel = length(fwidth(grain));
    float mottling = fleck(grain*26.) * (1.-smoothstep(.012,.039,pixel));
    float tool = fleck(grain*vec3(42.,110.,40.)) * (1.-smoothstep(.003,.014,pixel));
    vec3 warm = vec3(1.,.90,.73) * sun_tint;
    vec3 cool = vec3(.67,.81,1.);
    vec3 daylight = mix(vec3(.35,.29,.40),vec3(.82,.87,.96),sky);
    daylight += warm*.52*direct + vec3(.26,.15,.09)*max(-n.y,0.);
    daylight *= (.82+.28*edge) * mix(vec3(1.),sun_tint,.35);
    float fresnel = pow(1.-clamp(dot(n,v),0.,1.),3.);
    vec3 r = reflect(-v,n);
    // Broad reflected sky, a dark horizon and a narrow strip of warm light
    // distinguish steel and gilding from scales and leather.
    float horizon = smoothstep(-.2,.15,r.y);
    float band = 1.0-smoothstep(.033,.21,abs(r.y+.31*r.x-.31+.058*mottling));
    float spec = pow(max(dot(normalize(v+l),n),0.),32.);
    vec3 metal = ink * (mix(vec3(.44,.35,.35),vec3(.93,.98,1.09),horizon)
        + (.34*direct+.25*band)*warm + .13*edge);
    vec3 c = mix(ink*daylight,metal,gloss);
    if (prop && gloss < .1 && ink.r > ink.g*1.24 && ink.g > ink.b*1.33) {
        float stripe = sin(245.*(timber.y+.76*timber.z)+.78*sin(timber.x*21.));
        c *= 1.0 + (.072*stripe+.12*tool) * (1.-smoothstep(.004,.023,pixel));
    }
    // Broad facets retain a warm edge even when the narrow cuts recede.
    c += ink * vec3(.105,.063,.016) * fade * max(0.,n.y) * (1.-gloss);
    vec3 reflectance = mix(vec3(1.),sqrt(ink),.90*gloss);
    c += reflectance * (cool*fresnel*(.095+.21*gloss) + warm*spec*(.12+.58*gloss));
    c += reflectance * (warm*bevel*direct*(.11+.26*gloss)+vec3(.17*band*gloss));
    c *= 1.0 + (.073*mottling + .064*tool)*(.64+.67*gloss);
    c += warm*reflectance*bevel*gloss*max(0.,.19+tool)*(.21+.53*direct);
    // Warm bounce under brows and helmets keeps faces legible from both sides.
    float skin = smoothstep(.67,.81,ink.r)*smoothstep(.11,.24,ink.r-ink.b)*smoothstep(.29,.52,ink.g);
    if (!prop && !isolated && rest.y > .59 && gloss < .2) {
        c = mix(c, max(c,ink*vec3(.86,.79,.73)), skin);
        occ *= 1.-.52*skin;
    }
    c *= 1.0 - occ * vec3(1.,.97,.83);
    c += warm * (.025+.08*gloss) * smoothstep(.86,1.,edge)*fade;
    // Smooth the brightest part of the response so the bevel doesn't
    // wash into the broad metal face at grazing angles.
    c = min(c,vec3(.8)) + .2*(1.-exp(-max(c-vec3(.8),vec3(0.))*5.));
    c = mix(c,ink*1.23+.035,finish.x);
    if (inlay > 0.) {
        // Silver glints, legendary runes and honour sparks sit on the
        // hardware. A full suit sends one wave through all six slots.
        float tier = inlay < 4. ? inlay : 2.+mod(inlay,2.);
        float lineage = floor((inlay-4.)*.5);
        float sweep = rest.y*6.7+rest.x*2.8 + rest.z*3.1;
        float phase = TIME*(tier*.7+1.4) - sweep;
        float shine = tier<1.5 ? .12*band : (.12+.17*sin(phase))*edge;
        if (tier > 2.5) shine += pow(max(0.,cos(phase*2.+rest.z*27.)),9.)*.31;
        if (inlay >= 4.) {
            float path = mix(rest.y, length(rest-vec3(.16,.5,0.)), mod(lineage,2.));
            shine += (.29+.08*(tier-2.))*pow(max(0.,cos(TIME*(2.3+lineage*.18)-path*(8.+lineage))),6.);
        }
        c += mix(sqrt(ink),vec3(1.),.19) * max(0.,shine) * (.51+.49*bevel);
    }
    ALBEDO = clamp(c,vec3(0.),vec3(1.));
}
