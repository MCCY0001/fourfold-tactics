shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface.gdshaderinc"

// Beveled equipment and mechanical props share the mesh.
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
varying vec3 edge_distance;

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
    edge_distance = (.5 - abs(p)) * size;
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
    NORMAL = normalize(mat3(VIEW_MATRIX)*n);
    float occ = isolated ? 0.0 : (prop ? .47 * (1.-smoothstep(.0,.26,rest.y)) : occlusion(rest));
    float edge = clamp(panel.y*.88-panel.x*.21+.5,0.,1.);
    float gloss = finish.y;
    float pixel = length(fwidth(grain));
    float mottling = fleck(grain*26.) * (1.-smoothstep(.012,.039,pixel));
    float tool = fleck(grain*vec3(42.,110.,40.)) * (1.-smoothstep(.003,.014,pixel));
    vec3 c = ink * (1. + .06*mottling + .04*tool);
    if (prop) {
        // Distance to the second nearest plane gives the lip of each face.
        // Filter both the lip and the fine chasing at board resolution.
        vec3 d = edge_distance;
        float lip = max(min(d.x,d.y), min(max(d.x,d.y),d.z));
        float footprint = max(fwidth(lip),.001);
        float trim = 1.-smoothstep(.003,.007+footprint,lip);
        float groove = 1.-smoothstep(.001,.003+footprint,abs(lip-.012));
        float fine = 1.-smoothstep(.004,.025,pixel);
        vec3 key = normalize(vec3(-.48,.86,.42));
        float sky = .5+.5*dot(key,n);
        float patina = fleck(grain*vec3(13.,26.,17.));
        c *= (.69 + .37*sky) * (1.+.10*patina+.12*mottling);
        c *= 1. + fine*(.19*trim - .24*groove) + .09*bevel;
        if (gloss < .24 && ink.r > ink.g*1.24 && ink.g > ink.b*1.33) {
            float stripe = sin(256.*(timber.y+.76*timber.z)+1.63*sin(timber.x*21.));
            c *= 1.0 + (.16*stripe+.18*tool) * fine;
        }
        float shine = pow(max(0.,dot(reflect(-VIEW,NORMAL),normalize(vec3(-.54,.68,.54)))),9.);
        c += gloss * (vec3(.21,.18,.13)*shine + vec3(.07,.08,.12)*trim*sky*fine);
    }
    ALBEDO = c * (1.-finish.x);
    METALLIC = STEEL.x * gloss;
    ROUGHNESS = mix(TIMBER.y,STEEL.y,gloss) - bevel*.07 + .04*tool;
    AO = 1. - occ;
    AO_LIGHT_AFFECT = .53;
    vec3 glow = ink*(finish.x*1.23 + gloss*.18 + .10*smoothstep(.36,.85,ink.r)) + ink*bevel*fade*(.08+.13*gloss);
    if (prop) {
        glow *= .7 + .19*finish.x;
        glow += vec3(.05,.041,.028)*gloss*bevel;
    }
    if (inlay > 0.) {
        float band = pow(1.-abs(NORMAL.z), 3.);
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
        glow += mix(sqrt(ink),vec3(1.),.19) * max(0.,shine) * (.51+.49*bevel);
    }
    EMISSION = glow + edge_light(NORMAL, VIEW) * (.18 + .19 * gloss);
}
