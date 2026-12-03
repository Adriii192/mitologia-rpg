extends RefCounted

# Detalle de la cueva: paredes con relieve, techo, suelo, setas y cristales
# brillantes, y ambientacion propia de cada sala. Todo en MultiMesh.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")

const COLS := 36
const ROWS := 80
const CELL := 4.0

static var grid: PackedByteArray = PackedByteArray()
static var _gb: Dictionary = {}
static var _gm: Dictionary = {}
static var _gmat: StandardMaterial3D = null


static func wx(c: float) -> float:
	return (c - 18.0) * CELL


static func wz(r: float) -> float:
	return (r - 79.0) * CELL


static func cell(c: int, r: int) -> int:
	if c < 0 or r < 0 or c >= COLS or r >= ROWS:
		return 0
	return grid[r * COLS + c]


static func _is_floor(c: int, r: int) -> bool:
	var v: int = cell(c, r)
	return v == 1 or v == 3


# ---------------------------------------------------------------- brillo (sin sombreado)

static func glow(k: String, pos: Vector3, sc: Vector3, rot: Vector3, col: Color) -> void:
	if not _gb.has(k):
		_gb[k] = [[], []]
	var e := Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z))
	var bs: Basis = Basis.from_euler(e) * Basis.from_scale(sc)
	_gb[k][0].append(Transform3D(bs, pos))
	_gb[k][1].append(col)


static func _gmesh(k: String) -> Mesh:
	if k == "hex":
		if not _gm.has(k):
			var c := CylinderMesh.new()
			c.top_radius = 1.0
			c.bottom_radius = 1.0
			c.height = 1.0
			c.radial_segments = 6
			c.rings = 1
			_gm[k] = c
		return _gm[k]
	return Nature._mesh(k)


