shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface.gdshaderinc"
uniform vec4 anchor = vec4(0.);
uniform vec3 root_bend;
uniform vec3 mid_bend;
uniform vec3 tip_bend;
uniform float garment_rank = 0.;
uniform bool full_set = false;
uniform vec4 regalia_light : source_color;
uniform vec4 regalia_accent : source_color;
uniform float team = 0.;
// Only the board samples the diorama shadow map.
uniform vec3 venue_axis = vec3(0.);
uniform sampler2D venue_depth : filter_nearest, repeat_disable;
// Set only on the defeated actor's private material instances.
uniform vec4 farewell = vec4(0.);
uniform float landing_y = -1000.;
uniform float crystallize = 0.;
// Private weapon material copies expose complementary slices of the fitted mesh.
uniform vec4 fracture = vec4(0.);
uniform vec4 spark : source_color = vec4(0.);
varying vec3 local_point;
// UV2.y packs 2 * material + occlusion. MSAA can sample outside
// a triangle at a silhouette. Only occlusion varies across its face.
varying flat float material_id;
varying vec3 surface_point;

mat2 spin(float a) {
    return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void vertex(){
    if (anchor.w > 0.) {
        bool tail = anchor.w < 1.5;
        vec3 v = VERTEX - anchor.xyz;
        // Pin the collar (including hoods and quivers) and the belt.
        float s = tail ? smoothstep(12.,218.,length(v)) : smoothstep(4.,141.,-v.y);
        vec3 bend = mix(mix(root_bend,mid_bend,s),mix(mid_bend,tip_bend,s),s)*s;
        // The leather harness presses the cloth underneath it into the
        // torso. Vertex alpha stores freedom of movement, not transparency.
        bend *= COLOR.a;
        if (anchor.w > 2.5) {
            // Belt loop stays fixed; the two ends are free to lag the turn.
            float end = smoothstep(2.,32.,-v.y);
            bend = vec3(-tip_bend.x*.28,mid_bend.y*.63,tip_bend.z*.77)*end;
        }
        float edge = clamp(v.x/120.,-1.,1.);
        float up = tail ? bend.x*.75 : bend.x + bend.z*edge*.62;
        float side = tail ? bend.y : bend.y*.69;
        float twist = tail ? bend.z : bend.z*.69;
        mat2 lift = spin(up);
        mat2 swivel = spin(-side);
        mat2 roll = spin(twist);
        v.yz = lift*v.yz;
        v.xz = swivel*v.xz;
        v.xy = roll*v.xy;
        NORMAL.yz = lift*NORMAL.yz;
        NORMAL.xz = swivel*NORMAL.xz;
        NORMAL.xy = roll*NORMAL.xy;
        VERTEX = anchor.xyz + v;
    }
    local_point = VERTEX;
    material_id = floor(UV2.y * .5);
    surface_point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    // The rig already rests on the board. Cloth sway and blend shapes are
    // evaluated after its contact pass, so guard their final displacement.
    if (surface_point.y < landing_y) {
        vec3 up = vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y);
        VERTEX += up * ((landing_y - surface_point.y) / max(dot(up, up), 1e-12));
        surface_point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    }
}

