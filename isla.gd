extends RefCounted

# Isla que Guarda (capitulo 4, parte 1): playa de llegada, camino de menhires y arco sellado con una luz.
# Mismo esquema que la playa inicial: arena hacia +z, mar hacia -z.

const Zones = preload("res://zones.gd")
const State = preload("res://state.gd")
const Nature = preload("res://nature.gd")
const BeachFx = preload("res://beachfx.gd")
const Puerto = preload("res://puerto.gd")
const Tex = preload("res://textures.gd")

const ARCH_Z := 54.0
const SEQ := ["mar", "luna", "sol"]
# [id, posicion, color]
const RUNES := [["mar", Vector3(-9.0, 0, 30.0), Color(0.3, 0.6, 1.0)], ["luna", Vector3(9.0, 0, 37.0), Color(0.85, 0.9, 1.0)], ["sol", Vector3(-9.0, 0, 44.0), Color(1.0, 0.8, 0.3)]]


static func build(root: Node3D) -> Dictionary:
	var env: Environment = Zones.environment(root, Color(0.62, 0.78, 0.9), Color(0.72, 0.76, 0.86), 0.62, 0.8, Color(1.0, 0.95, 0.85))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.5, 0.8)
	sky_mat.sky_horizon_color = Color(0.82, 0.88, 0.94)
	sky_mat.ground_horizon_color = Color(0.74, 0.84, 0.92)
	sky_mat.ground_bottom_color = Color(0.3, 0.5, 0.7)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.88, 0.94)
	env.fog_density = 0.004
	env.fog_sky_affect = 0.3
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410
	# Arena plateada y mar
	Zones.tbox(root, Vector3(0, -0.5, 26), Vector3(120, 1, 70), "sand", Color(0.92, 0.94, 1.0), 3.0)
	Zones.tdeco(root, Vector3(0, -0.32, -12.5), Vector3(120, 0.3, 7.6), "sand", Color(0.7, 0.66, 0.6), 3.0).rotation_degrees = Vector3(-5, 0, 0)
	var sea := Zones.deco_box(root, Vector3(0, -0.95, -500), Vector3(1800, 1, 1000), Color(0.1, 0.42, 0.66))
	(sea.material_override as StandardMaterial3D).roughness = 0.12
	(sea.material_override as StandardMaterial3D).metallic_specular = 0.9
	Zones.deco_box(root, Vector3(0, -0.88, -22), Vector3(400, 0.1, 26), Color(0.2, 0.7, 0.74))
	var stw := sea.create_tween().set_loops()
	stw.tween_property(sea, "position:y", -0.88, 3.0).set_trans(Tween.TRANS_SINE)
	stw.tween_property(sea, "position:y", -0.97, 3.0).set_trans(Tween.TRANS_SINE)
	BeachFx.foam_strip(root, -6.0, 1.8, 0.9, 2.4, 0.0)
	BeachFx.foam_strip(root, -8.4, 1.2, 1.2, 3.0, 1.0)
	BeachFx.wet_sand(root)
	# Limites invisibles
	Zones.wall(root, Vector3(0, 1.5, -7.6), Vector3(120, 3, 0.6))
	Zones.wall(root, Vector3(-59.5, 1.5, 26), Vector3(0.6, 3, 70))
	Zones.wall(root, Vector3(59.5, 1.5, 26), Vector3(0.6, 3, 70))
	Zones.wall(root, Vector3(0, 1.5, 60.5), Vector3(120, 3, 0.6))
	# Acantilados y cordillera
	Nature.mountain(root, Vector3(-64, 0, 28), 30.0, 38.0, rng, 1.0)
	Nature.mountain(root, Vector3(66, 0, 30), 28.0, 34.0, rng, 1.0)
	Nature.mountain(root, Vector3(-30, 0, 120), 46.0, 60.0, rng, 0.5, false)
	Nature.mountain(root, Vector3(40, 0, 125), 50.0, 66.0, rng, 0.5, false)
	Nature.mountain(root, Vector3(-120, 0, 70), 36.0, 42.0, rng, 0.5, false)
	Nature.mountain(root, Vector3(125, 0, 70), 36.0, 40.0, rng, 0.5, false)
	for i in 6:
		var t: float = float(i) / 5.0
		Nature.boulders(root, Vector3(-36.0 - t * 12.0, 0, 4.0 - t * 22.0), 3, 2.5, 2.0, 4.4, rng)
		Nature.boulders(root, Vector3(38.0 + t * 12.0, 0, 6.0 - t * 24.0), 3, 2.5, 2.0, 4.4, rng)
	Nature.sea_stack(root, Vector3(-44, 0, -30), 4.0, 12.0, rng)
	Nature.sea_stack(root, Vector3(48, 0, -34), 4.5, 14.0, rng)
	Nature.sea_stack(root, Vector3(-20, 0, -55), 2.4, 6.0, rng)
	Nature.sea_stack(root, Vector3(22, 0, -70), 3.0, 8.0, rng)
	# Camino de menhires con runas hacia el arco
	for k in 7:
		var mz: float = 8.0 + float(k) * 6.6
		for sx in [-5.5, 5.5]:
			var sxf: float = sx
			var h: float = rng.randf_range(2.6, 3.8)
			var xx: float = sxf + rng.randf_range(-0.5, 0.5)
			Nature.add("rock", Vector3(xx, h * 0.5, mz), Vector3(1.1, h, 0.9), Vector3(rng.randf_range(-4.0, 4.0), rng.randf() * 40.0, rng.randf_range(-4.0, 4.0)), Color(0.8, 0.8, 0.83))
			Nature.collider(root, Vector3(xx, 0, mz), 0.7, h)
			Zones.deco_box(root, Vector3(xx - signf(sxf) * 0.5, h * 0.55, mz), Vector3(0.05, 0.5, 0.22), Color(0.5, 0.8, 1.0), Vector3.ZERO, 2.2)
	# Arco de piedra sellado con una luz
	var arch := Node3D.new()
	arch.name = "ArcoSellado"
	arch.position = Vector3(0, 0, ARCH_Z)
	root.add_child(arch)
	var rock_mat = Tex.mat("rock", Color(0.62, 0.6, 0.6), 2.0)
	for sx in [-3.2, 3.2]:
		var pil := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(1.6, 7.0, 1.6)
		pil.mesh = pm
		pil.material_override = rock_mat
		pil.position = Vector3(sx, 3.5, 0)
		arch.add_child(pil)
	var lin := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(8.6, 1.4, 1.8)
	lin.mesh = lm
	lin.material_override = rock_mat
	lin.position = Vector3(0, 7.6, 0)
	arch.add_child(lin)
	for k in 6:
		Zones.deco_box(arch, Vector3(-3.6 + float(k) * 1.45, 7.6, 0.95), Vector3(0.3, 0.7, 0.06), Color(0.55, 0.85, 1.0), Vector3.ZERO, 1.6)
	var orb := MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.6
	om.height = 1.2
	orb.mesh = om
	orb.material_override = Zones.mat(Color(1.0, 0.85, 0.45), 3.0)
	orb.position = Vector3(0, 2.2, 0)
	arch.add_child(orb)
	var otw := orb.create_tween().set_loops()
	otw.tween_property(orb, "position:y", 2.6, 1.6).set_trans(Tween.TRANS_SINE)
	otw.tween_property(orb, "position:y", 2.0, 1.6).set_trans(Tween.TRANS_SINE)
	var ol := OmniLight3D.new()
	ol.light_color = Color(1.0, 0.85, 0.5)
	ol.light_energy = 1.8
	ol.omni_range = 16.0
	ol.position = Vector3(0, 2.4, -1.5)
	arch.add_child(ol)
	if State.flags.has("isla_arco"):
		open_arch(root, false)
	else:
		var aw := StaticBody3D.new()
		aw.name = "ArchWall"
		aw.position = Vector3(0, 2.0, ARCH_Z)
		var acs := CollisionShape3D.new()
		var abs_ := BoxShape3D.new()
		abs_.size = Vector3(5.0, 4.0, 1.0)
		acs.shape = abs_
		aw.add_child(acs)
		root.add_child(aw)
		Zones.interact(root, Vector3(0, 0, ARCH_Z - 3.0), "talk", "isla_arco", "EXAMINAR", "")
	# Tres piedras de runas: hay que tocarlas en el orden que dice el menhir
	for r in RUNES:
		_rune(root, r)
	# Menhir grande con inscripcion, a la izquierda del camino
	Nature.add("rock", Vector3(-13.0, 2.2, 24.0), Vector3(2.0, 4.4, 1.4), Vector3(0, 20, 0), Color(0.85, 0.85, 0.88))
	Nature.collider(root, Vector3(-13.0, 0, 24.0), 1.3, 4.4)
	Zones.interact(root, Vector3(-11.0, 0, 24.0), "talk", "isla_menhir", "LEER", "")
	# Vegetacion: palmeras en los laterales, helechos y flores
	for i in 12:
		var px: float = rng.randf_range(14.0, 52.0) * (1.0 if i % 2 == 0 else -1.0)
		Nature.palm(root, Vector3(px, 0, rng.randf_range(2.0, 46.0)), rng.randf_range(-0.3, 0.3), rng.randf_range(6.0, 9.0), rng)
	for i in 40:
		var fx: float = rng.randf_range(-55.0, 55.0)
		if absf(fx) < 8.0:
			continue
		var fz: float = rng.randf_range(0.0, 56.0)
		if i % 3 == 0:
			Nature.fern(Vector3(fx, 0, fz), rng, 1.1)
		elif i % 3 == 1:
			Nature.tuft(Vector3(fx, 0, fz), rng, 1.2)
		else:
			Nature.flowers(Vector3(fx, 0, fz), rng)
	for i in 14:
		var rs: float = rng.randf_range(0.5, 1.3)
		Nature.add("rock", Vector3(rng.randf_range(-30.0, 30.0), rs * 0.3, rng.randf_range(-6.0, 4.0)), Vector3(rs, rs * 0.7, rs), Vector3(0, rng.randf() * 360.0, 0), Color(0.78, 0.76, 0.74))
	for k in 5:
		BeachFx.gull(root, Vector3(rng.randf_range(-30.0, 30.0), 22.0, rng.randf_range(-10.0, 20.0)), rng.randf_range(8.0, 14.0), rng.randf_range(0.2, 0.4), rng)
	# Islas lejanas
	Nature.island(root, Vector3(-80, 0, -120), 22.0, 16.0, rng)
	Nature.island(root, Vector3(75, 0, -150), 28.0, 22.0, rng)
	Nature.clouds(rng, 10)
	# Volver al barco
	Zones.portal(root, Vector3(0, 0, 3.0), "camp", "Subir a la Melisa (volver al campamento)", Color(0.35, 0.7, 1.0))
	if State.flags.has("isla_llegada"):
		anchored_boat(root)
	Nature.flush(root)
	return {"spawn": Vector3(0, 1.1, 10.0)}


