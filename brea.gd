extends RefCounted

# Marismas de Brea: prueba de peligros.
# Tramo A: pozas de brea que frenan. Tramo B: pasarela sobre el lago con chorros de fuego
# y saltos. Tramo C: losas que se hunden entre llamas. Jefe: Golem de brea.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Tex = preload("res://textures.gd")
const Fx = preload("res://cavefx.gd")


static func enemies() -> Array:
	return [["golem", Vector3(0, 0, -70), ["golem"]]]


static func build(root: Node3D) -> Dictionary:
	var env: Environment = Zones.environment(root, Color(0.32, 0.2, 0.22), Color(0.55, 0.42, 0.4), 0.75, 0.9, Color(1.0, 0.62, 0.38))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.2, 0.38)
	sky_mat.sky_horizon_color = Color(0.95, 0.5, 0.3)
	sky_mat.ground_horizon_color = Color(0.7, 0.4, 0.3)
	sky_mat.ground_bottom_color = Color(0.15, 0.1, 0.12)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.42, 0.32)
	env.fog_density = 0.004
	var rng := RandomNumberGenerator.new()
	rng.seed = 6061
	# ---------- Lago de brea (fondo) ----------
	var lake := Zones.deco_box(root, Vector3(0, -0.45, -10), Vector3(68, 0.1, 190), Color(0.05, 0.045, 0.055))
	lake.name = "TarLake"
	(lake.material_override as StandardMaterial3D).roughness = 0.5
	for k in 34:
		var bp := Vector3(rng.randf_range(-30.0, 30.0), -0.4, rng.randf_range(-88.0, 40.0))
		var bub := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(0.25, 0.6)
		sm.height = sm.radius * 1.2
		bub.mesh = sm
		bub.material_override = Zones.mat(Color(0.08, 0.07, 0.08))
		bub.position = bp
		root.add_child(bub)
		var tw := bub.create_tween().set_loops()
		tw.tween_interval(rng.randf_range(0.0, 3.0))
		tw.tween_property(bub, "scale", Vector3(1.4, 1.8, 1.4), 1.2)
		tw.tween_property(bub, "scale", Vector3(0.05, 0.05, 0.05), 0.3)
		tw.tween_interval(rng.randf_range(0.5, 2.0))
	# Muros invisibles y fondo
	Zones.wall(root, Vector3(-34.5, 3, -10), Vector3(1, 8, 190))
	Zones.wall(root, Vector3(34.5, 3, -10), Vector3(1, 8, 190))
	Zones.wall(root, Vector3(0, 3, -93.5), Vector3(70, 8, 1))
	Zones.wall(root, Vector3(0, 3, 73.5), Vector3(70, 8, 1))
	# ---------- Tramo A: ribera con pozas ----------
	Zones.tbox(root, Vector3(0, -0.5, 57), Vector3(68, 1, 32), "dirt", Color(0.36, 0.3, 0.28), 4.0)
	_pool(root, Vector3(-14, 0, 52), Vector3(9, 0, 7))
	_pool(root, Vector3(13, 0, 59), Vector3(11, 0, 8))
	_pool(root, Vector3(1, 0, 46), Vector3(7, 0, 3.5))
	_pool(root, Vector3(-18, 0, 65), Vector3(8, 0, 4))
	Zones.portal(root, Vector3(0, 0, 69.0), "puerto", "Volver al puerto", Color(0.35, 0.7, 1.0))
	for k in 14:
		var tp := Vector3(rng.randf_range(-30.0, 30.0), 0, rng.randf_range(42.0, 72.0))
		if Vector2(tp.x, tp.z - 62.0).length() < 8.0 or Vector2(tp.x, tp.z - 48.0).length() < 6.0:
			continue
		_dead_tree(root, tp, rng)
	for k in 10:
		var rp := Vector3(rng.randf_range(-30.0, 30.0), 0.0, rng.randf_range(42.0, 72.0))
		if Vector2(rp.x, rp.z - 62.0).length() < 8.0:
			continue
		Nature.rock(root, rp, Vector3(rng.randf_range(1.0, 2.2), rng.randf_range(0.8, 1.6), rng.randf_range(1.0, 2.2)), rng, true)
	Fx.brazier(root, Vector3(-5, 0, 66), Color(1.0, 0.55, 0.2), true, 1.3)
	Fx.brazier(root, Vector3(5, 0, 66), Color(1.0, 0.55, 0.2), false, 1.3)
	# ---------- Tramo B: pasarela con chorros de fuego ----------
	_plank(root, Vector3(0, 0, 34), 8.0)
	_plank(root, Vector3(0, 0, 21), 12.0)
	_plank(root, Vector3(0, 0, 10.5), 3.0)
	_flame(root, Vector3(0, 0, 34), 0.0)
	_flame(root, Vector3(0, 0, 24), 1.2)
	_flame(root, Vector3(0, 0, 18), 2.4)
	# Isla del cofre (salto lateral)
	Zones.tbox(root, Vector3(6.2, -0.5, 29), Vector3(3.2, 1, 3.2), "rock", Color(0.5, 0.45, 0.45), 2.0)
	Zones.chest(root, Vector3(6.4, 0, 29), "brea_c1", 90.0)
	# Descanso 1
	_rest(root, Vector3(0, 0, 1), 16.0, 12.0)
	# ---------- Tramo C: losas que se hunden ----------
	var cx: Array = [1.5, -1.5, 1.5, -1.5, 0.0]
	var cz: Array = [-8.0, -13.6, -19.2, -24.8, -30.4]
	for i in 5:
		var crumble: bool = (i == 0 or i == 2 or i == 3)
		_slab(root, Vector3(float(cx[i]), 0, float(cz[i])), crumble)
		if not crumble:
			_flame(root, Vector3(float(cx[i]), 0, float(cz[i])), 0.6 + float(i) * 0.9)
	_rest(root, Vector3(0, 0, -40), 16.0, 12.0)
	# ---------- Arena del Golem ----------
	Zones.tbox(root, Vector3(0, -0.5, -69), Vector3(50, 1, 46), "dirt", Color(0.3, 0.25, 0.24), 4.0)
	_pool(root, Vector3(-17, 0, -60), Vector3(7, 0, 8))
	_pool(root, Vector3(17, 0, -76), Vector3(7, 0, 8))
	_pool(root, Vector3(-16, 0, -82), Vector3(6, 0, 5))
	_pool(root, Vector3(17, 0, -56), Vector3(6, 0, 4))
	for k in 8:
		var a: float = float(k) * TAU / 8.0 + 0.2
		_dead_tree(root, Vector3(cos(a) * 21.0, 0, -69.0 + sin(a) * 19.0), rng)
	for k in 6:
		var ax: float = -22.0 + float(k) * 8.8
		Fx.brazier(root, Vector3(ax, 0, -90.5), Color(1.0, 0.5, 0.15), k % 2 == 0, 1.5)
	Zones.portal(root, Vector3(0, 0, -89.0), "puerto", "Volver al puerto", Color(0.35, 0.7, 1.0))
	# Fondo: montañas negras
	for k in 7:
		var mh: float = 38.0 + float(k % 3) * 12.0
		var mc := MeshInstance3D.new()
		var mm := CylinderMesh.new()
		mm.top_radius = 2.0
		mm.bottom_radius = 24.0
		mm.height = mh
		mm.radial_segments = 7
		mc.mesh = mm
		mc.material_override = Tex.mat("rock", Color(0.18, 0.14, 0.17), 4.0)
		mc.position = Vector3(-96.0 + float(k) * 32.0, mh * 0.5 - 4.0, -128.0 - float(k % 2) * 14.0)
		root.add_child(mc)
	Nature.flush(root)
	return {"spawn": Vector3(0, 1.1, 66.0)}


