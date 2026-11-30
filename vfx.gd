extends RefCounted

# Detalles de la aldea: casas, fuente grande, establo, huertos, caminos y suelo.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Tex = preload("res://textures.gd")
const Animals = preload("res://animals.gd")
const State = preload("res://state.gd")


# Pieza instanciada (MultiMesh) en el marco local de g.
static func nb(g: Node3D, kind: String, lp: Vector3, sc: Vector3, col: Color, rot: Vector3 = Vector3.ZERO) -> void:
	var e := Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z))
	var bs: Basis = Basis.from_euler(e) * Basis.from_scale(sc)
	Nature.add_xf(kind, g.transform * Transform3D(bs, lp), col)


static func _wmat(a: float, col: Color = Color(0.7, 0.88, 1.0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, a)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _mi(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, pos: Vector3, rt: float, rb: float, h: float, mat: Material, seg: int = 16) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	return _mi(parent, cm, pos, mat)


# ---------------------------------------------------------------- casas

static func house_detail(g: Node3D, w: float, d: float, h: float, rng: RandomNumberGenerator, doorc: Color, idx: int) -> void:
	var fz: float = d * 0.5
	var beam := Color(0.32, 0.22, 0.14)
	var stone := Color(0.72, 0.7, 0.66)
	# Vigas y esquinas
	for sx in [-1.0, 1.0]:
		var s: float = sx
		nb(g, "plank", Vector3(s * (w * 0.5 + 0.02), h * 0.5, fz + 0.02), Vector3(0.24, h, 0.24), Color(0.8, 0.62, 0.45))
		nb(g, "plank", Vector3(s * (w * 0.5 + 0.02), h * 0.5, -fz - 0.02), Vector3(0.24, h, 0.24), Color(0.8, 0.62, 0.45))
	nb(g, "plank", Vector3(0, h - 0.1, fz + 0.06), Vector3(w + 0.2, 0.22, 0.14), Color(0.8, 0.62, 0.45))
	nb(g, "plank", Vector3(0, 0.66, fz + 0.06), Vector3(w + 0.2, 0.12, 0.12), Color(0.8, 0.62, 0.45))
	nb(g, "plank", Vector3(0, h - 0.1, -fz - 0.06), Vector3(w + 0.2, 0.22, 0.14), Color(0.8, 0.62, 0.45))
	# Puerta con marco de piedra, tablones, tirador y escalones
	nb(g, "cube", Vector3(-0.78, 1.15, fz + 0.1), Vector3(0.16, 2.3, 0.16), stone)
	nb(g, "cube", Vector3(0.78, 1.15, fz + 0.1), Vector3(0.16, 2.3, 0.16), stone)
	nb(g, "cube", Vector3(0, 2.36, fz + 0.1), Vector3(1.9, 0.22, 0.22), stone)
	for k in 3:
		nb(g, "cube", Vector3(-0.4 + float(k) * 0.4, 1.1, fz + 0.13), Vector3(0.03, 2.1, 0.03), doorc.darkened(0.45))
	nb(g, "cube", Vector3(0, 0.9, fz + 0.13), Vector3(1.3, 0.05, 0.03), doorc.darkened(0.45))
	nb(g, "blob", Vector3(0.45, 1.1, fz + 0.17), Vector3(0.07, 0.07, 0.05), Color(0.9, 0.72, 0.2))
	nb(g, "cube", Vector3(0, 0.1, fz + 0.75), Vector3(2.0, 0.2, 0.8), stone.darkened(0.08))
	nb(g, "cube", Vector3(0, 0.04, fz + 1.35), Vector3(2.4, 0.08, 0.5), stone)
	# Farol junto a la puerta
	nb(g, "plank", Vector3(1.25, 2.15, fz + 0.2), Vector3(0.06, 0.06, 0.34), beam)
	Zones.deco_box(g, Vector3(1.25, 1.95, fz + 0.36), Vector3(0.18, 0.26, 0.18), Color(1.0, 0.8, 0.4), Vector3.ZERO, 1.6)
	# Marcos de ventanas, cajas de flores
	for sx2 in [-1.0, 1.0]:
		var s2: float = sx2
		var wx: float = s2 * w * 0.3
		nb(g, "cube", Vector3(wx, 2.42, fz + 0.1), Vector3(1.5, 0.1, 0.1), Color(0.96, 0.95, 0.92))
		nb(g, "cube", Vector3(wx, 1.4, fz + 0.12), Vector3(1.4, 0.08, 0.14), Color(0.96, 0.95, 0.92))
		nb(g, "cube", Vector3(wx, 1.9, fz + 0.1), Vector3(0.06, 1.0, 0.06), Color(0.96, 0.95, 0.92))
		nb(g, "plank", Vector3(wx, 1.17, fz + 0.32), Vector3(1.2, 0.26, 0.3), Color(0.85, 0.62, 0.4))
		for k in 7:
			var fc: Color = [Color(0.95, 0.3, 0.35), Color(0.98, 0.8, 0.2), Color(0.8, 0.45, 0.95), Color(0.98, 0.98, 0.95)][rng.randi() % 4]
			var fx: float = wx - 0.52 + float(k) * 0.17
			nb(g, "blob", Vector3(fx, 1.38, fz + 0.32), Vector3(0.11, 0.1, 0.11), Color(0.2, 0.5, 0.2))
			nb(g, "blob", Vector3(fx, 1.5, fz + 0.32), Vector3(0.08, 0.07, 0.08), fc)
	# Ventanas laterales con cristal
	for sx3 in [-1.0, 1.0]:
		var s3: float = sx3
		nb(g, "cube", Vector3(s3 * (w * 0.5 + 0.03), 1.9, 0.0), Vector3(0.06, 0.8, 0.8), Color(0.55, 0.78, 0.92))
		nb(g, "cube", Vector3(s3 * (w * 0.5 + 0.05), 1.9, 0.0), Vector3(0.05, 0.9, 0.08), Color(0.96, 0.95, 0.92))
		nb(g, "cube", Vector3(s3 * (w * 0.5 + 0.05), 1.9, 0.0), Vector3(0.05, 0.08, 0.9), Color(0.96, 0.95, 0.92))
	# Tejado: cumbrera, aleros, chimenea con remate
	nb(g, "plank", Vector3(0, h + 1.82, 0), Vector3(0.34, 0.26, d + 1.1), Color(0.85, 0.5, 0.4))
	nb(g, "plank", Vector3(0, h + 0.02, fz + 0.52), Vector3(w + 1.1, 0.12, 0.2), Color(0.7, 0.5, 0.35))
	nb(g, "plank", Vector3(0, h + 0.02, -fz - 0.52), Vector3(w + 1.1, 0.12, 0.2), Color(0.7, 0.5, 0.35))
	nb(g, "plank", Vector3(w * 0.3, h + 2.28, -d * 0.2), Vector3(0.82, 0.12, 0.82), stone)
	for k in 3:
		nb(g, "blob", Vector3(w * 0.3 + float(k) * 0.12, h + 2.7 + float(k) * 0.55, -d * 0.2), Vector3(0.28 + float(k) * 0.1, 0.22, 0.28 + float(k) * 0.1), Color(0.92, 0.92, 0.95))
	# Cosas a los lados: barril, caja, cántaro, leña
	nb(g, "cyl", Vector3(w * 0.5 - 0.5, 0.5, fz + 0.95), Vector3(0.38, 1.0, 0.38), Color(0.7, 0.5, 0.3))
	nb(g, "cube", Vector3(w * 0.5 - 0.5, 0.78, fz + 0.95), Vector3(0.8, 0.05, 0.8) * 0.5, Color(0.2, 0.14, 0.1))
	nb(g, "plank", Vector3(-w * 0.5 + 0.7, 0.35, fz + 0.9), Vector3(0.7, 0.7, 0.7), Color(1.0, 0.9, 0.75), Vector3(0, 14, 0))
	nb(g, "blob", Vector3(-w * 0.5 + 1.6, 0.34, fz + 0.9), Vector3(0.28, 0.34, 0.28), Color(0.78, 0.42, 0.26))
	nb(g, "blob", Vector3(-w * 0.5 + 1.6, 0.7, fz + 0.9), Vector3(0.14, 0.1, 0.14), Color(0.7, 0.36, 0.22))
	for r in 3:
		for c in (4 - r):
			nb(g, "cyl", Vector3(w * 0.5 + 0.75, 0.16 + float(r) * 0.28, -0.8 + float(c) * 0.36 + float(r) * 0.18), Vector3(0.15, 1.1, 0.15), Color(0.8, 0.62, 0.45), Vector3(0, 0, 90))
	# Hiedra en una esquina
	for k in 10:
		nb(g, "blob", Vector3(w * 0.5 + 0.1, 0.7 + rng.randf() * 2.4, fz - 0.15 - rng.randf() * 1.6), Vector3(0.18, 0.2, 0.18) * rng.randf_range(0.8, 1.6), Color(0.2, 0.5, 0.2).lerp(Color(0.35, 0.62, 0.25), rng.randf()))
	# Sendero de losas y césped / flores alrededor
	for k in 5:
		nb(g, "rock", Vector3(rng.randf_range(-0.7, 0.7), 0.03, fz + 2.0 + float(k) * 0.95), Vector3(0.55, 0.04, 0.4), Color(0.7, 0.68, 0.62), Vector3(0, rng.randf() * 90.0, 0))
	for k in 16:
		var side: float = -1.0 if k % 2 == 0 else 1.0
		var lp := Vector3(side * (w * 0.5 + 0.6 + rng.randf() * 0.9), 0.0, rng.randf_range(-d * 0.5, d * 0.5 + 1.5))
		Nature.tuft(g.transform * lp, rng, rng.randf_range(0.9, 1.5))
	for k in 5:
		var lp2 := Vector3(rng.randf_range(-w * 0.5, w * 0.5), 0.0, fz + 1.8 + rng.randf() * 0.9)
		if absf(lp2.x) < 1.3:
			continue
		Nature.flowers(g.transform * lp2, rng)
	# Huerto detras o montón de paja segun la casa
	if idx % 2 == 0:
		nb(g, "cube", Vector3(0, 0.05, -fz - 2.2), Vector3(w * 0.8, 0.1, 2.2), Color(0.32, 0.22, 0.14))
		for rr in 3:
			for k in 8:
				var cx: float = -w * 0.35 + float(k) * (w * 0.7 / 7.0)
				var cz: float = -fz - 1.6 - float(rr) * 0.6
				nb(g, "blob", Vector3(cx, 0.26, cz), Vector3(0.22, 0.2, 0.22), Color(0.25, 0.6, 0.25).lerp(Color(0.5, 0.7, 0.2), rng.randf()))
				if rng.randf() < 0.25:
					nb(g, "blob", Vector3(cx, 0.4, cz), Vector3(0.09, 0.09, 0.09), Color(0.9, 0.2, 0.15))
		nb(g, "plank", Vector3(w * 0.4, 0.7, -fz - 3.5), Vector3(0.08, 1.4, 0.08), beam)
		nb(g, "plank", Vector3(w * 0.4, 1.1, -fz - 3.5), Vector3(1.0, 0.07, 0.07), beam)
		nb(g, "blob", Vector3(w * 0.4, 1.45, -fz - 3.5), Vector3(0.22, 0.22, 0.22), Color(0.9, 0.78, 0.4))
		nb(g, "cone", Vector3(w * 0.4, 1.7, -fz - 3.5), Vector3(0.3, 0.3, 0.3), Color(0.55, 0.4, 0.22))
	else:
		haystack(g, Vector3(-w * 0.5 - 1.6, 0.0, -fz + 0.5), 1.0)


static func haystack(g: Node3D, lp: Vector3, s: float) -> void:
	nb(g, "cyl", lp + Vector3(0, 0.55 * s, 0), Vector3(1.15, 1.1, 1.15) * s, Color(1.0, 0.85, 0.35))
	nb(g, "cone", lp + Vector3(0, 1.45 * s, 0), Vector3(1.05, 1.2, 1.05) * s, Color(0.95, 0.78, 0.3))
	nb(g, "cube", lp + Vector3(0, 0.5 * s, 0), Vector3(2.4, 0.05, 0.05) * s * 0.5, Color(0.5, 0.35, 0.15), Vector3(0, 40, 0))


# ---------------------------------------------------------------- fuente

static func fountain_grand(root: Node3D, pos: Vector3) -> void:
	var marble: Material = Tex.mat("rock", Color(1.0, 0.98, 0.94), 2.0)
	var marble_d: Material = Tex.mat("rock", Color(0.82, 0.8, 0.76), 2.0)
	var gold: Material = Zones.mat(Color(0.92, 0.72, 0.2))
	var water: Material = Zones.mat(Color(0.22, 0.6, 0.82), 0.5)
	var g := Node3D.new()
	g.position = pos
	root.add_child(g)
	# Suelo de losas con aro decorativo
	_cyl(g, Vector3(0, 0.035, 0), 7.2, 7.2, 0.04, Tex.mat("tile", Color(1.0, 0.95, 0.85), 3.0), 28)
	_cyl(g, Vector3(0, 0.05, 0), 6.0, 6.0, 0.04, Tex.mat("tile", Color(0.85, 0.9, 1.0), 3.0), 28)
	_cyl(g, Vector3(0, 0.07, 0), 5.2, 5.2, 0.04, Tex.mat("tile", Color(1.0, 0.92, 0.8), 3.0), 28)
	_cyl(g, Vector3(0, 0.1, 0), 4.9, 4.9, 0.03, gold, 28)
	_cyl(g, Vector3(0, 0.12, 0), 4.8, 4.8, 0.03, Tex.mat("tile", Color(0.9, 0.95, 1.0), 3.0), 28)
	# Escalones y cubeta
	_cyl(g, Vector3(0, 0.2, 0), 4.4, 4.5, 0.3, marble_d, 24)
	_cyl(g, Vector3(0, 0.45, 0), 4.0, 4.1, 0.25, marble, 24)
	for k in 20:
		var a: float = float(k) * TAU / 20.0
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 0.9, 0.5)
		seg.mesh = bm
		seg.material_override = marble
		seg.position = Vector3(cos(a) * 3.2, 0.9, sin(a) * 3.2)
		seg.rotation.y = -a + PI * 0.5
		g.add_child(seg)
		var cap := MeshInstance3D.new()
		var cbm := BoxMesh.new()
		cbm.size = Vector3(1.05, 0.12, 0.68)
		cap.mesh = cbm
		cap.material_override = marble_d
		cap.position = Vector3(cos(a) * 3.2, 1.38, sin(a) * 3.2)
		cap.rotation.y = -a + PI * 0.5
		g.add_child(cap)
	_cyl(g, Vector3(0, 1.0, 0), 3.0, 3.0, 0.06, water, 24)
	# Pilares con bolas doradas
	for k in 4:
		var a2: float = float(k) * TAU / 4.0 + PI * 0.25
		_cyl(g, Vector3(cos(a2) * 4.3, 1.1, sin(a2) * 4.3), 0.22, 0.3, 1.6, marble, 10)
		var ball := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.56
		ball.mesh = sm
		ball.material_override = gold
		ball.position = Vector3(cos(a2) * 4.3, 2.1, sin(a2) * 4.3)
		g.add_child(ball)
	# Columna central, cuencos y estatua
	_cyl(g, Vector3(0, 1.7, 0), 0.5, 0.65, 1.4, marble, 12)
	_cyl(g, Vector3(0, 2.55, 0), 1.9, 0.6, 0.5, marble, 20)
	_cyl(g, Vector3(0, 2.84, 0), 1.7, 1.7, 0.05, water, 20)
	_cyl(g, Vector3(0, 3.35, 0), 0.3, 0.45, 1.0, marble, 12)
	_cyl(g, Vector3(0, 3.95, 0), 1.0, 0.35, 0.4, marble, 16)
	_cyl(g, Vector3(0, 4.15, 0), 0.9, 0.9, 0.05, water, 16)
	_cyl(g, Vector3(0, 4.35, 0), 0.3, 0.3, 0.4, marble_d, 10)
	var body := MeshInstance3D.new()
	var cap2 := CapsuleMesh.new()
	cap2.radius = 0.2
	cap2.height = 1.2
	body.mesh = cap2
	body.material_override = marble
	body.position = Vector3(0, 5.05, 0)
	g.add_child(body)
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.16
	hs.height = 0.32
	head.mesh = hs
	head.material_override = marble
	head.position = Vector3(0, 5.8, 0)
	g.add_child(head)
	var amph := MeshInstance3D.new()
	var asm := SphereMesh.new()
	asm.radius = 0.2
	asm.height = 0.46
	amph.mesh = asm
	amph.material_override = gold
	amph.position = Vector3(0.28, 5.4, 0)
	amph.rotation_degrees = Vector3(0, 0, -50)
	g.add_child(amph)
	_cyl(g, Vector3(0.3, 5.0, 0), 0.05, 0.05, 0.8, water, 6)
	# Cascadas del cuenco alto al medio y del medio a la cubeta
	var wm := _wmat(0.55)
	for k in 10:
		var a3: float = float(k) * TAU / 10.0
		_cyl(g, Vector3(cos(a3) * 0.95, 3.5, sin(a3) * 0.95), 0.03, 0.04, 1.3, wm, 5)
		_cyl(g, Vector3(cos(a3) * 1.8, 1.9, sin(a3) * 1.8), 0.035, 0.05, 1.7, wm, 5)
	# Chorros en arco desde la estatua
	for k in 6:
		var a4: float = float(k) * TAU / 6.0 + 0.3
		var from := Vector3(0, 4.7, 0)
		var to := Vector3(cos(a4) * 1.4, 4.2, sin(a4) * 1.4)
		var dirv: Vector3 = to - from
		var jet := _cyl(g, (from + to) * 0.5, 0.03, 0.03, dirv.length(), wm, 5)
		jet.basis = Basis(Quaternion(Vector3.UP, dirv.normalized()))
	# Bancos y farolas
	for k in 4:
		var a5: float = float(k) * TAU / 4.0 + PI * 0.25
		var bp := Vector3(cos(a5) * 6.2, 0.0, sin(a5) * 6.2)
		var bench := Node3D.new()
		bench.position = bp
		bench.rotation.y = -a5 + PI * 0.5
		g.add_child(bench)
		Zones.deco_box(bench, Vector3(0, 0.5, 0), Vector3(2.2, 0.12, 0.7), Color(0.55, 0.38, 0.22))
		Zones.deco_box(bench, Vector3(-0.9, 0.25, 0), Vector3(0.2, 0.5, 0.6), Color(0.7, 0.68, 0.64))
		Zones.deco_box(bench, Vector3(0.9, 0.25, 0), Vector3(0.2, 0.5, 0.6), Color(0.7, 0.68, 0.64))
		Zones.deco_box(bench, Vector3(0, 0.85, 0.3), Vector3(2.2, 0.5, 0.08), Color(0.55, 0.38, 0.22))
	for k in 2:
		var a6: float = float(k) * PI
		var lp := Vector3(cos(a6) * 6.6, 0.0, sin(a6) * 6.6)
		_cyl(g, lp + Vector3(0, 1.6, 0), 0.07, 0.1, 3.2, Zones.mat(Color(0.14, 0.14, 0.17)), 8)
		Zones.deco_box(g, lp + Vector3(0, 3.3, 0), Vector3(0.4, 0.5, 0.4), Color(1.0, 0.85, 0.5), Vector3.ZERO, 1.8)
		Zones.deco_box(g, lp + Vector3(0, 3.62, 0), Vector3(0.5, 0.1, 0.5), Color(0.14, 0.14, 0.17))
	# Macetas con flores
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in 10:
		var a7: float = float(k) * TAU / 10.0 + 0.2
		var pp := pos + Vector3(cos(a7) * 6.9, 0.0, sin(a7) * 6.9)
		Nature.add("blob", pp + Vector3(0, 0.3, 0), Vector3(0.3, 0.3, 0.3), Vector3.ZERO, Color(0.78, 0.42, 0.26))
		Nature.add("blob", pp + Vector3(0, 0.62, 0), Vector3(0.28, 0.2, 0.28), Vector3.ZERO, Color(0.22, 0.55, 0.22))
		Nature.add("blob", pp + Vector3(0, 0.78, 0), Vector3(0.16, 0.12, 0.16), Vector3.ZERO, [Color(0.95, 0.3, 0.35), Color(0.98, 0.8, 0.2), Color(0.8, 0.45, 0.95)][k % 3])
	# Colision y luz
	var sb := StaticBody3D.new()
	sb.position = pos + Vector3(0, 1.0, 0)
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = 4.5
	shp.height = 2.0
	cs.shape = shp
	sb.add_child(cs)
	root.add_child(sb)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.85, 1.0)
	l.light_energy = 0.8
	l.omni_range = 10.0
	l.position = Vector3(0, 3.0, 0)
	g.add_child(l)


