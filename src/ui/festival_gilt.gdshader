shader_type canvas_item;
render_mode unshaded;

// Sample the embossed detail of the original pendant. The reflection follows
// local relief and is clipped to the metal and enamel, including cutwork.
uniform vec4 frame_uv;
uniform vec4 light_color : source_color;
uniform float clock;
uniform float reveal;
uniform float emphasis;
uniform float motion;
uniform float grade;

float luminance(vec3 rgb) {
	return dot(rgb,vec3(.28,.56,.16));
}

void fragment(){
	vec2 p=(UV-.5)*1.58;
	vec2 coord=p+.5;
	vec2 at=frame_uv.xy+clamp(coord,vec2(.001),vec2(.999))*frame_uv.zw;
	vec2 d=TEXTURE_PIXEL_SIZE*1.18;
	vec4 art=texture(TEXTURE,at);
	float fit=1.-smoothstep(.494,.5,max(abs(p.x),abs(p.y)));
	float coverage=smoothstep(.24,.74,art.a)*fit;
	vec4 left=texture(TEXTURE,at-vec2(d.x,0.));
	vec4 right=texture(TEXTURE,at+vec2(d.x,0.));
	vec4 top=texture(TEXTURE,at-vec2(0.,d.y));
	vec4 bottom=texture(TEXTURE,at+vec2(0.,d.y));
	float l=luminance(art.rgb);
	vec2 slope=vec2(luminance(left.rgb-right.rgb),luminance(top.rgb-bottom.rgb));
	float bevel=clamp(length(slope)*1.6,0.,1.);
	float edge=clamp(art.a-min(min(left.a,right.a),min(top.a,bottom.a)),0.,1.);
	float gold=smoothstep(.035,.21,art.r-art.b);
	float enamel=smoothstep(.06,.43,max(art.b,art.g)-art.r);
	float breathe=.5+.5*motion*sin(1.81*clock);
	float spin=clock*.78;
	float sheen=dot(normalize(vec3(slope*1.9,1.)),normalize(vec3(cos(spin),sin(spin),1.2)));
	float reflection=pow(max(0.,sheen),14.);
	float band=p.x+.42*p.y+.049*sin(p.y*10.+clock*1.3)+.073*slope.x;
	float slide=mix(-1.25,1.65,fract(clock*.243));
	float diff=band-slide;
	float pass=exp(-diff*diff*43.)+.53*exp(-diff*diff*740.);
	float strength=motion*pass*(.25+.65*l+.41*bevel)*(.13+.17*grade);
	// Glory has a second, thin glint travelling behind the main sweep.
	if(grade>3.5) strength+=motion*.62*exp(-pow(abs(diff-.09)*54.,2.));
	vec3 white=vec3(1.,.968,.847);
	vec3 reflected=mix(white,vec3(1.,.842,.482),gold);
	vec3 tint=light_color.rgb;
	vec3 tone=art.rgb*(.94+.088*breathe+.07*emphasis);
	tone+=reflected*(strength*.63+.44*reflection*bevel+.16*edge)*(1.-smoothstep(.48,.99,l)*.82);
	tone+=tint*(enamel*.13+.053)*breathe;
	tone+=white*reveal*(.15+.42*bevel);
	float falloff=dot(p,p);
	float halo=exp(-falloff*(7.6-.4*grade))*(.32+.065*grade+.14*breathe+.28*emphasis+.51*reveal);
	float adjacent=max(max(left.a,right.a),max(top.a,bottom.a));
	float rim=fit*(1.-coverage)*smoothstep(.32,.78,adjacent);
	float alpha=clamp(halo+.56*rim,0.,1.);
	vec3 aura=mix(tint,white,.3*rim);
	float mask=coverage+alpha*(1.-coverage);
	vec3 result=(tone*coverage+aura*alpha*(1.-coverage))/max(.00001,mask);
	COLOR=vec4(result,mask*(1.-smoothstep(.62,.787,length(p))));
}
