extends RefCounted

# Valle de las Forjas: sendero de roca oscura y brasas que parte de la fuente de la aldea.
# Termina ante una puerta colosal con un ojo grabado (continuara).

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Tex = preload("res://textures.gd")
const Forest = preload("res://forest.gd")
const Fx = preload("res://cavefx.gd")
const Village = preload("res://village.gd")

const PATH := [Vector3(0, 0, 95), Vector3(8, 0, 78), Vector3(-10, 0, 58), Vector3(-14, 0, 36), Vector3(2, 0, 16), Vector3(16, 0, -4), Vector3(8, 0, -30), Vector3(-8, 0, -55), Vector3(-3, 0, -80), Vector3(0, 0, -96)]


static func enemies() -> Array:
	return [
		["v1", Vector3(-9, 0, 56), ["lobo", "jabali"]],
		["v2", Vector3(-14, 0, 33), ["jabali", "arpia", "lobo"]],
		["v3", Vector3(4, 0, 14), ["arpia", "arpia", "jabali"]],
		["v4", Vector3(16, 0, -6), ["lobo", "lobo", "jabali"]],
		["v5", Vector3(9, 0, -32), ["jabali", "jabali", "arpia"]],
		["v6", Vector3(-8, 0, -57), ["lobo", "arpia", "lobo"]],
	]


static func _dpath() -> Array:
	return Village._curve(Array(PATH), 1.5)


static func _near_path(x: float, z: float, r: float, dense: Array) -> bool:
	for p in dense:
		var v: Vector3 = p
		if absf(v.x - x) < r and absf(v.z - z) < r and Vector2(v.x - x, v.z - z).length() < r:
			return true
	return false