static func _pool(root: Node3D, c: Vector3, half: Vector3) -> void:
	var n := Node3D.new()
	n.position = c
	n.add_to_group("tar")
	n.set_meta("half", Vector3(half.x, 0, half.z))
	root.add_child(n)
	var m := Zones.deco_box(n, Vector3(0, 0.03, 0), Vector3(half.x * 2.0, 0.05, half.z * 2.0), Color(0.04, 0.035, 0.045))
	(m.material_override as StandardMaterial3D).roughness = 0.7
	for k in 3:
		var bub := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.45
		bub.mesh = sm
		bub.material_override = Zones.mat(Color(0.08, 0.07, 0.08))
		bub.position = Vector3((float(k) - 1.0) * half.x * 0.5, 0.05, (float(k % 2) - 0.5) * half.z)
		n.add_child(bub)
		var tw := bub.create_tween().set_loops()
		tw.tween_interval(float(k) * 0.9)
		tw.tween_property(bub, "scale", Vector3(1.4, 1.8, 1.4), 1.0)
		tw.tween_property(bub, "scale", Vector3(0.05, 0.05, 0.05), 0.25)
		tw.tween_interval(1.2)


static func _plank(root: Node3D, c: Vector3, length: float) -> void:
	Zones.tbox(root, c + Vector3(0, -0.2, 0), Vector3(2.6, 0.4, length), "wood", Color(0.5, 0.38, 0.28), 1.4)
	for k in int(length / 1.2):
		Zones.deco_box(root, c + Vector3(0, 0.02, -length * 0.5 + 0.6 + float(k) * 1.2), Vector3(2.7, 0.04, 0.08), Color(0.15, 0.1, 0.08))
	for sx in [-1.0, 1.0]:
		for k in int(length / 4.0) + 1:
			Zones.deco_box(root, c + Vector3(sx * 1.4, 0.4, -length * 0.5 + 0.3 + float(k) * 4.0), Vector3(0.2, 1.0, 0.2), Color(0.3, 0.22, 0.15))


