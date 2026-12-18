shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_nearest;
uniform float pixel_height : hint_range(240.0, 720.0, 1.0) = 480.0;

float grain_at(vec2 pixel, float frame) {
	vec3 hash = fract(vec3(pixel.xyx) * 0.1031 + frame * vec3(0.028, 0.031, 0.027));
	hash += dot(hash, hash.yzx + 33.33);
	return fract((hash.x + hash.y) * hash.z);
}

void fragment() {
	vec2 display_size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 sample_size = floor(display_size * min(1.0, pixel_height / display_size.y));
	vec2 pixel = floor(SCREEN_UV * sample_size);
	vec3 coarse = texture(scene_color, (pixel + 0.5) / sample_size).rgb;
	vec3 base = mix(coarse, texture(scene_color, SCREEN_UV).rgb, 0.36);

	float luminance = dot(base, vec3(0.2126, 0.7152, 0.0722));
	vec3 graded = mix(vec3(luminance), base, 0.91);
	graded += vec3(-0.005, 0.004, 0.004) * (1.0 - smoothstep(0.1, 0.52, luminance));

	float grain = grain_at(pixel, floor(TIME * 12.0)) - 0.5;
	vec3 dithered = floor(max(graded + grain * 0.025, vec3(0.0)) * 36.0 + 0.5) / 36.0;
	graded = mix(graded, dithered, 0.57);

	vec2 edge = SCREEN_UV * 2.0 - 1.0;
	float falloff = 1.0 - 0.15 * smoothstep(0.33, 1.48, dot(edge, edge));
	COLOR = vec4(max(graded * falloff, vec3(0.0)), 1.0);
}
