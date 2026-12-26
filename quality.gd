extends RefCounted

# Calidad de imagen comun a todas las zonas: tonos de cine, brillo suave (bloom) en luces
# y objetos emisivos, correccion de color y sombras mas suaves.


static func apply(env: Environment, sun: DirectionalLight3D = null, strength: float = 1.0) -> void:
	# 12: tonos ACES (compensados: ACES oscurece y desatura un poco)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.22
	env.tonemap_white = 6.0
	# 11: resplandor emisivo (lo que supera el umbral brilla)
	env.glow_enabled = true
	env.glow_intensity = 0.75 * strength
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i, i == 2 or i == 4)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.08
	env.adjustment_brightness = 1.0
	if sun != null:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 90.0
		# 5: sombras direccionales suaves (penumbra creciente con la distancia al objeto)
		sun.shadow_blur = 2.4
		sun.light_angular_distance = 1.2
		sun.shadow_bias = 0.04
		sun.shadow_normal_bias = 1.2