static func flush_glow(root: Node3D) -> void:
	if _gmat == null:
		_gmat = StandardMaterial3D.new()
		_gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_gmat.vertex_color_use_as_albedo = true
	for k in _gb.keys():
		var xs: Array = _gb[k][0]
		var cs: Array = _gb[k][1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _gmesh(k)
		mm.instance_count = xs.size()
		for i in xs.size():
			mm.set_instance_transform(i, xs[i])
			mm.set_instance_color(i, cs[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _gmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	_gb.clear()


# ---------------------------------------------------------------- utilidades

static func ck(k: String, z: float) -> String:
	return k + "@" + str(int(floor((z - wz(0.0)) / 40.0)))


static func rockc(rng: RandomNumberGenerator, low: bool = false) -> Color:
	var t: float = rng.randf()
	var c: Color = Color(0.36, 0.32, 0.38).lerp(Color(0.56, 0.5, 0.52), t)
	var q: float = rng.randf()
	if q < 0.12:
		c = c.lerp(Color(0.62, 0.4, 0.3), 0.55)
	elif q < 0.2 and low:
		c = c.lerp(Color(0.25, 0.45, 0.28), 0.6)
	return c


static func _box(root: Node3D, pos: Vector3, size: Vector3, col: Color, rot: Vector3 = Vector3.ZERO, em: float = 0.0) -> MeshInstance3D:
	return Zones.deco_box(root, pos, size, col, rot, em)


static func _dcyl(root: Node3D, pos: Vector3, rt: float, rb: float, h: float, col: Color, em: float = 0.0, seg: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = Zones.mat(col, em)
	mi.position = pos
	root.add_child(mi)
	return mi


static func _flicker(n: Node3D, l: OmniLight3D, base: float) -> void:
	var tw := n.create_tween().set_loops()
	var d: float = randf_range(0.12, 0.3)
	tw.tween_property(l, "light_energy", base * 1.25, d)
	tw.tween_property(l, "light_energy", base * 0.8, d * 1.3)


static func brazier(root: Node3D, pos: Vector3, col: Color, with_light: bool = true, h: float = 1.0) -> void:
	var g := Node3D.new()
	g.position = pos
	root.add_child(g)
	_dcyl(g, Vector3(0, 0.35 * h, 0), 0.22, 0.4, 0.7 * h, Color(0.2, 0.19, 0.22))
	_dcyl(g, Vector3(0, 0.85 * h, 0), 0.65, 0.25, 0.4 * h, Color(0.16, 0.15, 0.18))
	var fl: MeshInstance3D = _dcyl(g, Vector3(0, 1.3 * h, 0), 0.0, 0.42, 0.9 * h, col, 2.4, 6)
	fl.name = "Flame"
	_box(g, Vector3(0, 1.4 * h, 0), Vector3(0.2, 0.7 * h, 0.2), col.lightened(0.5), Vector3(0, 30, 0), 3.0)
	var tw := g.create_tween().set_loops()
	tw.tween_property(fl, "scale", Vector3(1.15, 1.2, 1.15), randf_range(0.15, 0.3))
	tw.tween_property(fl, "scale", Vector3(0.9, 0.85, 0.9), randf_range(0.15, 0.3))
	if with_light:
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 1.5
		l.omni_range = 12.0
		l.position = Vector3(0, 1.8 * h, 0)
		g.add_child(l)
		_flicker(g, l, 1.5)


static func particles(root: Node3D, pos: Vector3, ext: Vector3, col: Color, amount: int, up: float, size: float, life: float) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = ext
	p.direction = Vector3(0, 1, 0)
	p.spread = 25.0
	p.gravity = Vector3(0, up, 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.6
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 4
	sm.rings = 2
	p.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	p.material_override = m
	root.add_child(p)


# ---------------------------------------------------------------- relieve general

static func walls_and_ceiling(root: Node3D, rng: RandomNumberGenerator) -> void:
	var dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for r in ROWS:
		for c in COLS:
			var v: int = cell(c, r)
			if v == 0:
				continue
			var center := Vector3(wx(float(c)), 0.0, wz(float(r)))
			var floorish: bool = (v == 1 or v == 3)
			for d in dirs:
				var dv: Vector2i = d
				if cell(c + dv.x, r + dv.y) != 0:
					continue
				var dirv := Vector3(float(dv.x), 0.0, float(dv.y))
				var tang := Vector3(float(dv.y), 0.0, float(dv.x))
				var base: Vector3 = center + dirv * 2.0
				# Estratos de rocas gordas hasta el techo
				var ys: Array = [1.1, 4.4, 8.2, 12.2]
				for li in ys.size():
					var s: float = rng.randf_range(1.6, 2.6)
					var pos: Vector3 = base + tang * rng.randf_range(-1.2, 1.2) + dirv * rng.randf_range(0.2, 0.9) + Vector3(0, float(ys[li]) + rng.randf_range(-0.5, 0.5), 0)
					Nature.add(ck("rock", center.z), pos, Vector3(s * 1.3, s * rng.randf_range(0.9, 1.5), s * 1.3), Vector3(0, rng.randf() * 180.0, 0), rockc(rng, li == 0))
				if not floorish:
					continue
				# Cortinas de roca (coladas), columnas naturales y musgo
				var q: float = rng.randf()
				if q < 0.14:
					var h: float = rng.randf_range(5.0, 11.0)
					var cp: Vector3 = base - dirv * 0.5 + tang * rng.randf_range(-1.2, 1.2)
					Nature.add(ck("cone", center.z), cp + Vector3(0, 14.0 - h * 0.5, 0), Vector3(rng.randf_range(0.9, 1.5), h, rng.randf_range(0.9, 1.5)), Vector3(180, 0, 0), Color(0.38, 0.34, 0.38))
					Nature.add(ck("cone", center.z), cp + Vector3(0, h * 0.2, 0), Vector3(rng.randf_range(1.0, 1.6), h * 0.4, rng.randf_range(1.0, 1.6)), Vector3.ZERO, Color(0.46, 0.42, 0.46))
				elif q < 0.3:
					for k in 3:
						Nature.add(ck("blob", center.z), base - dirv * 0.2 + tang * rng.randf_range(-1.6, 1.6) + Vector3(0, 0.25 + rng.randf() * 0.9, 0), Vector3(0.5, 0.18, 0.5) * rng.randf_range(0.8, 1.7), Vector3(0, rng.randf() * 90.0, 0), Color(0.22, 0.42, 0.26).lerp(Color(0.4, 0.55, 0.25), rng.randf()))
				# Setas luminosas
				if rng.randf() < 0.16:
					var mc: Color = [Color(0.3, 0.95, 0.9), Color(1.0, 0.45, 0.8), Color(1.0, 0.7, 0.3), Color(0.55, 0.6, 1.0)][rng.randi() % 4]
					var mb: Vector3 = base - dirv * 0.4 + tang * rng.randf_range(-1.4, 1.4)
					for k in rng.randi_range(3, 6):
						var mp: Vector3 = mb + Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(-0.6, 0.6)) - dirv * rng.randf_range(0.0, 0.3)
						var mh: float = rng.randf_range(0.25, 0.8)
						glow("cone", mp + Vector3(0, mh * 0.5, 0), Vector3(0.05, mh, 0.05), Vector3.ZERO, mc.darkened(0.35))
						glow("blob", mp + Vector3(0, mh, 0), Vector3(mh * 0.5, mh * 0.28, mh * 0.5), Vector3.ZERO, mc)
				# Cristales
				if rng.randf() < 0.09:
					var cc: Color = [Color(0.45, 0.65, 1.0), Color(0.75, 0.45, 1.0), Color(0.35, 1.0, 0.8)][rng.randi() % 3]
					var cb: Vector3 = base - dirv * 0.6 + tang * rng.randf_range(-1.2, 1.2)
					for k in rng.randi_range(3, 6):
						var ch: float = rng.randf_range(0.7, 2.2)
						glow("cone", cb + Vector3(rng.randf_range(-0.5, 0.5), ch * 0.5, rng.randf_range(-0.5, 0.5)), Vector3(0.18, ch, 0.18), Vector3(rng.randf_range(-22, 22) - dirv.z * 15.0, rng.randf() * 180.0, rng.randf_range(-22, 22) + dirv.x * 15.0), cc.lerp(Color(1, 1, 1), rng.randf() * 0.3))
			# Techo: rocas colgantes y estalactitas
			if floorish or v == 2:
				for k in 1:
					var s2: float = rng.randf_range(2.0, 3.2)
					Nature.add(ck("rock", center.z), center + Vector3(rng.randf_range(-1.8, 1.8), 13.6, rng.randf_range(-1.8, 1.8)), Vector3(s2, s2 * 0.7, s2), Vector3(0, rng.randf() * 180.0, 0), rockc(rng))
				for k in rng.randi_range(1, 2):
					var h2: float = rng.randf_range(2.5, 7.0)
					var tp: Vector3 = center + Vector3(rng.randf_range(-1.8, 1.8), 14.0 - h2 * 0.5, rng.randf_range(-1.8, 1.8))
					Nature.add(ck("cone", center.z), tp, Vector3(rng.randf_range(0.4, 1.0), h2, rng.randf_range(0.4, 1.0)), Vector3(180, 0, 0), Color(0.3, 0.27, 0.32).lerp(Color(0.45, 0.38, 0.4), rng.randf()))
				if rng.randf() < 0.05:
					glow("cone", center + Vector3(rng.randf_range(-1.5, 1.5), 12.6, rng.randf_range(-1.5, 1.5)), Vector3(0.18, 2.4, 0.18), Vector3(180, 0, 0), Color(0.7, 0.55, 1.0))


static func floor_detail(root: Node3D, rng: RandomNumberGenerator) -> void:
	var n: int = 0
	for r in ROWS:
		for c in COLS:
			if not _is_floor(c, r):
				continue
			var center := Vector3(wx(float(c)), 0.0, wz(float(r)))
			n += 1
			var in_mosaic: bool = (r >= 71 and absf(center.x) < 12.0) or (r >= 37 and r <= 47 and absf(center.x) < 12.0 and c > 12 and c < 24)
			if in_mosaic:
				continue
			# manchas de tierra y grava
			if rng.randf() < 0.6:
				var s: float = rng.randf_range(0.9, 2.0)
				var col: Color = Color(0.2, 0.17, 0.17).lerp(Color(0.34, 0.28, 0.25), rng.randf())
				Nature.add(ck("blob", center.z), center + Vector3(rng.randf_range(-1.4, 1.4), 0.012 + float(n % 9) * 0.0009, rng.randf_range(-1.4, 1.4)), Vector3(s, 0.012, s), Vector3(0, rng.randf() * 180.0, 0), col)
			# guijarros
			for k in rng.randi_range(1, 3):
				var ps: float = rng.randf_range(0.08, 0.3)
				Nature.add(ck("rock", center.z), center + Vector3(rng.randf_range(-1.9, 1.9), ps * 0.4, rng.randf_range(-1.9, 1.9)), Vector3(ps, ps * 0.7, ps), Vector3(0, rng.randf() * 180.0, 0), rockc(rng))
			# huesos sueltos
			if rng.randf() < 0.05:
				for k in 3:
					Nature.add(ck("cyl", center.z), center + Vector3(rng.randf_range(-1.2, 1.2), 0.07, rng.randf_range(-1.2, 1.2)), Vector3(0.05, 0.6, 0.05), Vector3(90, rng.randf() * 180.0, 0), Color(0.88, 0.85, 0.76))
				var sk: Vector3 = center + Vector3(rng.randf_range(-1.0, 1.0), 0.14, rng.randf_range(-1.0, 1.0))
				Nature.add(ck("blob", center.z), sk, Vector3(0.17, 0.15, 0.19), Vector3.ZERO, Color(0.9, 0.87, 0.78))
				Nature.add(ck("blob", center.z), sk + Vector3(-0.07, 0.03, 0.12), Vector3(0.04, 0.04, 0.03), Vector3.ZERO, Color(0.05, 0.04, 0.05))
				Nature.add(ck("blob", center.z), sk + Vector3(0.07, 0.03, 0.12), Vector3(0.04, 0.04, 0.03), Vector3.ZERO, Color(0.05, 0.04, 0.05))
			# charcos
			if rng.randf() < 0.035:
				var pm := MeshInstance3D.new()
				var pc := CylinderMesh.new()
				var pr: float = rng.randf_range(0.9, 1.7)
				pc.top_radius = pr
				pc.bottom_radius = pr
				pc.height = 0.02
				pc.radial_segments = 12
				pm.mesh = pc
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.2, 0.4, 0.6, 0.55)
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.metallic = 0.6
				m.roughness = 0.1
				pm.material_override = m
				pm.position = center + Vector3(rng.randf_range(-1.0, 1.0), 0.03, rng.randf_range(-1.0, 1.0))
				root.add_child(pm)


# ---------------------------------------------------------------- sala 1: entrada

static func hall(root: Node3D, rng: RandomNumberGenerator) -> void:
	var cx: float = 0.0
	var cz: float = wz(75.5)
	# Suelo de templo antiguo: losas gastadas y agrietadas
	for ix in 10:
		for iz in 9:
			var px: float = cx + (float(ix) - 4.5) * 2.45
			var pz: float = cz + (float(iz) - 4.0) * 2.45
			if Vector2(px - cx, pz - cz).length() > 12.5:
				continue
			var tone: float = rng.randf_range(0.26, 0.4)
			var tint := Color(tone, tone * 0.96, tone * 0.9)
			if rng.randf() < 0.18:
				tint = Color(tone * 0.8, tone * 0.85, tone * 0.95)
			Nature.add("cube", Vector3(px, 0.02 + rng.randf() * 0.02, pz), Vector3(2.3, 0.06, 2.3), Vector3(0, rng.randf_range(-3.0, 3.0), 0), tint)
	# Medallon: sol de doce rayos en oro apagado, anillo de meandro y nucleo con runa
	var gold := Color(0.62, 0.5, 0.26)
	for k in 12:
		var an2: float = float(k) * TAU / 12.0
		var ray_len: float = 2.6 if k % 2 == 0 else 1.7
		var rp := Vector3(cx + cos(an2) * (2.4 + ray_len * 0.5), 0.08, cz + sin(an2) * (2.4 + ray_len * 0.5))
		Nature.add("cube", rp, Vector3(0.34, 0.05, ray_len), Vector3(0, -rad_to_deg(an2) + 90.0, 0), gold)
	for k in 56:
		var an3: float = float(k) * TAU / 56.0
		var rr: float = 6.4
		Nature.add("cube", Vector3(cx + cos(an3) * rr, 0.08, cz + sin(an3) * rr), Vector3(0.45, 0.05, 0.3), Vector3(0, -rad_to_deg(an3), 0), gold if k % 2 == 0 else Color(0.3, 0.28, 0.3))
	for k in 40:
		var an4: float = float(k) * TAU / 40.0
		Nature.add("cube", Vector3(cx + cos(an4) * 5.6, 0.07, cz + sin(an4) * 5.6), Vector3(0.7, 0.04, 0.14), Vector3(0, -rad_to_deg(an4) + 90.0, 0), Color(0.42, 0.36, 0.22))
	_dcyl(root, Vector3(cx, 0.075, cz), 2.3, 2.3, 0.03, Color(0.12, 0.13, 0.2), 0.0, 24)
	_dcyl(root, Vector3(cx, 0.1, cz), 0.9, 0.9, 0.02, Color(0.3, 0.55, 1.0), 1.4, 20)
	for k in 8:
		var an5: float = float(k) * TAU / 8.0
		glow("cube", Vector3(cx + cos(an5) * 1.7, 0.11, cz + sin(an5) * 1.7), Vector3(0.12, 0.03, 0.5), Vector3(0, -rad_to_deg(an5) + 90.0, 0), Color(0.3, 0.55, 1.0))
	# Grietas y losas rotas
	for k in 18:
		var ga: float = rng.randf() * TAU
		var gr: float = rng.randf_range(1.0, 11.0)
		_box(root, Vector3(cx + cos(ga) * gr, 0.06, cz + sin(ga) * gr), Vector3(rng.randf_range(0.8, 2.6), 0.02, 0.07), Color(0.04, 0.04, 0.05), Vector3(0, rng.randf() * 180.0, 0))
	# Escombros, un fuste de columna caido y musgo
	for k in 16:
		var ra: float = rng.randf() * TAU
		var rd: float = rng.randf_range(3.0, 12.0)
		var rs: float = rng.randf_range(0.2, 0.6)
		Nature.add("rock", Vector3(cx + cos(ra) * rd, rs * 0.3, cz + sin(ra) * rd), Vector3(rs, rs * 0.7, rs), Vector3(0, rng.randf() * 360.0, 0), Color(0.34, 0.32, 0.33))
	Nature.add("cyl", Vector3(cx + 8.8, 0.7, cz + 3.5), Vector3(1.3, 4.2, 1.3), Vector3(0, 0, 90), Color(0.62, 0.59, 0.55))
	Nature.add("cyl", Vector3(cx + 6.2, 0.5, cz + 3.9), Vector3(1.2, 0.5, 1.2), Vector3(0, 0, 0), Color(0.6, 0.57, 0.53))
	Nature.add("cyl", Vector3(cx - 8.5, 0.6, cz - 4.0), Vector3(1.3, 1.2, 1.3), Vector3(0, 0, 0), Color(0.58, 0.55, 0.51))
	for k in 14:
		var ma: float = rng.randf() * TAU
		var md: float = rng.randf_range(7.0, 13.0)
		Nature.add("blob", Vector3(cx + cos(ma) * md, 0.08, cz + sin(ma) * md), Vector3(rng.randf_range(0.4, 0.9), 0.06, rng.randf_range(0.4, 0.9)), Vector3.ZERO, Color(0.12, 0.2, 0.12))
	# Charco de agua con brillo y niebla baja
	_dcyl(root, Vector3(cx - 9.0, 0.045, cz + 5.0), 1.8, 1.8, 0.01, Color(0.1, 0.18, 0.28), 0.5, 20)
	particles(root, Vector3(cx, 0.6, cz), Vector3(16, 0.5, 14), Color(0.7, 0.75, 0.85, 0.25), 24, 0.35, 0.02, 10.0)
	# Friso de meandro dorado en las paredes laterales y fondo
	for k in 18:
		var zz: float = wz(72.0) + float(k) * 1.7
		for sx in [-1.0, 1.0]:
			var s: float = sx
			var xw: float = s * 18.0
			Nature.add("cube", Vector3(xw - s * 0.2, 3.6, zz), Vector3(0.3, 0.35, 0.8), Vector3.ZERO, Color(0.85, 0.7, 0.3))
			if k % 2 == 0:
				Nature.add("cube", Vector3(xw - s * 0.2, 4.1, zz + 0.3), Vector3(0.3, 0.3, 0.3), Vector3.ZERO, Color(0.85, 0.7, 0.3))
			else:
				Nature.add("cube", Vector3(xw - s * 0.2, 3.1, zz - 0.3), Vector3(0.3, 0.3, 0.3), Vector3.ZERO, Color(0.85, 0.7, 0.3))
	# Estatuas de hoplita rotas y anforas
	for sx2 in [-1.0, 1.0]:
		var s2: float = sx2
		var sp := Vector3(s2 * 14.5, 0.0, wz(77.0))
		Nature.add("cube", sp + Vector3(0, 0.5, 0), Vector3(2.0, 1.0, 2.0), Vector3.ZERO, Color(0.62, 0.58, 0.54))
		Nature.add("cube", sp + Vector3(0, 1.1, 0), Vector3(1.6, 0.25, 1.6), Vector3.ZERO, Color(0.7, 0.66, 0.6))
		Nature.add("cyl", sp + Vector3(0, 2.4, 0), Vector3(0.55, 2.2, 0.4), Vector3.ZERO, Color(0.76, 0.73, 0.68))
		Nature.add("blob", sp + Vector3(0, 3.7, 0), Vector3(0.35, 0.4, 0.35), Vector3.ZERO, Color(0.78, 0.75, 0.7)) if s2 < 0.0 else null
		Nature.add("cube", sp + Vector3(0.6 * s2, 2.8, 0.3), Vector3(0.15, 1.3, 0.15), Vector3(20, 0, 25 * s2), Color(0.6, 0.45, 0.25))
		Nature.add("blob", sp + Vector3(1.9 * s2, 0.3, 1.5), Vector3(0.35, 0.3, 0.35), Vector3.ZERO, Color(0.78, 0.74, 0.7)) if s2 > 0.0 else null
		Nature.add("cyl", sp + Vector3(-1.6 * s2, 0.5, 1.8), Vector3(0.5, 1.0, 0.5), Vector3(0, 0, 80 * s2), Color(0.55, 0.52, 0.5))
		for k in 3:
			var ap: Vector3 = sp + Vector3(-s2 * (2.0 + float(k) * 0.9), 0.0, 2.8 - float(k) * 0.4)
			Nature.add("blob", ap + Vector3(0, 0.5, 0), Vector3(0.4, 0.55, 0.4), Vector3.ZERO, Color(0.72, 0.4, 0.25))
			Nature.add("blob", ap + Vector3(0, 1.0, 0), Vector3(0.2, 0.15, 0.2), Vector3.ZERO, Color(0.66, 0.34, 0.2))
	# Pebeteros encendidos
	for bp in [Vector3(-7, 0, wz(78.0)), Vector3(7, 0, wz(78.0)), Vector3(-7, 0, wz(73.0)), Vector3(7, 0, wz(73.0))]:
		brazier(root, bp, Color(1.0, 0.6, 0.2), true, 1.1)
	# Estandartes en las columnas
	for sx3 in [-1.0, 1.0]:
		var s3: float = sx3
		var bx: float = s3 * 12.0
		var bz: float = wz(75.0) + 1.25
		_box(root, Vector3(bx, 7.5, bz), Vector3(1.6, 4.2, 0.08), Color(0.6, 0.12, 0.15), Vector3(0, 0, 0))
		_box(root, Vector3(bx, 7.5, bz + 0.05), Vector3(0.25, 4.0, 0.04), Color(0.9, 0.72, 0.25), Vector3.ZERO, 0.3)
		_box(root, Vector3(bx, 9.7, bz), Vector3(2.0, 0.14, 0.14), Color(0.3, 0.2, 0.12))
		_box(root, Vector3(bx, 5.0, bz + 0.05), Vector3(0.9, 0.9, 0.04), Color(0.9, 0.72, 0.25), Vector3(0, 0, 45), 0.4)
	# Arco de piedra a la salida hacia los pinchos
	var az: float = wz(71.0) + 1.0
	for sx4 in [-1.0, 1.0]:
		var s4: float = sx4
		Nature.add("cube", Vector3(s4 * 7.3, 5.0, az), Vector3(1.8, 10.0, 2.0), Vector3.ZERO, Color(0.55, 0.5, 0.46))
		Nature.add("cube", Vector3(s4 * 7.3, 0.5, az), Vector3(2.4, 1.0, 2.6), Vector3.ZERO, Color(0.5, 0.46, 0.42))
	Nature.add("cube", Vector3(0, 10.2, az), Vector3(16.0, 1.6, 2.2), Vector3.ZERO, Color(0.58, 0.54, 0.5))
	for k in 7:
		glow("cube", Vector3(-6.0 + float(k) * 2.0, 10.2, az + 1.12), Vector3(0.9, 0.5, 0.05), Vector3.ZERO, Color(1.0, 0.8, 0.3) if k % 2 == 0 else Color(0.35, 0.65, 1.0))
	particles(root, Vector3(0, 5, wz(75.0)), Vector3(16, 5, 14), Color(1.0, 0.85, 0.6, 1.0), 30, 0.05, 0.03, 8.0)


# ---------------------------------------------------------------- sala 2: pinchos

static func spike_hall(root: Node3D, rng: RandomNumberGenerator) -> void:
	for k in 26:
		var z: float = wz(62.0) + rng.randf() * 40.0
		var x: float = rng.randf_range(-5.5, 5.5)
		var kind: int = rng.randi() % 3
		if kind == 0:
			var sk := Vector3(x, 0.14, z)
			Nature.add("blob", sk, Vector3(0.17, 0.15, 0.19), Vector3.ZERO, Color(0.9, 0.87, 0.78))
			Nature.add("cube", sk + Vector3(0, -0.05, 0.2), Vector3(0.12, 0.05, 0.1), Vector3.ZERO, Color(0.85, 0.82, 0.73))
			for j in 4:
				Nature.add("cyl", sk + Vector3(rng.randf_range(-0.6, 0.6), -0.07, rng.randf_range(-0.6, 0.6)), Vector3(0.05, 0.55, 0.05), Vector3(90, rng.randf() * 180.0, 0), Color(0.88, 0.85, 0.76))
		elif kind == 1:
			Nature.add("blob", Vector3(x, 0.014, z), Vector3(rng.randf_range(0.5, 1.2), 0.01, rng.randf_range(0.5, 1.2)), Vector3(0, rng.randf() * 90.0, 0), Color(0.35, 0.05, 0.06))
		else:
			Nature.add("cube", Vector3(x, 0.05, z), Vector3(0.12, 0.05, 1.0), Vector3(0, rng.randf() * 180.0, 0), Color(0.45, 0.3, 0.15))
			Nature.add("cone", Vector3(x, 0.07, z), Vector3(0.12, 0.35, 0.12), Vector3(90, rng.randf() * 180.0, 0), Color(0.55, 0.55, 0.6))
	# Cadenas colgando del techo
	for k in 14:
		var cx: float = rng.randf_range(-5.5, 5.5)
		var cz: float = wz(62.0) + rng.randf() * 40.0
		var len: int = rng.randi_range(4, 9)
		for j in len:
			Nature.add("cyl", Vector3(cx, 13.6 - float(j) * 0.55, cz), Vector3(0.1, 0.5, 0.1), Vector3(0, float(j % 2) * 90.0, 0), Color(0.25, 0.22, 0.2))
		Nature.add("cube", Vector3(cx, 13.6 - float(len) * 0.55 - 0.25, cz), Vector3(0.5, 0.3, 0.5), Vector3.ZERO, Color(0.3, 0.22, 0.2))
	# Agujeros de lanza en las paredes laterales y runas de aviso
	for k in 10:
		var zz: float = wz(63.0) + float(k) * 3.8
		for sx in [-1.0, 1.0]:
			var s: float = sx
			Nature.add("cube", Vector3(s * 6.0, 1.2, zz), Vector3(0.1, 0.5, 0.5), Vector3.ZERO, Color(0.06, 0.05, 0.06))
			glow("cube", Vector3(s * 5.95, 2.6, zz + 1.2), Vector3(0.05, 0.6, 0.6), Vector3(0, 0, 45), Color(1.0, 0.25, 0.15))
	# Camino de losas con runas rojas de aviso
	for k in 20:
		var fz: float = wz(71.5) + float(k) * 2.0
		Nature.add("cube", Vector3(0, 0.025, fz), Vector3(3.2, 0.05, 1.85), Vector3(0, rng.randf_range(-2.0, 2.0), 0), Color(0.3, 0.28, 0.3).lerp(Color(0.4, 0.37, 0.36), rng.randf()))
		if k % 3 == 0:
			glow("cube", Vector3(0, 0.06, fz), Vector3(0.5, 0.02, 0.1), Vector3.ZERO, Color(1.0, 0.25, 0.15))
	# Arcos de piedra sobre el pasillo
	for az in [wz(70.0), wz(66.5), wz(63.0)]:
		for sx5 in [-1.0, 1.0]:
			var s5: float = sx5
			Nature.add("cube", Vector3(s5 * 5.4, 2.6, az), Vector3(1.0, 5.2, 1.2), Vector3.ZERO, Color(0.3, 0.28, 0.28))
			Nature.add("cube", Vector3(s5 * 5.4, 0.3, az), Vector3(1.5, 0.6, 1.7), Vector3.ZERO, Color(0.33, 0.3, 0.3))
			Nature.add("cube", Vector3(s5 * 4.3, 5.0, az), Vector3(1.6, 0.9, 1.2), Vector3.ZERO, Color(0.3, 0.28, 0.28))
			Nature.add("cube", Vector3(s5 * 3.2, 5.8, az), Vector3(1.6, 0.9, 1.2), Vector3.ZERO, Color(0.3, 0.28, 0.28))
			Nature.add("cube", Vector3(s5 * 2.0, 6.6, az), Vector3(2.0, 0.9, 1.2), Vector3.ZERO, Color(0.3, 0.28, 0.28))
		Nature.add("cube", Vector3(0, 7.2, az), Vector3(3.0, 1.0, 1.3), Vector3.ZERO, Color(0.34, 0.31, 0.3))
		glow("blob", Vector3(0, 5.4, az + 0.7), Vector3(0.32, 0.45, 0.1), Vector3.ZERO, Color(1.0, 0.3, 0.15))
	# Restos de aventureros: esqueletos, cascos, escudos y lanzas clavadas
	for k in 9:
		var bx2: float = rng.randf_range(-5.0, 5.0)
		var bz2: float = wz(70.5) + float(k) * 4.0 + rng.randf_range(-1.0, 1.0)
		var bone := Color(0.84, 0.8, 0.7)
		Nature.add("blob", Vector3(bx2, 0.2, bz2), Vector3(0.22, 0.2, 0.24), Vector3.ZERO, bone)
		Nature.add("cyl", Vector3(bx2 + 0.2, 0.08, bz2 + 0.5), Vector3(0.07, 0.8, 0.07), Vector3(90, 20.0, 0), bone)
		for j in 4:
			Nature.add("cyl", Vector3(bx2 + 0.05, 0.12 + float(j) * 0.0, bz2 + 0.9 + float(j) * 0.18), Vector3(0.05, 0.6, 0.05), Vector3(0, 0, 90), bone)
		if k % 3 == 0:
			Nature.add("blob", Vector3(bx2 - 0.7, 0.16, bz2 + 0.2), Vector3(0.38, 0.28, 0.38), Vector3.ZERO, Color(0.55, 0.4, 0.2))
		if k % 3 == 1:
			Nature.add("cyl", Vector3(bx2 + 0.9, 0.05, bz2), Vector3(0.7, 0.05, 0.7), Vector3.ZERO, Color(0.5, 0.36, 0.2))
		if k % 3 == 2:
			Nature.add("cyl", Vector3(bx2, 1.0, bz2 - 0.8), Vector3(0.06, 2.1, 0.06), Vector3(rng.randf_range(-12.0, 12.0), 0, rng.randf_range(-15.0, 15.0)), Color(0.45, 0.3, 0.18))
			Nature.add("cone", Vector3(bx2, 2.15, bz2 - 0.8), Vector3(0.14, 0.4, 0.14), Vector3.ZERO, Color(0.6, 0.6, 0.65))
	# Calaveras con velas en nichos de las paredes
	for k in 6:
		var kz: float = wz(69.0) + float(k) * 5.5
		for sx6 in [-1.0, 1.0]:
			var s6: float = sx6
			Nature.add("cube", Vector3(s6 * 6.0, 2.0, kz), Vector3(0.9, 0.18, 1.1), Vector3.ZERO, Color(0.36, 0.33, 0.33))
			Nature.add("blob", Vector3(s6 * 5.8, 2.3, kz), Vector3(0.3, 0.32, 0.3), Vector3.ZERO, Color(0.86, 0.82, 0.72))
			Nature.add("cyl", Vector3(s6 * 5.8, 2.28, kz + 0.45), Vector3(0.1, 0.35, 0.1), Vector3.ZERO, Color(0.9, 0.86, 0.7))
			glow("blob", Vector3(s6 * 5.8, 2.55, kz + 0.45), Vector3(0.09, 0.14, 0.09), Vector3.ZERO, Color(1.0, 0.7, 0.25))
	# Jaulas colgantes con esqueletos
	for jz in [wz(68.0), wz(64.5)]:
		for jx in [-3.2, 3.4]:
			Nature.add("cyl", Vector3(jx, 11.0, jz), Vector3(0.06, 5.0, 0.06), Vector3.ZERO, Color(0.2, 0.18, 0.18))
			Nature.add("cube", Vector3(jx, 8.2, jz), Vector3(1.1, 0.12, 1.1), Vector3.ZERO, Color(0.22, 0.2, 0.2))
			Nature.add("cube", Vector3(jx, 6.6, jz), Vector3(1.1, 0.12, 1.1), Vector3.ZERO, Color(0.22, 0.2, 0.2))
			for cx2 in [-0.5, 0.5]:
				for cz2 in [-0.5, 0.5]:
					Nature.add("cyl", Vector3(jx + cx2, 7.4, jz + cz2), Vector3(0.06, 1.6, 0.06), Vector3.ZERO, Color(0.24, 0.22, 0.22))
			Nature.add("blob", Vector3(jx, 7.0, jz), Vector3(0.22, 0.22, 0.22), Vector3.ZERO, Color(0.84, 0.8, 0.7))
			Nature.add("cyl", Vector3(jx, 6.8, jz), Vector3(0.28, 0.5, 0.2), Vector3.ZERO, Color(0.8, 0.76, 0.66))
	# Telaranas en los rincones
	for k in 8:
		var wz2: float = wz(70.0) + float(k) * 5.0
		var ws: float = -1.0 if k % 2 == 0 else 1.0
		Nature.add("cube", Vector3(ws * 5.7, 8.5, wz2), Vector3(0.03, 2.6, 2.4), Vector3(0, 0, ws * 25.0), Color(0.8, 0.8, 0.82))
	for tz in [wz(70.0), wz(66.0)]:
		brazier(root, Vector3(-6.4, 0, tz + 1.0), Color(1.0, 0.45, 0.2), false, 0.8)
		brazier(root, Vector3(6.4, 0, tz + 1.0), Color(1.0, 0.45, 0.2), false, 0.8)
	var rl := OmniLight3D.new()
	rl.light_color = Color(1.0, 0.4, 0.25)
	rl.light_energy = 1.2
	rl.omni_range = 16.0
	rl.position = Vector3(0, 5.0, wz(67.0))
	root.add_child(rl)


# ---------------------------------------------------------------- sala 3: gruta de las arpias

static func gruta(root: Node3D, rng: RandomNumberGenerator) -> void:
	# Nidos con plumas y huevos
	var nests: Array = [Vector3(-14, 0, wz(54.0)), Vector3(15, 0, wz(60.0)), Vector3(-17, 0, wz(60.5)), Vector3(8, 0, wz(52.5))]
	for np in nests:
		var n: Vector3 = np
		for k in 24:
			var a: float = float(k) * TAU / 24.0
			Nature.add("cyl", n + Vector3(cos(a) * 1.7, 0.2 + float(k % 3) * 0.12, sin(a) * 1.7), Vector3(0.1, 2.0, 0.1), Vector3(90 + rng.randf_range(-10, 10), -rad_to_deg(a) + 90.0, rng.randf_range(-12, 12)), Color(0.45, 0.32, 0.18).lerp(Color(0.6, 0.45, 0.25), rng.randf()))
		Nature.add("blob", n + Vector3(0, 0.1, 0), Vector3(1.6, 0.18, 1.6), Vector3.ZERO, Color(0.35, 0.26, 0.15))
		for k in 3:
			Nature.add("blob", n + Vector3(rng.randf_range(-0.6, 0.6), 0.35, rng.randf_range(-0.6, 0.6)), Vector3(0.22, 0.3, 0.22), Vector3.ZERO, Color(0.85, 0.88, 0.8))
		for k in 10:
			Nature.add("leaf", n + Vector3(rng.randf_range(-2.4, 2.4), 0.06, rng.randf_range(-2.4, 2.4)), Vector3(1.8, 1.0, 2.0), Vector3(0, rng.randf() * 360.0, 0), Color(0.2, 0.12, 0.25) if k % 3 else Color(0.55, 0.2, 0.3))
	# Montones de tesoro robado
	for tp in [Vector3(-22, 0, wz(55.0)), Vector3(21, 0, wz(54.0)), Vector3(-6, 0, wz(58.5)), Vector3(6, 0, wz(59.5))]:
		var t: Vector3 = tp
		for k in 30:
			var r: float = rng.randf() * 1.3
			var a2: float = rng.randf() * TAU
			var hh: float = 0.5 * (1.0 - r / 1.5)
			glow("cyl", t + Vector3(cos(a2) * r, hh + 0.05, sin(a2) * r), Vector3(0.18, 0.05, 0.18), Vector3(rng.randf_range(-25, 25), rng.randf() * 180.0, rng.randf_range(-25, 25)), Color(1.0, 0.82, 0.25).lerp(Color(1.0, 0.95, 0.6), rng.randf()))
		Nature.add("blob", t + Vector3(0.5, 0.35, 0.2), Vector3(0.3, 0.45, 0.3), Vector3.ZERO, Color(0.72, 0.4, 0.25))
		Nature.add("rock", t + Vector3(0, 0.12, 0), Vector3(1.4, 0.25, 1.4), Vector3.ZERO, Color(0.4, 0.35, 0.3))
		Nature.add("cube", t + Vector3(-0.9, 0.3, 0.6), Vector3(0.9, 0.08, 0.9), Vector3(30, 20, 0), Color(0.6, 0.45, 0.2))
	# Nidos grandes sobre monticulos de roca, con huevos moteados y huesos
	for np2 in nests:
		var n2: Vector3 = np2
		Nature.add("rock", n2 + Vector3(0, 0.3, 0), Vector3(3.6, 0.7, 3.6), Vector3(0, rng.randf() * 90.0, 0), Color(0.3, 0.28, 0.3))
		for k in 36:
			var a3: float = float(k) * TAU / 36.0
			var rr3: float = 2.5 + rng.randf_range(-0.15, 0.2)
			Nature.add("cyl", n2 + Vector3(cos(a3) * rr3, 0.75 + float(k % 4) * 0.12, sin(a3) * rr3), Vector3(0.12, 2.4, 0.12), Vector3(90 + rng.randf_range(-15, 15), -rad_to_deg(a3) + 90.0 + rng.randf_range(-25, 25), rng.randf_range(-15, 15)), Color(0.42, 0.3, 0.17).lerp(Color(0.58, 0.44, 0.24), rng.randf()))
		for k in 4:
			var ea := Vector3(rng.randf_range(-0.9, 0.9), 0.95, rng.randf_range(-0.9, 0.9))
			Nature.add("blob", n2 + ea, Vector3(0.34, 0.46, 0.34), Vector3.ZERO, Color(0.8, 0.82, 0.72))
			Nature.add("blob", n2 + ea + Vector3(0.1, 0.12, 0.12), Vector3(0.08, 0.06, 0.08), Vector3.ZERO, Color(0.35, 0.3, 0.2))
		for k in 5:
			var ba := Vector3(rng.randf_range(-3.2, 3.2), 0.1, rng.randf_range(-3.2, 3.2))
			Nature.add("cyl", n2 + ba, Vector3(0.1, 0.9, 0.1), Vector3(90, rng.randf() * 180.0, 0), Color(0.84, 0.8, 0.7))
			Nature.add("blob", n2 + ba + Vector3(0.5, 0.05, 0), Vector3(0.14, 0.12, 0.14), Vector3.ZERO, Color(0.84, 0.8, 0.7))
		for k in 14:
			Nature.add("leaf", n2 + Vector3(rng.randf_range(-4.5, 4.5), 0.05, rng.randf_range(-4.5, 4.5)), Vector3(0.9, 1.0, 1.4), Vector3(0, rng.randf() * 360.0, 0), Color(0.62, 0.62, 0.68).lerp(Color(0.2, 0.15, 0.28), rng.randf()))
	# Objetos robados: carro roto, sacos, anforas, escudos
	for sp2 in [Vector3(-9, 0, wz(52.0)), Vector3(12, 0, wz(57.0)), Vector3(0, 0, wz(54.5))]:
		var sv: Vector3 = sp2
		Nature.add("cube", sv + Vector3(0, 0.45, 0), Vector3(2.2, 0.15, 1.3), Vector3(0, 0, 14), Color(0.4, 0.28, 0.16))
		Nature.add("cyl", sv + Vector3(1.0, 0.5, 0.8), Vector3(0.9, 0.12, 0.9), Vector3(90, 0, 0), Color(0.32, 0.22, 0.13))
		Nature.add("cyl", sv + Vector3(-1.2, 0.2, -0.8), Vector3(0.9, 0.12, 0.9), Vector3(75, 40, 0), Color(0.32, 0.22, 0.13))
		for k in 3:
			Nature.add("blob", sv + Vector3(rng.randf_range(-1.6, 1.6), 0.3, rng.randf_range(1.2, 2.2)), Vector3(0.5, 0.45, 0.45), Vector3.ZERO, Color(0.55, 0.45, 0.3))
		Nature.add("blob", sv + Vector3(-1.8, 0.35, 1.2), Vector3(0.35, 0.5, 0.35), Vector3.ZERO, Color(0.68, 0.38, 0.24))
		Nature.add("cyl", sv + Vector3(2.0, 0.08, -0.4), Vector3(0.8, 0.06, 0.8), Vector3.ZERO, Color(0.55, 0.4, 0.2))
	# Costillar enorme de una presa y pilares de posada con arañazos
	for k in 7:
		var rx: float = -2.0 + float(k) * 0.9
		Nature.add("cyl", Vector3(-12.0 + rx * 0.0, 1.1, wz(51.5) + rx), Vector3(0.14, 2.6, 0.14), Vector3(0, 0, 90 - 12.0 * absf(float(k) - 3.0)), Color(0.82, 0.78, 0.68))
	for pz in [Vector3(-19, 0, wz(57.0)), Vector3(18, 0, wz(52.0)), Vector3(3, 0, wz(60.5))]:
		var pv2: Vector3 = pz
		Nature.add("cone", pv2 + Vector3(0, 3.5, 0), Vector3(1.2, 7.0, 1.2), Vector3(180, 0, 0), Color(0.32, 0.3, 0.33))
		for k in 4:
			Nature.add("cube", pv2 + Vector3(0.58, 1.4 + float(k) * 0.35, 0.1 * float(k)), Vector3(0.02, 0.3, 0.05), Vector3(0, 0, 15), Color(0.7, 0.62, 0.55))
	# Setas azules bioluminiscentes (dan luz azulada)
	for k in 26:
		var mxp: float = rng.randf_range(-24.0, 24.0)
		var mzp: float = wz(51.0) + rng.randf() * 22.0
		var mh: float = rng.randf_range(0.25, 0.7)
		Nature.add("cyl", Vector3(mxp, mh * 0.5, mzp), Vector3(0.05, mh, 0.05), Vector3.ZERO, Color(0.7, 0.75, 0.85))
		glow("blob", Vector3(mxp, mh + 0.05, mzp), Vector3(0.22, 0.12, 0.22), Vector3.ZERO, Color(0.3, 0.65, 1.0) if k % 4 else Color(0.7, 0.4, 1.0))
	# Plumas flotando
	particles(root, Vector3(0, 6, wz(56.0)), Vector3(24, 6, 8), Color(0.75, 0.72, 0.8, 0.8), 18, -0.03, 0.06, 9.0)
	# Telarañas colgantes
	for k in 12:
		var wxp: float = rng.randf_range(-20.0, 20.0)
		var wzp: float = wz(51.0) + rng.randf() * 40.0
		Nature.add("blob", Vector3(wxp, 12.8, wzp), Vector3(0.8, 3.0, 0.8), Vector3.ZERO, Color(0.85, 0.85, 0.9))
	# Antorchas en los pilares de roca
	for pp in [Vector2i(13, 54), Vector2i(13, 58), Vector2i(23, 54), Vector2i(23, 58)]:
		var pv: Vector2i = pp
		brazier(root, Vector3(wx(float(pv.x)) + 2.6, 0, wz(float(pv.y))), Color(0.35, 0.8, 1.0), false, 0.9)
	for lp in [Vector3(-14, 4, wz(56.0)), Vector3(14, 4, wz(56.0))]:
		var l := OmniLight3D.new()
		l.light_color = Color(0.5, 0.75, 1.0)
		l.light_energy = 1.1
		l.omni_range = 16.0
		l.position = lp
		root.add_child(l)
	particles(root, Vector3(0, 5, wz(56.0)), Vector3(18, 5, 5), Color(0.7, 0.85, 1.0), 30, 0.04, 0.03, 9.0)


# ---------------------------------------------------------------- sala 4: cristales

static func crystal_room(root: Node3D, rng: RandomNumberGenerator, pedestals: Array, door_z: float) -> void:
	var cz: float = wz(42.5)
	# Circulo ceremonial grande en el suelo
	_dcyl(root, Vector3(0, 0.03, cz), 11.0, 11.0, 0.012, Color(0.22, 0.2, 0.26), 0.0, 36)
	_dcyl(root, Vector3(0, 0.045, cz), 10.4, 10.4, 0.012, Color(0.5, 0.42, 0.22), 0.8, 36)
	_dcyl(root, Vector3(0, 0.06, cz), 10.0, 10.0, 0.012, Color(0.16, 0.15, 0.2), 0.0, 36)
	_dcyl(root, Vector3(0, 0.075, cz), 5.4, 5.4, 0.012, Color(0.5, 0.42, 0.22), 0.8, 30)
	_dcyl(root, Vector3(0, 0.09, cz), 5.0, 5.0, 0.012, Color(0.14, 0.13, 0.18), 0.0, 30)
	for k in 24:
		var a: float = float(k) * TAU / 24.0
		glow("cube", Vector3(cos(a) * 7.7, 0.1, cz + sin(a) * 7.7), Vector3(0.7, 0.03, 0.18), Vector3(0, -rad_to_deg(a), 0), Color(0.95, 0.8, 0.35) if k % 2 == 0 else Color(0.5, 0.7, 1.0))
	# Lineas de runas desde cada pedestal al centro y hasta la puerta
	for pd in pedestals:
		var pv: Vector3 = pd
		var to: Vector3 = Vector3(0, 0, cz)
		var steps: int = 9
		for i in steps:
			var t: float = float(i) / float(steps)
			var pos: Vector3 = pv.lerp(to, t)
			glow("cube", Vector3(pos.x, 0.1, pos.z), Vector3(0.2, 0.03, 0.55), Vector3(0, rad_to_deg(atan2(to.x - pv.x, to.z - pv.z)), 0), Color(0.6, 0.75, 1.0))
	for i in 12:
		glow("cube", Vector3(0, 0.1, cz - 2.0 - float(i) * 1.6), Vector3(0.25, 0.03, 0.8), Vector3.ZERO, Color(1.0, 0.85, 0.4))
	# Escalones bajo cada pedestal
	for pd2 in pedestals:
		var p2: Vector3 = pd2
		_dcyl(root, p2 + Vector3(0, 0.1, 0), 2.2, 2.4, 0.2, Color(0.4, 0.38, 0.42))
		_dcyl(root, p2 + Vector3(0, 0.25, 0), 1.7, 1.9, 0.15, Color(0.46, 0.44, 0.48))
	# Grandes cristales en las esquinas
	for cp in [Vector3(-26, 0, cz - 10), Vector3(26, 0, cz - 10), Vector3(-26, 0, cz + 11), Vector3(26, 0, cz + 11)]:
		var cvec: Vector3 = cp
		if absf(cvec.x) > 22.0:
			cvec.x = signf(cvec.x) * 22.0
		var col: Color = [Color(0.45, 0.65, 1.0), Color(0.75, 0.45, 1.0)][int(absf(cvec.x + cvec.z)) % 2]
		for k in 7:
			var h: float = rng.randf_range(1.8, 4.8)
			glow("cone", cvec + Vector3(rng.randf_range(-1.0, 1.0), h * 0.5, rng.randf_range(-1.0, 1.0)), Vector3(0.35, h, 0.35), Vector3(rng.randf_range(-20, 20), rng.randf() * 180.0, rng.randf_range(-20, 20)), col.lerp(Color(1, 1, 1), rng.randf() * 0.35))
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 1.2
		l.omni_range = 12.0
		l.position = cvec + Vector3(0, 2.5, 0)
		root.add_child(l)
	# Arco de la puerta con relieve
	for sx in [-1.0, 1.0]:
		var s: float = sx
		Nature.add("cube", Vector3(s * 7.6, 5.0, door_z + 3.0), Vector3(1.6, 10.0, 1.8), Vector3.ZERO, Color(0.52, 0.48, 0.5))
	Nature.add("cube", Vector3(0, 10.6, door_z + 3.0), Vector3(16.0, 1.4, 2.0), Vector3.ZERO, Color(0.56, 0.52, 0.54))
	particles(root, Vector3(0, 4, cz), Vector3(12, 4, 9), Color(0.7, 0.8, 1.0), 40, 0.1, 0.03, 8.0)


# ---------------------------------------------------------------- sala 5: abismo

static func pit(root: Node3D, rng: RandomNumberGenerator) -> void:
	var x0: float = wx(10.0) - 2.0
	var x1: float = wx(26.0) + 2.0
	var z0: float = wz(19.0) - 2.0
	var z1: float = wz(28.0) + 2.0
	# Bordes luminosos para ver donde aterrizar
	for r in ROWS:
		for c in COLS:
			if cell(c, r) != 3:
				continue
			var center := Vector3(wx(float(c)), 0.0, wz(float(r)))
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var dv: Vector2i = d
				if cell(c + dv.x, r + dv.y) == 3:
					continue
				var e: Vector3 = center + Vector3(float(dv.x), 0, float(dv.y)) * 1.92
				var sz := Vector3(0.12, 0.05, CELL) if dv.x != 0 else Vector3(CELL, 0.05, 0.12)
				glow("cube", e + Vector3(0, 0.03, 0), sz, Vector3.ZERO, Color(1.0, 0.7, 0.25))
	# Pinchos de obsidiana y rocas ardientes saliendo de la lava
	for k in 40:
		var px: float = rng.randf_range(x0, x1)
		var pz: float = rng.randf_range(z0, z1)
		var c2: int = int(round(18.0 + px / CELL))
		var r2: int = int(round(79.0 + pz / CELL))
		if cell(c2, r2) != 2:
			continue
		var h: float = rng.randf_range(1.5, 5.0)
		Nature.add("cone", Vector3(px, -5.8 + h * 0.5, pz), Vector3(rng.randf_range(0.5, 1.1), h, rng.randf_range(0.5, 1.1)), Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)), Color(0.12, 0.1, 0.13))
		glow("cone", Vector3(px, -5.7 + h * 0.25, pz), Vector3(0.6, h * 0.5, 0.6), Vector3.ZERO, Color(1.0, 0.45, 0.1))
	# Burbujas de lava animadas
	for k in 10:
		var bx: float = rng.randf_range(x0 + 4.0, x1 - 4.0)
		var bz: float = rng.randf_range(z0 + 4.0, z1 - 4.0)
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.7
		sm.height = 1.4
		sm.radial_segments = 8
		sm.rings = 4
		b.mesh = sm
		b.material_override = Zones.mat(Color(1.0, 0.65, 0.2), 2.0)
		b.position = Vector3(bx, -5.8, bz)
		root.add_child(b)
		var tw := b.create_tween().set_loops()
		tw.tween_interval(randf() * 2.0)
		tw.tween_property(b, "position:y", -5.5, 0.9)
		tw.tween_property(b, "scale", Vector3(1.6, 0.2, 1.6), 0.25)
		tw.tween_property(b, "position:y", -6.3, 0.01)
		tw.tween_property(b, "scale", Vector3.ONE, 0.01)
		tw.tween_interval(1.0 + randf())
	# Cadenas y restos de un puente colgante
	for sx in [-1.0, 1.0]:
		var s: float = sx
		for k in 8:
			Nature.add("cyl", Vector3(s * 14.0, 13.6 - float(k) * 0.55, wz(23.5)), Vector3(0.1, 0.5, 0.1), Vector3(0, float(k % 2) * 90.0, 0), Color(0.3, 0.26, 0.22))
	for k in 6:
		Nature.add("plank", Vector3(-8.0 + float(k) * 1.2, 11.0 - float(k % 3) * 0.7, wz(30.0) - 0.6), Vector3(0.9, 0.12, 0.3), Vector3(0, 0, rng.randf_range(-30, 30)), Color(0.7, 0.55, 0.35))
	# Costra oscura flotando y grietas brillantes sobre la lava
	for k in 22:
		var qx: float = rng.randf_range(x0 + 2.0, x1 - 2.0)
		var qz: float = rng.randf_range(z0 + 2.0, z1 - 2.0)
		var qc: int = int(round(18.0 + qx / CELL))
		var qr: int = int(round(79.0 + qz / CELL))
		if cell(qc, qr) != 2:
			continue
		Nature.add("rock", Vector3(qx, -5.78, qz), Vector3(rng.randf_range(1.2, 3.2), 0.12, rng.randf_range(1.2, 3.2)), Vector3(0, rng.randf() * 360.0, 0), Color(0.15, 0.12, 0.13))
	for k in 30:
		var gx: float = rng.randf_range(x0 + 2.0, x1 - 2.0)
		var gz: float = rng.randf_range(z0 + 2.0, z1 - 2.0)
		glow("cube", Vector3(gx, -5.74, gz), Vector3(rng.randf_range(1.0, 3.0), 0.02, 0.12), Vector3(0, rng.randf() * 180.0, 0), Color(1.0, 0.9, 0.4))
	# Cascadas de lava por las paredes del foso
	for k in 9:
		var fx: float = x0 + 1.0 + float(k) * ((x1 - x0 - 2.0) / 8.0)
		var fl: float = rng.randf_range(2.5, 5.0)
		glow("cube", Vector3(fx, -fl * 0.5 - 0.3, z0 + 0.1), Vector3(0.5, fl, 0.1), Vector3.ZERO, Color(1.0, 0.5, 0.12))
		if k % 3 == 0:
			glow("cube", Vector3(fx, -5.2, z0 + 0.4), Vector3(1.4, 0.4, 0.8), Vector3.ZERO, Color(1.0, 0.7, 0.25))
	for k in 5:
		var fz: float = z0 + 6.0 + float(k) * 7.5
		glow("cube", Vector3(x0 + 0.1, -2.6, fz), Vector3(0.1, 5.2, 0.5), Vector3.ZERO, Color(1.0, 0.5, 0.12))
		glow("cube", Vector3(x1 - 0.1, -2.6, fz + 2.0), Vector3(0.1, 5.2, 0.5), Vector3.ZERO, Color(1.0, 0.5, 0.12))
	# Columnas de obsidiana quebradas y gotas de lava en el techo
	for k in 8:
		var ox: float = rng.randf_range(x0 + 4.0, x1 - 4.0)
		var oz: float = rng.randf_range(z0 + 4.0, z1 - 4.0)
		var oc: int = int(round(18.0 + ox / CELL))
		var orr: int = int(round(79.0 + oz / CELL))
		if cell(oc, orr) != 2:
			continue
		var oh: float = rng.randf_range(3.0, 6.5)
		Nature.add("cyl", Vector3(ox, -5.8 + oh * 0.5, oz), Vector3(1.0, oh, 1.0), Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)), Color(0.1, 0.09, 0.12))
		Nature.add("cube", Vector3(ox, -5.8 + oh + 0.1, oz), Vector3(1.3, 0.25, 1.3), Vector3(0, rng.randf() * 90.0, 0), Color(0.14, 0.12, 0.15))
		glow("cube", Vector3(ox, -5.7, oz), Vector3(1.15, 0.5, 1.15), Vector3.ZERO, Color(1.0, 0.45, 0.1))
	for k in 24:
		var dx: float = rng.randf_range(x0 + 2.0, x1 - 2.0)
		var dz: float = rng.randf_range(z0 + 2.0, z1 - 2.0)
		glow("cone", Vector3(dx, 11.8, dz), Vector3(0.14, 0.5, 0.14), Vector3(180, 0, 0), Color(1.0, 0.55, 0.15))
	# Muelle del puente roto en la entrada y estatua guardiana en la salida
	for k in 5:
		Nature.add("plank", Vector3(-2.6 + float(k) * 1.3, 0.04, wz(28.6)), Vector3(1.1, 0.1, 0.35), Vector3(0, 0, 0), Color(0.3, 0.2, 0.12))
	for sx2 in [-1.0, 1.0]:
		var s2: float = sx2
		Nature.add("cyl", Vector3(s2 * 3.4, 1.4, wz(28.6)), Vector3(0.3, 2.8, 0.3), Vector3(0, 0, s2 * -8.0), Color(0.3, 0.2, 0.12))
		Nature.add("cube", Vector3(s2 * 3.4, 2.9, wz(28.6)), Vector3(0.5, 0.2, 0.5), Vector3.ZERO, Color(0.3, 0.2, 0.12))
		brazier(root, Vector3(s2 * 5.5, 0, wz(30.0)), Color(1.0, 0.4, 0.15), true, 1.0)
		var gz2: float = wz(17.5)
		Nature.add("cube", Vector3(s2 * 6.0, 1.0, gz2), Vector3(2.0, 2.0, 2.0), Vector3.ZERO, Color(0.28, 0.26, 0.28))
		Nature.add("cyl", Vector3(s2 * 6.0, 3.8, gz2), Vector3(0.9, 3.6, 0.7), Vector3.ZERO, Color(0.34, 0.31, 0.32))
		Nature.add("blob", Vector3(s2 * 6.0, 5.9, gz2), Vector3(0.7, 0.8, 0.7), Vector3.ZERO, Color(0.36, 0.33, 0.34))
		glow("blob", Vector3(s2 * 5.7, 6.0, gz2 + 0.45), Vector3(0.12, 0.08, 0.05), Vector3.ZERO, Color(1.0, 0.35, 0.1))
		glow("blob", Vector3(s2 * 6.3, 6.0, gz2 + 0.45), Vector3(0.12, 0.08, 0.05), Vector3.ZERO, Color(1.0, 0.35, 0.1))
	# Humo y brasas
	particles(root, Vector3((x0 + x1) * 0.5, 2.0, (z0 + z1) * 0.5), Vector3(30, 1, 18), Color(0.3, 0.25, 0.25, 0.3), 16, 0.9, 0.18, 7.0)
	# Chispas
	particles(root, Vector3((x0 + x1) * 0.5, -3.0, (z0 + z1) * 0.5), Vector3(30, 1, 18), Color(1.0, 0.55, 0.15), 70, 1.6, 0.06, 5.0)
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.45, 0.2)
	ll.light_energy = 1.6
	ll.omni_range = 26.0
	ll.position = Vector3((x0 + x1) * 0.5, 4.0, (z0 + z1) * 0.5)
	root.add_child(ll)