# ---------------------------------------------------------------- establo

static func stable_detail(g: Node3D, rng: RandomNumberGenerator) -> void:
	var hay := Color(1.0, 0.85, 0.35)
	var wood := Color(0.45, 0.31, 0.18)
	# Paja suelta por el suelo
	for k in 130:
		var lp := Vector3(rng.randf_range(-4.0, 4.0), 0.03 + rng.randf() * 0.04, rng.randf_range(-3.0, 3.0))
		nb(g, "cube", lp, Vector3(rng.randf_range(0.3, 0.7), 0.025, 0.04), hay.lerp(Color(0.8, 0.65, 0.25), rng.randf()), Vector3(0, rng.randf() * 180.0, 0))
	# Pacas apiladas con cuerdas
	for p in [Vector3(-3.4, 0.4, 2.2), Vector3(-2.2, 0.4, 2.3), Vector3(-2.8, 1.1, 2.25)]:
		var pv: Vector3 = p
		nb(g, "cube", pv, Vector3(1.1, 0.7, 0.8), hay)
		nb(g, "cube", pv + Vector3(-0.25, 0, 0), Vector3(0.04, 0.72, 0.82), Color(0.55, 0.4, 0.2))
		nb(g, "cube", pv + Vector3(0.25, 0, 0), Vector3(0.04, 0.72, 0.82), Color(0.55, 0.4, 0.2))
	# Divisiones de los boxes
	for dx in [-1.5, 1.5]:
		var x: float = dx
		for k in 3:
			nb(g, "plank", Vector3(x, 0.45 + float(k) * 0.45, -1.9), Vector3(0.1, 0.18, 2.6), Color(1.0, 0.85, 0.65))
		nb(g, "plank", Vector3(x, 0.8, -3.1), Vector3(0.2, 1.6, 0.2), Color(0.9, 0.72, 0.5))
		nb(g, "plank", Vector3(x, 0.8, -0.65), Vector3(0.2, 1.6, 0.2), Color(0.9, 0.72, 0.5))
	# Comederos con heno
	for dx2 in [-3.0, 0.0, 3.0]:
		var x2: float = dx2
		nb(g, "plank", Vector3(x2, 0.7, -3.0), Vector3(1.4, 0.3, 0.45), Color(0.9, 0.7, 0.5))
		nb(g, "cube", Vector3(x2, 0.88, -3.0), Vector3(1.3, 0.1, 0.38), hay)
	# Altillo de paja con escalera
	nb(g, "plank", Vector3(0, 2.7, -2.3), Vector3(8.6, 0.12, 2.2), Color(0.9, 0.72, 0.5))
	for k in 14:
		nb(g, "cube", Vector3(rng.randf_range(-4.0, 4.0), 2.8, rng.randf_range(-3.0, -1.5)), Vector3(0.6, 0.05, 0.06), hay, Vector3(0, rng.randf() * 180.0, 0))
	nb(g, "cube", Vector3(-1.5, 2.95, -2.4), Vector3(2.0, 0.5, 1.0), hay)
	nb(g, "cube", Vector3(2.2, 2.95, -2.4), Vector3(1.6, 0.4, 1.0), hay)
	for sx in [-0.3, 0.3]:
		var s: float = sx
		nb(g, "plank", Vector3(3.6 + s, 1.4, -0.6), Vector3(0.07, 3.0, 0.08), Color(0.8, 0.62, 0.45), Vector3(0, 0, -8))
	for k in 6:
		nb(g, "plank", Vector3(3.6 - float(k) * 0.03, 0.4 + float(k) * 0.45, -0.6), Vector3(0.6, 0.05, 0.06), Color(0.8, 0.62, 0.45))
	# Colgados: silla de montar, brida, horca, cubo y farol
	nb(g, "plank", Vector3(1.0, 1.6, -3.16), Vector3(0.7, 0.14, 0.4), Color(0.55, 0.3, 0.15))
	nb(g, "blob", Vector3(1.0, 1.75, -3.16), Vector3(0.28, 0.12, 0.18), Color(0.45, 0.24, 0.12))
	nb(g, "plank", Vector3(-3.6, 1.4, -3.15), Vector3(0.05, 0.5, 0.05), Color(0.25, 0.2, 0.15))
	nb(g, "plank", Vector3(-3.6, 1.1, -3.15), Vector3(0.3, 0.04, 0.04), Color(0.7, 0.55, 0.2))
	nb(g, "plank", Vector3(4.0, 1.4, -2.0), Vector3(0.06, 2.8, 0.06), Color(0.7, 0.55, 0.35), Vector3(0, 0, 10))
	for k in 3:
		nb(g, "cube", Vector3(3.62 + float(k) * 0.12, 2.76, -2.0), Vector3(0.03, 0.4, 0.03), Color(0.35, 0.35, 0.38), Vector3(0, 0, 10))
	nb(g, "cyl", Vector3(-3.9, 0.22, 1.0), Vector3(0.22, 0.45, 0.22), Color(0.6, 0.6, 0.64))
	Zones.deco_box(g, Vector3(0, 2.4, 2.9), Vector3(0.22, 0.3, 0.22), Color(1.0, 0.8, 0.4), Vector3.ZERO, 1.6)
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.8, 0.5)
	ll.light_energy = 0.7
	ll.omni_range = 8.0
	ll.position = Vector3(0, 2.2, 2.9)
	g.add_child(ll)
	# Carretilla y sacos
	nb(g, "plank", Vector3(-3.7, 0.5, 4.4), Vector3(0.8, 0.35, 1.1), Color(0.9, 0.7, 0.5))
	nb(g, "cyl", Vector3(-3.7, 0.3, 5.1), Vector3(0.3, 0.1, 0.3), Color(0.2, 0.15, 0.1), Vector3(0, 0, 90))
	for k in 3:
		nb(g, "blob", Vector3(3.4 + float(k) * 0.4, 0.3, 4.2), Vector3(0.32, 0.35, 0.28), Color(0.85, 0.78, 0.6))


