extends RefCounted

# Aldea de Melisia: casas blancas de puertas azules entre olivos, con plaza y pozo.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Tex = preload("res://textures.gd")
const Companion = preload("res://companion.gd")
const Vfx = preload("res://vfx.gd")
const Animals = preload("res://animals.gd")


static func _prism(parent: Node3D, pos: Vector3, size: Vector3, col: Color, tex_name: String) -> void:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	mi.mesh = pm
	if tex_name != "":
		mi.material_override = Tex.mat(tex_name, col, 2.0)
	else:
		mi.material_override = Zones.mat(col)
	mi.position = pos
	parent.add_child(mi)


static func house(root: Node3D, pos: Vector3, w: float, d: float, h: float, wallc: Color, roofc: Color, doorc: Color, rng: RandomNumberGenerator = null, idx: int = 0) -> void:
	var g := Node3D.new()
	g.position = pos
	var dir := Vector3(-pos.x, 0, -pos.z)
	g.rotation.y = atan2(dir.x, dir.z)
	root.add_child(g)
	Zones.tbox(g, Vector3(0, h * 0.5, 0), Vector3(w, h, d), "plaster", wallc, 2.5)
	Zones.tdeco(g, Vector3(0, 0.3, 0), Vector3(w + 0.12, 0.6, d + 0.12), "rock", Color(0.9, 0.88, 0.85), 2.0)
	_prism(g, Vector3(0, h + 0.9, 0), Vector3(w + 1.0, 1.8, d + 1.0), roofc, "roof")
	Zones.deco_box(g, Vector3(0, 1.1, d * 0.5 + 0.05), Vector3(1.3, 2.2, 0.12), doorc)
	Zones.deco_box(g, Vector3(0, 2.28, d * 0.5 + 0.04), Vector3(1.6, 0.16, 0.14), Color(0.95, 0.95, 0.92))
	Zones.deco_box(g, Vector3(0, 0.05, d * 0.5 + 0.5), Vector3(1.8, 0.1, 1.0), Color(0.7, 0.68, 0.64))
	for sx in [-1.0, 1.0]:
		var s: float = sx
		var wx: float = s * w * 0.3
		Zones.deco_box(g, Vector3(wx, 1.9, d * 0.5 + 0.05), Vector3(0.9, 0.9, 0.08), Color(0.55, 0.75, 0.9), Vector3.ZERO, 0.35)
		Zones.deco_box(g, Vector3(wx - 0.62, 1.9, d * 0.5 + 0.09), Vector3(0.34, 0.95, 0.06), doorc)
		Zones.deco_box(g, Vector3(wx + 0.62, 1.9, d * 0.5 + 0.09), Vector3(0.34, 0.95, 0.06), doorc)
		Zones.deco_box(g, Vector3(wx, 1.3, d * 0.5 + 0.2), Vector3(1.0, 0.25, 0.3), Color(0.45, 0.3, 0.18))
	Zones.deco_box(g, Vector3(w * 0.3, h + 1.6, -d * 0.2), Vector3(0.6, 1.2, 0.6), Color(0.92, 0.9, 0.85))
	if rng != null:
		Vfx.house_detail(g, w, d, h, rng, doorc, idx)


static func well(root: Node3D, pos: Vector3) -> void:
	Zones.cylinder(root, pos + Vector3(0, 0.5, 0), 1.35, 1.0, Color(0.66, 0.63, 0.58))
	var water := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.05
	cm.bottom_radius = 1.05
	cm.height = 0.05
	water.mesh = cm
	water.material_override = Zones.mat(Color(0.12, 0.35, 0.55))
	water.position = pos + Vector3(0, 0.9, 0)
	root.add_child(water)
	for sx in [-1.2, 1.2]:
		var s: float = sx
		Zones.deco_box(root, pos + Vector3(s, 1.9, 0), Vector3(0.16, 2.0, 0.16), Color(0.45, 0.3, 0.18))
	Zones.deco_box(root, pos + Vector3(0, 2.85, 0), Vector3(2.8, 0.14, 0.2), Color(0.4, 0.27, 0.16))
	_prism(root, pos + Vector3(0, 3.3, 0), Vector3(3.2, 0.9, 1.8), Color(0.62, 0.3, 0.22), "roof")
	Zones.deco_box(root, pos + Vector3(0, 2.1, 0), Vector3(0.04, 1.4, 0.04), Color(0.3, 0.2, 0.12))
	Zones.deco_box(root, pos + Vector3(0, 1.4, 0), Vector3(0.35, 0.3, 0.35), Color(0.5, 0.35, 0.2))