# La Melisa fondeada frente a la playa.
static func anchored_boat(root: Node3D) -> void:
	var b: Node3D = Puerto._boat(root, Vector3(0, -0.35, -22.0), 180.0, 12.0, 4.0, null, true)
	b.name = "Melisa"


static func _rune(root: Node3D, r: Array) -> void:
	var g := Node3D.new()
	g.name = "Rune_" + str(r[0])
	g.position = r[1]
	root.add_child(g)
	Zones.deco_box(g, Vector3(0, 0.4, 0), Vector3(1.6, 0.8, 1.6), Color(0.5, 0.5, 0.54))
	Zones.deco_box(g, Vector3(0, 1.6, 0), Vector3(0.9, 1.6, 0.9), Color(0.6, 0.6, 0.64))
	var gem := MeshInstance3D.new()
	gem.name = "Gem"
	var sm := SphereMesh.new()
	sm.radius = 0.38
	sm.height = 0.76
	gem.mesh = sm
	gem.material_override = Zones.mat(r[2], 0.15)
	gem.position = Vector3(0, 2.7, 0)
	g.add_child(gem)
	var gl := OmniLight3D.new()
	gl.name = "Glow"
	gl.light_color = r[2]
	gl.light_energy = 0.25
	gl.omni_range = 7.0
	gl.position = Vector3(0, 2.7, 0)
	g.add_child(gl)
	Nature.collider(root, r[1], 0.9, 2.4)
	Zones.interact(root, r[1] + Vector3(0, 0, 1.9), "talk", "isla_rune_" + str(r[0]), "TOCAR", "")