static func paddock(root: Node3D, g: Node3D, rng: RandomNumberGenerator) -> void:
	var wood := Color(0.85, 0.66, 0.46)
	# Corral cercado detras del establo (marco local de g)
	var x0: float = -9.0
	var x1: float = 9.0
	var z0: float = -13.0
	var z1: float = -5.0
	var n: int = 12
	for k in range(n + 1):
		var fx: float = x0 + (x1 - x0) * float(k) / float(n)
		nb(g, "plank", Vector3(fx, 0.65, z0), Vector3(0.16, 1.3, 0.16), wood)
		nb(g, "plank", Vector3(fx, 0.65, z1), Vector3(0.16, 1.3, 0.16), wood)
		if k < n:
			for hy in [0.45, 0.9]:
				var yy: float = hy
				nb(g, "plank", Vector3(fx + 0.75, yy, z0), Vector3(1.5, 0.1, 0.08), wood)
				nb(g, "plank", Vector3(fx + 0.75, yy, z1), Vector3(1.5, 0.1, 0.08), wood)
	for k in range(7):
		var fz: float = z0 + (z1 - z0) * float(k) / 6.0
		nb(g, "plank", Vector3(x0, 0.65, fz), Vector3(0.16, 1.3, 0.16), wood)
		nb(g, "plank", Vector3(x1, 0.65, fz), Vector3(0.16, 1.3, 0.16), wood)
		if k < 6:
			for hy2 in [0.45, 0.9]:
				var yy2: float = hy2
				nb(g, "plank", Vector3(x0, yy2, fz + 0.65), Vector3(0.08, 0.1, 1.35), wood)
				nb(g, "plank", Vector3(x1, yy2, fz + 0.65), Vector3(0.08, 0.1, 1.35), wood)
	# Suelo pisado con paja y un abrevadero
	nb(g, "blob", Vector3(0, 0.0, -9.0), Vector3(8.0, 0.02, 3.6), Color(0.42, 0.34, 0.22))
	for k in 40:
		nb(g, "cube", Vector3(rng.randf_range(-7.5, 7.5), 0.04, rng.randf_range(-12.0, -5.8)), Vector3(0.5, 0.025, 0.04), Color(1.0, 0.85, 0.35), Vector3(0, rng.randf() * 180.0, 0))
	nb(g, "plank", Vector3(6.0, 0.4, -11.5), Vector3(2.4, 0.5, 0.8), Color(0.8, 0.62, 0.45))
	nb(g, "cube", Vector3(6.0, 0.62, -11.5), Vector3(2.2, 0.06, 0.6), Color(0.2, 0.55, 0.78))
	haystack(g, Vector3(-6.5, 0.0, -11.5), 1.1)
	# Animales: dentro del establo, en el corral y alrededor
	var items: Array = []
	items.append(["horse", Vector3(-3.0, 0, -1.1), 0.3, 0.2])
	items.append(["horse", Vector3(0.0, 0, -1.1), 0.3, 0.15])
	items.append(["cow", Vector3(3.0, 0, -1.1), 0.25, 0.15])
	for k in 5:
		items.append(["sheep", Vector3(rng.randf_range(-7.0, 2.0), 0, rng.randf_range(-11.5, -6.5)), 1.4, 0.35])
	for k in 3:
		items.append(["goat", Vector3(rng.randf_range(-2.0, 7.0), 0, rng.randf_range(-11.5, -6.5)), 1.3, 0.4])
	items.append(["cow", Vector3(5.0, 0, -8.0), 1.0, 0.25])
	items.append(["horse", Vector3(-6.0, 0, -8.5), 1.0, 0.25])
	for k in 5:
		items.append(["chicken", Vector3(rng.randf_range(-6.0, 6.0), 0, rng.randf_range(6.5, 10.0)), 1.6, 0.8])
	for k in 3:
		items.append(["sheep", Vector3(rng.randf_range(-5.0, 5.0), 0, rng.randf_range(7.0, 11.0)), 2.0, 0.3])
	items.append(["goat", Vector3(7.0, 0, 8.0), 1.5, 0.35])
	items.append(["horse", Vector3(-8.0, 0, 7.0), 0.5, 0.2])
	for it in items:
		var a: Array = it
		var node: Node3D = null
		var kind: String = str(a[0])
		if kind == "horse":
			node = Animals.horse(rng)
		elif kind == "cow":
			node = Animals.cow(rng)
		elif kind == "sheep":
			node = Animals.sheep(rng)
		elif kind == "goat":
			node = Animals.goat(rng)
		else:
			node = Animals.chicken(rng)
		var gp: Vector3 = g.transform * (a[1] as Vector3)
		node.position = gp
		node.rotation.y = rng.randf() * TAU
		root.add_child(node)
		Animals.wander(node, gp, float(a[2]), float(a[3]), rng)


