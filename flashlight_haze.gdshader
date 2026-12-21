shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform float beam_range = 16.0;
uniform float outer_cos = 0.695;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
	// Compatibility uses OpenGL's [-1, 1] clip-space depth.
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth * 2.0 - 1.0);
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 hit = view.xyz / max(abs(view.w), 0.00001);
	vec3 ray = normalize(hit);
	float distance = min(length(hit), beam_range);
	float cone = smoothstep(outer_cos, 0.974, -ray.z);
	float scatter = (1.0 - exp(-max(distance - 0.45, 0.0) * 0.075)) * cone;
	ALBEDO = vec3(0.82, 0.85, 0.83);
	ALPHA = scatter * 0.037;
}
