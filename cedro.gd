extends RefCounted

# Monte de los Cedros: prueba de escalada en espiral alrededor de un pilar de roca.
# Cuatro tramos (piedra firme, plataformas moviles, piedras que se desmoronan + viento,
# vertical final) con zonas de descanso/punto de control, hasta el cedro sagrado.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Tex = preload("res://textures.gd")
const Fx = preload("res://cavefx.gd")

const CR := 15.0
const BASE_C := Vector3(0, 0, 15)

# Cada tramo: tipos de plataforma, hueco entre bordes y subida por paso
const STAGES := [
	{"seq": "sssc ssnc scss c", "gap": 2.9, "rise": 1.0},
	{"seq": "smsm nmsn msms n", "gap": 2.9, "rise": 1.0},
	{"seq": "ccsc ncc csc cnc c", "gap": 3.0, "rise": 1.0},
	{"seq": "snsn nsns ns", "gap": 2.3, "rise": 1.4},
]


static func build(root: Node3D) -> Dictionary:
	var env: Environment = Zones.environment(root, Color(0.62, 0.8, 0.97), Color(0.8, 0.82, 0.88), 0.85, 1.0, Color(1.0, 0.95, 0.85))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.2, 0.42, 0.85)
	sky_mat.sky_horizon_color = Color(0.8, 0.88, 0.97)
	sky_mat.ground_horizon_color = Color(0.7, 0.8, 0.92)
	sky_mat.ground_bottom_color = Color(0.85, 0.9, 0.98)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.85, 0.9, 0.97)
	env.fog_density = 0.003
	var rng := RandomNumberGenerator.new()
	rng.seed = 7771
	# Mar de nubes y pilar central
	var sea := Zones.deco_box(root, Vector3(0, -22, 0), Vector3(900, 1, 900), Color(0.66, 0.76, 0.9))
	sea.name = "CloudSea"
	var pil := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 7.5
	pm.bottom_radius = 11.0
	pm.height = 90.0
	pm.radial_segments = 14
	pil.mesh = pm
	pil.material_override = Tex.mat("rock", Color(0.62, 0.58, 0.55), 6.0)
	pil.position = Vector3(0, 22, 0)
	root.add_child(pil)
	for k in 5:
		Nature.mountain(root, Vector3(cos(float(k) * 1.3) * 150.0, -24, sin(float(k) * 1.3) * 150.0), 36.0, 60.0 + float(k) * 8.0, rng, 0.3, false)
	# Nubes sobre el mar de nubes
	for k0 in 90:
		var ca: float = rng.randf() * TAU
		var cr: float = rng.randf_range(16.0, 220.0)
		var cs: float = rng.randf_range(10.0, 26.0)
		Nature.add("blob", Vector3(cos(ca) * cr, -21.0 + rng.randf() * 0.8, sin(ca) * cr), Vector3(cs, cs * 0.28, cs * 0.8), Vector3(0, rng.randf() * 180.0, 0), Color(0.8, 0.86, 0.95).lerp(Color(0.6, 0.7, 0.86), rng.randf()))
	# Base de salida
	Zones.tbox(root, BASE_C + Vector3(0, -0.5, 0), Vector3(10, 1, 10), "rock", Color(0.8, 0.76, 0.7), 2.0)
	Zones.wall(root, BASE_C + Vector3(0, 1, 5.3), Vector3(10, 3, 0.5))
	Zones.portal(root, BASE_C + Vector3(0, 0, 4.0), "puerto", "Bajar al puerto", Color(0.35, 0.7, 1.0))
	Fx.brazier(root, BASE_C + Vector3(-3.5, 0, 3.5), Color(1.0, 0.7, 0.3), true, 1.2)
	Fx.brazier(root, BASE_C + Vector3(3.5, 0, 3.5), Color(1.0, 0.7, 0.3), false, 1.2)
	_cp(root, BASE_C)
	# Espiral
	var th: float = PI * 0.5
	var y: float = 0.0
	var prev_half: float = 5.0
	var idx: int = 0
	var last_pos := BASE_C
	for si in STAGES.size():
		var stg: Dictionary = STAGES[si]
		var gap: float = float(stg["gap"])
		var rise: float = float(stg["rise"])
		for ch in String(stg["seq"]).replace(" ", ""):
			var kind: String = ch
			var half: float = 1.4
			if kind == "n":
				half = 2.0
			elif kind == "m":
				half = 1.5
			var dist: float = prev_half + half + gap
			th += dist / CR
			y += rise
			var pos := Vector3(cos(th) * CR, y, sin(th) * CR)
			_platform(root, pos, th, kind, idx, rng)
			prev_half = half
			idx += 1
			last_pos = pos
		# Zona de descanso al final de cada tramo
		var rh: float = 3.6 if si < STAGES.size() - 1 else 5.5
		th += (prev_half + rh + 2.6) / CR
		y += 1.0
		var rp := Vector3(cos(th) * CR, y, sin(th) * CR)
		_rest(root, rp, th, rh, si == STAGES.size() - 1, rng)
		prev_half = rh
		last_pos = rp
	# Salida desde la cima
	return {"spawn": BASE_C + Vector3(0, 1.1, 0.5), "summit": last_pos}


