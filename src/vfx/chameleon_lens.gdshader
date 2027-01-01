shader_type canvas_item;
render_mode blend_mix;

// Chameleon Lens Rig shader:
// - Primary path: subtle viewport refraction via hint_screen_texture + rim tint.
// - Fallback path (use_fallback = true): tint/alpha-feather only for low-spec/web GPUs.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float distortion_strength : hint_range(0.0, 0.08, 0.001) = 0.018;
uniform float edge_feather : hint_range(0.01, 0.5, 0.01) = 0.18;
uniform vec4 rim_tint : source_color = vec4(0.75, 0.96, 0.85, 0.45);
uniform float rim_width : hint_range(0.01, 0.4, 0.01) = 0.12;

uniform bool use_fallback = false;
uniform vec4 fallback_tint : source_color = vec4(0.55, 0.85, 0.72, 0.32);

void fragment() {
	vec4 mask_sample = texture(TEXTURE, UV);
	float mask_a = mask_sample.a;
	float feather = max(edge_feather, 0.001);
	float shape_alpha = smoothstep(0.0, feather, mask_a);

	if (shape_alpha <= 0.001) {
		discard;
	}

	float rim_inner = smoothstep(feather, min(1.0, feather + rim_width), mask_a);
	float rim_factor = clamp(shape_alpha - rim_inner, 0.0, 1.0);

	if (use_fallback) {
		vec3 tint_rgb = mix(fallback_tint.rgb, rim_tint.rgb, rim_factor);
		float tint_alpha = shape_alpha * clamp(fallback_tint.a + rim_factor * rim_tint.a, 0.0, 1.0);
		COLOR = vec4(tint_rgb, tint_alpha);
	} else {
		vec2 centered = UV - vec2(0.5);
		vec2 offset = centered * distortion_strength * (1.0 + rim_factor) * shape_alpha;
		vec2 refract_uv = clamp(SCREEN_UV + offset, vec2(0.001), vec2(0.999));
		vec4 bg = texture(screen_texture, refract_uv);
		vec3 final_rgb = mix(bg.rgb, rim_tint.rgb, rim_factor * rim_tint.a);
		COLOR = vec4(final_rgb, shape_alpha);
	}
}
