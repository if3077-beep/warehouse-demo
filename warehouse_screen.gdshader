shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float pixel_height : hint_range(240.0, 720.0, 1.0) = 418.0;
uniform bool visor = true;
uniform float light_level : hint_range(0.0,1.0) = 0.0;

float grain_at(vec2 pixel, float frame) {
	vec3 hash = fract(vec3(pixel.xyx) * 0.1031 + frame * vec3(0.028, 0.031, 0.027));
	hash += dot(hash, hash.yzx + 33.33);
	return fract((hash.x + hash.y) * hash.z);
}

void fragment() {
	vec2 p = SCREEN_UV*2.0-1.0;
	vec2 grid = floor(min(1.0, pixel_height*SCREEN_PIXEL_SIZE.y)/SCREEN_PIXEL_SIZE);
	vec2 cell = floor(SCREEN_UV*grid);
	vec2 uv = (cell+0.5)/grid;
	float rim = smoothstep(0.48,1.55,dot(p,p));
	float lod = max(0.0,log2(1.0/(SCREEN_PIXEL_SIZE.y*pixel_height)));
	vec3 raw = textureLod(scene_color,uv,0.0).rgb;
	vec3 soft = textureLod(scene_color,SCREEN_UV,lod+rim*1.05).rgb;
	vec3 color = mix(raw,soft,0.16+rim*0.56);
	float luma = dot(color,vec3(0.25,0.66,0.09));
	float light = visor ? light_level : 0.7;
	float exposed = smoothstep(0.015,0.17,luma);
	float mid = smoothstep(0.01,0.31,luma)*(1.0-smoothstep(0.42,0.94,luma));
	// Blue-violet ambient fill and warm, slightly bleached painted surfaces.
	color = mix(vec3(luma),color,0.76);
	color += vec3(0.054,0.050,0.065)*light*(1.0-smoothstep(0.0,0.42,luma));
	color += vec3(0.076,0.065,0.061)*mid*light;
	color *= mix(vec3(0.97,0.987,1.035),vec3(1.08,1.018,0.955),smoothstep(0.13,0.71,luma));
	vec3 spread = textureLod(scene_color,SCREEN_UV,lod+3.0).rgb;
	vec3 veil = textureLod(scene_color,SCREEN_UV,lod+5.1).rgb;
	color += max(spread-0.49,vec3(0.0))*0.44 + max(veil-0.29,vec3(0.0))*0.22;
	color += veil*vec3(0.062,0.055,0.051)*light;
	float grain = grain_at(cell,floor(TIME*10.0))-0.5;
	color += grain*(0.003+0.016*exposed);
	color = mix(color,floor(color*33.0+0.5)/33.0,0.30);
	color *= 1.0-rim*0.17;
	if (visor) {
		// Moulded rubber seal and a diffuse reflection on its inside lip.
		float brow = SCREEN_UV.y - (0.065 - 0.068*p.x*p.x + 0.048*pow(abs(p.x),8.0));
		float bridge = 0.093*exp(-9.0*p.x*p.x)+0.042*pow(abs(p.x),6.0);
		float chin = 1.0-SCREEN_UV.y-bridge;
		float gap = min(chin,brow);
		float lip = exp(-abs(gap+0.003)*74.0);
		vec3 rubber = vec3(0.009,0.009,0.012)+lip*(0.043+0.69*veil)*mix(vec3(0.61,0.69,0.75),vec3(1.08,0.82,0.65),step(chin,brow));
		float reflection = exp(-abs(chin+0.019)*46.0-10.0*p.x*p.x);
		rubber += vec3(1.0,0.79,0.74)*reflection*min(0.68,light*0.18+veil.r*1.15);
		color = mix(rubber,color,smoothstep(-0.014,0.031,gap));
	}
	COLOR = vec4(clamp(color,0.0,1.0),1.0);
}
