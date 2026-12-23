shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;

void vertex(){
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment(){
	// Inverse distance is affine across a planar face. The second difference
	// rejects flat floors at grazing angles and isolates silhouette breaks.
	vec2 d = vec2(1.0 / 485.0) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	float z = texture(scene_depth, SCREEN_UV).r;
	float x = texture(scene_depth, SCREEN_UV + vec2(d.x,0.0)).r
	        + texture(scene_depth, SCREEN_UV - vec2(d.x,0.0)).r;
	float y = texture(scene_depth, SCREEN_UV + vec2(0.0,d.y)).r
	        + texture(scene_depth, SCREEN_UV - vec2(0.0,d.y)).r;
	vec2 delta = (vec2(x,y) - 2.0*z)/max(z,0.004);
	float outer = smoothstep(0.045,0.32,max(delta.x,delta.y));
	float inner = smoothstep(0.08,0.46,-min(delta.x,delta.y));
	ALBEDO = vec3(0.012,0.009,0.014);
	ALPHA = max(outer*0.64, inner*0.24);
}
