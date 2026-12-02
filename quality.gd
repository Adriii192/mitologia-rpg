extends RefCounted

# Calidad de imagen comun a todas las zonas: tonos de cine, brillo suave (bloom) en luces
# y objetos emisivos, correccion de color y sombras mas suaves.


static func apply(env: Environment, sun: DirectionalLight3D = null, strength: float = 1.0) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_intensity = 0.6 * strength
	env.glow_strength = 0.95
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i, i == 2 or i == 4)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.14
	env.adjustment_brightness = 1.0
	if sun != null:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 90.0
		sun.shadow_blur = 1.6
		sun.shadow_bias = 0.04
		sun.shadow_normal_bias = 1.2