static func set_rune(root: Node3D, id: String, lit: bool) -> void:
	var g: Node = root.get_node_or_null("Rune_" + id)
	if g == null:
		return
	var col: Color = Color.WHITE
	for r in RUNES:
		if r[0] == id:
			col = r[2]
	(g.get_node("Gem") as MeshInstance3D).material_override = Zones.mat(col, 3.0 if lit else 0.15)
	(g.get_node("Glow") as OmniLight3D).light_energy = 2.0 if lit else 0.25


# Abre el arco: quita la pared y la luz, y deja un portal al sendero.
static func open_arch(root: Node3D, animate: bool = true) -> void:
	var w: Node = root.get_node_or_null("ArchWall")
	if w != null:
		w.queue_free()
	for n in root.get_tree().get_nodes_in_group("portals"):
		if str(n.get_meta("id", "")) == "isla_arco":
			n.queue_free()
	var arch: Node = root.get_node_or_null("ArcoSellado")
	if arch != null:
		var orb: Node3D = null
		for c in arch.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).mesh is SphereMesh:
				orb = c
		if orb != null:
			if animate:
				var tw := orb.create_tween()
				tw.tween_property(orb, "scale", Vector3(0.01, 0.01, 0.01), 1.5)
			else:
				orb.scale = Vector3(0.01, 0.01, 0.01)
	Zones.portal(root, Vector3(0, 0, ARCH_Z), "isla2", "Sendero de Bronce", Color(1.0, 0.8, 0.4))