static func stall(root: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	Zones.box(root, pos + Vector3(0, 0.45, 0), Vector3(3.0, 0.9, 1.3), Color(0.5, 0.35, 0.2))
	for sx in [-1.4, 1.4]:
		var s: float = sx
		Zones.deco_box(root, pos + Vector3(s, 1.6, -0.55), Vector3(0.12, 3.0, 0.12), Color(0.4, 0.28, 0.16))
		Zones.deco_box(root, pos + Vector3(s, 1.4, 0.55), Vector3(0.12, 2.6, 0.12), Color(0.4, 0.28, 0.16))
	for k in 6:
		var c: Color = Color(0.85, 0.2, 0.2) if k % 2 == 0 else Color(0.95, 0.93, 0.88)
		Zones.deco_box(root, pos + Vector3(-1.25 + float(k) * 0.5, 3.0 - 0.1, 0.0), Vector3(0.5, 0.08, 1.9), c, Vector3(12, 0, 0))
	for i in 14:
		var fc: Color = [Color(0.9, 0.25, 0.2), Color(0.95, 0.6, 0.15), Color(0.5, 0.75, 0.25)][rng.randi() % 3]
		Nature.add("blob", pos + Vector3(rng.randf_range(-1.2, 1.2), 1.0, rng.randf_range(-0.4, 0.4)), Vector3(0.15, 0.15, 0.15), Vector3.ZERO, fc)


static var _road_pts: Array = []


static func _curve(pts: Array, step: float = 1.4) -> Array:
	var out: Array = []
	for k in range(pts.size() - 1):
		var p0: Vector3 = pts[maxi(k - 1, 0)]
		var p1: Vector3 = pts[k]
		var p2: Vector3 = pts[k + 1]
		var p3: Vector3 = pts[mini(k + 2, pts.size() - 1)]
		var n: int = maxi(int(p1.distance_to(p2) / step), 2)
		for j in n:
			var t: float = float(j) / float(n)
			var t2: float = t * t
			var t3: float = t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(pts[pts.size() - 1])
	return out


# Camino de tierra curvo: tramos solapados con la direccion de la curva.
static func _road(root: Node3D, pts: Array, width: float) -> void:
	var dense: Array = _curve(pts)
	for k in range(dense.size() - 1):
		var a: Vector3 = dense[k]
		var b: Vector3 = dense[k + 1]
		var d: Vector3 = b - a
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var w: float = width * (1.0 + 0.12 * sin(float(k) * 0.9))
		bm.size = Vector3(w, 0.04, d.length() + 0.9)
		mi.mesh = bm
		mi.material_override = Tex.mat("dirt", Color(1, 0.96, 0.88), 2.0)
		mi.position = Vector3((a.x + b.x) * 0.5, 0.03 + 0.003 * float(k % 7), (a.z + b.z) * 0.5)
		mi.rotation.y = atan2(d.x, d.z)
		root.add_child(mi)
		_road_pts.append(a)


static func _near_road(x: float, z: float, r: float) -> bool:
	for p in _road_pts:
		var v: Vector3 = p
		if absf(v.x - x) < r and absf(v.z - z) < r and Vector2(v.x - x, v.z - z).length() < r:
			return true
	return false


# Fuente de piedra que cura al grupo.
static func fountain(root: Node3D, pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 2.6
	rm.bottom_radius = 2.8
	rm.height = 0.8
	ring.mesh = rm
	ring.material_override = Tex.mat("rock", Color(0.95, 0.93, 0.88), 2.0)
	ring.position = pos + Vector3(0, 0.4, 0)
	root.add_child(ring)
	var sb := StaticBody3D.new()
	sb.position = pos + Vector3(0, 1.0, 0)
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = 2.7
	shp.height = 2.0
	cs.shape = shp
	sb.add_child(cs)
	root.add_child(sb)
	var water := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 2.3
	wm.bottom_radius = 2.3
	wm.height = 0.05
	water.mesh = wm
	water.material_override = Zones.mat(Color(0.2, 0.55, 0.75), 0.6)
	water.position = pos + Vector3(0, 0.78, 0)
	root.add_child(water)
	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.3
	cm.bottom_radius = 0.45
	cm.height = 1.9
	col.mesh = cm
	col.material_override = Tex.mat("rock", Color(0.95, 0.93, 0.88), 2.0)
	col.position = pos + Vector3(0, 1.5, 0)
	root.add_child(col)
	var bowl := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.1
	bm.bottom_radius = 0.4
	bm.height = 0.45
	bowl.mesh = bm
	bowl.material_override = Tex.mat("rock", Color(0.95, 0.93, 0.88), 2.0)
	bowl.position = pos + Vector3(0, 2.3, 0)
	root.add_child(bowl)
	var top := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.95
	tm.bottom_radius = 0.95
	tm.height = 0.04
	top.mesh = tm
	top.material_override = Zones.mat(Color(0.3, 0.65, 0.85), 0.8)
	top.position = pos + Vector3(0, 2.5, 0)
	root.add_child(top)
	# Chorros de agua cayendo
	for a in 6:
		var ang: float = float(a) * TAU / 6.0
		var jet := MeshInstance3D.new()
		var jm := CylinderMesh.new()
		jm.top_radius = 0.03
		jm.bottom_radius = 0.03
		jm.height = 1.7
		jet.mesh = jm
		jet.material_override = Zones.mat(Color(0.6, 0.85, 1.0), 0.8)
		jet.position = pos + Vector3(cos(ang) * 0.95, 1.6, sin(ang) * 0.95)
		root.add_child(jet)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.85, 1.0)
	l.light_energy = 0.6
	l.omni_range = 7.0
	l.position = pos + Vector3(0, 2.0, 0)
	root.add_child(l)
	Zones.tag(root, pos + Vector3(0, 4.2, 0), "Fuente")


# Establo abierto con heno, abrevadero y vallas.
static func stable(root: Node3D, pos: Vector3, yaw_deg: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees = Vector3(0, yaw_deg, 0)
	root.add_child(g)
	var wood := Color(0.45, 0.31, 0.18)
	Zones.tbox(g, Vector3(0, 1.6, -3.4), Vector3(9.0, 3.2, 0.4), "siding", Color(0.8, 0.62, 0.42), 2.0)
	Zones.tbox(g, Vector3(-4.4, 1.6, 0), Vector3(0.4, 3.2, 6.8), "siding", Color(0.8, 0.62, 0.42), 2.0)
	Zones.tbox(g, Vector3(4.4, 1.6, 0), Vector3(0.4, 3.2, 6.8), "siding", Color(0.8, 0.62, 0.42), 2.0)
	for sx in [-4.4, 4.4]:
		var s: float = sx
		Zones.deco_box(g, Vector3(s, 1.7, 3.3), Vector3(0.3, 3.4, 0.3), wood)
	_prism(g, Vector3(0, 4.0, 0), Vector3(10.0, 2.0, 8.4), Color(0.7, 0.45, 0.3), "roof")
	# Heno
	for k in 5:
		Zones.box(g, Vector3(-3.0 + float(k) * 1.3, 0.4, -2.6 + float(k % 2) * 0.5), Vector3(1.1, 0.8, 0.9), Color(0.9, 0.78, 0.35))
	Zones.box(g, Vector3(2.0, 0.4, 1.2), Vector3(2.6, 0.8, 0.8), Color(0.35, 0.24, 0.14))
	var tw := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(2.4, 0.06, 0.6)
	tw.mesh = tm
	tw.material_override = Zones.mat(Color(0.2, 0.5, 0.7), 0.6)
	tw.position = Vector3(2.0, 0.82, 1.2)
	g.add_child(tw)
	# Vallas delante
	for k in 6:
		var fx: float = -4.0 + float(k) * 1.6
		Zones.deco_box(g, Vector3(fx, 0.6, 5.2), Vector3(0.14, 1.2, 0.14), wood)
		if k < 5:
			Zones.deco_box(g, Vector3(fx + 0.8, 0.95, 5.2), Vector3(1.6, 0.1, 0.1), wood)
			Zones.deco_box(g, Vector3(fx + 0.8, 0.55, 5.2), Vector3(1.6, 0.1, 0.1), wood)
	var srng := RandomNumberGenerator.new()
	srng.seed = 4242
	Vfx.stable_detail(g, srng)
	Vfx.paddock(root, g, srng)
	Zones.tag(g, Vector3(0, 6.0, 0), "Establo")


static func build(root: Node3D) -> Dictionary:
	_road_pts = []
	var env: Environment = Zones.environment(root, Color(0.58, 0.8, 0.96), Color(0.75, 0.78, 0.82), 0.75, 0.9, Color(1.0, 0.95, 0.84))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.52, 0.88)
	sky_mat.sky_horizon_color = Color(0.8, 0.9, 0.95)
	sky_mat.ground_horizon_color = Color(0.7, 0.82, 0.8)
	sky_mat.ground_bottom_color = Color(0.4, 0.55, 0.4)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.88, 0.9)
	env.fog_density = 0.003
	env.fog_sky_affect = 0.15
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var half: float = 66.0
	Zones.tbox(root, Vector3(0, -0.5, 0), Vector3(half * 2.0, 1, half * 2.0), "grass", Color(0.9, 1.0, 0.8), 5.0)
	Zones.wall(root, Vector3(0, 3, half + 0.5), Vector3(half * 2.0, 6, 1))
	Zones.wall(root, Vector3(0, 3, -half - 0.5), Vector3(half * 2.0, 6, 1))
	Zones.wall(root, Vector3(-half - 0.5, 3, 0), Vector3(1, 6, half * 2.0))
	Zones.wall(root, Vector3(half + 0.5, 3, 0), Vector3(1, 6, half * 2.0))
	# Plaza central
	var plaza := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 9.0
	pc.bottom_radius = 9.0
	pc.height = 0.05
	pc.radial_segments = 24
	plaza.mesh = pc
	plaza.material_override = Tex.mat("dirt", Color(1.0, 0.95, 0.85), 2.0)
	plaza.position = Vector3(0, 0.025, 0)
	root.add_child(plaza)
	_road_pts.append(Vector3(0, 0, 0))
	for a in 8:
		var an: float = float(a) * TAU / 8.0
		_road_pts.append(Vector3(cos(an) * 8.0, 0, sin(an) * 8.0))
	# Caminos curvos (ninguno acaba en vacio)
	_road(root, [Vector3(0, 0, 64), Vector3(-8, 0, 52), Vector3(-6, 0, 38), Vector3(5, 0, 27), Vector3(5, 0, 15), Vector3(0, 0, 8)], 3.6)
	_road(root, [Vector3(0, 0, -8), Vector3(7, 0, -17), Vector3(3, 0, -26), Vector3(1, 0, -30)], 3.0)
	_road(root, [Vector3(-8, 0, 2), Vector3(-18, 0, 9), Vector3(-28, 0, 3), Vector3(-38, 0, -4), Vector3(-44, 0, -6)], 3.0)
	_road(root, [Vector3(8, 0, -2), Vector3(18, 0, -9), Vector3(28, 0, -4), Vector3(38, 0, 5), Vector3(45, 0, 8)], 3.0)
	_road(root, [Vector3(-6, 0, 38), Vector3(-14, 0, 40), Vector3(-19, 0, 40)], 2.4)
	var fpos := Vector3(50, 0, 8)
	var fplaza := MeshInstance3D.new()
	var fc := CylinderMesh.new()
	fc.top_radius = 6.0
	fc.bottom_radius = 6.0
	fc.height = 0.05
	fc.radial_segments = 20
	fplaza.mesh = fc
	fplaza.material_override = Tex.mat("dirt", Color(1.0, 0.95, 0.85), 2.0)
	fplaza.position = fpos + Vector3(0, 0.025, 0)
	root.add_child(fplaza)
	for a in 8:
		var an2: float = float(a) * TAU / 8.0
		_road_pts.append(fpos + Vector3(cos(an2) * 5.0, 0, sin(an2) * 5.0))
	_road_pts.append(fpos)
	Vfx.fountain_grand(root, fpos)
	var spos := Vector3(-52, 0, -6)
	stable(root, spos, 90.0)
	for a in 5:
		_road_pts.append(spos + Vector3(float(a) * 2.0, 0, 0))
	well(root, Vector3(0, 0, 0))
	stall(root, Vector3(7.5, 0, 6.5), rng)
	# Casas (variadas)
	var wall_c: Array = [Color(0.96, 0.95, 0.92), Color(0.98, 0.93, 0.85), Color(0.93, 0.95, 0.97), Color(0.95, 0.9, 0.82)]
	var roof_c: Array = [Color(0.95, 0.65, 0.5), Color(0.9, 0.6, 0.48), Color(0.85, 0.55, 0.45), Color(0.8, 0.5, 0.4)]
	var door_c: Array = [Color(0.15, 0.42, 0.78), Color(0.2, 0.5, 0.72), Color(0.12, 0.35, 0.65), Color(0.3, 0.55, 0.6)]
	var spots: Array = [Vector3(-19, 0, -10), Vector3(-24, 0, 17), Vector3(-37, 0, 17), Vector3(-13, 0, 27), Vector3(-14, 0, -24), Vector3(-33, 0, -16), Vector3(22, 0, -18), Vector3(34, 0, -14), Vector3(16, 0, 16), Vector3(27, 0, 17), Vector3(13, 0, 36), Vector3(10, 0, 49), Vector3(-17, 0, 46), Vector3(-26, 0, 34)]
	var i: int = 0
	for sp in spots:
		var v: Vector3 = sp
		house(root, v, rng.randf_range(6.0, 8.5), rng.randf_range(5.5, 7.5), rng.randf_range(3.1, 3.8), wall_c[i % 4], roof_c[i % 4], door_c[i % 4], rng, i)
		i += 1
	house(root, Vector3(0, 0, -38), 11.0, 7.5, 3.8, Color(0.98, 0.97, 0.94), Color(0.78, 0.45, 0.35), Color(0.1, 0.3, 0.62), rng, 1)
	Zones.tag(root, Vector3(0, 8.0, -38), "Casa del anciano")
	# Cantaros, sacos, barriles
	for k in 40:
		var a2: float = rng.randf() * TAU
		var r2: float = rng.randf_range(8.5, 40.0)
		var ap := Vector3(cos(a2) * r2, 0, sin(a2) * r2)
		if _near_road(ap.x, ap.z, 2.5):
			continue
		Nature.add("blob", ap + Vector3(0, 0.5, 0), Vector3(0.38, 0.5, 0.38), Vector3.ZERO, Color(0.78, 0.42, 0.26))
		Nature.add("blob", ap + Vector3(0, 1.0, 0), Vector3(0.2, 0.18, 0.2), Vector3.ZERO, Color(0.7, 0.36, 0.22))
	for k in 110:
		var fx: float = rng.randf_range(-62.0, 62.0)
		var fz: float = rng.randf_range(-62.0, 62.0)
		if Vector2(fx, fz).length() < 11.0 or _near_road(fx, fz, 2.4):
			continue
		var rr: float = rng.randf()
		if rr < 0.4:
			Nature.flowers(Vector3(fx, 0, fz), rng)
		elif rr < 0.8:
			Nature.tuft(Vector3(fx, 0, fz), rng, 1.2)
		else:
			Nature.bush(Vector3(fx, 0, fz), rng, 1.0)
	# Salida al este desde la fuente: sendero, valla y puerta (cerrada por un derrumbe hasta acabar el capitulo 1)
	_road(root, [Vector3(56, 0, 8), Vector3(60, 0, 10), Vector3(64.5, 0, 10)], 3.4)
	for k in 31:
		var fz: float = -62.0 + float(k) * 4.0
		if fz > 2.0 and fz < 18.0:
			continue
		Zones.deco_box(root, Vector3(62.0, 0.7, fz), Vector3(0.25, 1.4, 0.25), Color(0.5, 0.35, 0.2))
		Zones.deco_box(root, Vector3(62.0, 0.5, fz + 2.0), Vector3(0.12, 0.12, 4.0), Color(0.5, 0.35, 0.2))
		Zones.deco_box(root, Vector3(62.0, 1.0, fz + 2.0), Vector3(0.12, 0.12, 4.0), Color(0.5, 0.35, 0.2))
	Zones.wall(root, Vector3(62.0, 1.5, -30.0), Vector3(0.6, 3, 64.0))
	Zones.wall(root, Vector3(62.0, 1.5, 42.0), Vector3(0.6, 3, 48.0))
	if Vfx.State_flag("cap1_done"):
		for sx in [-1.0, 1.0]:
			Zones.deco_box(root, Vector3(62.0, 2.0, 10.0 + sx * 6.5), Vector3(0.7, 4.0, 0.7), Color(0.45, 0.3, 0.18))
		Zones.deco_box(root, Vector3(62.0, 4.1, 10.0), Vector3(0.8, 0.6, 14.0), Color(0.45, 0.3, 0.18))
		Zones.deco_box(root, Vector3(61.8, 3.4, 10.0), Vector3(0.1, 0.9, 3.2), Color(0.9, 0.7, 0.3), Vector3.ZERO, 0.4)
		Zones.portal(root, Vector3(64.6, 0, 10), "cap2", "Camino de las Forjas", Color(1.0, 0.55, 0.2))
	else:
		for k in 14:
			var rs: float = rng.randf_range(1.0, 2.2)
			Nature.add("rock", Vector3(62.0 + rng.randf_range(-0.8, 0.8), rs * 0.6 + float(k % 4) * 0.5, 4.0 + float(k) * 1.0), Vector3(rs, rs * 0.9, rs), Vector3(0, rng.randf() * 180.0, 0), Color(0.5, 0.46, 0.42).lerp(Color(0.35, 0.32, 0.3), rng.randf()))
		Zones.wall(root, Vector3(62.0, 2.0, 10.0), Vector3(2.4, 4, 15.0))
		Zones.interact(root, Vector3(59.5, 0, 10.0), "talk", "derrumbe", "EXAMINAR", "")
	# Salida al norte: camino al Puerto de Amnisos (cerrada hasta liberar a los cíclopes)
	_road(root, [Vector3(-6, 0, -30), Vector3(-14, 0, -46), Vector3(-6, 0, -58), Vector3(0, 0, -64.5)], 3.2)
	if Vfx.State_flag("forja_done"):
		for sx in [-1.0, 1.0]:
			Zones.deco_box(root, Vector3(sx * 4.5, 2.2, -64.0), Vector3(0.8, 4.4, 0.8), Color(0.88, 0.86, 0.8))
		Zones.deco_box(root, Vector3(0, 4.5, -64.0), Vector3(10.4, 0.7, 1.0), Color(0.88, 0.86, 0.8))
		Zones.deco_box(root, Vector3(0, 3.6, -64.0), Vector3(3.4, 0.9, 0.12), Color(0.3, 0.6, 0.9), Vector3.ZERO, 0.5)
		Zones.portal(root, Vector3(0, 0, -64.4), "puerto", "Camino del Puerto", Color(0.35, 0.7, 1.0))
	else:
		for k in 16:
			var ns: float = rng.randf_range(1.2, 2.4)
			Nature.add("rock", Vector3(-5.5 + float(k) * 0.72 + rng.randf_range(-0.3, 0.3), ns * 0.55 + float(k % 3) * 0.55, -63.2 + rng.randf_range(-0.8, 0.8)), Vector3(ns, ns * 0.9, ns), Vector3(0, rng.randf() * 180.0, 0), Color(0.5, 0.46, 0.42).lerp(Color(0.35, 0.32, 0.3), rng.randf()))
		Zones.wall(root, Vector3(0, 1.5, -63.4), Vector3(12.0, 3, 1.6))
		Zones.interact(root, Vector3(0, 0, -61.0), "talk", "puerta_norte", "EXAMINAR", "")
	var placed: int = 0
	var tries: int = 0
	while placed < 150 and tries < 1500:
		tries += 1
		var tx: float = rng.randf_range(-63.0, 63.0)
		var tz: float = rng.randf_range(-63.0, 63.0)
		if Vector2(tx, tz).length() < 12.0 or _near_road(tx, tz, 4.0) or (tx > 50.0 and absf(tz - 10.0) < 8.0):
			continue
		var near: bool = false
		for sp2 in spots:
			var v2: Vector3 = sp2
			if Vector2(tx - v2.x, tz - v2.z).length() < 8.0:
				near = true
		if Vector2(tx, tz + 38.0).length() < 10.0 or Vector2(tx - fpos.x, tz - fpos.z).length() < 11.0 or Vector2(tx - spos.x, tz - spos.z).length() < 17.0:
			near = true
		if near:
			continue
		Nature.lush_tree(root, Vector3(tx, 0, tz), rng, true, 0.9)
		placed += 1
	# Montanas de fondo y nubes
	Nature.mountain(root, Vector3(-125, -2, 0), 40.0, 40.0, rng, 0.35, false)
	Nature.mountain(root, Vector3(125, -2, 10), 40.0, 44.0, rng, 0.35, false)
	Nature.mountain(root, Vector3(0, -2, -130), 48.0, 50.0, rng, 0.35, false)
	Nature.mountain(root, Vector3(10, -2, 130), 44.0, 40.0, rng, 0.35, false)
	# Horizonte: suelo lejano, cinturon de arboles y mas colinas
	Zones.deco_box(root, Vector3(0, -0.62, 0), Vector3(900, 1, 900), Color(0.34, 0.54, 0.28))
	for k in 70:
		var ta: float = rng.randf() * TAU
		var tr: float = rng.randf_range(72.0, 130.0)
		Nature.lush_tree(root, Vector3(cos(ta) * tr, 0, sin(ta) * tr), rng, false, rng.randf_range(1.0, 1.5))
	for k2 in 6:
		var ma: float = float(k2) * TAU / 6.0 + 0.5
		Nature.mountain(root, Vector3(cos(ma) * 190.0, -2, sin(ma) * 190.0), 42.0, 34.0 + float(k2 % 3) * 8.0, rng, 0.8, false)
	Nature.clouds(rng, 10)
	# Luces
	for lp in [Vector3(0, 5, 2), Vector3(-30, 5, 2), Vector3(30, 5, 0), Vector3(0, 5, -25)]:
		var l1 := OmniLight3D.new()
		l1.light_color = Color(1.0, 0.9, 0.7)
		l1.light_energy = 0.4
		l1.omni_range = 16.0
		l1.position = lp
		root.add_child(l1)
	# Aldeanos
	_npc(root, "Anciano", Color(0.85, 0.8, 0.7), Vector3(-1.5, 0, -29.5), "anciano", 0.0)
	_npc(root, "Aldeana", Color(0.7, 0.3, 0.3), Vector3(-5.5, 0, 4.0), "aldeana", 70.0)
	_npc(root, "Pastor", Color(0.55, 0.5, 0.35), Vector3(-45.0, 0, -2.0), "pastor", 90.0)
	_npc(root, "Aldeano", Color(0.35, 0.5, 0.7), Vector3(7.0, 0, 18.0), "aldeano", 190.0)
	_npc(root, "Niño", Color(0.9, 0.7, 0.2), Vector3(46.0, 0, 13.0), "nino", 200.0)
	if State_has_nika(root):
		_npc(root, "Nika", Color(0.2, 0.6, 0.35), Vector3(-8.0, 0, -14.0), "nika", 30.0)
	Zones.interact(root, fpos + Vector3(0, 0, 5.6), "fountain", "fuente", "BEBER", "")
	Zones.portal(root, Vector3(0, 0, 62), "cap1", "Volver al bosque", Color(0.3, 0.6, 1.0))
	Vfx.ground_detail(root, rng, half)
	for k in range(_road_pts.size() - 1):
		var pa: Vector3 = _road_pts[k]
		var pb: Vector3 = _road_pts[k + 1]
		if pa.distance_to(pb) < 4.0:
			Vfx.road_edges(root, pa, pb, 3.0, rng)
	for tp in [Vector3(-3, 0, 56), Vector3(3, 0, 56), Vector3(-6, 0, 22), Vector3(7, 0, 22), Vector3(-4, 0, -22), Vector3(5, 0, -22)]:
		Vfx.torch_post(root, tp)
	Vfx.scarecrow(root, Vector3(-30, 0, 24))
	Vfx.scarecrow(root, Vector3(24, 0, 26))
	Vfx.cart(root, Vector3(12, 0, 8), 25.0)
	Vfx.cart(root, Vector3(-44, 0, 6), 80.0)
	# Perros carinosos
	var drng := RandomNumberGenerator.new()
	drng.seed = 31
	var dog_spots: Array = [Vector3(5, 0, 50), Vector3(-46, 0, 8)]
	var di: int = 0
	for dp in dog_spots:
		var dg: Node3D = Animals.dog(drng)
		dg.position = dp
		dg.name = "Perro%d" % di
		root.add_child(dg)
		dg.set_meta("home", dp)
		dg.add_to_group("dogs")
		Zones.interact(dg, Vector3(0, 0, 0), "pet", "perro", "ACARICIAR", "")
		di += 1
	Nature.flush(root)
	return {"spawn": Vector3(0, 1.1, 55)}


static func State_has_nika(root: Node3D) -> bool:
	return bool(root.get_meta("has_nika", false))


static func _npc(root: Node3D, label: String, col: Color, pos: Vector3, id: String, yaw_deg: float) -> void:
	var n: Node3D = Companion.person(col, label)
	n.name = label
	n.position = pos
	n.rotation.y = deg_to_rad(yaw_deg)
	root.add_child(n)
	Zones.interact(root, pos, "talk", id, "HABLAR", "")