# ---------------------------------------------------------------- suelo y caminos

static func ground_detail(root: Node3D, rng: RandomNumberGenerator, half: float) -> void:
	# Manchas de cesped de distintos tonos
	for k in 110:
		var pos := Vector3(rng.randf_range(-half, half), 0.005 + float(k) * 0.00015, rng.randf_range(-half, half))
		var sc := Vector3(rng.randf_range(3.0, 8.0), 0.03, rng.randf_range(2.5, 6.5))
		var col: Color = Color(0.42, 0.72, 0.28).lerp(Color(0.2, 0.5, 0.2), rng.randf())
		if k % 4 == 0:
			col = Color(0.62, 0.74, 0.3)
		Nature.add("blob", pos, sc, Vector3(0, rng.randf() * 180.0, 0), col)


static func road_edges(root: Node3D, a: Vector3, b: Vector3, width: float, rng: RandomNumberGenerator) -> void:
	var d: Vector3 = b - a
	var dl: float = d.length()
	if dl < 0.01:
		return
	var dn: Vector3 = d / dl
	var perp := Vector3(dn.z, 0, -dn.x)
	var mid: Vector3 = (a + b) * 0.5
	var yaw: float = atan2(d.x, d.z)
	# Huellas de ruedas
	for sx in [-0.55, 0.55]:
		var s: float = sx
		Nature.add("cube", mid + perp * s * (width * 0.3) + Vector3(0, 0.062, 0), Vector3(0.14, 0.02, dl + 0.2), Vector3(0, rad_to_deg(yaw), 0), Color(0.45, 0.33, 0.2))
	# Piedras y hierba en los bordes
	for side in [-1.0, 1.0]:
		var sd: float = side
		if rng.randf() < 0.6:
			var sp: Vector3 = mid + perp * sd * (width * 0.5 + rng.randf_range(0.1, 0.4))
			Nature.add("rock", sp + Vector3(0, 0.08, 0), Vector3(rng.randf_range(0.15, 0.32), rng.randf_range(0.1, 0.2), rng.randf_range(0.15, 0.3)), Vector3(0, rng.randf() * 180.0, 0), Color(0.62, 0.6, 0.55))
		if rng.randf() < 0.7:
			Nature.tuft(mid + perp * sd * (width * 0.5 + rng.randf_range(0.5, 1.2)), rng, rng.randf_range(1.0, 1.6))
		if rng.randf() < 0.2:
			Nature.flowers(mid + perp * sd * (width * 0.5 + rng.randf_range(0.8, 1.6)), rng)
	# Algun guijarro suelto sobre el camino
	if rng.randf() < 0.5:
		Nature.add("rock", mid + perp * rng.randf_range(-0.8, 0.8) + Vector3(0, 0.07, 0), Vector3(0.1, 0.06, 0.09), Vector3.ZERO, Color(0.6, 0.55, 0.5))