void fragment(){
    NORMAL = visible_normal(NORMAL, VIEW);
    float finish = material_id;
    float occlusion = clamp(UV2.y - 2. * finish, 0., 1.);
    vec3 n = NORMAL;
    vec3 dye = pow(clamp(COLOR.rgb, vec3(0.), vec3(1.)), vec3(1. / 2.2));
    vec3 rim_light = edge_light(n, VIEW);
    float face = smoothstep(-.58,.88,dot(n,normalize(vec3(-.34,.53,.93))));
    float fine = 1. - smoothstep(.65, 2.2, length(fwidth(local_point)));
    vec3 p = local_point;
    float grain = sin(p.y*2.7 + sin(p.x*.5)) * sin(p.z + p.x*.82) * fine;
    float seam = min(min(UV.x, UV.y), UV2.x) * 64.;
    vec2 slope = vec2(dFdx(seam), dFdy(seam));
    float border = 1. - smoothstep(.02, .45 + .28 * min(fwidth(seam), 1.), seam);
    float shine = .28;
    vec2 material = vec2(0., .62);
    vec3 accent = vec3(0.);
    bool steel = finish == 12. || finish == 1.;
    bool gold = finish == 13. || finish == 2.;
    if (steel || gold) {
        material = gold ? GILT : STEEL;
        material.y += .009 * grain + .12 * occlusion - .07 * border;
        dye = mix(dye, gold ? vec3(1.,.72,.26) : vec3(.70,.82,1.), .22 + .14 * border);
        shine = .5;
        accent = dye * (.18 + .065 * border);
        NORMAL = normalize(n + vec3(-slope / max(length(slope), .001),0.) * border * .13);
    } else if (finish == 7.) {
        material = LEATHER;
        material.y += .06 * grain;
        shine = .36;
    } else if (finish == 8.) {
        material = CLOTH;
        dye *= .94 + .012 * grain;
        accent = dye * (.05 + .15 * face);
    } else if (finish == 9.) {
        material = TIMBER;
        dye *= 1. + .06 * sin(.76*p.y+.31*p.x+.18*sin(.25*p.z)+.65*sin(.14*p.x)) * fine;
    } else if (finish == 10.) {
        material.y = .52;
    } else if (finish == 11.) {
        material.y = .64;
        dye *= vec3(.92,.93,.98);
        float curl = pow(max(0., 1. - abs(n.y - .24 * n.x - .49)), 6.);
        accent = dye * vec3(.18,.14,.14) + vec3(.15,.094,.072) * curl;
    } else if (finish == 14.) {
        // Hair and the brow are already baked into the portrait. Keep a soft
        // rose half-tone under the cheek, with a small live diffuse response.
        occlusion *= .14;
        vec3 skin = dye * mix(vec3(.91,.71,.71), vec3(1.,.98,.97), face);
        accent = skin * .94 + vec3(.05,.031,.023) * face * face;
        dye = skin * .15;
        material.y = .72;
        shine = .12;
    } else if (finish == 3.) {
        material = CRYSTAL;
        shine = .56;
        accent = dye * .28;
    } else if (finish >= 4. && finish <= 6.) {
        // Preserve the painted eyes, eyebrows and luminous inlays.
        accent = finish == 5. ? dye * mix(vec3(.96,.82,.84),vec3(1.),face) : dye;
        occlusion = 0.;
        dye = vec3(0.);
        shine = 0.;
    }
    bool solid = finish < 4. || (finish >= 7. && finish < 14.);
    if (solid) {
        accent += rim_light * (.55 + .26 * material.x);
    }
    if (venue_axis.y > .1 && solid) {
        vec3 point = surface_point + vec3(0.,.048,0.);
        vec2 uv = (point.xz - point.y * venue_axis.xz / venue_axis.y + vec2(13.,18.)) / 26.;
        float shade = smoothstep(.062,.196, texture(venue_depth,uv).r - point.y);
        // Small figures need a little diffuse bounce when facing away from the sun.
        float value = dot(dye, vec3(.25,.6,.15));
        accent += dye * (.06 + .19*smoothstep(.30,.83,value) - .04*shade);
        accent += vec3(.17,.116,.058) * border * material.x;
        dye *= 1. - .18 * shade;
        accent += mix(vec3(.03,.24,.65),vec3(.89,.097,.042),max(0.,team)) * abs(team) * pow(1.-abs(n.z),3.);
    }
    // Finish follows the garment in sculpt space, including cloth folds.
    // No screen-space halos, extra draw passes or light on faces and skin.
    if(garment_rank>0. && (solid || finish==4.) && farewell.a<=0. && crystallize<=0.){
        float jewel = (finish==2. || finish==3. || finish==4. || finish==13.) ? 1. : 0.;
        float glint = clamp(n.y*.72-n.x*.48+.22,0.,1.);
        float spec = max(0.,dot(n,normalize(vec3(-.39,.75,1.73))));
        float rim = 1.-abs(n.z);
        float glimmer = rim*rim*(.43+.57*glint)+.49*spec*spec*spec*glint;
        float strength = (venue_axis.y>.1 ? .61 : 1.)*(1.-.6*occlusion);
        vec3 effect = vec3(.21,.59,1.)*.25*glimmer;
        if(garment_rank>=2.){
            float phase = local_point.y+.42*local_point.x+.21*local_point.z;
            float wave = .5+.5*sin(phase*.037-TIME*1.94);
            effect = vec3(.67,.41,1.)*(.13+.31*wave)*(glimmer+.26*jewel);
            if(garment_rank>=3.){
                // Catch the hero's own colour along seams and facets. Only
                // the trim carries gold, leaving the garment dye readable.
                float trim = max(glimmer, .55*border*glint);
                float angle = .047*local_point.x - .029*local_point.z;
                float pulse = .5+.5*cos(TIME*2.5+angle+phase*.045);
                float bright = full_set ? 1. : .83;
                vec3 hue = regalia_light.rgb;
                float beam = 1.-smoothstep(.012,.10,abs(fract(phase/380.-TIME*.23)-.47));
                effect = hue*bright*(.33+.35*pulse)*(trim+.20*jewel);
                effect += vec3(1.,.73,.27)*beam*(.39*glimmer+.38*jewel+.18*border);
                if(garment_rank>=4.){
                    vec3 tint = mix(hue,regalia_accent.rgb,wave);
                    float facet = smoothstep(.58,.96,pulse)*(.5+.5*sin(7.*angle+TIME*3.));
                    effect += tint*bright*(.27+.48*facet)*(trim+.43*jewel);
                    effect += (tint+.26)*beam*(.2*glint+.49*jewel);
                }
            }
        }
        accent += effect*strength*(vec3(1.)-.58*clamp(dye,vec3(0.),vec3(1.)));
    }
    if(farewell.a > 0. || crystallize > 0.){
        vec3 block = floor(surface_point * 23.);
        float noise = fract(sin(dot(block,vec3(17.19,71.37,5.29))) * 1734.51);
        float edge = noise * .54 + clamp(surface_point.y * .68,0.,1.) * .46;
        if(edge < farewell.a) discard;
        dye *= 1.-crystallize;
        accent = mix(accent,vec3(.2,.73,1.)*(.68 + noise * .72),crystallize);
        accent = mix(accent,farewell.rgb,smoothstep(.0,.16,farewell.a) * (1.-smoothstep(.01,.19,edge-farewell.a)));
    }
    if (fracture.w > 0.) {
        vec3 cut_point = mix(local_point, local_point.yxz, fracture.z);
        float plane = cut_point.y + .18*cut_point.x + .12*cut_point.z + 4.*sin(.17*cut_point.x + .11*cut_point.z);
        float edge = min(plane-fracture.x, fracture.y-plane);
        if (edge < 0.) discard;
        accent = mix(accent, spark.rgb, spark.a * (.16 + .84 * (1.-smoothstep(0.,8.,edge))));
    }
    ALBEDO = dye;
    METALLIC = material.x;
    ROUGHNESS = material.y;
    SPECULAR = shine;
    AO = 1. - occlusion * .43;
    AO_LIGHT_AFFECT = .35;
    EMISSION = accent * (1. - .26 * occlusion);
}
