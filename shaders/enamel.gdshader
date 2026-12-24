shader_type spatial;
render_mode unshaded;
// Highlight thin ridges of a voxel without adding a mesh per bevel.
uniform vec3 sun_tint = vec3(1.);
uniform vec3 light_axis = vec3(-.47,.83,.38);
varying vec3 tint;
varying vec3 local;
varying vec3 axis;
varying vec3 world_n;
varying vec3 ext;
varying float altitude;
void vertex() {
 tint=COLOR.rgb;
 local=VERTEX;
 axis=abs(NORMAL);
 world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 ext=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 altitude=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
}
void fragment() {
 vec3 norm=normalize(world_n);
 vec3 face=(vec3(.5)-abs(local))*ext+axis;
 float d=min(min(face.x,face.y),face.z);
 float width=clamp(max(fwidth(d),.00001)*.75,.003,.021);
 float edge=1.-smoothstep(.002,.009+width,d);
 float weight=clamp(min(ext.x,min(ext.y,ext.z))*6.,.13,1.);
 float sun=dot(norm,normalize(light_axis));
 float bright=.8+.23*sun+.07*max(0.,norm.y);
 float glint=max(0.,dot(norm,normalize(vec3(.45,.19,.8))));
 float lift=clamp(.5+local.y-.23*local.x,0.,1.);
 float ambient=clamp(altitude*.48,0.,.36);
 vec3 value=tint*(vec3(.91,.945,1.04)*bright+vec3(.067,.038,.008)+.09*lift+.07*glint);
 float seam=edge*weight;
 value*=.86+.39*ambient;
 value=mix(value,value*.67,seam*(1.-lift));
 value+=vec3(1.,.916,.735)*seam*lift*(.14+.12*max(sun,0.));
 value *= mix(vec3(1.),sun_tint,.55+.35*max(0.,sun));
 ALBEDO=clamp(value,vec3(0.),vec3(1.));
}
