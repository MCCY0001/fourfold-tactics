shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface.gdshaderinc"
// Highlight thin ridges of a voxel without adding a mesh per bevel.
varying vec3 tint;
varying vec3 local;
varying vec3 axis;
varying vec3 ext;
varying float altitude;
void vertex() {
 tint=COLOR.rgb;
 local=VERTEX;
 axis=abs(NORMAL);
 ext=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 altitude=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
}
void fragment() {
 vec3 face=(vec3(.5)-abs(local))*ext+axis;
 float d=min(min(face.x,face.y),face.z);
 float width=clamp(max(fwidth(d),.00001)*.75,.003,.021);
 float edge=1.-smoothstep(.002,.009+width,d);
 float weight=clamp(min(ext.x,min(ext.y,ext.z))*6.,.13,1.);
 float lift=clamp(.5+local.y-.23*local.x,0.,1.);
 float seam=edge*weight;
 ALBEDO=tint*(.94-.075*seam*(1.-lift));
 METALLIC=.16;
 ROUGHNESS=mix(TIMBER.y,STEEL.y,seam);
 AO=.78+.22*smoothstep(.0,.42,altitude);
 EMISSION=edge_light(NORMAL,VIEW)*.19 + vec3(1.,.916,.735)*seam*lift*.14;
}