static func build(root: Node3D) -> Dictionary:
	Forest.built = false
	var env: Environment = Zones.environment(root, Color(0.55, 0.3, 0.22), Color(0.85, 0.6, 0.5), 0.95, 0.7, Color(1.0, 0.7, 0.45))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.18, 0.3)
	sky_mat.sky_horizon_color = Color(0.95, 0.5, 0.3)
	sky_mat.ground_horizon_color = Color(0.6, 0.35, 0.28)
	sky_mat.ground_bottom_color = Color(0.2, 0.12, 0.12)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.4, 0.3)
	env.fog_density = 0.008
	var rng := RandomNumberGenerator.new()
	rng.seed = 2077
	var dense: Array = _dpath()
	# Suelo oscuro, muros invisibles y acantilados laterales
	Zones.tbox(root, Vector3(0, -0.5, -5), Vector3(130, 1, 220), "rock", Color(0.55, 0.42, 0.38), 6.0)
	Zones.wall(root, Vector3(0, 6, 106), Vector3(130, 12, 1))
	Zones.wall(root, Vector3(0, 6, -112), Vector3(130, 12, 1))
	Zones.wall(root, Vector3(-65, 6, -5), Vector3(1, 12, 220))
	Zones.wall(root, Vector3(65, 6, -5), Vector3(1, 12, 220))
	for sx in [-1.0, 1.0]:
		var s: float = sx
		for k in 14:
			var z: float = 100.0 - float(k) * 15.5
			var h: float = rng.randf_range(10.0, 22.0)
			Zones.tbox(root, Vector3(s * (60.0 + rng.randf() * 3.0), h * 0.5 - 1.0, z), Vector3(rng.randf_range(8.0, 14.0), h, rng.randf_range(12.0, 18.0)), "rock", Color(0.5, 0.36, 0.32).lerp(Color(0.35, 0.28, 0.3), rng.randf()), 3.0)
	# Camino de tierra quemada con huellas y piedras de borde
	Village._road(root, Array(PATH), 5.0)
	for k in range(0, dense.size() - 1, 2):
		var a: Vector3 = dense[k]
		var b: Vector3 = dense[k + 1]
		var dv: Vector3 = b - a
		var perp := Vector3(dv.z, 0, -dv.x).normalized()
		for side in [-1.0, 1.0]:
			var sd: float = side
			if rng.randf() < 0.7:
				var rp: Vector3 = a + perp * sd * rng.randf_range(2.8, 3.8)
				var rs: float = rng.randf_range(0.3, 0.9)
				Nature.add("rock", rp + Vector3(0, rs * 0.4, 0), Vector3(rs, rs * 0.8, rs), Vector3(0, rng.randf() * 180.0, 0), Color(0.3, 0.24, 0.24).lerp(Color(0.5, 0.38, 0.34), rng.randf()))
	# Rocas, peñascos, arboles secos, manchas de ceniza, grietas y charcos de lava
	var placed: int = 0
	var tries: int = 0
	while placed < 170 and tries < 2000:
		tries += 1
		var x: float = rng.randf_range(-62.0, 62.0)
		var z2: float = rng.randf_range(-108.0, 104.0)
		if _near_path(x, z2, 4.5, dense):
			continue
		var q: float = rng.randf()
		if q < 0.4:
			var s2: float = rng.randf_range(0.8, 3.2)
			Nature.add("rock", Vector3(x, s2 * 0.5, z2), Vector3(s2 * 1.2, s2, s2 * 1.1), Vector3(0, rng.randf() * 180.0, 0), Color(0.3, 0.24, 0.24).lerp(Color(0.55, 0.4, 0.36), rng.randf()))
			if s2 > 2.0:
				Nature.collider(root, Vector3(x, 0, z2), s2 * 0.9, 2.5)
		elif q < 0.65:
			_dead_tree(root, Vector3(x, 0, z2), rng)
		elif q < 0.85:
			Nature.add("blob", Vector3(x, 0.012 + float(placed % 9) * 0.0008, z2), Vector3(rng.randf_range(2.0, 5.0), 0.012, rng.randf_range(2.0, 5.0)), Vector3(0, rng.randf() * 180.0, 0), Color(0.12, 0.09, 0.1))
		else:
			_lava_pool(root, Vector3(x, 0, z2), rng)
		placed += 1
	# Grietas brillantes en el suelo
	for k in 40:
		var gx: float = rng.randf_range(-60.0, 60.0)
		var gz: float = rng.randf_range(-105.0, 100.0)
		if _near_path(gx, gz, 4.0, dense):
			continue
		var ang: float = rng.randf() * 360.0
		for j in 4:
			Fx.glow("cube", Vector3(gx + cos(deg_to_rad(ang)) * float(j) * 1.4, 0.03, gz + sin(deg_to_rad(ang)) * float(j) * 1.4), Vector3(0.15, 0.03, 1.6), Vector3(0, ang + rng.randf_range(-20, 20), 0), Color(1.0, 0.45, 0.12))
	# Montanas volcanicas alrededor
	for vd in [[Vector3(-125, -3, 25), 46.0, 60.0], [Vector3(125, -3, -25), 48.0, 66.0], [Vector3(5, -3, -195), 70.0, 78.0], [Vector3(15, -3, 195), 54.0, 50.0], [Vector3(-110, -3, -120), 40.0, 48.0], [Vector3(110, -3, 120), 40.0, 44.0]]:
		_volcano(root, vd[0], vd[1], vd[2])
	# Crestas dentadas sobre los acantilados laterales
	for sx3 in [-1.0, 1.0]:
		var s3: float = sx3
		for k in 34:
			var sh: float = rng.randf_range(4.0, 11.0)
			Nature.add("cone", Vector3(s3 * rng.randf_range(58.0, 63.0), 14.0 + sh * 0.5 + rng.randf_range(-3.0, 6.0), 104.0 - float(k) * 6.3), Vector3(rng.randf_range(2.0, 4.0), sh, rng.randf_range(2.0, 4.0)), Vector3(rng.randf_range(-6, 6), rng.randf() * 90.0, rng.randf_range(-6, 6)), Color(0.1, 0.07, 0.07).lerp(Color(0.2, 0.13, 0.12), rng.randf()))
	Nature.clouds(rng, 8)
	# Antorchas del camino
	for k in range(6, dense.size() - 6, 13):
		var a2: Vector3 = dense[k]
		var b2: Vector3 = dense[k + 1]
		var d2: Vector3 = b2 - a2
		var pr := Vector3(d2.z, 0, -d2.x).normalized()
		var sg: float = 1.0 if (k / 13) % 2 == 0 else -1.0
		Fx.brazier(root, a2 + pr * sg * 3.6, Color(1.0, 0.5, 0.2), (k / 13) % 3 == 0, 1.0)
	# Yunques, bloques ciclopeos y herramientas gigantes abandonadas
	for k in 9:
		var t: float = rng.randf()
		var base: Vector3 = _pt(dense, t)
		var off := Vector3(rng.randf_range(7.0, 16.0) * (1.0 if k % 2 == 0 else -1.0), 0, rng.randf_range(-3.0, 3.0))
		_anvil(root, base + off, rng)
	for k in 6:
		var bp: Vector3 = _pt(dense, 0.15 + float(k) * 0.14) + Vector3(rng.randf_range(9.0, 20.0) * (1.0 if k % 2 == 1 else -1.0), 0, 0)
		var bs: float = rng.randf_range(2.5, 4.5)
		Zones.tbox(root, bp + Vector3(0, bs * 0.5, 0), Vector3(bs * 1.4, bs, bs * 1.2), "rock", Color(0.6, 0.5, 0.45), 2.0)
		Nature.add("cube", bp + Vector3(0, bs + 0.1, 0), Vector3(bs * 1.5, 0.2, bs * 1.3), Vector3(0, 5, 0), Color(0.45, 0.35, 0.32))
	# Columnas de humo lejanas (finas y oscuras, detras de los acantilados)
	for k in 5:
		var sx2: float = rng.randf_range(-45.0, 45.0)
		var sz2: float = rng.randf_range(-100.0, -70.0)
		for j in 6:
			var fj: float = float(j)
			Nature.add("blob", Vector3(sx2 + sin(fj) * 1.2, 25.0 + fj * 5.5, sz2 - 20.0), Vector3(1.6 + fj * 0.9, 2.6, 1.6 + fj * 0.9), Vector3.ZERO, Color(0.22, 0.18, 0.22).lerp(Color(0.42, 0.34, 0.38), fj / 6.0))
	# Cofre escondido
	Zones.chest(root, Vector3(-44, 0, 22), "val_c1", 90.0)
	for k in 8:
		var a3: float = float(k) * TAU / 8.0
		var rs3: float = rng.randf_range(1.6, 2.4)
		if k == 6 or k == 7:
			continue
		Nature.add("rock", Vector3(-44 + cos(a3) * 4.2, rs3 * 0.5, 22 + sin(a3) * 4.2), Vector3(rs3, rs3 * 1.1, rs3), Vector3(0, rng.randf() * 180.0, 0), Color(0.4, 0.3, 0.28))
		Nature.collider(root, Vector3(-44 + cos(a3) * 4.2, 0, 22 + sin(a3) * 4.2), rs3 * 0.85, 2.5)
	# Puerta colosal del final
	_gate(root)
	# Portal de vuelta a la aldea
	Zones.portal(root, Vector3(0, 0, 100.0), "village", "Volver a la aldea", Color(0.9, 0.8, 0.4))
	Fx.particles(root, Vector3(0, 6, 0), Vector3(60, 6, 105), Color(1.0, 0.55, 0.2), 110, 0.5, 0.05, 8.0)
	for lp in [Vector3(0, 8, 60), Vector3(0, 8, 10), Vector3(0, 8, -40)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.65, 0.4)
		l.light_energy = 0.7
		l.omni_range = 40.0
		l.position = lp
		root.add_child(l)
	Nature.flush(root)
	Fx.flush_glow(root)
	return {"spawn": Vector3(0, 1.1, 92.0)}


