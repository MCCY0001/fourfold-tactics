shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Resolving MSAA over transparent black multiplies RGB by coverage.
// Menu draw_texture_rect expects straight alpha, even at the outermost texel.
uniform sampler2D preview : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	vec4 pixel = textureLod(preview, SCREEN_UV, 0.);
	vec4 ink = pixel;
	if (pixel.a == 0.) {
		// Extend colour by one texel for bilinear scaling without extending coverage.
		ink = textureLod(preview, SCREEN_UV + vec2(SCREEN_PIXEL_SIZE.x,0.), 0.)
			+ textureLod(preview, SCREEN_UV - vec2(SCREEN_PIXEL_SIZE.x,0.), 0.)
			+ textureLod(preview, SCREEN_UV + vec2(0.,SCREEN_PIXEL_SIZE.y), 0.)
			+ textureLod(preview, SCREEN_UV - vec2(0.,SCREEN_PIXEL_SIZE.y), 0.);
	}
	COLOR = vec4(ink.rgb / max(ink.a, .001), pixel.a);
}