static func _slab(root: Node3D, c: Vector3, crumble: bool) -> void:
	var body := StaticBody3D.new()
	body.position = c + Vector3(0, -0.3, 0)
	var size := Vector3(3.0, 0.6, 3.0)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Tex.mat("rock", Color(0.5, 0.3, 0.25) if crumble else Color(0.36, 0.34, 0.36), 1.5)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	var top := Zones.deco_box(body, Vector3(0, 0.32, 0), Vector3(3.1, 0.04, 3.1), Color(1.0, 0.4, 0.1) if crumble else Color(0.25, 0.23, 0.25), Vector3.ZERO, 0.7 if crumble else 0.0)
	top.name = "Top"
	if crumble:
		body.add_to_group("crumble")
		body.set_meta("t", 0.0)
		body.set_meta("down", 0.0)
		body.set_meta("half", 0.3)
	root.add_child(body)


static func _flame(root: Node3D, c: Vector3, phase: float) -> void:
	var n := Node3D.new()
	n.position = c
	n.add_to_group("flames")
	n.set_meta("phase", phase)
	root.add_child(n)
	Zones.cylinder(n, Vector3(0, 0.1, 0), 0.5, 0.2, Color(0.15, 0.12, 0.12))
	var jet := Node3D.new()
	jet.name = "Jet"
	jet.scale = Vector3(0.05, 0.05, 0.05)
	n.add_child(jet)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.9
	cm.height = 3.2
	cm.radial_segments = 8
	cone.mesh = cm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.45, 0.1)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.4, 0.05)
	fm.emission_energy_multiplier = 2.6
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone.material_override = fm
	cone.position = Vector3(0, 1.7, 0)
	jet.add_child(cone)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.15)
	l.light_energy = 0.8
	l.omni_range = 7.0
	l.position = Vector3(0, 1.5, 0)
	n.add_child(l)


static func _rest(root: Node3D, c: Vector3, w: float, d: float) -> void:
	Zones.tbox(root, c + Vector3(0, -0.5, 0), Vector3(w, 1, d), "rock", Color(0.5, 0.46, 0.45), 2.0)
	var cp := Node3D.new()
	cp.position = c + Vector3(0, 0.1, 0)
	cp.add_to_group("cedro_cp")
	root.add_child(cp)
	Fx.brazier(root, c + Vector3(-w * 0.5 + 1.0, 0, -d * 0.5 + 1.0), Color(1.0, 0.55, 0.2), true, 1.3)
	Fx.brazier(root, c + Vector3(w * 0.5 - 1.0, 0, -d * 0.5 + 1.0), Color(1.0, 0.55, 0.2), false, 1.3)


static func _dead_tree(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	var h: float = rng.randf_range(4.0, 7.0)
	Nature.add("cyl", p + Vector3(0, h * 0.5, 0), Vector3(0.5, h, 0.5), Vector3(rng.randf_range(-6.0, 6.0), 0, rng.randf_range(-6.0, 6.0)), Color(0.18, 0.13, 0.12))
	for k in 3:
		var a: float = rng.randf() * TAU
		Nature.add("cyl", p + Vector3(cos(a) * 0.9, h * (0.6 + float(k) * 0.12), sin(a) * 0.9), Vector3(0.18, 2.0, 0.18), Vector3(0, 0, rad_to_deg(a) + 55.0), Color(0.2, 0.15, 0.13))
	Nature.collider(root, p, 0.5, h)
