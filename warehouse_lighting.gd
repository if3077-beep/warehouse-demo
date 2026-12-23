extends RefCounted

static func create_environment(ambient_energy: float, low_light_camera: bool = false) -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#0a1217")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#acbdc8") if not low_light_camera else Color("#c0cdcc")
	environment.ambient_light_energy = ambient_energy

	# Godot 4.8's Compatibility renderer supports the simplified screen-space AO.
	environment.ssao_enabled = true
	environment.ssao_radius = 0.82
	environment.ssao_intensity = 1.48
	environment.ssao_power = 1.22
	environment.ssao_light_affect = 0.20

	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = 2.65
	environment.fog_depth_end = 19.0
	environment.fog_depth_curve = 0.93
	environment.fog_density = 0.44
	environment.fog_light_color = Color("#162430") if not low_light_camera else Color("#344744")
	environment.fog_light_energy = 0.40

	environment.glow_enabled = true
	environment.glow_intensity = 0.30
	environment.glow_strength = 0.67
	environment.glow_bloom = 0.045
	return environment


static func apply_facility_state(environment: Environment, enabled: bool) -> void:
	environment.ambient_light_energy = 0.141 if enabled else 0.032
	environment.fog_light_color = Color("#53626f") if enabled else Color("#0b131c")
	environment.fog_light_energy = 0.49 if enabled else 0.30


static func industrial_spot(point: Vector3, tint: Color, energy: float, casts_shadow: bool) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.position = point
	light.rotation.x = -PI / 2.0
	light.light_color = tint
	light.light_energy = energy * 1.53
	light.light_specular = 0.86
	light.spot_range = 6.8
	light.spot_angle = 49.0
	light.spot_attenuation = 0.96
	light.spot_angle_attenuation = 1.33
	light.shadow_enabled = casts_shadow
	light.shadow_bias = 0.065
	light.shadow_normal_bias = 0.62
	light.shadow_blur = 1.35
	return light


# A short, unshadowed bounce around the fixture lifts its casing and nearby ceiling.
# The direct spotlight is still responsible for the light pool and its shadows.
static func luminaire_bounce(tint: Color, direct_energy: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0, -0.15)
	light.light_color = tint.lerp(Color("#d2dbe1"), 0.28)
	light.light_energy = minf(0.43, direct_energy * 0.25)
	light.omni_range = 2.95
	light.omni_attenuation = 1.48
	light.light_specular = 0.09
	light.shadow_enabled = false
	return light


static func emergency_spot(point: Vector3) -> SpotLight3D:
	var light := industrial_spot(point, Color("#d96652"), 1.96, false)
	light.spot_range = 3.7
	light.spot_angle = 52.0
	return light