static func torch_post(root: Node3D, pos: Vector3) -> void:
	Zones.deco_box(root, pos + Vector3(0, 1.3, 0), Vector3(0.14, 2.6, 0.14), Color(0.35, 0.24, 0.15))
	Zones.deco_box(root, pos + Vector3(0, 2.7, 0), Vector3(0.4, 0.2, 0.4), Color(0.2, 0.2, 0.22))
	Zones.deco_box(root, pos + Vector3(0, 2.95, 0), Vector3(0.22, 0.36, 0.22), Color(1.0, 0.7, 0.25), Vector3.ZERO, 2.2)


static func scarecrow(root: Node3D, pos: Vector3) -> void:
	Zones.deco_box(root, pos + Vector3(0, 1.0, 0), Vector3(0.1, 2.0, 0.1), Color(0.4, 0.28, 0.16))
	Zones.deco_box(root, pos + Vector3(0, 1.5, 0), Vector3(1.5, 0.1, 0.1), Color(0.4, 0.28, 0.16))
	Zones.deco_box(root, pos + Vector3(0, 1.3, 0), Vector3(0.5, 0.8, 0.3), Color(0.7, 0.5, 0.25))
	Nature.add("blob", pos + Vector3(0, 2.1, 0), Vector3(0.24, 0.26, 0.24), Vector3.ZERO, Color(0.95, 0.85, 0.5))
	Nature.add("cone", pos + Vector3(0, 2.4, 0), Vector3(0.36, 0.34, 0.36), Vector3.ZERO, Color(0.4, 0.25, 0.15))


