extends RefCounted

# Arrecife de Nereo (capítulo 5, parte 1): embarcadero, calzada sobre el mar con cuatro compuertas
# que se abren moviendo cuatro ruedas, y la gran concha sellada de Nereo al final.

const Zones = preload("res://zones.gd")
const State = preload("res://state.gd")
const Nature = preload("res://nature.gd")
const BeachFx = preload("res://beachfx.gd")
const Puerto = preload("res://puerto.gd")
const Tex = preload("res://textures.gd")

const GATE_Z := [46.0, 62.0, 78.0, 94.0]
const GATE_COLORS := [Color(1.0, 0.45, 0.35), Color(1.0, 0.85, 0.3), Color(0.4, 0.9, 0.5), Color(0.45, 0.65, 1.0)]
# Cada rueda mueve estas compuertas (indices)
const WHEELS := [[0, 1], [1, 2], [2, 3], [3]]
const WHEEL_X := [-5.2, -1.7, 1.7, 5.2]
const CONCH_Z := 118.0


static func enemies() -> Array:
	return [
		["r1", Vector3(0, 0, 32), ["cangrejo", "cangrejo"]],
		["r2", Vector3(0, 0, 70), ["medusa", "cangrejo"]],
		["r3", Vector3(0, 0, 104), ["medusa", "medusa", "cangrejo"]],
	]


