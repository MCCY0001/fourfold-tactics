shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 anchor = vec4(0.);
uniform vec3 root_bend;
uniform vec3 mid_bend;
uniform vec3 tip_bend;
uniform float garment_rank = 0.;
uniform bool full_set = false;
uniform vec4 regalia_light : source_color;
uniform vec4 regalia_accent : source_color;
uniform float team = 0.;
// Wardrobe and portraits keep the studio setup. On the board, colour and
// light-space depth come from the current diorama.
uniform vec3 venue_axis = vec3(0.);
uniform vec3 venue_tint = vec3(1.);
uniform sampler2D venue_depth : filter_nearest, repeat_disable;
// Set only on the defeated actor's private material instances.
uniform vec4 farewell = vec4(0.);
uniform float crystallize = 0.;
// Private weapon material copies expose complementary slices of the fitted mesh.
uniform vec4 fracture = vec4(0.);
uniform vec4 spark : source_color = vec4(0.);
varying vec3 local_point;
// UV2.y packs 2 * material + occlusion. MSAA can sample outside
// a triangle at a silhouette. Only occlusion varies across its face.
varying float material_id;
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
}

void fragment(){
    vec3 n=normalize(NORMAL);
    if(!FRONT_FACING)n=-n;
    vec3 v=vec3(0.,0.,1.);
    vec3 k=normalize(vec3(-.39,.75,.73));
    float exposure=1.;
    if (venue_axis.y>.1){
        vec3 point=surface_point+vec3(0.,.048,0.);
        vec2 uv=(point.xz-point.y*venue_axis.xz/venue_axis.y+vec2(13.,18.))/26.;
        float shade=smoothstep(.062,.196,texture(venue_depth,uv).r-point.y);
        exposure=1.-.23*shade;
        vec3 sunlight=(VIEW_MATRIX*vec4(venue_axis,0.)).xyz;
        k=normalize(k*.49+sunlight*.74+vec3(0.,0.,.23));
    }
    vec3 l=normalize(vec3(-.42,.74,-.55));
    vec3 r=normalize(vec3(.77,.44,-.38));
    vec3 surface=pow(COLOR.rgb,vec3(.505));
    float diffuse=dot(n,k);
    float key=smoothstep(-.7,1.,diffuse);
    float up=n.y*.5+.5;
    float rim=max(0.,dot(n,l));
    float right=max(0.,dot(n,r));
    vec3 lit=mix(vec3(.61,.54,.62),vec3(1.24,1.16,1.10),key*.82+up*.18);
    float finish=floor(material_id+.5);
    float occlusion=clamp(UV2.y-2.*finish,0.,1.);
    // Keep the baked finish separate from the shared lighting class.
    // Leather through alloy (7–13) receive venue tint and shadows like
    // class 0. Skin (14), portraits (5) and linework (6) keep studio light.
    float m=(finish>=7. && finish<14.)?0.:finish;
    vec3 c=surface*lit;
    vec3 base=c;
    vec3 high=vec3(1.,.98,.86);

    float dist=min(min(UV.x,UV.y),UV2.x)*64.;
    float pixels=fwidth(dist);
    float aa=clamp(pixels,.08,1.);
    float border=1.0-smoothstep(.18,.49+.35*aa,dist);
    float glint=clamp(n.y*.72-n.x*.48+.22,0.,1.);
    // New pigments are baked into UV2 only on the six study pieces.
    // Texture frequency is limited by the object-space footprint of a pixel.
    vec3 footprint=fwidth(local_point);
    float fine=1.-smoothstep(.45,2.65,max(max(footprint.x,footprint.y),footprint.z));
    float spec=max(0.,dot(n,normalize(v+k)));
    if(finish>=7.){
        vec3 p=local_point;
        vec3 dye=pow(COLOR.rgb,vec3(.45455));
        float edge=pow(1.-abs(n.z),3.);
        vec3 bounce=mix(vec3(.66,.61,.75),vec3(1.14,1.10,1.06),key);
        float reflection=pow(rim,4.)*.6+pow(right,4.)*.44;
        float detail=0.;
        c=dye*bounce;
        if(finish==14.){
            // Rose bounce beneath the cheek and a softer, wider light on skin.
            float face=dot(n,normalize(vec3(-.35,.55,.87)));
            c=dye*mix(vec3(.85,.65,.69),vec3(1.03,.995,.981),smoothstep(-.65,.85,face));
            c+=vec3(.078,.047,.035)*pow(spec,19.)+vec3(.17,.07,.04)*edge;
            c*=1.-occlusion*.09;
        }else{
            if(finish==12. || finish==13.){
                // Broad reflected band and a narrow bevel on steel / warm alloy.
                high=finish==13.?vec3(1.,.78,.34):vec3(.94,.94,1.);
                float horizon=smoothstep(-.16,.14,n.y-.19*n.x);
                float band=pow(max(0.,1.-abs(n.y-.21*n.x-.39)),13.);
                float line=pow(spec,78.)*.36+pow(spec,14.)*.18;
                vec3 reflected=mix(vec3(.58,.48,.56),vec3(1.03,1.04,1.16),horizon);
                c=dye*(bounce*.52+reflected*.49);
                c+=high*(line+band*.25+reflection*.6+edge*.18);
                c+=vec3(.21,.21,.32)*pow(max(0.,dot(n,normalize(vec3(.81,-.49,.56)))),16.);
                c+=border*(high*glint*.32-dye*(1.-glint)*.27)*(.65+fine*.35);
                detail=.011*sin(p.y*1.4+p.x*.31);
            }else{
                float gloss=.036;
                if(finish==7.){ // leather
                    gloss=.119;
                    detail=.022*sin(1.56*p.y+.7*p.x)*cos(1.82*p.x+.92*p.z);
                }else if(finish==8.){ // woven cloth
                    detail=.017*sin(dot(p,vec3(1.6,1.3,.32)))*sin(.7*p.y-.66*p.x+p.z);
                    c+=dye*edge*.19;
                }else if(finish==9.){ // timber
                    float grain=.76*p.y+.31*p.x+.18*sin(.25*p.z)+.65*sin(.14*p.x);
                    detail=.045*sin(grain)+.033*cos(2.7*grain);
                    c+=dye*(.06*sin(grain*.38)+.05)+vec3(.042,.027,.013);
                    c+=vec3(.117,.078,.049)*glint*border;
                }else if(finish==10.){ // horn and bone
                    gloss=.094;
                }else if(finish==11.){ // hair or fur
                    gloss=.071;
                    float strand=sin(p.x*.82+p.z*.69+.91*sin(p.y*.12));
                    detail=.028*strand;
                    c+=high*(.067*pow(max(0.,1.-abs(n.y-.42)),6.)+.13*edge);
                }
                c+=high*pow(spec,21.)*gloss;
                c+=vec3(.62,.54,.67)*reflection*.48+vec3(.22,.21,.27)*edge*.38;
                c+=border*glint*.057;
            }
            c+=dye*fine*detail;
            c*=1.-occlusion*.21;
            c+=mix(vec3(.03,.24,.65),vec3(.89,.097,.042),max(0.,team))*abs(team)*edge;
        }
    }else{
    if(m==0.) c*=mix(vec3(.96,.89,.87),vec3(1.08,1.05,1.05),smoothstep(.23,.79,key));
    if(m==2.0)high=vec3(1.,.77,.22);
    float x=pow(spec,24.)*.20+pow(spec,110.)*.49;
    if(m==1.0 || m==2.0 || m==3.0){
            c+=high*x*.86;
            float strip=pow(max(0.,1.-abs(n.y+.15*n.x-.47)),25.);
            c+=high*(strip*.23+pow(max(0.,dot(n,normalize(vec3(.42,.72,.45)))),46.)*.55);
            c+=vec3(.12,.16,.25)*pow(max(0.,dot(n,normalize(vec3(-.78,-.4,.36)))),20.);
    }else{c+=high*x*.18;}
    c+=vec3(1.,.76,.47)*(pow(rim,3.)*.71+pow(rim,15.)*.89);
    c+=vec3(.94,.77,.99)*pow(right,4.)*.63;
    c+=vec3(1.,.83,.56)*pow(max(0.,dot(n,normalize(vec3(-.48,.84,-.20)))),9.)*.62;
    c+=vec3(.44,.4,.57)*pow(1.-abs(n.z),5.)*.22;
    c=mix(c,base*(1.-occlusion*.26),clamp(1.32*occlusion,0.,1.));
    if(m==4.)c=surface;
    float value=dot(surface,vec3(.3,.5,.2));
    float opacity=smoothstep(.08,.52,value);
    c+=vec3(1.,.92,.81)*border*opacity*glint*(1.-occlusion*.8)*(m>0.? .53:.46);
    c*=1.-border*(1.-glint)*.18;
    c+=vec3(1.,.87,.65)*smoothstep(.79,.99,glint)*border*.23*(1.-occlusion);
    c+=mix(vec3(.02,.25,.64),vec3(.78,.045,.01),max(0.,team))*abs(team)*pow(1.-abs(n.z),2.);
    }
    // Portrait colors use a separate two-tone ramp. No metallic edge glints,
    // dark ambient occlusion or side-color tint on eyes and linework.
    if(m==5.){
        float band=smoothstep(-.15,.34,dot(n,normalize(vec3(-.30,.34,.91))));
        c=pow(COLOR.rgb,vec3(1./2.2))*mix(vec3(1.,.865,.875),vec3(1.,.996,.998),band);
    }
    if(m==6.)c=pow(COLOR.rgb,vec3(1./2.2));
    if (venue_axis.y>.1 && m<5.){
        c*=mix(vec3(1.),venue_tint,.37)*exposure;
        c+=surface*max(.0,dot(n,k))*.106*venue_tint;
    }
    // Finish follows the garment in sculpt space, including cloth folds.
    // No screen-space halos, extra draw passes or light on faces and skin.
    if(garment_rank>0. && m<5. && finish!=14. && farewell.a<=0. && crystallize<=0.){
        float jewel = (m==2. || m==3. || m==4. || finish==13.) ? 1. : 0.;
        float edge = 1.-abs(n.z);
        float glimmer = edge*edge*(.43+.57*glint)+.49*spec*spec*spec*glint;
        float strength = (venue_axis.y>.1 ? .61 : 1.)*(1.-.6*occlusion);
        vec3 effect = vec3(.21,.59,1.)*.25*glimmer;
        if(garment_rank>=2.){
            float phase = local_point.y+.42*local_point.x+.21*local_point.z;
            float wave = .5+.5*sin(phase*.037-TIME*1.94);
            effect = vec3(.67,.41,1.)*(.13+.31*wave)*(glimmer+.26*jewel);
            if(garment_rank>=3.){
                // Catch the hero's own colour along seams and facets. Only
                // the trim carries gold, leaving the garment dye readable.
                float seam = max(glimmer, .55*border*glint);
                float angle = .047*local_point.x - .029*local_point.z;
                float pulse = .5+.5*cos(TIME*2.5+angle+phase*.045);
                float bright = full_set ? 1. : .83;
                vec3 hue = regalia_light.rgb;
                float beam = 1.-smoothstep(.012,.10,abs(fract(phase/380.-TIME*.23)-.47));
                effect = hue*bright*(.33+.35*pulse)*(seam+.20*jewel);
                effect += vec3(1.,.73,.27)*beam*(.39*glimmer+.38*jewel+.18*border);
                if(garment_rank>=4.){
                    vec3 accent = mix(hue,regalia_accent.rgb,wave);
                    float facet = smoothstep(.58,.96,pulse)*(.5+.5*sin(7.*angle+TIME*3.));
                    effect += accent*bright*(.27+.48*facet)*(seam+.43*jewel);
                    effect += (accent+.26)*beam*(.2*glint+.49*jewel);
                }
            }
        }
        c += effect*strength*(vec3(1.)-.58*clamp(c,vec3(0.),vec3(1.)));
    }
    if(farewell.a > 0. || crystallize > 0.){
        vec3 block = floor(surface_point * 23.);
        float noise = fract(sin(dot(block,vec3(17.19,71.37,5.29))) * 1734.51);
        float edge = noise * .54 + clamp(surface_point.y * .68,0.,1.) * .46;
        if(edge < farewell.a) discard;
        c = mix(c,vec3(.2,.73,1.)*(.68 + noise * .72),crystallize);
        c = mix(c,farewell.rgb,smoothstep(.0,.16,farewell.a) * (1.-smoothstep(.01,.19,edge-farewell.a)));
    }
    if (fracture.w > 0.) {
        vec3 p = mix(local_point, local_point.yxz, fracture.z);
        float plane = p.y + .18*p.x + .12*p.z + 4.*sin(.17*p.x + .11*p.z);
        float edge = min(plane-fracture.x, fracture.y-plane);
        if (edge < 0.) discard;
        c = mix(c, spark.rgb, spark.a * (.16 + .84 * (1.-smoothstep(0.,8.,edge))));
    }
    ALBEDO=clamp(c,vec3(0.),vec3(1.));
}
