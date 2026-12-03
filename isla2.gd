extends RefCounted

# Sendero de Bronce (isla que guarda, parte 2a): camino de ruinas, abismo con piedras que se desmoronan,
# chorros de vapor y la arena donde duerme Talos. El combate llega en la siguiente entrega.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Brea = preload("res://brea.gd")
const Cedro = preload("res://cedro.gd")
const Tex = preload("res://textures.gd")

const BRONZE := Color(0.72, 0.46, 0.2)


static func enemies() -> Array:
	return [
		["i1", Vector3(0, 0, 18), ["arpia", "arpia"]],
		["i2", Vector3(0, 0, 66), ["lobo", "arpia", "lobo"]],
	]


static func build(root: Node3D) -> Dictionary:
	var env: Environment = Zones.environment(root, Color(0.8, 0.65, 0.5), Color(0.85, 0.75, 0.7), 0.7, 0.9, Color(1.0, 0.82, 0.62))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.35, 0.45, 0.75)
	sky_mat.sky_horizon_color = Color(0.95, 0.78, 0.6)
	sky_mat.ground_horizon_color = Color(0.85, 0.7, 0.58)
	sky_mat.ground_bottom_color = Color(0.4, 0.4, 0.55)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.92, 0.8, 0.68)
	env.fog_density = 0.004
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	# Mar profundo a los lados y abajo
	Zones.deco_box(root, Vector3(0, -9.0, 60), Vector3(1200, 1, 1200), Color(0.1, 0.32, 0.5))
	# Tramo A: ruinas (z 0 a 32)
	Zones.tbox(root, Vector3(0, -0.5, 14), Vector3(12, 1, 32), "rock", Color(0.7, 0.66, 0.62), 2.0)
	Cedro._cp(root, Vector3(0, 0, 0))
	for k in 5:
		var cz: float = 4.0 + float(k) * 6.0
		for sx in [-5.4, 5.4]:
			var sxf: float = sx
			var h: float = rng.randf_range(2.5, 5.5)
			Zones.deco_box(root, Vector3(sxf, h * 0.5, cz), Vector3(1.2, h, 1.2), Color(0.66, 0.62, 0.6), Vector3(0, rng.randf() * 30.0, rng.randf_range(-4.0, 4.0)))
			Nature.collider(root, Vector3(sxf, 0, cz), 0.7, h)
	Zones.wall(root, Vector3(-6.4, 2.0, 14), Vector3(0.6, 4, 32))
	Zones.wall(root, Vector3(6.4, 2.0, 14), Vector3(0.6, 4, 32))
	Zones.wall(root, Vector3(0, 2.0, -1.4), Vector3(12, 4, 0.6))
	# Tramo B: abismo con piedras (z 32 a 56); las impares se desmoronan
	var sx_b: Array = [0.0, -2.5, 2.0, -2.0, 2.5, 0.0]
	for i in sx_b.size():
		Brea._slab(root, Vector3(float(sx_b[i]), 0.0, 36.0 + 4.0 * float(i)), i % 2 == 1)
	Zones.wall(root, Vector3(-6.4, 2.0, 46), Vector3(0.6, 4, 26))
	Zones.wall(root, Vector3(6.4, 2.0, 46), Vector3(0.6, 4, 26))
	# Tramo C: cornisa con chorros de vapor de bronce (z 58 a 84)
	Zones.tbox(root, Vector3(0, -0.5, 71), Vector3(8, 1, 28), "rock", Color(0.66, 0.6, 0.55), 2.0)
	Cedro._cp(root, Vector3(0, 0, 58.5))
	Brea._flame(root, Vector3(-1.5, 0, 66.0), 0.0)
	Brea._flame(root, Vector3(1.5, 0, 72.0), 1.2)
	Brea._flame(root, Vector3(-1.0, 0, 78.0), 2.4)
	Zones.wall(root, Vector3(-4.4, 2.0, 71), Vector3(0.6, 4, 28))
	Zones.wall(root, Vector3(4.4, 2.0, 71), Vector3(0.6, 4, 28))
	# Tramo D: la arena de Talos (z 86 a 130)
	var arena := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 20.0
	am.bottom_radius = 20.0
	am.height = 1.0
	am.radial_segments = 28
	arena.mesh = am
	arena.material_override = Tex.mat("rock", Color(0.66, 0.62, 0.58), 6.0)
	arena.position = Vector3(0, -0.5, 108.0)
	root.add_child(arena)
	var ab := StaticBody3D.new()
	ab.position = Vector3(0, -0.5, 108.0)
	var acs := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 20.0
	cs.height = 1.0
	acs.shape = cs
	ab.add_child(acs)
	root.add_child(ab)
	Zones.tbox(root, Vector3(0, -0.5, 90), Vector3(8, 1, 8), "rock", Color(0.66, 0.6, 0.55), 2.0)
	Cedro._cp(root, Vector3(0, 0, 90.0))
	# Muro circular bajo (invisible) alrededor de la arena
	for k in 16:
		var a: float = float(k) * TAU / 16.0
		var rw := StaticBody3D.new()
		rw.position = Vector3(cos(a) * 20.5, 1.5, 108.0 + sin(a) * 20.5)
		rw.rotation.y = atan2(-cos(a), -sin(a))
		var rcs := CollisionShape3D.new()
		var rbs := BoxShape3D.new()
		rbs.size = Vector3(8.4, 3, 0.6)
		rcs.shape = rbs
		rw.add_child(rcs)
		root.add_child(rw)
	for k in 12:
		var a2: float = float(k) * TAU / 12.0 + 0.2
		var cp := Vector3(cos(a2) * 19.0, 0, 108.0 + sin(a2) * 19.0)
		var h2: float = rng.randf_range(4.0, 8.0)
		Zones.deco_box(root, cp + Vector3(0, h2 * 0.5, 0), Vector3(1.5, h2, 1.5), Color(0.68, 0.64, 0.6), Vector3(0, rng.randf() * 90.0, rng.randf_range(-3.0, 3.0)))
	_talos(root, Vector3(0, 0, 118.0))
	Zones.interact(root, Vector3(0, 0, 104.0), "talk", "talos_dormido", "EXAMINAR", "")
	# Faros de bronce y luces calidas
	for lz in [10.0, 40.0, 70.0, 95.0]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.5)
		l.light_energy = 0.7
		l.omni_range = 16.0
		l.position = Vector3(0, 5.0, lz)
		root.add_child(l)
	Nature.mountain(root, Vector3(-60, -9, 40), 30.0, 40.0, rng, 0.6, false)
	Nature.mountain(root, Vector3(70, -9, 90), 36.0, 46.0, rng, 0.6, false)
	Nature.clouds(rng, 8)
	Zones.portal(root, Vector3(0, 0, 3.0), "isla", "Volver a la playa", Color(0.35, 0.7, 1.0))
	Nature.flush(root)
	return {"spawn": Vector3(0, 1.1, 6.0)}