static func build(root: Node3D) -> Dictionary:
	var env: Environment = Zones.environment(root, Color(0.62, 0.8, 0.95), Color(0.75, 0.85, 0.95), 0.7, 0.85, Color(1.0, 0.96, 0.88))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.5, 0.85)
	sky_mat.sky_horizon_color = Color(0.85, 0.92, 0.98)
	sky_mat.ground_horizon_color = Color(0.7, 0.85, 0.95)
	sky_mat.ground_bottom_color = Color(0.2, 0.5, 0.7)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.9, 0.96)
	env.fog_density = 0.0035
	var rng := RandomNumberGenerator.new()
	rng.seed = 7070
	# Mar claro y bajo (aguas poco profundas turquesa)
	var sea := Zones.deco_box(root, Vector3(0, -1.2, 60), Vector3(1800, 1, 1800), Color(0.1, 0.55, 0.62))
	(sea.material_override as StandardMaterial3D).roughness = 0.1
	(sea.material_override as StandardMaterial3D).metallic_specular = 0.9
	var stw := sea.create_tween().set_loops()
	stw.tween_property(sea, "position:y", -1.1, 3.0).set_trans(Tween.TRANS_SINE)
	stw.tween_property(sea, "position:y", -1.3, 3.0).set_trans(Tween.TRANS_SINE)
	Zones.deco_box(root, Vector3(0, -2.6, 60), Vector3(1800, 0.5, 1800), Color(0.55, 0.72, 0.62))
	# Embarcadero
	Zones.tbox(root, Vector3(0, -0.5, 8), Vector3(16, 1, 24), "rock", Color(0.78, 0.74, 0.68), 2.0)
	Zones.wall(root, Vector3(-8.4, 2, 8), Vector3(0.6, 4, 24))
	Zones.wall(root, Vector3(8.4, 2, 8), Vector3(0.6, 4, 24))
	Zones.wall(root, Vector3(0, 2, -4.4), Vector3(16, 4, 0.6))
	# Calzada
	Zones.tbox(root, Vector3(0, -0.5, 70), Vector3(10, 1, 100), "rock", Color(0.74, 0.7, 0.66), 2.0)
	Zones.tbox(root, Vector3(0, -0.5, 28), Vector3(10, 1, 20), "rock", Color(0.74, 0.7, 0.66), 2.0)
	Zones.wall(root, Vector3(-5.4, 2, 70), Vector3(0.6, 4, 100))
	Zones.wall(root, Vector3(5.4, 2, 70), Vector3(0.6, 4, 100))
	# Sala de las ruedas (z 18 a 36): ensanche con cuatro ruedas
	Zones.tbox(root, Vector3(0, -0.5, 27), Vector3(16, 1, 18), "rock", Color(0.78, 0.74, 0.68), 2.0)
	Zones.wall(root, Vector3(-8.4, 2, 27), Vector3(0.6, 4, 18))
	Zones.wall(root, Vector3(8.4, 2, 27), Vector3(0.6, 4, 18))
	for i in 4:
		_wheel(root, i)
	# Compuertas
	for i in 4:
		_gate(root, i)
	# Pilares de coral y anclas a los lados de la calzada
	for k in 14:
		var cz: float = 40.0 + float(k) * 6.0
		for sx in [-6.4, 6.4]:
			var sxf: float = sx
			var h: float = rng.randf_range(0.8, 1.8)
			Nature.add("cone", Vector3(sxf + rng.randf_range(-0.4, 0.4), h * 0.5 - 0.6, cz + rng.randf_range(-1.0, 1.0)), Vector3(0.55, h, 0.55), Vector3.ZERO, [Color(0.95, 0.5, 0.5), Color(0.95, 0.7, 0.45), Color(0.6, 0.55, 0.9)][rng.randi() % 3])
	for k in 60:
		var bx: float = rng.randf_range(-70.0, 70.0)
		if absf(bx) < 8.0:
			continue
		var bs: float = rng.randf_range(0.8, 2.4)
		Nature.add("blob", Vector3(bx, -1.8 + bs * 0.3, rng.randf_range(-20.0, 160.0)), Vector3(bs, bs * 0.8, bs), Vector3(0, rng.randf() * 360.0, 0), [Color(0.9, 0.45, 0.55), Color(0.5, 0.8, 0.7), Color(0.95, 0.75, 0.4)][rng.randi() % 3])
	for k in 8:
		Nature.sea_stack(root, Vector3(rng.randf_range(-90.0, 90.0) + (60.0 if k % 2 == 0 else -60.0), 0, rng.randf_range(-30.0, 150.0)), rng.randf_range(2.5, 4.5), rng.randf_range(8.0, 16.0), rng)
	for k in 6:
		BeachFx.gull(root, Vector3(rng.randf_range(-40.0, 40.0), 22.0, rng.randf_range(0.0, 100.0)), rng.randf_range(8.0, 14.0), rng.randf_range(0.2, 0.4), rng)
	Nature.island(root, Vector3(-140, 0, 60), 30.0, 22.0, rng)
	Nature.island(root, Vector3(150, 0, 100), 36.0, 26.0, rng)
	Nature.clouds(rng, 10)
	# La gran concha sellada de Nereo
	_conch(root, Vector3(0, 0, CONCH_Z))
	Zones.interact(root, Vector3(0, 0, CONCH_Z - 8.0), "talk", "concha_triton", "EXAMINAR", "")
	Zones.interact(root, Vector3(-3.0, 0, 6.0), "talk", "tablilla_marea", "LEER", "")
	Zones.deco_box(root, Vector3(-3.0, 0.6, 6.0), Vector3(0.9, 1.2, 0.3), Color(0.7, 0.66, 0.6))
	Zones.portal(root, Vector3(0, 0, 2.0), "camp", "Subir a la Melisa (volver al campamento)", Color(0.35, 0.7, 1.0))
	if State.flags.has("arrecife_compuertas"):
		Zones.portal(root, Vector3(0, 0, CONCH_Z - 12.0), "concha", "Entrar en la gran concha", Color(0.5, 0.9, 1.0))
	if State.flags.has("arrecife_llegada"):
		anchored_boat(root)
	Nature.flush(root)
	if State.flags.has("arrecife_compuertas"):
		for i in 4:
			set_gate(root, i, true)
	return {"spawn": Vector3(0, 1.1, 8.0)}


static func anchored_boat(root: Node3D) -> void:
	var b: Node3D = Puerto._boat(root, Vector3(0, -0.55, -14.0), 180.0, 12.0, 4.0, null, true)
	b.name = "Melisa"


static func _wheel(root: Node3D, i: int) -> void:
	var g := Node3D.new()
	g.name = "Wheel_%d" % i
	g.position = Vector3(WHEEL_X[i], 0, 31.0)
	root.add_child(g)
	Zones.deco_box(g, Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 0.8), Color(0.58, 0.55, 0.52))
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.7
	cm.bottom_radius = 0.7
	cm.height = 0.18
	disc.mesh = cm
	disc.material_override = Zones.mat(GATE_COLORS[i], 0.5)
	disc.rotation_degrees = Vector3(90, 0, 0)
	disc.position = Vector3(0, 1.5, -0.45)
	disc.name = "Disc"
	g.add_child(disc)
	for k in 4:
		Zones.deco_box(g, Vector3(0, 1.5, -0.58), Vector3(1.3, 0.1, 0.06), Color(0.3, 0.3, 0.32), Vector3(0, 0, float(k) * 45.0))
	Nature.collider(root, g.position, 0.8, 1.6)
	Zones.interact(root, g.position + Vector3(0, 0, -1.8), "talk", "marea_%d" % i, "GIRAR", "")


