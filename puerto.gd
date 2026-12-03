extends RefCounted

# Puerto de Amnisos: aldea pesquera al norte de Melisia. Plaza con pozo, casas blancas,
# muelle con barcos, faro, templete de Poseidon, astillero con el barco partido de Nauplio.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Tex = preload("res://textures.gd")
const Forest = preload("res://forest.gd")
const Fx = preload("res://cavefx.gd")
const Village = preload("res://village.gd")
const Vfx = preload("res://vfx.gd")
const Beachfx = preload("res://beachfx.gd")
const Animals = preload("res://animals.gd")

const SHORE_Z := -24.0


static func enemies() -> Array:
	return [
		["p1", Vector3(-7, 0, 84), ["lobo", "jabali"]],
		["p2", Vector3(9, 0, 62), ["arpia", "lobo"]],
		["p3", Vector3(-9, 0, 44), ["jabali", "jabali", "lobo"]],
	]


static func build(root: Node3D) -> Dictionary:
	Forest.built = false
	var env: Environment = Zones.environment(root, Color(0.6, 0.82, 0.97), Color(0.78, 0.8, 0.84), 0.8, 1.0, Color(1.0, 0.95, 0.84))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.5, 0.9)
	sky_mat.sky_horizon_color = Color(0.85, 0.92, 0.97)
	sky_mat.ground_horizon_color = Color(0.7, 0.85, 0.9)
	sky_mat.ground_bottom_color = Color(0.2, 0.4, 0.6)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.9, 0.95)
	env.fog_density = 0.004
	env.fog_sky_affect = 0.2
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	# ---------- Terreno, mar y muros ----------
	Zones.tbox(root, Vector3(0, -0.5, 42), Vector3(124, 1, 132), "grass", Color(0.9, 1.0, 0.8), 5.0)
	var sand := Zones.deco_box(root, Vector3(0, 0.01, SHORE_Z + 3.5), Vector3(124, 0.04, 7.0), Color(0.88, 0.8, 0.6))
	sand.name = "SandStrip"
	Zones.wall(root, Vector3(0, 3, 109), Vector3(124, 6, 1))
	Zones.wall(root, Vector3(-62.5, 3, 42), Vector3(1, 6, 132))
	Zones.wall(root, Vector3(62.5, 3, 42), Vector3(1, 6, 132))
	Zones.wall(root, Vector3(-33.5, 2, SHORE_Z - 0.5), Vector3(58, 4, 1))
	Zones.wall(root, Vector3(33.5, 2, SHORE_Z - 0.5), Vector3(58, 4, 1))
	var sea := Zones.deco_box(root, Vector3(0, -0.95, -524), Vector3(1800, 1, 1000), Color(0.1, 0.45, 0.7))
	(sea.material_override as StandardMaterial3D).roughness = 0.12
	var stw := sea.create_tween().set_loops()
	stw.tween_property(sea, "position:y", -0.88, 3.0).set_trans(Tween.TRANS_SINE)
	stw.tween_property(sea, "position:y", -0.97, 3.0).set_trans(Tween.TRANS_SINE)
	for k in 0:
		Beachfx.foam_strip(root, SHORE_Z - 0.3 - float(k) * 1.6, 1.4, 0.5, 5.0 + float(k), float(k))
	# ---------- Camino y plaza ----------
	var plaza := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 11.0
	pc.bottom_radius = 11.0
	pc.height = 0.05
	pc.radial_segments = 28
	plaza.mesh = pc
	plaza.material_override = Tex.mat("dirt", Color(1.0, 0.95, 0.85), 2.0)
	plaza.position = Vector3(0, 0.025, 0)
	root.add_child(plaza)
	for k in 28:
		var a: float = float(k) * TAU / 28.0
		Nature.add("cube", Vector3(cos(a) * 11.2, 0.05, sin(a) * 11.2), Vector3(0.9, 0.1, 0.5), Vector3(0, -rad_to_deg(a), 0), Color(0.78, 0.75, 0.7))
	Village._road(root, [Vector3(0, 0, 108), Vector3(-9, 0, 92), Vector3(5, 0, 74), Vector3(-6, 0, 54), Vector3(4, 0, 36), Vector3(0, 0, 14)], 3.8)
	Village._road(root, [Vector3(0, 0, -9), Vector3(0, 0, -18)], 4.0)
	Village._road(root, [Vector3(-9, 0, 6), Vector3(-22, 0, 16), Vector3(-34, 0, 24)], 2.8)
	Village._road(root, [Vector3(9, 0, 6), Vector3(22, 0, 14), Vector3(36, 0, 6)], 2.8)
	Village.well(root, Vector3(0, 0, 0))
	for tp in [Vector3(-5, 0, 20), Vector3(5, 0, 20), Vector3(-4, 0, 70), Vector3(4, 0, 70), Vector3(-9, 0, -12), Vector3(9, 0, -12)]:
		Vfx.torch_post(root, tp)
	# ---------- Casas, posada y puestos ----------
	var hcols: Array = [Color(0.96, 0.95, 0.9), Color(0.93, 0.92, 0.86), Color(0.97, 0.94, 0.88)]
	var roofs: Array = [Color(0.76, 0.4, 0.28), Color(0.7, 0.36, 0.26), Color(0.8, 0.5, 0.3)]
	var doors: Array = [Color(0.2, 0.4, 0.75), Color(0.15, 0.5, 0.6), Color(0.25, 0.35, 0.7)]
	var spots: Array = [
		[Vector3(-22, 0, -6), 8.0, 7.0, 4.6], [Vector3(-26, 0, 6), 7.0, 6.0, 4.2], [Vector3(24, 0, -6), 8.0, 7.0, 4.6],
		[Vector3(26, 0, 8), 7.5, 6.5, 4.4], [Vector3(-14, 0, 22), 7.0, 6.5, 4.4], [Vector3(15, 0, 22), 7.5, 7.0, 4.6],
		[Vector3(-30, 0, 30), 8.0, 7.0, 4.8], [Vector3(31, 0, 28), 7.0, 6.0, 4.2],
	]
	for i in spots.size():
		var sp: Array = spots[i]
		Village.house(root, sp[0], float(sp[1]), float(sp[2]), float(sp[3]), hcols[i % 3], roofs[i % 3], doors[i % 3], rng, i)
	# Posada del Delfin: casa grande con cartel
	var inn := Vector3(-18, 0, -14)
	Village.house(root, inn, 11.0, 8.0, 5.4, Color(0.95, 0.93, 0.86), Color(0.65, 0.3, 0.22), Color(0.4, 0.25, 0.14), rng, 10)
	Zones.deco_box(root, inn + Vector3(0, 4.2, 4.6), Vector3(3.4, 1.0, 0.15), Color(0.35, 0.22, 0.12))
	Zones.deco_box(root, inn + Vector3(0, 4.2, 4.7), Vector3(2.4, 0.5, 0.05), Color(0.3, 0.6, 0.9), Vector3.ZERO, 0.4)
	for sp3 in [Vector3(13, 0, 4), Vector3(-12, 0, 8), Vector3(10, 0, -4)]:
		Village.stall(root, sp3, rng)
	# ---------- Muelle ----------
	Zones.tbox(root, Vector3(0, -0.2, -42.0), Vector3(6.4, 0.5, 42.0), "wood", Color(0.75, 0.6, 0.45), 1.6)
	for k in 14:
		Zones.deco_box(root, Vector3(0, 0.06, -23.0 - float(k) * 3.0), Vector3(6.4, 0.04, 0.12), Color(0.2, 0.14, 0.1))
	for k in 11:
		for sx in [-1.0, 1.0]:
			var pz: float = -22.0 - float(k) * 4.0
			Zones.deco_box(root, Vector3(sx * 3.3, 0.9, pz), Vector3(0.35, 2.4, 0.35), Color(0.35, 0.24, 0.15))
			Zones.deco_box(root, Vector3(sx * 3.3, 1.3, pz - 2.0), Vector3(0.1, 0.1, 4.0), Color(0.6, 0.5, 0.3))
			if k % 3 == 0:
				Zones.deco_box(root, Vector3(sx * 3.3, 2.3, pz), Vector3(0.3, 0.45, 0.3), Color(1.0, 0.8, 0.4), Vector3.ZERO, 1.6)
	Zones.wall(root, Vector3(-3.5, 1.5, -42), Vector3(0.4, 3, 44))
	Zones.wall(root, Vector3(3.5, 1.5, -42), Vector3(0.4, 3, 44))
	Zones.wall(root, Vector3(0, 1.5, -64.5), Vector3(7, 3, 0.4))
	# Barcas atracadas y un mercante al final
	_boat(root, Vector3(-8.5, -0.4, -34.0), 90.0, 6.0, 2.4, rng)
	_boat(root, Vector3(9.0, -0.4, -40.0), 85.0, 7.0, 2.6, rng)
	_boat(root, Vector3(-9.5, -0.4, -52.0), 95.0, 6.5, 2.5, rng)
	_boat(root, Vector3(18.0, -0.4, -58.0), 70.0, 11.0, 3.6, rng)
	_boat(root, Vector3(-26.0, -0.4, -70.0), 20.0, 9.0, 3.0, rng)
	# Cajas, barriles, redes y pescado en el muelle
	for k in 7:
		var bx: float = -2.4 if k % 2 == 0 else 2.4
		var bz: float = -28.0 - float(k) * 5.0
		Zones.box(root, Vector3(bx, 0.6, bz), Vector3(1.0, 1.2, 1.0), Color(0.5, 0.35, 0.2))
		if k % 3 == 0:
			Zones.deco_box(root, Vector3(bx, 1.3, bz), Vector3(0.7, 0.2, 0.7), Color(0.75, 0.8, 0.85))
		Nature.add("cyl", Vector3(-bx, 0.55, bz + 1.5), Vector3(0.8, 1.1, 0.8), Vector3.ZERO, Color(0.45, 0.3, 0.18))
	# ---------- Faro sobre una roca ----------
	var fp := Vector3(-52, 0, -12)
	Nature.add("rock", fp + Vector3(0, 1.5, 0), Vector3(9, 4, 9), Vector3(0, 20, 0), Color(0.5, 0.47, 0.44))
	Zones.tbox(root, fp + Vector3(0, 4.0, 0), Vector3(4.6, 3.0, 4.6), "plaster", Color(0.95, 0.94, 0.9), 2.0)
	for k in 5:
		var th: float = 4.2 - float(k) * 0.35
		Zones.tbox(root, fp + Vector3(0, 7.0 + float(k) * 2.6, 0), Vector3(th, 2.6, th), "plaster", Color(0.95, 0.94, 0.9) if k % 2 == 0 else Color(0.8, 0.3, 0.25), 2.0)
	Zones.deco_box(root, fp + Vector3(0, 20.4, 0), Vector3(5.0, 0.4, 5.0), Color(0.3, 0.25, 0.22))
	Zones.deco_box(root, fp + Vector3(0, 21.4, 0), Vector3(2.4, 1.4, 2.4), Color(1.0, 0.85, 0.4), Vector3.ZERO, 2.5)
	Zones.deco_box(root, fp + Vector3(0, 22.6, 0), Vector3(3.6, 0.5, 3.6), Color(0.6, 0.28, 0.22))
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.85, 0.5)
	fl.light_energy = 1.0
	fl.omni_range = 40.0
	fl.position = fp + Vector3(0, 21.0, 0)
	root.add_child(fl)
	Nature.collider(root, fp, 3.6, 24.0)
	# ---------- Templete de Poseidon ----------
	var tp2 := Vector3(40, 0, -10)
	Zones.tbox(root, tp2 + Vector3(0, 0.2, 0), Vector3(14, 0.4, 11), "rock", Color(0.9, 0.88, 0.84), 2.0)
	Zones.tbox(root, tp2 + Vector3(0, 0.6, 0), Vector3(12, 0.4, 9), "rock", Color(0.92, 0.9, 0.86), 2.0)
	for k in 6:
		var cx: float = -4.5 + float(k % 3) * 4.5
		var cz: float = -3.2 if k < 3 else 3.2
		Zones.tbox(root, tp2 + Vector3(cx, 3.2, cz), Vector3(1.1, 5.2, 1.1), "rock", Color(0.95, 0.93, 0.9), 2.0)
	Zones.tbox(root, tp2 + Vector3(0, 6.2, 0), Vector3(13, 0.9, 9.5), "rock", Color(0.92, 0.9, 0.86), 2.0)
	Zones.deco_box(root, tp2 + Vector3(0, 7.3, 0), Vector3(11, 1.2, 7), Color(0.78, 0.4, 0.28), Vector3(0, 0, 0))
	# estatua con tridente
	Zones.box(root, tp2 + Vector3(0, 1.4, 0), Vector3(1.8, 1.6, 1.8), Color(0.82, 0.8, 0.76))
	Zones.deco_box(root, tp2 + Vector3(0, 3.0, 0), Vector3(0.9, 2.0, 0.6), Color(0.35, 0.55, 0.75))
	Zones.deco_box(root, tp2 + Vector3(0, 4.4, 0), Vector3(0.55, 0.55, 0.55), Color(0.82, 0.7, 0.55))
	Zones.deco_box(root, tp2 + Vector3(1.0, 3.6, 0), Vector3(0.1, 3.6, 0.1), Color(0.85, 0.7, 0.25), Vector3.ZERO, 0.3)
	for sx2 in [-0.35, 0.0, 0.35]:
		Zones.deco_box(root, tp2 + Vector3(1.0 + sx2, 5.7, 0), Vector3(0.06, 0.7, 0.06), Color(0.85, 0.7, 0.25), Vector3.ZERO, 0.3)
	Fx.brazier(root, tp2 + Vector3(-5.5, 0.8, 5.0), Color(0.4, 0.7, 1.0), true, 1.4)
	Fx.brazier(root, tp2 + Vector3(5.5, 0.8, 5.0), Color(0.4, 0.7, 1.0), false, 1.4)
	Zones.interact(root, tp2 + Vector3(0, 0, 6.8), "talk", "templete", "EXAMINAR", "")
	# ---------- Astillero con el barco partido de Nauplio ----------
	var dock := Vector3(-30, 0, -17)
	Beachfx.wreck(root, dock, 60.0, 10.0, rng)
	for k in 6:
		var sx3: float = -4.0 + float(k) * 1.6
		Zones.deco_box(root, dock + Vector3(sx3 - 2.0, 2.0, 3.2), Vector3(0.3, 4.0, 0.3), Color(0.4, 0.28, 0.16), Vector3(0, 0, (float(k) - 2.5) * 4.0))
		Zones.deco_box(root, dock + Vector3(sx3 - 2.0, 2.6, -3.2), Vector3(0.3, 4.2, 0.3), Color(0.4, 0.28, 0.16), Vector3(0, 0, (float(k) - 2.5) * -4.0))
	Zones.deco_box(root, dock + Vector3(-1.0, 4.2, 3.2), Vector3(9.0, 0.25, 0.25), Color(0.45, 0.32, 0.2))
	Zones.deco_box(root, dock + Vector3(-1.0, 4.4, -3.2), Vector3(9.0, 0.25, 0.25), Color(0.45, 0.32, 0.2))
	for k in 6:
		Zones.deco_box(root, dock + Vector3(rng.randf_range(-5.0, 4.0), 0.1 + float(k % 3) * 0.12, rng.randf_range(-5.0, 5.0)), Vector3(rng.randf_range(1.2, 2.6), 0.1, 0.3), Color(0.5, 0.36, 0.22), Vector3(0, rng.randf() * 180.0, 0))
	# ---------- Redes, pescado, ánforas y cuerdas ----------
	for k in 4:
		var rx: float = -4.0 + float(k) * 8.0
		var rp := Vector3(rx - 6.0, 0, -18.0)
		if absf(rp.x) < 6.0 or rp.x < -24.0:
			continue
		Zones.deco_box(root, rp + Vector3(-1.5, 1.2, 0), Vector3(0.2, 2.4, 0.2), Color(0.4, 0.28, 0.16))
		Zones.deco_box(root, rp + Vector3(1.5, 1.2, 0), Vector3(0.2, 2.4, 0.2), Color(0.4, 0.28, 0.16))
		Zones.deco_box(root, rp + Vector3(0, 2.0, 0), Vector3(3.2, 1.6, 0.05), Color(0.75, 0.7, 0.55))
		for j in 5:
			Zones.deco_box(root, rp + Vector3(-1.2 + float(j) * 0.6, 1.0, 0.05), Vector3(0.28, 0.1, 0.08), Color(0.8, 0.85, 0.9))
	for k in 12:
		var ax: float = rng.randf_range(-30.0, 30.0)
		var az: float = rng.randf_range(-20.0, 24.0)
		if Vector2(ax, az).length() < 12.0 or Village._near_road(ax, az, 3.0):
			continue
		Nature.add("blob", Vector3(ax, 0.4, az), Vector3(0.5, 0.8, 0.5), Vector3.ZERO, Color(0.7, 0.4, 0.25))
		Nature.add("cyl", Vector3(ax, 0.9, az), Vector3(0.18, 0.3, 0.18), Vector3.ZERO, Color(0.6, 0.35, 0.22))
	# ---------- Vegetacion, rocas y fondo ----------
	var placed: int = 0
	var tries: int = 0
	while placed < 90 and tries < 1000:
		tries += 1
		var tx: float = rng.randf_range(-60.0, 60.0)
		var tz: float = rng.randf_range(-16.0, 106.0)
		if Vector2(tx, tz).length() < 16.0 or Village._near_road(tx, tz, 4.0):
			continue
		var skip: bool = false
		for sp4 in spots:
			var sv: Vector3 = sp4[0]
			if Vector2(tx - sv.x, tz - sv.z).length() < 8.0:
				skip = true
		if Vector2(tx - inn.x, tz - inn.z).length() < 9.0 or Vector2(tx - tp2.x, tz - tp2.z).length() < 12.0 or Vector2(tx - fp.x, tz - fp.z).length() < 8.0 or Vector2(tx - dock.x, tz - dock.z).length() < 10.0:
			skip = true
		if skip:
			continue
		var q: float = rng.randf()
		if q < 0.55:
			Nature.lush_tree(root, Vector3(tx, 0, tz), rng, true, 0.9)
		elif q < 0.8:
			Nature.bush(Vector3(tx, 0, tz), rng, 1.0)
		else:
			Nature.flowers(Vector3(tx, 0, tz), rng)
		placed += 1
	for k in 30:
		var gx: float = rng.randf_range(-60.0, 60.0)
		var gz: float = rng.randf_range(-16.0, 106.0)
		if not Village._near_road(gx, gz, 3.0):
			Nature.tuft(Vector3(gx, 0, gz), rng, 1.2)
	Nature.mountain(root, Vector3(-130, -2, 40), 44.0, 46.0, rng, 0.35, false)
	Nature.mountain(root, Vector3(130, -2, 30), 44.0, 50.0, rng, 0.35, false)
	Nature.mountain(root, Vector3(0, -2, 190), 50.0, 40.0, rng, 0.35, false)
	# Horizonte en tierra: suelo lejano (sin tapar el mar) y arboleda tras los muros
	var fgc := Color(0.34, 0.54, 0.28)
	Zones.deco_box(root, Vector3(0, -0.62, 300), Vector3(900, 1, 380), fgc)
	Zones.deco_box(root, Vector3(-290, -0.62, 43), Vector3(450, 1, 134), fgc)
	Zones.deco_box(root, Vector3(290, -0.62, 43), Vector3(450, 1, 134), fgc)
	for k3 in 60:
		var fx: float = rng.randf_range(68.0, 150.0) * (1.0 if k3 % 2 == 0 else -1.0)
		Nature.lush_tree(root, Vector3(fx, 0, rng.randf_range(-15.0, 190.0)), rng, false, rng.randf_range(1.0, 1.5))
	for k4 in 24:
		Nature.lush_tree(root, Vector3(rng.randf_range(-140.0, 140.0), 0, rng.randf_range(118.0, 170.0)), rng, false, rng.randf_range(1.0, 1.5))
	Nature.sea_stack(root, Vector3(-50, 0, -60), 4.0, 11.0, rng)
	Nature.sea_stack(root, Vector3(54, 0, -48), 3.5, 9.0, rng)
	Nature.sea_stack(root, Vector3(34, 0, -90), 5.0, 14.0, rng)
	Nature.clouds(rng, 10)
	for k in 6:
		Beachfx.gull(root, Vector3(rng.randf_range(-25.0, 25.0), 12.0, rng.randf_range(-45.0, -10.0)), rng.randf_range(8.0, 16.0), rng.randf_range(0.4, 0.8), rng)
	for k in 5:
		Beachfx.crab(root, Vector3(rng.randf_range(-40.0, 40.0), 0.05, SHORE_Z + rng.randf_range(1.5, 6.0)), rng)
	# Animales de aldea
	for k in 3:
		var dg: Node3D = Animals.dog(rng)
		dg.position = Vector3(rng.randf_range(-12.0, 12.0), 0, rng.randf_range(2.0, 14.0))
		root.add_child(dg)
		Animals.wander(dg, dg.position, 6.0, 1.4, rng)
	for k in 4:
		var ch: Node3D = Animals.chicken(rng)
		ch.position = Vector3(-22.0 + rng.randf_range(-3.0, 3.0), 0, 18.0 + rng.randf_range(-3.0, 3.0))
		root.add_child(ch)
		Animals.wander(ch, ch.position, 3.0, 1.0, rng)
	# ---------- Aldeanos ----------
	Village._npc(root, "Nauplio", Color(0.35, 0.5, 0.65), Vector3(2.2, 0.08, -27.0), "nauplio", -90.0)
	Village._npc(root, "Pescadora", Color(0.75, 0.55, 0.3), Vector3(-9.0, 0, -15.0), "pescadora", 180.0)
	Village._npc(root, "Mercader", Color(0.6, 0.3, 0.5), Vector3(13.0, 0, 6.5), "mercader_p", 200.0)
	Village._npc(root, "Niña", Color(0.9, 0.7, 0.8), Vector3(5.0, 0, 3.0), "nina_p", 160.0)
	Village._npc(root, "Posadero", Color(0.55, 0.45, 0.3), inn + Vector3(0, 0, 6.2), "posadero", 180.0)
	Village._npc(root, "Marinero", Color(0.3, 0.4, 0.55), Vector3(6.0, 0.08, -48.0), "marinero_p", 90.0)
	# Cofre en un recodo de rocas junto al acantilado oeste
	Zones.chest(root, Vector3(-54, 0, 36), "puerto_c1", 90.0)
	for k in 8:
		if k == 4 or k == 5:
			continue
		var a3: float = float(k) * TAU / 8.0
		var rs3: float = rng.randf_range(1.6, 2.4)
		Nature.add("rock", Vector3(-54 + cos(a3) * 4.2, rs3 * 0.5, 36 + sin(a3) * 4.2), Vector3(rs3, rs3 * 1.1, rs3), Vector3(0, rng.randf() * 180.0, 0), Color(0.5, 0.45, 0.4))
		Nature.collider(root, Vector3(-54 + cos(a3) * 4.2, 0, 36 + sin(a3) * 4.2), rs3 * 0.85, 2.5)
	if State_flag_quest():
		Zones.portal(root, Vector3(-57.0, 0, 70.0), "brea", "Sendero a las Marismas de Brea", Color(0.9, 0.5, 0.2))
		Zones.portal(root, Vector3(57.0, 0, 92.0), "lino", "Camino a los Campos de Lino", Color(0.5, 0.6, 1.0))
		Zones.portal(root, Vector3(57.0, 0, 66.0), "cedro", "Sendero del Monte de los Cedros", Color(0.6, 0.9, 0.5))
		# Columnas de luz para localizar cada sendero desde lejos + cartel de caminos junto a la llegada
		for bp in [[Vector3(-57.0, 0, 70.0), Color(0.9, 0.5, 0.2)], [Vector3(57.0, 0, 92.0), Color(0.5, 0.6, 1.0)], [Vector3(57.0, 0, 66.0), Color(0.6, 0.9, 0.5)]]:
			Zones.deco_box(root, (bp[0] as Vector3) + Vector3(0, 14.0, 0), Vector3(0.6, 28.0, 0.6), bp[1], Vector3.ZERO, 1.6)
		Zones.deco_box(root, Vector3(4.0, 1.0, 94.0), Vector3(0.3, 2.0, 0.3), Color(0.4, 0.28, 0.16))
		Zones.deco_box(root, Vector3(4.0, 1.9, 94.0), Vector3(1.8, 0.8, 0.12), Color(0.55, 0.4, 0.24))
		Zones.interact(root, Vector3(4.0, 0, 92.6), "talk", "tablilla_caminos", "LEER", "")
	Zones.portal(root, Vector3(0, 0, 104.0), "village", "Volver a Melisia", Color(0.3, 0.8, 0.5))
	for lp in [Vector3(0, 6, 4), Vector3(-26, 6, 0), Vector3(26, 6, 0), Vector3(0, 6, -35)]:
		var l1 := OmniLight3D.new()
		l1.light_color = Color(1.0, 0.92, 0.78)
		l1.light_energy = 0.45
		l1.omni_range = 18.0
		l1.position = lp
		root.add_child(l1)
	Nature.flush(root)
	return {"spawn": Vector3(0, 1.1, 100.0)}