static func _pt(dense: Array, t: float) -> Vector3:
	return dense[clampi(int(t * float(dense.size() - 1)), 0, dense.size() - 1)]


static func _volcano(root: Node3D, pos: Vector3, r: float, h: float) -> void:
	var mc := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.top_radius = r * 0.16
	mm.bottom_radius = r
	mm.height = h
	mm.radial_segments = 9
	mc.mesh = mm
	mc.material_override = Tex.mat("rock", Color(0.2, 0.15, 0.15), 5.0)
	mc.position = pos + Vector3(0, h * 0.5, 0)
	root.add_child(mc)
	var cr := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 0.15
	cm.bottom_radius = r * 0.15
	cm.height = 0.6
	cm.radial_segments = 9
	cr.mesh = cm
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(1.0, 0.4, 0.1)
	lm.emission_enabled = true
	lm.emission = Color(1.0, 0.4, 0.1)
	lm.emission_energy_multiplier = 2.2
	cr.material_override = lm
	cr.position = pos + Vector3(0, h + 0.05, 0)
	cr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cr)


static func _dead_tree(root: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var h: float = rng.randf_range(3.0, 6.5)
	Nature.add("cyl", pos + Vector3(0, h * 0.5, 0), Vector3(0.35, h, 0.35), Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)), Color(0.14, 0.1, 0.1))
	for k in rng.randi_range(2, 4):
		var y: float = h * rng.randf_range(0.5, 0.95)
		var a: float = rng.randf() * 360.0
		Nature.add("cyl", pos + Vector3(cos(deg_to_rad(a)) * 0.8, y, sin(deg_to_rad(a)) * 0.8), Vector3(0.12, 1.8, 0.12), Vector3(0, -a, 55), Color(0.16, 0.12, 0.11))
	Nature.collider(root, pos, 0.4, h)


static func _lava_pool(root: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var r: float = rng.randf_range(1.6, 3.4)
	Nature.add("rock", pos + Vector3(0, 0.1, 0), Vector3(r * 1.25, 0.25, r * 1.25), Vector3.ZERO, Color(0.14, 0.11, 0.12))
	Fx.glow("cyl", pos + Vector3(0, 0.26, 0), Vector3(r * 0.95, 0.04, r * 0.95), Vector3.ZERO, Color(1.0, 0.45, 0.1))
	Fx.glow("cyl", pos + Vector3(0, 0.29, 0), Vector3(r * 0.55, 0.04, r * 0.55), Vector3.ZERO, Color(1.0, 0.8, 0.3))
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, 0.5, 0)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r * 1.1
	sh.height = 1.0
	cs.shape = sh
	body.add_child(cs)
	root.add_child(body)
	if rng.randf() < 0.4:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.5, 0.2)
		l.light_energy = 1.0
		l.omni_range = 9.0
		l.position = pos + Vector3(0, 1.2, 0)
		root.add_child(l)


