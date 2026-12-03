extends RefCounted

const Character = preload("res://character.gd")


static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func _sphere(r: float) -> SphereMesh:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	return sm


static func _cyl(r: float, h: float) -> CylinderMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	return cm


static func _cone(r: float, h: float) -> CylinderMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = r
	cm.height = h
	return cm


static func _el(parent: Node3D, pos: Vector3, r: float, sc: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 7
	var mi: MeshInstance3D = _part(parent, sm, pos, color, rot, emission)
	mi.scale = sc
	return mi


# Amaltea: cabrita juvenil. Mira hacia -Z.
static func build() -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var cream := Color(0.99, 0.96, 0.9)
	var fleece := Color(0.97, 0.93, 0.85)
	var tan := Color(0.86, 0.74, 0.58)
	var gold := Color(1.0, 0.8, 0.25)
	var pink := Color(0.95, 0.68, 0.66)
	var brown := Color(0.42, 0.26, 0.14)
	# Cuerpo suave y mullido (sin bultos): capsula + grupa y pecho redondeados
	var cap := CapsuleMesh.new()
	cap.radius = 0.33
	cap.height = 1.05
	cap.radial_segments = 20
	cap.rings = 8
	_part(body, cap, Vector3(0, 0.6, 0.05), fleece, Vector3(90, 0, 0))
	_el(body, Vector3(0, 0.6, 0.3), 0.34, Vector3(1.0, 0.98, 1.0), fleece)
	_el(body, Vector3(0, 0.62, -0.3), 0.33, Vector3(1.0, 1.0, 1.0), fleece)
	# Lomo con vellon ondulado, muy bajo para que no parezcan bolas
	for k in 5:
		var zz: float = 0.35 - 0.17 * float(k)
		_el(body, Vector3(0, 0.88 - 0.01 * float(k % 2), zz), 0.17, Vector3(1.5, 0.28, 1.0), cream)
	for sx3 in [-1.0, 1.0]:
		for k in 3:
			_el(body, Vector3(sx3 * 0.28, 0.66 - 0.02 * float(k), 0.3 - 0.22 * float(k)), 0.14, Vector3(0.35, 0.9, 1.0), cream)
	# Pecho y cuello con flequillo de lana
	_el(body, Vector3(0, 0.74, -0.44), 0.23, Vector3(0.95, 1.1, 0.9), cream)
	_el(body, Vector3(0, 0.9, -0.48), 0.24, Vector3(0.95, 1.1, 1.0), cream)
	_el(body, Vector3(0, 0.5, -0.5), 0.15, Vector3(0.7, 1.4, 0.5), cream)
	# Cabeza
	_part(body, _sphere(0.3), Vector3(0, 0.98, -0.52), cream)
	_el(body, Vector3(0, 1.28, -0.5), 0.2, Vector3(1.0, 0.55, 0.9), fleece)
	_el(body, Vector3(-0.06, 1.34, -0.46), 0.1, Vector3(1.0, 0.8, 1.0), cream, Vector3(0, 0, 20))
	_el(body, Vector3(0.1, 1.33, -0.52), 0.09, Vector3(1.0, 0.8, 1.0), fleece, Vector3(0, 0, -20))
	# Hocico
	_el(body, Vector3(0, 0.88, -0.74), 0.12, Vector3(0.95, 0.8, 1.0), cream)
	_el(body, Vector3(0, 0.9, -0.84), 0.04, Vector3(1.3, 0.8, 0.6), pink)
	_el(body, Vector3(-0.02, 0.9, -0.865), 0.01, Vector3(1, 1.4, 0.5), Color(0.5, 0.25, 0.25))
	_el(body, Vector3(0.02, 0.9, -0.865), 0.01, Vector3(1, 1.4, 0.5), Color(0.5, 0.25, 0.25))
	# Sonrisa picara
	_part(body, _cyl(0.008, 0.14), Vector3(0, 0.82, -0.8), Color(0.55, 0.3, 0.3), Vector3(0, 0, 90))
	_part(body, _cyl(0.008, 0.07), Vector3(0.08, 0.84, -0.79), Color(0.55, 0.3, 0.3), Vector3(0, 0, 55))
	_part(body, _cyl(0.008, 0.07), Vector3(-0.08, 0.84, -0.79), Color(0.55, 0.3, 0.3), Vector3(0, 0, -55))
	# Ojos grandes y vivaces
	for ex in [-0.13, 0.13]:
		_el(body, Vector3(ex, 1.02, -0.74), 0.07, Vector3(1.0, 1.0, 0.5), Color(1, 1, 1))
		_el(body, Vector3(ex, 1.02, -0.77), 0.052, Vector3(1.0, 1.0, 0.5), Color(0.42, 0.27, 0.12))
		_el(body, Vector3(ex, 1.02, -0.785), 0.026, Vector3(1.0, 1.0, 0.5), Color(0.03, 0.03, 0.03))
		_el(body, Vector3(ex + 0.02, 1.045, -0.795), 0.014, Vector3(1, 1, 1), Color(1, 1, 1))
		_el(body, Vector3(ex, 1.085, -0.74), 0.07, Vector3(1.2, 0.18, 0.5), cream.darkened(0.12))
	# Cejas picaras (una levantada)
	_part(body, _cyl(0.012, 0.13), Vector3(-0.13, 1.13, -0.74), brown, Vector3(0, 0, 70))
	_part(body, _cyl(0.012, 0.13), Vector3(0.13, 1.15, -0.74), brown, Vector3(0, 0, 100))
	# Orejas caidas con interior rosa
	for sx in [-1.0, 1.0]:
		_el(body, Vector3(sx * 0.36, 0.98, -0.46), 0.14, Vector3(1.5, 0.4, 0.85), cream, Vector3(0, 0, sx * -28))
		_el(body, Vector3(sx * 0.36, 0.975, -0.485), 0.1, Vector3(1.4, 0.3, 0.7), pink, Vector3(0, 0, sx * -28))
	# Cuernos dorados con anillos y brillo
	for sx2 in [-1.0, 1.0]:
		var horn := Node3D.new()
		horn.position = Vector3(sx2 * 0.13, 1.28, -0.5)
		horn.rotation_degrees = Vector3(-8, 0, sx2 * -20)
		body.add_child(horn)
		_part(horn, _cone(0.075, 0.38), Vector3(0, 0.17, 0), gold, Vector3.ZERO, 0.5)
		for k in 3:
			var rr: float = 0.07 - 0.017 * float(k)
			var ring := CylinderMesh.new()
			ring.top_radius = rr
			ring.bottom_radius = rr + 0.008
			ring.height = 0.025
			_part(horn, ring, Vector3(0, 0.05 + 0.1 * float(k), 0), Color(0.85, 0.62, 0.15), Vector3.ZERO, 0.3)
	# Collar de cuero con anforita
	var collar := CylinderMesh.new()
	collar.top_radius = 0.2
	collar.bottom_radius = 0.22
	collar.height = 0.07
	_part(body, collar, Vector3(0, 0.74, -0.45), brown, Vector3(-14, 0, 0))
	_el(body, Vector3(0, 0.62, -0.62), 0.045, Vector3(0.9, 1.35, 0.8), Color(0.78, 0.55, 0.22))
	_part(body, _cyl(0.016, 0.05), Vector3(0, 0.69, -0.62), Color(0.78, 0.55, 0.22))
	_el(body, Vector3(0.07, 0.64, -0.61), 0.025, Vector3(0.6, 1.3, 0.4), Color(0.4, 0.65, 0.3), Vector3(0, 0, -25))
	# Patas con pezunas oscuras
	for lx in [-0.16, 0.16]:
		for lz in [-0.22, 0.34]:
			var leg := CylinderMesh.new()
			leg.top_radius = 0.075
			leg.bottom_radius = 0.045
			leg.height = 0.4
			_part(body, leg, Vector3(lx, 0.22, lz), tan)
			_el(body, Vector3(lx, 0.4, lz), 0.085, Vector3(1, 0.9, 1), cream)
			_part(body, _cyl(0.05, 0.06), Vector3(lx, 0.03, lz), Color(0.25, 0.18, 0.14))
	# Colita esponjosa
	_el(body, Vector3(0, 0.78, 0.6), 0.1, Vector3(1.0, 1.0, 1.1), fleece)
	_el(body, Vector3(0, 0.84, 0.66), 0.06, Vector3.ONE, cream)
	return root


# Persona (padres de Aris). Mira hacia +Z.
static func person(col: Color, label: String) -> Node3D:
	var root := Node3D.new()
	var model: Node3D = Character.preset(label, col)
	model.rotation.y = PI
	root.add_child(model)
	root.set_meta("fwd_pz", true)
	return root


# Cíclope: persona gigante con un solo ojo grande en mitad de la cara.
static func cyclops(col: Color, label: String, size: float = 2.3) -> Node3D:
	var root := Node3D.new()
	var p := Node3D.new()
	var mdl: Node3D = Character.cyclops_model(col)
	mdl.rotation.y = PI
	p.add_child(mdl)
	p.set_meta("fwd_pz", true)
	p.scale = Vector3(size * 1.08, size, size * 1.08)
	root.add_child(p)
	var eye := Node3D.new()
	eye.name = "Eye"
	eye.position = Vector3(0, 1.62 * size, 0.2 * size)
	root.add_child(eye)
	var white := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15 * size
	sm.height = 0.3 * size
	white.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.95, 0.8)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.6, 0.2)
	m.emission_energy_multiplier = 0.6
	white.material_override = m
	white.scale = Vector3(1.0, 0.85, 0.5)
	eye.add_child(white)
	var iris := MeshInstance3D.new()
	var im := SphereMesh.new()
	im.radius = 0.075 * size
	im.height = 0.15 * size
	iris.mesh = im
	var m2 := StandardMaterial3D.new()
	m2.albedo_color = Color(0.9, 0.35, 0.1)
	m2.emission_enabled = true
	m2.emission = Color(1.0, 0.4, 0.1)
	iris.material_override = m2
	iris.position = Vector3(0, 0, 0.06 * size)
	iris.scale = Vector3(1, 1, 0.5)
	eye.add_child(iris)
	var pupil := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.035 * size
	pm.height = 0.07 * size
	pupil.mesh = pm
	var m3 := StandardMaterial3D.new()
	m3.albedo_color = Color(0.03, 0.02, 0.02)
	pupil.material_override = m3
	pupil.position = Vector3(0, 0, 0.085 * size)
	pupil.scale = Vector3(1, 1, 0.5)
	eye.add_child(pupil)
	root.set_meta("fwd_pz", true)
	return root
