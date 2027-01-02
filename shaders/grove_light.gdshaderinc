// Artwork in four quadrants: bark / limestone / moss / sawn timber.
// Mirror inside a gutter so neighbouring materials never bleed into a mip.
uniform sampler2D grove_paint : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grove_leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grove_depth : filter_nearest, repeat_disable;
const vec3 SUN_DIR = vec3(-.543,.815,.194);
vec3 pigment(vec2 p, vec2 slot) {
	vec2 st = abs(fract(p*.5)*2.-1.);
	return texture(grove_paint, slot*.5+.014+st*.472).rgb;
}

vec2 projection_uv(vec2 p) {
	return clamp(.5 + p/24.,vec2(.001),vec2(.999));
}

float shade_tap(vec2 p, float height) {
	return smoothstep(.018,.106,texture(grove_depth,p).r-height);
}

// Fixed light-space depth captured separately for both footprints.
// Test the actual receiver height so a rail can shadow its post and the water below.
float sunlight(vec3 p) {
	vec2 uv = (p.xz + vec2(.66666667,-.23809524)*p.y + vec2(13.,18.))/26.;
	if (any(lessThan(uv,vec2(.002))) || any(greaterThan(uv,vec2(.998)))) return 1.;
	vec2 d = vec2(.00086);
	float shade = shade_tap(uv,p.y)*2.;
	shade += shade_tap(uv+d,p.y)+shade_tap(uv-d,p.y);
	shade += shade_tap(uv+vec2(d.x,-d.y),p.y)+shade_tap(uv+vec2(-d.x,d.y),p.y);
	return 1.-shade/6.;
}

// Soft moving light projected through leaves, in world coordinates.
float canopy(vec2 p, float time) {
	vec2 a = p*vec2(.194,.233);
	a += vec2(.043*sin(time*.61+p.y*.79),.031*cos(time*.48+p.x*.84));
	vec2 q = vec2(.015,.012)+abs(fract(a*.5+vec2(.16,.38))*2.-1.)*vec2(.469,.411);
	vec4 sample0 = textureLod(grove_leaves,q,4.25);
	return smoothstep(.27,.78,sample0.a*(1.-sample0.r*.71));
}