static func State_flag_quest() -> bool:
	return Vfx.State_flag("barco_quest")


static func _boat(root: Node3D, pos: Vector3, yaw: float, length: float, width: float, rng: RandomNumberGenerator, bob: bool = true) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees = Vector3(0, yaw, 0)
	root.add_child(g)
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = 11
	var wd := Color(0.5, 0.33, 0.18).lerp(Color(0.6, 0.45, 0.28), rng.randf())
	var dk := Color(0.32, 0.2, 0.12)
	Zones.deco_box(g, Vector3(0, 0.0, 0), Vector3(width * 0.5, 0.35, length * 0.85), dk)
	Zones.deco_box(g, Vector3(0, 0.4, 0), Vector3(width * 0.85, 0.5, length * 0.95), wd)
	Zones.deco_box(g, Vector3(0, 0.85, 0), Vector3(width, 0.45, length), wd.lerp(Color(0.85, 0.65, 0.3), 0.25))
	Zones.deco_box(g, Vector3(0, 0.88, 0), Vector3(width + 0.06, 0.1, length + 0.06), Color(0.25, 0.4, 0.7))
	Zones.deco_box(g, Vector3(0, 1.12, 0), Vector3(width * 0.88, 0.05, length * 0.88), Color(0.72, 0.58, 0.38))
	Zones.deco_box(g, Vector3(0, 0.95, -length * 0.55), Vector3(width * 0.6, 0.7, 1.2), wd, Vector3(-20, 0, 0))
	Zones.deco_box(g, Vector3(0, 1.5, length * 0.44), Vector3(width * 0.9, 0.8, length * 0.14), wd)
	for sx in [-1.0, 1.0]:
		var s: float = sx
		Zones.deco_box(g, Vector3(s * width * 0.5, 0.95, -length * 0.4), Vector3(0.05, 0.28, 0.28), Color(0.95, 0.95, 0.95), Vector3.ZERO, 0.2)
		Zones.deco_box(g, Vector3(s * (width * 0.5 + 0.03), 0.95, -length * 0.4), Vector3(0.04, 0.14, 0.14), Color(0.15, 0.3, 0.7))
		Zones.deco_box(g, Vector3(s * (width * 0.5 + 0.7), 0.6, 0.0), Vector3(0.1, 0.1, length * 0.55), Color(0.55, 0.4, 0.25), Vector3(0, 0, s * 25.0))
	Zones.deco_box(g, Vector3(0, length * 0.38 + 1.0, -length * 0.05), Vector3(0.22, length * 0.76, 0.22), Color(0.4, 0.28, 0.16))
	Zones.deco_box(g, Vector3(0, length * 0.6, -length * 0.05), Vector3(width * 1.3, 0.14, 0.14), Color(0.4, 0.28, 0.16))
	Zones.deco_box(g, Vector3(0, length * 0.37 + 0.8, -length * 0.05 + 0.12), Vector3(width * 1.2, length * 0.45, 0.06), Color(0.95, 0.93, 0.85))
	Zones.deco_box(g, Vector3(0, length * 0.37 + 0.8, -length * 0.05 + 0.15), Vector3(0.3, length * 0.45, 0.04), Color(0.7, 0.2, 0.18))
	if not bob:
		return g
	var tw := g.create_tween().set_loops()
	tw.tween_property(g, "position:y", pos.y + 0.12, 2.0 + rng.randf()).set_trans(Tween.TRANS_SINE)
	tw.tween_property(g, "position:y", pos.y - 0.08, 2.0 + rng.randf()).set_trans(Tween.TRANS_SINE)
	return g