static func spin_wheel(root: Node3D, i: int) -> void:
	var d: Node = root.get_node_or_null("Wheel_%d/Disc" % i)
	if d == null:
		return
	var tw := (d as Node3D).create_tween()
	tw.tween_property(d, "rotation_degrees:y", (d as Node3D).rotation_degrees.y + 180.0, 0.5)


static func _gate(root: Node3D, i: int) -> void:
	var z: float = GATE_Z[i]
	var g := Node3D.new()
	g.name = "Gate_%d" % i
	g.position = Vector3(0, 0, z)
	root.add_child(g)
	for sx in [-4.4, 4.4]:
		Zones.deco_box(g, Vector3(sx, 2.0, 0), Vector3(1.4, 4.0, 1.4), Color(0.8, 0.76, 0.7))
	var door := Zones.deco_box(g, Vector3(0, 1.5, 0), Vector3(7.4, 3.0, 0.6), Color(0.2, 0.55, 0.65))
	door.name = "Door"
	(door.material_override as StandardMaterial3D).roughness = 0.1
	var lamp := Zones.deco_box(g, Vector3(0, 4.4, 0), Vector3(1.0, 0.6, 0.6), GATE_COLORS[i], Vector3.ZERO, 0.25)
	lamp.name = "Lamp"
	var body := StaticBody3D.new()
	body.name = "Body"
	body.position = Vector3(0, 1.5, 0)
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var bs := BoxShape3D.new()
	bs.size = Vector3(9.4, 3.0, 0.8)
	cs.shape = bs
	body.add_child(cs)
	g.add_child(body)


static func set_gate(root: Node3D, i: int, open: bool) -> void:
	var g: Node = root.get_node_or_null("Gate_%d" % i)
	if g == null:
		return
	var door: Node3D = g.get_node("Door")
	var lamp: MeshInstance3D = g.get_node("Lamp")
	(g.get_node("Body/Shape") as CollisionShape3D).set_deferred("disabled", open)
	var tw := door.create_tween()
	tw.tween_property(door, "position:y", -2.2 if open else 1.5, 0.8)
	lamp.material_override = Zones.mat(GATE_COLORS[i], 3.0 if open else 0.25)


static func _conch(root: Node3D, p: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Concha"
	g.position = p
	root.add_child(g)
	Zones.tbox(root, p + Vector3(0, -0.5, 0), Vector3(20, 1, 20), "rock", Color(0.85, 0.8, 0.76), 3.0)
	var shell := Color(0.96, 0.85, 0.8)
	Zones.deco_box(g, Vector3(0, 5.0, 3.0), Vector3(14.0, 10.0, 3.0), shell)
	for k in 7:
		var a: float = -60.0 + float(k) * 20.0
		Zones.deco_box(g, Vector3(sin(deg_to_rad(a)) * 7.0, 5.5, 1.2 - cos(deg_to_rad(a)) * 0.4), Vector3(0.5, 10.0, 0.4), Color(0.9, 0.62, 0.62), Vector3(0, a * 0.5, 0))
	Zones.deco_box(g, Vector3(0, 3.2, 1.4), Vector3(4.0, 6.4, 0.5), Color(0.4, 0.8, 0.85), Vector3.ZERO, 0.8)
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.9, 0.95)
	l.light_energy = 1.2
	l.omni_range = 18.0
	l.position = Vector3(0, 3.0, -2.0)
	g.add_child(l)
	var body := StaticBody3D.new()
	body.position = p + Vector3(0, 5.0, 3.0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(14.0, 10.0, 3.0)
	cs.shape = bs
	body.add_child(cs)
	root.add_child(body)
	Zones.wall(root, p + Vector3(-10.4, 2, 0), Vector3(0.6, 4, 20))
	Zones.wall(root, p + Vector3(10.4, 2, 0), Vector3(0.6, 4, 20))
