extends RefCounted

# Calidad visual del campamento nocturno: cielo con estrellas y luna, claro de tierra,
# piedras alrededor de la hoguera, bosque denso, luciernagas, lamparas y cajas.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Tex = preload("res://textures.gd")


static func _unshaded(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.disable_fog = true
	return m


static func sky(root: Node3D, env: Environment, rng: RandomNumberGenerator) -> void:
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.02, 0.04, 0.14)
	sm.sky_horizon_color = Color(0.12, 0.17, 0.34)
	sm.ground_horizon_color = Color(0.06, 0.09, 0.18)
	sm.ground_bottom_color = Color(0.03, 0.05, 0.1)
	sm.sky_curve = 0.25
	var sk := Sky.new()
	sk.sky_material = sm
	env.sky = sk
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.1, 0.2)
	env.fog_density = 0.012
	env.fog_sky_affect = 0.0
	# Estrellas: un solo MultiMesh sin sombreado
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	sph.radial_segments = 4
	sph.rings = 2
	mm.mesh = sph
	mm.instance_count = 220
	for i in 220:
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.12, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var sc: float = rng.randf_range(0.5, 1.4)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sc, sc, sc)), dir * 380.0))
	var st := MultiMeshInstance3D.new()
	st.multimesh = mm
	st.material_override = _unshaded(Color(0.95, 0.95, 1.0))
	st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(st)
	# Luna
	var moon := MeshInstance3D.new()
	var ms := SphereMesh.new()
	ms.radius = 14.0
	ms.height = 28.0
	moon.mesh = ms
	var mmat := _unshaded(Color(0.93, 0.95, 1.0))
	moon.material_override = mmat
	moon.position = Vector3(-120, 170, -260)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(moon)


static func ground(root: Node3D, rng: RandomNumberGenerator) -> void:
	# Claro de tierra alrededor de la hoguera
	var cl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 7.5
	cm.bottom_radius = 7.5
	cm.height = 0.05
	cm.radial_segments = 28
	cl.mesh = cm
	cl.material_override = Tex.mat("dirt", Color(0.36, 0.34, 0.32), 2.0)
	cl.position = Vector3(0, 0.03, 0)
	root.add_child(cl)
	# Anillo de piedras de la hoguera
	for i in 12:
		var a: float = float(i) * TAU / 12.0
		Nature.add("rock", Vector3(cos(a) * 1.35, 0.14, sin(a) * 1.35), Vector3(0.42, 0.3, 0.38), Vector3(0, rng.randf() * 360.0, 0), Color(0.5, 0.48, 0.46))
	# Cenizas y brasas
	Nature.add("cyl", Vector3(0, 0.07, 0), Vector3(1.9, 0.05, 1.9), Vector3.ZERO, Color(0.08, 0.07, 0.07))
	for i2 in 9:
		var an: float = rng.randf() * TAU
		var rr: float = rng.randf_range(0.2, 0.9)
		Nature.add("cube", Vector3(cos(an) * rr, 0.14, sin(an) * rr), Vector3(0.1, 0.06, 0.1), Vector3(0, rng.randf() * 90.0, 0), Color(1.0, 0.35, 0.08))
	# Hierba, flores y piedras sueltas en el borde del claro
	for k in 90:
		var an2: float = rng.randf() * TAU
		var r2: float = rng.randf_range(8.0, 30.0)
		var p := Vector3(cos(an2) * r2, 0, sin(an2) * r2)
		if absf(p.x) < 3.0 and p.z > 8.0:
			continue
		match k % 4:
			0, 1:
				Nature.tuft(p, rng, rng.randf_range(0.8, 1.4))
			2:
				Nature.fern(p, rng, rng.randf_range(0.8, 1.3))
			3:
				Nature.flowers(p, rng)