static func cart(root: Node3D, pos: Vector3, yaw_deg: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees = Vector3(0, yaw_deg, 0)
	root.add_child(g)
	Zones.deco_box(g, Vector3(0, 0.75, 0), Vector3(1.7, 0.12, 2.6), Color(0.55, 0.38, 0.22))
	for sx in [-0.8, 0.8]:
		var s: float = sx
		Zones.deco_box(g, Vector3(s, 1.05, 0), Vector3(0.08, 0.6, 2.6), Color(0.5, 0.34, 0.2))
		var wh := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.5
		cm.bottom_radius = 0.5
		cm.height = 0.1
		cm.radial_segments = 14
		wh.mesh = cm
		wh.material_override = Zones.mat(Color(0.4, 0.28, 0.16))
		wh.position = Vector3(s * 1.08, 0.5, 0.2)
		wh.rotation_degrees = Vector3(0, 0, 90)
		g.add_child(wh)
	Zones.deco_box(g, Vector3(0, 0.55, 2.4), Vector3(0.1, 0.1, 2.2), Color(0.45, 0.3, 0.18), Vector3(-8, 0, 0))
	for k in 6:
		Nature.add_xf("blob", g.transform * Transform3D(Basis.from_scale(Vector3(0.28, 0.24, 0.28)), Vector3(-0.5 + float(k % 3) * 0.5, 1.25, -0.6 + float(k / 3) * 0.9)), Color(0.88, 0.25, 0.2) if k % 2 == 0 else Color(0.95, 0.7, 0.2))


static func State_flag(f: String) -> bool:
	return State.flags.has(f)
