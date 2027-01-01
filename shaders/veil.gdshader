shader_type spatial;
render_mode unshaded, blend_mix, cull_back;

// Compatibility rendering uses an explicit alpha material on each concealed body.
uniform bool foreground = false;

void fragment() {
    float rim = pow(1.0 - abs(normalize(NORMAL).z), 2.0);
    float light = 0.76 + 0.24 * dot(normalize(NORMAL), normalize(vec3(-.4, .8, .4)));
    ALBEDO = mix(sqrt(COLOR.rgb) * light, vec3(.43, .98, .69), .24 + .44 * rim);
    ALPHA = .37 + .26 * rim;
    if (foreground) {
        // Low opacity per surface keeps layered armour and hair translucent.
        ALBEDO = sqrt(COLOR.rgb) * light;
        ALPHA = .185 + .12 * rim;
    }
}