static func forest(root: Node3D, rng: RandomNumberGenerator) -> void:
	# Tres anillos de arboles mas arbustos y rocas: bosque cerrado
	for ring in 3:
		var rad: float = 21.0 + float(ring) * 8.0
		var n: int = 22 + ring * 8
		for i in n:
			var a: float = float(i) * TAU / float(n) + rng.randf_range(-0.08, 0.08)
			var r: float = rad + rng.randf_range(-2.0, 2.0)
			var p := Vector3(cos(a) * r, 0, sin(a) * r)
			if ring == 0 and absf(p.x) < 3.5 and p.z > 12.0:
				continue
			Nature.lush_tree(root, p, rng, ring == 0, rng.randf_range(1.0, 1.6))
			if i % 2 == 0:
				Nature.bush(p + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), rng, rng.randf_range(0.8, 1.4))
	for k in 10:
		var a2: float = rng.randf() * TAU
		Nature.rock(root, Vector3(cos(a2) * 19.0, 0, sin(a2) * 19.0), Vector3(rng.randf_range(1.2, 2.4), rng.randf_range(0.8, 1.6), rng.randf_range(1.2, 2.2)), rng, true)


static func props(root: Node3D, rng: RandomNumberGenerator) -> void:
	# Cajas y barriles
	for cp in [Vector3(6.0, 0, -7.5), Vector3(7.6, 0, -7.0)]:
		var c: Vector3 = cp
		Zones.tbox(root, c + Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 1.1), "wood", Color(0.85, 0.65, 0.45), 1.0)
	Zones.tbox(root, Vector3(6.7, 1.3, -7.3), Vector3(0.9, 0.8, 0.9), "wood", Color(0.8, 0.6, 0.42), 1.0)
	for bp in [Vector3(5.2, 0, -8.8), Vector3(8.4, 0, -8.4)]:
		var b: Vector3 = bp
		var bm := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.45
		cm.bottom_radius = 0.5
		cm.height = 1.0
		cm.radial_segments = 12
		bm.mesh = cm
		bm.material_override = Tex.mat("wood", Color(0.7, 0.5, 0.35), 1.0)
		bm.position = b + Vector3(0, 0.5, 0)
		root.add_child(bm)
		Zones.wall(root, b + Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.9))
		Zones.deco_box(root, b + Vector3(0, 0.75, 0), Vector3(1.02, 0.06, 1.02), Color(0.2, 0.2, 0.22), Vector3.ZERO, 0.0)
	# Lamparas en poste (3 puntos, luz pequena)
	for lp in [Vector3(-6.5, 0, 6.5), Vector3(6.5, 0, 6.5), Vector3(0, 0, -9.5)]:
		var q: Vector3 = lp
		Zones.deco_box(root, q + Vector3(0, 1.1, 0), Vector3(0.12, 2.2, 0.12), Color(0.3, 0.2, 0.12))
		Zones.deco_box(root, q + Vector3(0, 2.3, 0), Vector3(0.3, 0.34, 0.3), Color(1.0, 0.8, 0.45), Vector3.ZERO, 2.2)
		Zones.deco_box(root, q + Vector3(0, 2.52, 0), Vector3(0.4, 0.06, 0.4), Color(0.18, 0.14, 0.12))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.4)
		l.light_energy = 1.0
		l.omni_range = 7.0
		l.position = q + Vector3(0, 2.3, 0)
		root.add_child(l)


static func fireflies(root: Node3D, rng: RandomNumberGenerator) -> void:
	for i in 26:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.06
		s.height = 0.12
		s.radial_segments = 6
		s.rings = 3
		m.mesh = s
		m.material_override = _unshaded(Color(1.0, 0.95, 0.5))
		var base := Vector3(rng.randf_range(-18, 18), rng.randf_range(0.8, 3.5), rng.randf_range(-18, 12))
		m.position = base
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
		var tw := m.create_tween().set_loops()
		tw.tween_interval(rng.randf() * 2.0)
		var d: float = rng.randf_range(2.5, 4.5)
		tw.tween_property(m, "position", base + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(0.3, 1.0), rng.randf_range(-1.5, 1.5)), d).set_trans(Tween.TRANS_SINE)
		tw.tween_property(m, "position", base, d).set_trans(Tween.TRANS_SINE)