# Talos dormido: un gigante de bronce sentado y encogido.
static func _talos(root: Node3D, p: Vector3) -> void:
	var g := Node3D.new()
	g.name = "TalosDormido"
	g.position = p
	root.add_child(g)
	var dk: Color = BRONZE.darkened(0.25)
	Zones.deco_box(g, Vector3(0, 1.0, 0), Vector3(9.0, 2.0, 7.0), Color(0.6, 0.56, 0.52))
	Zones.deco_box(g, Vector3(-2.0, 3.2, 0), Vector3(2.6, 4.4, 3.0), dk)
	Zones.deco_box(g, Vector3(2.0, 3.2, 0), Vector3(2.6, 4.4, 3.0), dk)
	Zones.deco_box(g, Vector3(0, 7.4, 0.6), Vector3(5.6, 5.6, 3.6), BRONZE)
	Zones.deco_box(g, Vector3(-3.6, 6.0, 0.8), Vector3(1.8, 5.0, 2.0), dk, Vector3(0, 0, 8))
	Zones.deco_box(g, Vector3(3.6, 6.0, 0.8), Vector3(1.8, 5.0, 2.0), dk, Vector3(0, 0, -8))
	Zones.deco_box(g, Vector3(0, 11.4, 1.6), Vector3(3.0, 3.0, 3.0), BRONZE, Vector3(18, 0, 0))
	Zones.deco_box(g, Vector3(-0.7, 11.5, -0.1), Vector3(0.7, 0.18, 0.1), Color(1.0, 0.5, 0.15), Vector3.ZERO, 0.5)
	Zones.deco_box(g, Vector3(0.7, 11.5, -0.1), Vector3(0.7, 0.18, 0.1), Color(1.0, 0.5, 0.15), Vector3.ZERO, 0.5)
	Zones.deco_box(g, Vector3(0, 6.4, -1.3), Vector3(1.0, 0.18, 0.1), Color(1.0, 0.55, 0.2), Vector3.ZERO, 1.2)
	var tw := StaticBody3D.new()
	tw.name = "TalosWall"
	tw.position = p + Vector3(0, 3.0, 0)
	var tcs := CollisionShape3D.new()
	var tbs := BoxShape3D.new()
	tbs.size = Vector3(9.0, 6.0, 7.0)
	tcs.shape = tbs
	tw.add_child(tcs)
	root.add_child(tw)