static func _anvil(root: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees = Vector3(0, rng.randf() * 360.0, 0)
	root.add_child(g)
	var iron := Color(0.2, 0.2, 0.24)
	Zones.box(g, Vector3(0, 0.6, 0), Vector3(1.3, 1.2, 1.3), Color(0.3, 0.24, 0.2))
	Zones.box(g, Vector3(0, 1.4, 0), Vector3(2.4, 0.5, 1.0), iron)
	Zones.deco_box(g, Vector3(1.4, 1.5, 0), Vector3(0.8, 0.25, 0.6), iron, Vector3(0, 0, -15))
	Zones.deco_box(g, Vector3(0, 1.72, 0), Vector3(2.4, 0.06, 0.9), Color(0.35, 0.35, 0.4))
	# Martillo gigante apoyado
	Zones.deco_box(g, Vector3(-2.2, 1.0, 1.5), Vector3(0.25, 2.4, 0.25), Color(0.4, 0.28, 0.16), Vector3(0, 0, 70))
	Zones.deco_box(g, Vector3(-3.4, 1.45, 1.5), Vector3(0.7, 1.0, 0.9), iron, Vector3(0, 0, 70))
	if rng.randf() < 0.5:
		Fx.glow("cube", pos + Vector3(0, 1.8, 0), Vector3(1.4, 0.05, 0.5), Vector3.ZERO, Color(1.0, 0.55, 0.15))


static func _gate(root: Node3D) -> void:
	var z: float = -106.0
	var stone := Color(0.45, 0.36, 0.34)
	Zones.tbox(root, Vector3(-26, 11, z), Vector3(36, 22, 6), "rock", stone, 3.0)
	Zones.tbox(root, Vector3(26, 11, z), Vector3(36, 22, 6), "rock", stone, 3.0)
	Zones.tbox(root, Vector3(0, 18, z), Vector3(20, 8, 6), "rock", stone, 3.0)
	# Hojas de la puerta
	for sx in [-1.0, 1.0]:
		var s: float = sx
		Zones.tbox(root, Vector3(s * 4.6, 7, z + 2.4), Vector3(9.0, 14.0, 1.2), "wood", Color(0.35, 0.25, 0.2), 1.5)
		for k in 4:
			Zones.deco_box(root, Vector3(s * 4.6, 2.0 + float(k) * 3.4, z + 3.1), Vector3(9.0, 0.5, 0.2), Color(0.18, 0.18, 0.22))
		for k in 5:
			for j in 3:
				Nature.add("blob", Vector3(s * (1.0 + float(k) * 1.8), 2.0 + float(j) * 3.4, z + 3.3), Vector3(0.22, 0.22, 0.2), Vector3.ZERO, Color(0.55, 0.45, 0.25))
	# Ojo grabado y brillante sobre la puerta
	Zones.deco_box(root, Vector3(0, 17.5, z + 3.1), Vector3(7.0, 3.4, 0.2), Color(0.12, 0.1, 0.12))
	var iris := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.4
	cm.bottom_radius = 1.4
	cm.height = 0.2
	cm.radial_segments = 20
	iris.mesh = cm
	iris.material_override = Zones.mat(Color(1.0, 0.55, 0.15), 2.6)
	iris.position = Vector3(0, 17.5, z + 3.25)
	iris.rotation_degrees = Vector3(90, 0, 0)
	root.add_child(iris)
	Zones.deco_box(root, Vector3(0, 17.5, z + 3.4), Vector3(0.5, 2.4, 0.1), Color(0.05, 0.03, 0.03))
	var el := OmniLight3D.new()
	el.light_color = Color(1.0, 0.55, 0.2)
	el.light_energy = 2.0
	el.omni_range = 30.0
	el.position = Vector3(0, 14, z + 8)
	root.add_child(el)
	# Pebeteros gigantes
	for sx2 in [-1.0, 1.0]:
		Fx.brazier(root, Vector3(sx2 * 9.0, 0, z + 8.0), Color(1.0, 0.5, 0.15), true, 2.4)
	# Escalones y cadenas
	Zones.tbox(root, Vector3(0, 0.3, z + 6.5), Vector3(24, 0.6, 5), "rock", Color(0.5, 0.4, 0.38), 2.0)
	Zones.tbox(root, Vector3(0, 0.15, z + 10.0), Vector3(30, 0.3, 3), "rock", Color(0.5, 0.4, 0.38), 2.0)
	Zones.interact(root, Vector3(0, 0, z + 12.0), "gate2", "forja", "EXAMINAR", "")