# ---------------------------------------------------------------- sala 6: guarida

static func lair(root: Node3D, rng: RandomNumberGenerator, cradle: Vector3) -> void:
	var cz: float = wz(8.0)
	# Gran nido en el centro: aro de ramas y plumas
	for k in 70:
		var a: float = rng.randf() * TAU
		var rr: float = rng.randf_range(2.6, 4.6)
		Nature.add("cyl", Vector3(cos(a) * rr, 0.35 + rng.randf() * 0.9, cz + sin(a) * rr), Vector3(0.14, rng.randf_range(2.5, 4.0), 0.14), Vector3(90 + rng.randf_range(-20, 20), -rad_to_deg(a) + 90.0 + rng.randf_range(-30, 30), rng.randf_range(-20, 20)), Color(0.38, 0.27, 0.15).lerp(Color(0.6, 0.45, 0.24), rng.randf()))
	for k in 24:
		Nature.add("leaf", Vector3(rng.randf_range(-4.0, 4.0), 0.5 + rng.randf() * 0.4, cz + rng.randf_range(-4.0, 4.0)), Vector3(2.4, 1.0, 2.6), Vector3(rng.randf_range(-20, 20), rng.randf() * 360.0, rng.randf_range(-20, 20)), Color(0.15, 0.1, 0.22) if k % 3 else Color(0.6, 0.15, 0.3))
	# Tesoros: monedas, huesos y costillar
	for k in 8:
		var a2: float = float(k) * TAU / 8.0 + 0.3
		var tp := Vector3(cos(a2) * 12.0, 0, cz + sin(a2) * 12.0)
		if cell(int(round(18.0 + tp.x / CELL)), int(round(79.0 + tp.z / CELL))) != 1:
			continue
		for j in 24:
			var r: float = rng.randf() * 1.6
			var a3: float = rng.randf() * TAU
			glow("cyl", tp + Vector3(cos(a3) * r, 0.5 * (1.0 - r / 1.8) + 0.05, sin(a3) * r), Vector3(0.2, 0.05, 0.2), Vector3(rng.randf_range(-25, 25), rng.randf() * 180.0, rng.randf_range(-25, 25)), Color(1.0, 0.82, 0.25).lerp(Color(1.0, 0.95, 0.6), rng.randf()))
		if k % 2 == 0:
			for j in 5:
				Nature.add("cyl", tp + Vector3(-0.8 + float(j) * 0.4, 0.55, 1.6), Vector3(0.06, 1.3, 0.06), Vector3(0, 0, 70), Color(0.9, 0.87, 0.78))
			Nature.add("cyl", tp + Vector3(0, 0.6, 1.6), Vector3(0.07, 2.0, 0.07), Vector3(90, 90, 0), Color(0.9, 0.87, 0.78))
	# Panal de miel tras la cuna
	for row in 6:
		for col in 11:
			var hx: float = -9.5 + float(col) * 1.9 + (0.95 if row % 2 == 1 else 0.0)
			var hy: float = 2.0 + float(row) * 1.65
			glow("hex", Vector3(hx, hy, cradle.z - 4.9), Vector3(0.95, 0.4, 0.95), Vector3(90, 0, 0), Color(1.0, 0.72, 0.2).lerp(Color(0.8, 0.5, 0.1), rng.randf()))
	for k in 7:
		var dx: float = -8.0 + float(k) * 2.7
		var dh: float = rng.randf_range(2.0, 5.0)
		glow("cone", Vector3(dx, 14.0 - dh * 0.5, cradle.z - 4.0), Vector3(0.3, dh, 0.3), Vector3(180, 0, 0), Color(1.0, 0.7, 0.15))
	# Charcos de miel brillantes
	for k in 6:
		var a4: float = float(k) * TAU / 6.0 + 1.0
		glow("cyl", Vector3(cos(a4) * 7.5, 0.04, cz + sin(a4) * 7.5), Vector3(1.6, 0.03, 1.2), Vector3(0, rng.randf() * 90.0, 0), Color(1.0, 0.7, 0.15))
	# Anillos del suelo
	_dcyl(root, Vector3(0, 0.025, cz), 6.6, 6.6, 0.012, Color(0.25, 0.2, 0.2), 0.0, 32)
	_dcyl(root, Vector3(0, 0.04, cz), 6.0, 6.0, 0.012, Color(0.85, 0.6, 0.2), 0.7, 32)
	_dcyl(root, Vector3(0, 0.055, cz), 5.6, 5.6, 0.012, Color(0.2, 0.17, 0.18), 0.0, 32)
	# Cuna: dosel con cortinas, estrellitas y brillo
	for sx in [-1.0, 1.0]:
		var s: float = sx
		for sz in [-1.0, 1.0]:
			var sz2: float = sz
			_box(root, cradle + Vector3(s * 1.6, 1.7, sz2 * 1.0), Vector3(0.12, 3.4, 0.12), Color(0.5, 0.35, 0.2))
	_box(root, cradle + Vector3(0, 3.4, 0), Vector3(3.6, 0.12, 2.4), Color(0.5, 0.35, 0.2))
	_box(root, cradle + Vector3(-1.6, 2.6, 0), Vector3(0.05, 1.7, 2.2), Color(0.85, 0.82, 0.95), Vector3(0, 0, -8))
	_box(root, cradle + Vector3(1.6, 2.6, 0), Vector3(0.05, 1.7, 2.2), Color(0.85, 0.82, 0.95), Vector3(0, 0, 8))
	for k in 5:
		glow("blob", cradle + Vector3(-1.0 + float(k) * 0.5, 3.1 - float(k % 2) * 0.3, 0.0), Vector3(0.1, 0.1, 0.1), Vector3.ZERO, Color(1.0, 0.9, 0.5))
	glow("blob", cradle + Vector3(0, 1.1, 0.1), Vector3(0.5, 0.25, 0.35), Vector3.ZERO, Color(1.0, 0.9, 0.7))
	# Antorchas del anillo exterior
	for k in 6:
		var a5: float = float(k) * TAU / 6.0 + 0.5
		var bp := Vector3(cos(a5) * 17.0, 0, cz + sin(a5) * 17.0)
		if cell(int(round(18.0 + bp.x / CELL)), int(round(79.0 + bp.z / CELL))) != 1:
			continue
		brazier(root, bp, Color(1.0, 0.55, 0.2), k % 2 == 0, 1.2)
	# ===== Version epica: columnas colosales, alas, cascadas de miel, arana de luz =====
	var stone := Color(0.62, 0.58, 0.56)
	var goldc := Color(0.85, 0.65, 0.25)
	# Grandes columnas en anillo (algunas rotas)
	for k in 11:
		var ca: float = float(k) * TAU / 11.0 + 0.25
		var cpos := Vector3(cos(ca) * 19.0, 0.0, cz + sin(ca) * 19.0)
		if cell(int(round(18.0 + cpos.x / CELL)), int(round(79.0 + cpos.z / CELL))) != 1:
			continue
		if sin(ca) > 0.85:
			continue
		if Vector2(cpos.x - cradle.x, cpos.z - cradle.z).length() < 10.0:
			continue
		var broken: bool = (k % 4 == 3)
		var hcol: float = 8.5 if broken else 13.5
		Nature.add("cyl", cpos + Vector3(0, hcol * 0.5, 0), Vector3(2.4, hcol, 2.4), Vector3.ZERO, stone)
		Nature.add("cube", cpos + Vector3(0, 0.5, 0), Vector3(3.8, 1.0, 3.8), Vector3.ZERO, Color(0.33, 0.3, 0.31))
		Nature.add("cube", cpos + Vector3(0, 1.3, 0), Vector3(3.2, 0.5, 3.2), Vector3.ZERO, Color(0.36, 0.33, 0.34))
		for j in 3:
			glow("cyl", cpos + Vector3(0, 2.5 + float(j) * 3.2, 0), Vector3(2.5, 0.12, 2.5), Vector3.ZERO, goldc)
		if not broken:
			Nature.add("cube", cpos + Vector3(0, 13.4, 0), Vector3(3.6, 0.9, 3.6), Vector3.ZERO, Color(0.36, 0.33, 0.34))
		else:
			for j in 4:
				Nature.add("rock", cpos + Vector3(rng.randf_range(-3.5, 3.5), 0.6, rng.randf_range(-3.5, 3.5)), Vector3(1.4, 1.0, 1.4), Vector3(0, rng.randf() * 360.0, 0), Color(0.38, 0.35, 0.36))
			Nature.add("cyl", cpos + Vector3(4.0, 1.2, 1.5), Vector3(2.2, 4.0, 2.2), Vector3(0, 0, 90), stone)
		# Estandarte largo
		if not broken:
			var toc: Vector3 = (Vector3(0, 0, cz) - cpos).normalized()
			_box(root, cpos + toc * 1.35 + Vector3(0, 8.0, 0), Vector3(1.3, 7.0, 0.06), Color(0.55, 0.1, 0.15), Vector3(0, rad_to_deg(atan2(toc.x, toc.z)), 0))
			_box(root, cpos + toc * 1.38 + Vector3(0, 8.0, 0), Vector3(0.18, 6.8, 0.04), goldc, Vector3(0, rad_to_deg(atan2(toc.x, toc.z)), 0), 0.3)
	# Dais escalonado del nido central con aros brillantes
	_dcyl(root, Vector3(0, 0.05, cz), 10.5, 10.5, 0.1, Color(0.3, 0.27, 0.28), 0.0, 40)
	_dcyl(root, Vector3(0, 0.12, cz), 10.0, 10.0, 0.06, Color(0.9, 0.65, 0.2), 0.9, 40)
	_dcyl(root, Vector3(0, 0.16, cz), 9.8, 9.8, 0.06, Color(0.2, 0.17, 0.2), 0.0, 40)
	for k in 36:
		var ra: float = float(k) * TAU / 36.0
		glow("cube", Vector3(cos(ra) * 8.2, 0.2, cz + sin(ra) * 8.2), Vector3(0.9, 0.03, 0.2), Vector3(0, -rad_to_deg(ra), 0), Color(1.0, 0.8, 0.35) if k % 2 == 0 else Color(0.6, 0.35, 1.0))
	# Alas colosales de arpia en el fondo, a ambos lados de la cuna
	for wsx in [-1.0, 1.0]:
		var ws: float = wsx
		for row in 3:
			for f in 12:
				var fl: float = 7.0 - float(f) * 0.38 + float(row) * 0.3
				var fx: float = ws * (3.5 + float(f) * 1.45)
				var fy: float = 11.5 - float(f) * 0.55 - float(row) * 1.5
				Nature.add("leaf", Vector3(fx, fy, cradle.z - 5.6 + float(row) * 0.05), Vector3(1.3, 1.0, fl * 0.5), Vector3(0, 0, -ws * (38.0 + float(f) * 2.0)), Color(0.12, 0.08, 0.2).lerp(Color(0.35, 0.1, 0.35), float(row) / 3.0 + float(f % 2) * 0.08))
	# Cascadas de miel dorada detras de la cuna
	for k in 5:
		var mx: float = -7.0 + float(k) * 3.5
		glow("cube", Vector3(mx, 6.8, cradle.z - 5.3), Vector3(0.5, 14.0, 0.1), Vector3.ZERO, Color(1.0, 0.72, 0.2))
		glow("cube", Vector3(mx, 0.12, cradle.z - 4.4), Vector3(1.6, 0.06, 1.8), Vector3.ZERO, Color(1.0, 0.75, 0.25))
	# Lamparas colgantes: aros de hierro con llamas
	for lp2 in [Vector3(-8, 0, cz + 2.0), Vector3(8, 0, cz + 2.0), Vector3(0, 0, cz - 9.0)]:
		var lv: Vector3 = lp2
		for k in 22:
			Nature.add("cyl", Vector3(lv.x, 13.2 - float(k) * 0.3, lv.z), Vector3(0.1, 0.3, 0.1), Vector3(0, float(k % 2) * 90.0, 0), Color(0.22, 0.2, 0.2))
		for k in 24:
			var la: float = float(k) * TAU / 24.0
			Nature.add("cube", Vector3(lv.x + cos(la) * 2.0, 6.5, lv.z + sin(la) * 2.0), Vector3(0.5, 0.25, 0.25), Vector3(0, -rad_to_deg(la), 0), Color(0.24, 0.22, 0.22))
			if k % 3 == 0:
				glow("cone", Vector3(lv.x + cos(la) * 2.0, 6.95, lv.z + sin(la) * 2.0), Vector3(0.3, 0.7, 0.3), Vector3.ZERO, Color(1.0, 0.6, 0.2))
	# Haces de luz desde grietas del techo
	for k in 7:
		var bxp: float = -12.0 + float(k) * 4.0
		var bzp: float = cz - 6.0 + float((k * 5) % 11)
		glow("cube", Vector3(bxp, 7.0, bzp), Vector3(0.35, 14.0, 0.35), Vector3(0, 0, 8.0), Color(0.2, 0.17, 0.11))
	# Armas y yelmos de heroes caidos; lanzas clavadas
	for k in 9:
		var fa: float = rng.randf() * TAU
		var fr: float = rng.randf_range(10.5, 16.0)
		var fp := Vector3(cos(fa) * fr, 0, cz + sin(fa) * fr)
		if cell(int(round(18.0 + fp.x / CELL)), int(round(79.0 + fp.z / CELL))) != 1:
			continue
		Nature.add("cyl", fp + Vector3(0, 1.1, 0), Vector3(0.06, 2.3, 0.06), Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-14, 14)), Color(0.45, 0.3, 0.18))
		Nature.add("cone", fp + Vector3(0, 2.35, 0), Vector3(0.14, 0.4, 0.14), Vector3.ZERO, Color(0.6, 0.6, 0.65))
		Nature.add("blob", fp + Vector3(0.9, 0.2, 0.6), Vector3(0.3, 0.28, 0.3), Vector3.ZERO, Color(0.62, 0.45, 0.22))
		Nature.add("cyl", fp + Vector3(-0.8, 0.06, 0.5), Vector3(0.8, 0.06, 0.8), Vector3.ZERO, Color(0.5, 0.36, 0.2))
	# Escalones a la cuna (decorativos, sin colision)
	for st in 3:
		Nature.add("cube", cradle + Vector3(0, 0.03 + float(st) * 0.04, 3.6 - float(st) * 0.9), Vector3(7.0 - float(st) * 1.2, 0.08, 0.9), Vector3.ZERO, Color(0.42, 0.38, 0.36))
		glow("cube", cradle + Vector3(0, 0.1 + float(st) * 0.04, 3.15 - float(st) * 0.9), Vector3(6.6 - float(st) * 1.2, 0.02, 0.05), Vector3.ZERO, goldc)
	for lx2 in [Vector3(0, 6.0, cz), Vector3(0, 5.0, cradle.z + 4.0)]:
		var el := OmniLight3D.new()
		el.light_color = Color(1.0, 0.7, 0.35)
		el.light_energy = 1.4
		el.omni_range = 22.0
		el.position = lx2
		root.add_child(el)
	particles(root, Vector3(0, 5, cz), Vector3(18, 5, 16), Color(1.0, 0.85, 0.5), 45, 0.06, 0.035, 9.0)
