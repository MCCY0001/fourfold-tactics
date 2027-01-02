// Metallic, roughness. Shared by the sculpt library, props and scenery.
const vec2 STEEL = vec2(.86, .35);
const vec2 GILT = vec2(.90, .28);
const vec2 LEATHER = vec2(0., .49);
const vec2 CLOTH = vec2(0., .86);
const vec2 TIMBER = vec2(0., .68);
const vec2 STONE = vec2(0., .84);
const vec2 CRYSTAL = vec2(0., .23);
const vec2 WATER = vec2(0., .29);

// Generated two-sided meshes use both winding orders. Use the visible side.
vec3 visible_normal(vec3 n, vec3 eye) {
	return normalize(dot(n, eye) < 0. ? -n : n);
}

// A warm shoulder light and a cool return follow the visible silhouette.
// The broad falloff keeps low-poly edges quiet as the camera turns.
vec3 edge_light(vec3 n, vec3 eye) {
	float rim = 1. - clamp(abs(dot(n, eye)), 0., 1.);
	float warm = max(0., dot(n, vec3(-.72,.69,.06)));
	float cool = max(0., dot(n, vec3(.87,.43,.09)));
	return rim * rim * (vec3(.105,.104,.138) + vec3(.49,.29,.10)*warm + vec3(.15,.26,.44)*cool);
}

// The terrain atlas has its own material IDs, independent of model pigments.
vec2 terrain_surface(float id) {
	if (id == 5. || id == 20. || id == 23. || id == 26.) return vec2(.65, .39);
	if (id == 2. || id == 3. || id == 29.) return TIMBER;
	if (id == 8. || id == 31.) return CLOTH;
	if (id == 16. || id == 27.) return LEATHER;
	if (id == 19. || id == 24.) return CRYSTAL;
	if (id == 6. || id == 21. || id == 36.) return vec2(0., .42);
	return STONE;
}
