shader_type spatial;

// Room slabs are horizontal. Use world coordinates across room-batch boundaries.
uniform sampler2D aggregate : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color;
uniform float frequency;
uniform float damp;
varying vec2 slab_uv;
varying vec3 tube_axis;

void vertex() {
	slab_uv = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz * frequency;
	tube_axis = VIEW_MATRIX[0].xyz;
}

void fragment() {
	float r = texture(finish,slab_uv).r;
	float water = damp * (1.0-smoothstep(0.26,0.53,r));
	ALBEDO = texture(aggregate,slab_uv).rgb * tint * (1.0-0.21*water);
	ROUGHNESS = r;
	vec2 slope = texture(grain,slab_uv).rg*2.0-1.0;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(slope.x,0.0,slope.y)*mix(0.29,0.10,water));
}

void light() {
	float nl = max(dot(NORMAL,LIGHT),0.0);
	vec3 radiance = LIGHT_COLOR * (ATTENUATION * nl / PI);
	DIFFUSE_LIGHT += radiance;
	// Approximate the long luminous aperture with a short line in direction
	// space. Head-on handheld lights retain a round highlight. Both use
	// actual light visibility, distance attenuation and scene shadows.
	vec3 delta = reflect(-VIEW,NORMAL)-LIGHT;
	float extent = 0.19*(1.0-smoothstep(0.93,0.995,dot(VIEW,LIGHT)));
	delta -= tube_axis*clamp(dot(delta,tube_axis),-extent,extent);
	float width = 0.034 + 0.96*ROUGHNESS*ROUGHNESS;
	float lobe = 1.0/(1.0+dot(delta,delta)/(width*width));
	float polish = 1.0-smoothstep(0.21,0.72,ROUGHNESS);
	float strength = mix(0.065,1.18,polish*polish);
	SPECULAR_LIGHT += radiance * SPECULAR_AMOUNT * strength * (lobe*lobe+0.19*lobe);
}
