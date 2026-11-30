extends RefCounted

# Animales de la aldea hechos con formas simples. Todos miran hacia +Z.
# Cada animal es un Node3D con un hijo "Rig" y la meta "legs" (patas que se balancean).

const Zones = preload("res://zones.gd")


static func _e(parent: Node3D, pos: Vector3, r: Vector3, col: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = Zones.mat(col)
	mi.position = pos
	mi.scale = r
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _c(parent: Node3D, pos: Vector3, rt: float, rb: float, h: float, col: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = 6
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = Zones.mat(col)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _leg(parent: Node3D, hip: Vector3, length: float, r: float, col: Color, hoof: Color) -> Node3D:
	var p := Node3D.new()
	p.position = hip
	parent.add_child(p)
	_c(p, Vector3(0, -length * 0.5, 0), r * 0.85, r, length, col)
	_c(p, Vector3(0, -length + 0.03, 0), r * 0.95, r * 1.1, 0.07, hoof)
	return p


static func _base() -> Array:
	var root := Node3D.new()
	var rig := Node3D.new()
	rig.name = "Rig"
	root.add_child(rig)
	return [root, rig]


static func sheep(rng: RandomNumberGenerator) -> Node3D:
	var pr: Array = _base()
	var root: Node3D = pr[0]
	var rig: Node3D = pr[1]
	var wool := Color(0.96, 0.95, 0.9).lerp(Color(0.86, 0.82, 0.74), rng.randf() * 0.6)
	var dark := Color(0.24, 0.2, 0.18)
	_e(rig, Vector3(0, 0.72, 0), Vector3(0.5, 0.45, 0.72), wool)
	for i in 9:
		_e(rig, Vector3(rng.randf_range(-0.4, 0.4), 0.74 + rng.randf_range(-0.2, 0.28), rng.randf_range(-0.6, 0.6)), Vector3(0.24, 0.24, 0.26), wool)
	_e(rig, Vector3(0, 0.86, 0.84), Vector3(0.19, 0.21, 0.26), dark)
	_e(rig, Vector3(0, 1.0, 0.72), Vector3(0.2, 0.12, 0.18), wool)
	for sx in [-1.0, 1.0]:
		var s: float = sx
		_e(rig, Vector3(s * 0.22, 0.92, 0.8), Vector3(0.12, 0.045, 0.07), dark, Vector3(0, 0, s * 20.0))
		_e(rig, Vector3(s * 0.07, 0.9, 1.06), Vector3(0.03, 0.03, 0.03), Color(0.95, 0.95, 0.9))
	_e(rig, Vector3(0, 0.7, -0.74), Vector3(0.12, 0.12, 0.1), wool)
	var legs: Array = []
	for lx in [-0.22, 0.22]:
		for lz in [-0.42, 0.42]:
			legs.append(_leg(rig, Vector3(lx, 0.46, lz), 0.46, 0.06, dark, Color(0.12, 0.1, 0.1)))
	root.set_meta("legs", legs)
	return root


static func goat(rng: RandomNumberGenerator) -> Node3D:
	var pr: Array = _base()
	var root: Node3D = pr[0]
	var rig: Node3D = pr[1]
	var fur: Color = [Color(0.78, 0.66, 0.5), Color(0.92, 0.9, 0.85), Color(0.45, 0.33, 0.24)][rng.randi() % 3]
	var dark := Color(0.2, 0.16, 0.13)
	_e(rig, Vector3(0, 0.72, 0), Vector3(0.32, 0.34, 0.66), fur)
	_e(rig, Vector3(0, 0.76, 0.5), Vector3(0.3, 0.34, 0.34), fur)
	_c(rig, Vector3(0, 0.98, 0.68), 0.13, 0.17, 0.5, fur, Vector3(35, 0, 0))
	_e(rig, Vector3(0, 1.18, 0.88), Vector3(0.14, 0.16, 0.24), fur)
	_e(rig, Vector3(0, 1.1, 1.08), Vector3(0.09, 0.09, 0.1), Color(0.95, 0.88, 0.8))
	_c(rig, Vector3(0, 0.95, 1.03), 0.0, 0.05, 0.18, Color(0.9, 0.88, 0.8))
	for sx in [-1.0, 1.0]:
		var s: float = sx
		_c(rig, Vector3(s * 0.08, 1.38, 0.8), 0.0, 0.035, 0.26, Color(0.85, 0.8, 0.65), Vector3(-25, 0, s * -12.0))
		_e(rig, Vector3(s * 0.2, 1.2, 0.82), Vector3(0.1, 0.04, 0.06), fur, Vector3(0, 0, s * 25.0))
	_c(rig, Vector3(0, 0.72, -0.68), 0.0, 0.07, 0.2, fur, Vector3(-40, 0, 0))
	var legs: Array = []
	for lx in [-0.15, 0.15]:
		for lz in [-0.4, 0.42]:
			legs.append(_leg(rig, Vector3(lx, 0.48, lz), 0.48, 0.05, fur.darkened(0.2), dark))
	root.set_meta("legs", legs)
	return root


static func horse(rng: RandomNumberGenerator) -> Node3D:
	var pr: Array = _base()
	var root: Node3D = pr[0]
	var rig: Node3D = pr[1]
	var fur: Color = [Color(0.45, 0.28, 0.16), Color(0.25, 0.2, 0.18), Color(0.82, 0.78, 0.7), Color(0.6, 0.4, 0.22)][rng.randi() % 4]
	var mane: Color = fur.darkened(0.45)
	_e(rig, Vector3(0, 1.25, 0), Vector3(0.46, 0.5, 0.9), fur)
	_e(rig, Vector3(0, 1.32, 0.62), Vector3(0.44, 0.52, 0.5), fur)
	_e(rig, Vector3(0, 1.3, -0.6), Vector3(0.44, 0.5, 0.5), fur)
	_c(rig, Vector3(0, 1.72, 1.0), 0.16, 0.24, 0.9, fur, Vector3(38, 0, 0))
	_e(rig, Vector3(0, 2.05, 1.4), Vector3(0.17, 0.21, 0.36), fur, Vector3(25, 0, 0))
	_e(rig, Vector3(0, 1.93, 1.72), Vector3(0.13, 0.14, 0.16), fur.lightened(0.15), Vector3(25, 0, 0))
	_e(rig, Vector3(0.0, 1.94, 1.84), Vector3(0.03, 0.03, 0.03), Color(0.1, 0.07, 0.06))
	for sx in [-1.0, 1.0]:
		var s: float = sx
		_c(rig, Vector3(s * 0.1, 2.3, 1.18), 0.0, 0.06, 0.2, fur, Vector3(0, 0, s * -8.0))
		_e(rig, Vector3(s * 0.14, 2.12, 1.5), Vector3(0.03, 0.03, 0.04), Color(0.05, 0.04, 0.04))
	for k in 5:
		_e(rig, Vector3(0, 2.1 - float(k) * 0.14, 0.84 - float(k) * 0.12), Vector3(0.05, 0.14, 0.1), mane, Vector3(38, 0, 0))
	_c(rig, Vector3(0, 1.0, -1.05), 0.03, 0.14, 0.85, mane, Vector3(-8, 0, 0))
	var legs: Array = []
	for lx in [-0.22, 0.22]:
		for lz in [-0.6, 0.68]:
			legs.append(_leg(rig, Vector3(lx, 1.1, lz), 1.1, 0.09, fur, Color(0.12, 0.1, 0.09)))
	root.set_meta("legs", legs)
	return root


static func cow(rng: RandomNumberGenerator) -> Node3D:
	var pr: Array = _base()
	var root: Node3D = pr[0]
	var rig: Node3D = pr[1]
	var white := Color(0.96, 0.95, 0.92)
	var dark := Color(0.14, 0.12, 0.12)
	_e(rig, Vector3(0, 1.05, 0), Vector3(0.55, 0.52, 0.95), white)
	for i in 5:
		_e(rig, Vector3(rng.randf_range(-0.42, 0.42), 1.1 + rng.randf_range(-0.2, 0.3), rng.randf_range(-0.7, 0.6)), Vector3(0.2, 0.13, 0.25), dark)
	_e(rig, Vector3(0, 1.12, 1.08), Vector3(0.27, 0.29, 0.33), white)
	_e(rig, Vector3(0, 1.0, 1.4), Vector3(0.2, 0.15, 0.15), Color(0.95, 0.7, 0.7))
	for sx in [-1.0, 1.0]:
		var s: float = sx
		_c(rig, Vector3(s * 0.18, 1.45, 1.06), 0.0, 0.04, 0.2, Color(0.9, 0.85, 0.7), Vector3(0, 0, s * -35.0))
		_e(rig, Vector3(s * 0.3, 1.3, 1.0), Vector3(0.12, 0.05, 0.08), white, Vector3(0, 0, s * 18.0))
		_e(rig, Vector3(s * 0.12, 1.2, 1.28), Vector3(0.03, 0.03, 0.03), dark)
	_e(rig, Vector3(0, 0.68, -0.4), Vector3(0.2, 0.14, 0.24), Color(0.95, 0.72, 0.72))
	_c(rig, Vector3(0, 0.8, -0.98), 0.02, 0.04, 0.85, white, Vector3(-6, 0, 0))
	var legs: Array = []
	for lx in [-0.26, 0.26]:
		for lz in [-0.55, 0.6]:
			legs.append(_leg(rig, Vector3(lx, 0.72, lz), 0.72, 0.085, white, dark))
	root.set_meta("legs", legs)
	return root


static func chicken(rng: RandomNumberGenerator) -> Node3D:
	var pr: Array = _base()
	var root: Node3D = pr[0]
	var rig: Node3D = pr[1]
	var col: Color = [Color(0.95, 0.93, 0.88), Color(0.7, 0.42, 0.22), Color(0.35, 0.25, 0.2)][rng.randi() % 3]
	_e(rig, Vector3(0, 0.28, 0), Vector3(0.16, 0.19, 0.24), col)
	_e(rig, Vector3(0, 0.5, 0.17), Vector3(0.07, 0.09, 0.08), col)
	_e(rig, Vector3(0, 0.6, 0.17), Vector3(0.025, 0.05, 0.06), Color(0.9, 0.15, 0.12))
	_c(rig, Vector3(0, 0.49, 0.27), 0.0, 0.03, 0.09, Color(0.95, 0.75, 0.2), Vector3(90, 0, 0))
	_e(rig, Vector3(0, 0.36, -0.23), Vector3(0.05, 0.15, 0.1), col.darkened(0.2), Vector3(-35, 0, 0))
	var legs: Array = []
	for lx in [-0.06, 0.06]:
		legs.append(_leg(rig, Vector3(lx, 0.16, 0.0), 0.16, 0.02, Color(0.95, 0.75, 0.2), Color(0.95, 0.75, 0.2)))
	root.set_meta("legs", legs)
	return root


static func dog(rng: RandomNumberGenerator) -> Node3D:
	var pr: Array = _base()
	var root: Node3D = pr[0]
	var rig: Node3D = pr[1]
	var fur: Color = Color(0.86, 0.62, 0.3)
	var dk: Color = Color(0.55, 0.36, 0.17)
	_e(rig, Vector3(0, 0.55, 0), Vector3(0.26, 0.28, 0.52), fur)
	_e(rig, Vector3(0, 0.6, 0.36), Vector3(0.26, 0.3, 0.28), fur)
	_e(rig, Vector3(0, 0.87, 0.6), Vector3(0.2, 0.2, 0.22), fur)
	_e(rig, Vector3(0, 0.8, 0.82), Vector3(0.12, 0.11, 0.14), fur.lightened(0.25))
	_e(rig, Vector3(0, 0.84, 0.95), Vector3(0.045, 0.035, 0.035), Color(0.08, 0.06, 0.06))
	_e(rig, Vector3(0, 0.74, 0.86), Vector3(0.04, 0.02, 0.07), Color(0.95, 0.5, 0.55))
	for sx in [-1.0, 1.0]:
		var s: float = sx
		_e(rig, Vector3(s * 0.18, 0.84, 0.56), Vector3(0.07, 0.16, 0.1), dk, Vector3(0, 0, s * 15.0))
		_e(rig, Vector3(s * 0.08, 0.93, 0.76), Vector3(0.035, 0.04, 0.03), Color(0.06, 0.05, 0.05))
	_e(rig, Vector3(0, 0.62, 0.24), Vector3(0.2, 0.2, 0.2), Color(0.97, 0.93, 0.85))
	var tail := Node3D.new()
	tail.name = "Tail"
	tail.position = Vector3(0, 0.72, -0.5)
	rig.add_child(tail)
	_e(tail, Vector3(0, 0.12, -0.08), Vector3(0.06, 0.2, 0.06), fur, Vector3(-30, 0, 0))
	var legs: Array = []
	for lx in [-0.15, 0.15]:
		for lz in [-0.32, 0.38]:
			legs.append(_leg(rig, Vector3(lx, 0.4, lz), 0.4, 0.065, fur, Color(0.97, 0.93, 0.85)))
	root.set_meta("legs", legs)
	root.set_meta("tail", tail)
	return root


# Registra el animal para que deambule alrededor de su sitio. home es global.
static func wander(a: Node3D, home: Vector3, radius: float, speed: float, rng: RandomNumberGenerator) -> void:
	a.set_meta("home", home)
	a.set_meta("r", radius)
	a.set_meta("sp", speed)
	a.set_meta("ph", rng.randf() * TAU)
	a.add_to_group("wander")
