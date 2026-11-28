extends RefCounted
## Ciel physique, soleil, éclairage global, brouillard volumétrique, reflets.

static func build(parent: Node3D, high_quality: bool) -> Dictionary:
	var we := WorldEnvironment.new()
	var env := Environment.new()

	var sky := Sky.new()
	var ps := PhysicalSkyMaterial.new()
	ps.turbidity = 6.0
	ps.mie_coefficient = 0.004
	ps.sun_disk_scale = 1.5
	ps.ground_color = Color(0.35, 0.32, 0.28)
	ps.energy_multiplier = 1.0
	sky.sky_material = ps
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95

	env.ssao_enabled = true
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color(0.92, 0.94, 1.0)
	env.volumetric_fog_length = 120.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	set_quality(env, high_quality)

	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -140, 0)
	sun.light_energy = 1.4
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_angular_distance = 0.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	parent.add_child(sun)
	return {"env": env, "sun": sun}


## Qualité haute : éclairage global (SDFGI), reflets (SSR), lumière indirecte (SSIL).
static func set_quality(env: Environment, high: bool) -> void:
	env.sdfgi_enabled = high
	env.sdfgi_use_occlusion = true
	env.ssr_enabled = high
	env.ssil_enabled = high
	env.volumetric_fog_enabled = true