static func _cp(root: Node3D, pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	n.add_to_group("cedro_cp")
	root.add_child(n)


static func _stone(root: Node3D, body: StaticBody3D, pos: Vector3, size: Vector3, tint: Color, yaw_rad: float) -> void:
	body.position = pos
	body.rotation.y = yaw_rad
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Tex.mat("rock", tint, 1.5)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	root.add_child(body)


static func _platform(root: Node3D, pos: Vector3, th: float, kind: String, idx: int, rng: RandomNumberGenerator) -> void:
	var tang := Vector3(-sin(th), 0, cos(th))
	var yaw: float = atan2(tang.x, tang.z)
	var tone: float = rng.randf_range(0.5, 0.68)
	var tint := Color(tone, tone * 0.95, tone * 0.9)
	var size := Vector3(2.8, 0.6, 2.8)
	if kind == "n":
		size = Vector3(1.3, 0.5, 4.0)
	elif kind == "m":
		size = Vector3(3.0, 0.5, 3.0)
	if kind == "m":
		var ab := AnimatableBody3D.new()
		ab.sync_to_physics = true
		_stone(root, ab, pos, size, Color(0.55, 0.6, 0.7), yaw)
		Zones.deco_box(ab, Vector3(0, 0.27, 0), Vector3(3.1, 0.05, 3.1), Color(0.4, 0.7, 1.0), Vector3.ZERO, 0.9)
		var tw := ab.create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_interval(float(idx % 3) * 0.4)
		tw.tween_property(ab, "position", pos + tang * 1.4, 1.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(ab, "position", pos - tang * 1.4, 1.7).set_trans(Tween.TRANS_SINE)
		return
	var body := StaticBody3D.new()
	if kind == "c":
		tint = Color(0.72, 0.5, 0.38)
		body.add_to_group("crumble")
		body.set_meta("t", 0.0)
		body.set_meta("down", 0.0)
		body.set_meta("half", size.y * 0.5)
	_stone(root, body, pos, size, tint, yaw)
	if kind == "c":
		var gl := Zones.deco_box(body, Vector3(0, size.y * 0.5 + 0.02, 0), Vector3(size.x + 0.1, 0.04, size.z + 0.1), Color(1.0, 0.55, 0.2), Vector3.ZERO, 0.6)
		gl.name = "Top"
	else:
		Zones.deco_box(body, Vector3(0, size.y * 0.5 + 0.02, 0), Vector3(size.x + 0.1, 0.04, size.z + 0.1), Color(0.45, 0.62, 0.35))
		# Pilar de roca hacia el vacio
		var h: float = pos.y + 14.0
		Zones.deco_box(root, Vector3(pos.x, pos.y - size.y * 0.5 - h * 0.5, pos.z), Vector3(0.9, h, 0.9), Color(0.42, 0.4, 0.4))


static func _rest(root: Node3D, pos: Vector3, th: float, half: float, summit: bool, rng: RandomNumberGenerator) -> void:
	var body := StaticBody3D.new()
	_stone(root, body, pos + Vector3(0, -0.3, 0), Vector3(half * 2.0, 0.8, half * 2.0), Color(0.75, 0.7, 0.62), 0.0)
	Zones.deco_box(body, Vector3(0, 0.42, 0), Vector3(half * 2.0 + 0.1, 0.05, half * 2.0 + 0.1), Color(0.45, 0.65, 0.35))
	var h: float = pos.y + 14.0
	Zones.deco_box(root, Vector3(pos.x, pos.y - 0.7 - h * 0.5, pos.z), Vector3(half * 0.8, h, half * 0.8), Color(0.42, 0.4, 0.4))
	var inward := Vector3(-cos(th), 0, -sin(th))
	Fx.brazier(root, pos + Vector3(0, 0, 0) + inward * 0.0 + Vector3(half - 0.8, 0, half - 0.8), Color(1.0, 0.7, 0.3), true, 1.2)
	Fx.brazier(root, pos + Vector3(-half + 0.8, 0, half - 0.8), Color(1.0, 0.7, 0.3), false, 1.2)
	_cp(root, pos + Vector3(0, 0.1, 0))
	if not summit:
		Nature.lush_tree(root, pos + Vector3(-half + 1.0, 0, -half + 1.0), rng, false, 0.5)
		return
	# Cima: el cedro sagrado
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.7
	tm.bottom_radius = 1.1
	tm.height = 7.0
	tm.radial_segments = 10
	trunk.mesh = tm
	trunk.material_override = Tex.mat("wood", Color(0.7, 0.5, 0.36), 1.5)
	trunk.position = pos + Vector3(0, 3.6, 0)
	root.add_child(trunk)
	Nature.collider(root, pos, 1.2, 6.0)
	for k in 4:
		var cy: float = 5.2 + float(k) * 1.5
		var cs: float = 7.5 - float(k) * 1.5
		Nature.add("blob", pos + Vector3(0, cy, 0), Vector3(cs, 1.5, cs), Vector3(0, float(k) * 30.0, 0), Color(0.12, 0.38, 0.2).lerp(Color(0.3, 0.55, 0.3), float(k) / 4.0))
	Zones.deco_box(root, pos + Vector3(0, 12.4, 0), Vector3(0.6, 0.6, 0.6), Color(1.0, 0.9, 0.5), Vector3(45, 45, 0), 2.0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.9, 0.55)
	l.light_energy = 0.9
	l.omni_range = 14.0
	l.position = pos + Vector3(0, 5.0, 0)
	root.add_child(l)
	Zones.interact(root, pos + Vector3(0, 0, 2.2), "talk", "cedro_arbol", "TOMAR RAMA", "")
	Zones.chest(root, pos + Vector3(half - 1.5, 0, -half + 1.5), "cedro_c1", 225.0)
	Zones.portal(root, pos + Vector3(-half + 1.4, 0, -half + 1.4), "puerto", "Bajar al puerto", Color(0.35, 0.7, 1.0))
	Nature.flush(root)
