extends RefCounted

# La cueva del monte: nivel largo hecho con una cuadricula de celdas de 4 m.
# Salas: entrada, pasillo de pinchos, gruta de las arpias, sala de cristales,
# abismo de lava con plataformas y la guarida de Aelo.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Tex = preload("res://textures.gd")
const Forest = preload("res://forest.gd")
const State = preload("res://state.gd")
const Fx = preload("res://cavefx.gd")

const COLS := 36
const ROWS := 80
const CELL := 4.0
const WALL_H := 14.0
const SEQ := ["gold", "blue", "red"]
const CCOL := {"gold": Color(1.0, 0.8, 0.2), "blue": Color(0.3, 0.6, 1.0), "red": Color(1.0, 0.25, 0.25)}

static var grid: PackedByteArray = PackedByteArray()
static var torch_n: int = 0


static func wx(c: float) -> float:
	return (c - 18.0) * CELL


static func wz(r: float) -> float:
	return (r - 79.0) * CELL


static func cell(c: int, r: int) -> int:
	if c < 0 or r < 0 or c >= COLS or r >= ROWS:
		return 0
	return grid[r * COLS + c]


static func setc(c: int, r: int, v: int) -> void:
	if c < 1 or r < 1 or c >= COLS - 1 or r >= ROWS - 1:
		return
	grid[r * COLS + c] = v


static func _rect(c0: int, r0: int, c1: int, r1: int, v: int) -> void:
	for r in range(r0, r1 + 1):
		for c in range(c0, c1 + 1):
			setc(c, r, v)


static func _circle(cc: float, cr: float, rad: float, v: int) -> void:
	for r in ROWS:
		for c in COLS:
			if Vector2(float(c) - cc, float(r) - cr).length() <= rad:
				setc(c, r, v)


static func _is_open(v: int) -> bool:
	return v != 0


static func layout() -> void:
	grid = PackedByteArray()
	grid.resize(COLS * ROWS)
	grid.fill(0)
	# 1. Entrada
	_rect(13, 72, 22, 79, 1)
	# 2. Pasillo de pinchos
	_rect(17, 62, 19, 71, 1)
	# 3. Gruta de las arpias, con dos nichos
	_rect(9, 51, 27, 61, 1)
	_rect(4, 55, 8, 58, 1)
	_rect(28, 55, 32, 58, 1)
	for p in [Vector2i(13, 54), Vector2i(13, 58), Vector2i(23, 54), Vector2i(23, 58), Vector2i(18, 56), Vector2i(10, 52), Vector2i(26, 60)]:
		setc(p.x, p.y, 0)
	# 4. Pasillo y sala de cristales
	_rect(17, 48, 19, 50, 1)
	_rect(11, 37, 25, 47, 1)
	for p in [Vector2i(14, 40), Vector2i(22, 40), Vector2i(14, 46), Vector2i(22, 46)]:
		setc(p.x, p.y, 0)
	_rect(17, 30, 19, 36, 1)
	# 5. Abismo: borde de entrada, foso, plataformas y borde de salida
	_rect(10, 29, 26, 31, 1)
	_rect(10, 19, 26, 28, 2)
	_rect(10, 23, 16, 24, 3)
	_rect(10, 17, 26, 18, 1)
	# 6. Pasillo y guarida
	_rect(17, 14, 19, 16, 1)
	_circle(18.0, 8.0, 6.6, 1)


static func _near_open(c: int, r: int) -> bool:
	for dr in range(-1, 2):
		for dc in range(-1, 2):
			if _is_open(cell(c + dc, r + dr)):
				return true
	return false


static func _rockmat(tint: Color, tile: float) -> StandardMaterial3D:
	return Tex.mat("rock", tint, tile)


static func _slab(root: Node3D, c0: int, c1: int, r: int, y_top: float, thick: float, tint: Color) -> void:
	var len: float = float(c1 - c0 + 1) * CELL
	var body := StaticBody3D.new()
	body.position = Vector3((wx(float(c0)) + wx(float(c1))) * 0.5, y_top - thick * 0.5, wz(float(r)))
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(len, thick, CELL)
	mi.mesh = bm
	mi.material_override = _rockmat(tint, 3.0)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = bm.size
	cs.shape = bs
	body.add_child(cs)
	root.add_child(body)


static func _build_terrain(root: Node3D) -> void:
	# Suelo (tramos de hasta 4 celdas)
	for r in ROWS:
		var c: int = 0
		while c < COLS:
			var v: int = cell(c, r)
			if v == 1 or v == 3:
				var c1: int = c
				while c1 + 1 < COLS and c1 + 1 - c < 4 and cell(c1 + 1, r) == v:
					c1 += 1
				var th: float = 6.0 if v == 1 else 8.0
				var tint: Color = Color(0.5, 0.47, 0.46) if v == 1 else Color(0.62, 0.55, 0.5)
				_slab(root, c, c1, r, 0.0, th, tint)
				c = c1 + 1
			else:
				c += 1
	# Paredes: celdas de roca junto a zonas abiertas
	for r in ROWS:
		var c2: int = 0
		while c2 < COLS:
			if cell(c2, r) == 0 and _near_open(c2, r):
				var c3: int = c2
				while c3 + 1 < COLS and c3 + 1 - c2 < 4 and cell(c3 + 1, r) == 0 and _near_open(c3 + 1, r):
					c3 += 1
				var len: float = float(c3 - c2 + 1) * CELL
				var body := StaticBody3D.new()
				body.position = Vector3((wx(float(c2)) + wx(float(c3))) * 0.5, 4.0, wz(float(r)))
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(len, 20.0, CELL)
				mi.mesh = bm
				var shade: float = 0.55 + 0.12 * float((c2 * 3 + r * 5) % 4) / 3.0
				mi.material_override = _rockmat(Color(shade, shade * 0.95, shade * 1.02), 3.0)
				body.add_child(mi)
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = bm.size
				cs.shape = bs
				body.add_child(cs)
				root.add_child(body)
				c2 = c3 + 1
			else:
				c2 += 1
	# Techo oscuro
	var ceil := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(float(COLS) * CELL, 1.0, float(ROWS) * CELL)
	ceil.mesh = cb
	ceil.material_override = Zones.mat(Color(0.1, 0.09, 0.12))
	ceil.position = Vector3(-2.0, WALL_H + 0.5, -158.0)
	root.add_child(ceil)


static func _dress(root: Node3D, rng: RandomNumberGenerator) -> void:
	var dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var lights: int = 0
	for r in ROWS:
		for c in COLS:
			var v: int = cell(c, r)
			if v != 1 and v != 3:
				continue
			var center := Vector3(wx(float(c)), 0.0, wz(float(r)))
			for d in dirs:
				var dv: Vector2i = d
				if cell(c + dv.x, r + dv.y) != 0:
					continue
				var edge: Vector3 = center + Vector3(float(dv.x), 0.0, float(dv.y)) * 1.9
				var tang := Vector3(float(dv.y), 0.0, float(dv.x))
				# rocas pegadas a la pared y estalagmitas
				for k in 2:
					var off: Vector3 = tang * rng.randf_range(-1.8, 1.8)
					var s: float = rng.randf_range(0.7, 1.7)
					Nature.add(Fx.ck("rock", center.z), edge + off + Vector3(0, 0.2, 0) - Vector3(float(dv.x), 0, float(dv.y)) * 0.3, Vector3(s, s * 0.8, s), Vector3(0, rng.randf() * 180.0, 0), Color(0.42, 0.4, 0.42).lerp(Color(0.3, 0.28, 0.32), rng.randf()))
				if rng.randf() < 0.45:
					var h: float = rng.randf_range(0.8, 2.6)
					Nature.add(Fx.ck("cone", center.z), edge + tang * rng.randf_range(-1.5, 1.5) - Vector3(float(dv.x), 0, float(dv.y)) * 0.6 + Vector3(0, h * 0.5, 0), Vector3(rng.randf_range(0.3, 0.6), h, rng.randf_range(0.3, 0.6)), Vector3.ZERO, Color(0.4, 0.37, 0.4))
				# antorchas en la pared
				if (c * 7 + r * 13 + dv.x * 3) % 11 == 0:
					torch(root, edge + Vector3(0, 2.6, 0) - Vector3(float(dv.x), 0, float(dv.y)) * 0.15, Vector2(float(dv.x), float(dv.y)), lights % 3 == 0 and lights < 12)
					lights += 1
			# estalactitas
			if rng.randf() < 0.28:
				var h2: float = rng.randf_range(2.0, 5.5)
				Nature.add(Fx.ck("cone", center.z), center + Vector3(rng.randf_range(-1.7, 1.7), WALL_H - h2 * 0.5, rng.randf_range(-1.7, 1.7)), Vector3(rng.randf_range(0.4, 1.1), h2, rng.randf_range(0.4, 1.1)), Vector3(180, 0, 0), Color(0.22, 0.2, 0.25))
	# cristales brillantes
	for k in 40:
		var cc: int = rng.randi_range(5, 31)
		var rr: int = rng.randi_range(5, 77)
		if cell(cc, rr) != 1:
			continue
		var dir2: Vector2i = dirs[rng.randi() % 4]
		if cell(cc + dir2.x, rr + dir2.y) != 0:
			continue
		var base := Vector3(wx(float(cc)) + float(dir2.x) * 1.7, 0.0, wz(float(rr)) + float(dir2.y) * 1.7)
		var col: Color = [Color(0.4, 0.6, 1.0), Color(0.7, 0.4, 1.0), Color(0.3, 0.95, 0.8)][k % 3]
		for j in 3:
			var hh: float = rng.randf_range(0.5, 1.4)
			var m: MeshInstance3D = Zones.deco_box(root, base + Vector3(rng.randf_range(-0.4, 0.4), hh * 0.5, rng.randf_range(-0.4, 0.4)), Vector3(0.22, hh, 0.22), col, Vector3(rng.randf_range(-15, 15), rng.randf() * 90.0, rng.randf_range(-15, 15)), 1.8)
			m.scale = Vector3.ONE
		if k % 8 == 0:
			var l := OmniLight3D.new()
			l.light_color = col
			l.light_energy = 0.7
			l.omni_range = 6.0
			l.position = base + Vector3(0, 1.0, 0)
			root.add_child(l)


static func torch(root: Node3D, pos: Vector3, dir: Vector2, with_light: bool) -> void:
	var g := Node3D.new()
	g.position = pos
	root.add_child(g)
	Zones.deco_box(g, Vector3(0, 0, 0), Vector3(0.14, 0.9, 0.14), Color(0.3, 0.2, 0.12), Vector3(0, 0, 0))
	Zones.deco_box(g, Vector3(0, 0.5, 0), Vector3(0.34, 0.12, 0.34), Color(0.15, 0.15, 0.17))
	Zones.deco_box(g, Vector3(0, 0.78, 0), Vector3(0.26, 0.4, 0.26), Color(1.0, 0.62, 0.2), Vector3(0, 45, 0), 2.4)
	Zones.deco_box(g, Vector3(0, 1.0, 0), Vector3(0.14, 0.3, 0.14), Color(1.0, 0.9, 0.5), Vector3(0, 20, 0), 3.0)
	if with_light:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.4)
		l.light_energy = 1.0
		l.omni_range = 11.0
		l.position = Vector3(dir.x * 0.8, 0.6, dir.y * 0.8) * -1.0
		g.add_child(l)


static func _stone(root: Node3D, pos: Vector3, size: Vector3, tint: Color) -> void:
	var st := StaticBody3D.new()
	st.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _rockmat(tint, 2.0)
	st.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	st.add_child(cs)
	root.add_child(st)


# Torre de roca con el cristal arriba y una espiral de piedras para trepar
static func _tower(root: Node3D, center: Vector3, top_y: float, a0: float, dir: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(center.x * 7.0 + center.z * 3.0)
	_stone(root, center + Vector3(0, top_y * 0.5 - 0.05, 0), Vector3(5.0, top_y - 0.1, 5.0), Color(0.5, 0.46, 0.48))
	_stone(root, center + Vector3(0, top_y - 0.1, 0), Vector3(5.6, 0.25, 5.6), Color(0.62, 0.55, 0.45))
	var n: int = int(ceil(top_y / 1.4)) - 1
	for i in n:
		var h: float = top_y * float(i + 1) / float(n + 1)
		var a: float = a0 + dir * float(i) * 0.62
		var r: float = 8.2 - float(i) * (3.6 / float(maxi(1, n - 1)))
		var p := Vector3(center.x + cos(a) * r, h * 0.5 - 0.05, center.z + sin(a) * r)
		var tone: float = rng.randf_range(0.42, 0.58)
		_stone(root, p, Vector3(2.5, h - 0.1, 2.5), Color(tone, tone * 0.94, tone))
		_stone(root, p + Vector3(0, h * 0.5 - 0.05, 0), Vector3(2.7, 0.2, 2.7), Color(0.6, 0.53, 0.43))
	# Brillo de la base de la torre
	var gl := OmniLight3D.new()
	gl.light_color = Color(0.7, 0.75, 1.0)
	gl.light_energy = 0.6
	gl.omni_range = 9.0
	gl.position = center + Vector3(0, top_y + 1.0, 0)
	root.add_child(gl)


static func _gem(root: Node3D, id: String, pos: Vector3, lit: bool) -> void:
	var g := Node3D.new()
	g.name = "Crystal_" + id
	g.position = pos
	root.add_child(g)
	Zones.cylinder(g, Vector3(0, 0.3, 0), 0.9, 0.6, Color(0.45, 0.43, 0.42))
	Zones.cylinder(g, Vector3(0, 0.7, 0), 0.65, 0.2, Color(0.35, 0.33, 0.34))
	var gem := Zones.deco_box(g, Vector3(0, 1.8, 0), Vector3(0.7, 1.6, 0.7), CCOL[id], Vector3(0, 45, 0), 0.0)
	gem.name = "Gem"
	var l := OmniLight3D.new()
	l.name = "Glow"
	l.light_color = CCOL[id]
	l.omni_range = 7.0
	l.position = Vector3(0, 2.0, 0)
	g.add_child(l)
	set_crystal(root, id, lit)
	Zones.interact(root, pos, "crystal", id, "TOCAR", "")


static func set_crystal(root: Node3D, id: String, lit: bool) -> void:
	var g: Node = root.get_node_or_null("Crystal_" + id)
	if g == null:
		return
	var gem := g.get_node("Gem") as MeshInstance3D
	gem.material_override = Zones.mat(CCOL[id], 3.0 if lit else 0.15)
	(g.get_node("Glow") as OmniLight3D).light_energy = 2.0 if lit else 0.25


static func _glyphs(root: Node3D) -> void:
	# Tres simbolos en la pared norte de la sala de cristales: el orden de los cristales
	var z: float = wz(37.0) - 1.85
	for side in [-1.0, 1.0]:
		var s: float = side
		deco_box_frame(root, Vector3(s * 12.0, 2.8, z), 14.0)
		for i in 3:
			var x: float = s * (8.0 + float(i) * 4.0)
			var id: String = SEQ[i if s > 0.0 else 2 - i]
			Zones.deco_box(root, Vector3(x, 2.8, z + 0.05), Vector3(2.0, 2.0, 0.12), CCOL[id], Vector3(0, 0, 45), 2.0)


static func deco_box_frame(root: Node3D, pos: Vector3, w: float) -> void:
	Zones.deco_box(root, pos, Vector3(w, 3.4, 0.1), Color(0.14, 0.12, 0.14))


# ---------------------------------------------------------------- trampas

static func _spike_row(root: Node3D, z: float, phase: float) -> void:
	var g := Node3D.new()
	g.name = "Trap_" + str(int(z))
	g.position = Vector3(0, 0, z)
	g.add_to_group("traps")
	g.set_meta("phase", phase)
	root.add_child(g)
	var plate := Zones.deco_box(g, Vector3(0, 0.03, 0), Vector3(12.0, 0.06, 3.4), Color(0.2, 0.18, 0.2))
	plate.name = "Plate"
	var spikes := Node3D.new()
	spikes.name = "Spikes"
	spikes.position = Vector3(0, -1.0, 0)
	g.add_child(spikes)
	for ix in 8:
		for iz in 2:
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = 0.28
			cm.height = 1.3
			cm.radial_segments = 6
			cone.mesh = cm
			cone.material_override = Zones.mat(Color(0.75, 0.75, 0.8))
			cone.position = Vector3(-5.25 + float(ix) * 1.5, 0.65, -0.8 + float(iz) * 1.6)
			spikes.add_child(cone)


# ---------------------------------------------------------------- construccion

static func enemies() -> Array:
	return [
		["k1", Vector3(-24, 0, wz(58.0)), ["arpia", "arpia"]],
		["k2", Vector3(24, 0, wz(58.0)), ["lobo", "lobo"]],
		["k3", Vector3(0, 0, wz(53.0)), ["jabali", "arpia", "lobo"]],
		["k5", Vector3(-20, 0, wz(43.0)), ["lobo", "arpia"]],
		["k6", Vector3(20, 0, wz(43.0)), ["jabali", "jabali"]],
		["k8", Vector3(0, 0, wz(15.0)), ["arpia", "arpia", "lobo"]],
		["boss", Vector3(0, 0, wz(8.0)), ["aelo"]],
	]


static func cradle_pos() -> Vector3:
	return Vector3(0, 0, wz(2.8))


static func build(root: Node3D) -> Dictionary:
	Forest.built = false
	torch_n = 0
	layout()
	var env: Environment = Zones.environment(root, Color(0.02, 0.02, 0.03), Color(0.7, 0.62, 0.8), 1.7, 0.0, Color(0.5, 0.5, 0.6))
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.05, 0.09)
	env.fog_density = 0.012
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	_build_terrain(root)
	Fx.grid = grid
	for ch in root.get_children():
		if ch is DirectionalLight3D:
			(ch as DirectionalLight3D).visible = false
	_dress(root, rng)
	Fx.walls_and_ceiling(root, rng)
	Fx.floor_detail(root, rng)
	# Entrada: pilares, friso y portal de vuelta
	for sx in [-1.0, 1.0]:
		var s: float = sx
		Zones.cylinder(root, Vector3(s * 12.0, 6.0, wz(75.0)), 1.1, 12.0, Color(0.44, 0.41, 0.38))
		Zones.cylinder(root, Vector3(s * 12.0, 0.4, wz(75.0)), 1.6, 0.8, Color(0.36, 0.34, 0.31))
		Zones.cylinder(root, Vector3(s * 12.0, 12.2, wz(75.0)), 1.6, 0.6, Color(0.36, 0.34, 0.31))
	Zones.portal(root, Vector3(0, 0, -1.0), "cap1", "Salir de la cueva", Color(0.9, 0.8, 0.4))
	# Pinchos
	for i in 4:
		_spike_row(root, wz(70.0 - float(i) * 2.0), float(i) * 1.1)
	_spike_row(root, wz(33.5), 0.3)
	_spike_row(root, wz(31.5), 1.7)
	_spike_row(root, wz(15.5), 0.9)
	# Cofres de los nichos
	Zones.chest(root, Vector3(wx(5.5), 0, wz(56.5)), "cave_c1", 90.0)
	Zones.chest(root, Vector3(wx(30.5), 0, wz(56.5)), "cave_c2", -90.0)
	Zones.chest(root, Vector3(wx(10.5), 0, wz(23.5)), "cave_c3", 90.0)
	# Sala de cristales
	var open_door: bool = State_flag("cave_door")
	_tower(root, Vector3(wx(13.0), 0, wz(43.0)), 3.5, PI * 0.5, 1.0)
	_tower(root, Vector3(wx(18.0), 0, wz(39.5)), 7.7, PI * 0.5, 1.0)
	_tower(root, Vector3(wx(23.0), 0, wz(43.0)), 6.3, PI * 0.5, -1.0)
	_gem(root, "red", Vector3(wx(13.0), 3.5, wz(43.0)), open_door)
	_gem(root, "blue", Vector3(wx(18.0), 7.7, wz(39.5)), open_door)
	_gem(root, "gold", Vector3(wx(23.0), 6.3, wz(43.0)), open_door)
	_glyphs(root)
	if State_flag("cap1_done"):
		Zones.portal(root, cradle_pos() + Vector3(0, 0, 5.0), "cap1", "Salir de la cueva", Color(1.0, 0.95, 0.7))
	if State_flag("cuna_done"):
		var Comp = load("res://companion.gd")
		var cpos: Vector3 = cradle_pos()
		var a1: Node3D = Comp.person(Color(0.8, 0.6, 0.65), "Adrastea")
		a1.position = cpos + Vector3(-1.9, 0.0, 1.6)
		a1.rotation.y = atan2(1.9, 1.6)
		root.add_child(a1)
		var a2: Node3D = Comp.person(Color(0.55, 0.7, 0.8), "Ida")
		a2.position = cpos + Vector3(1.4, 0.0, 1.8)
		a2.rotation.y = atan2(-1.4, 1.8)
		root.add_child(a2)
	if not open_door:
		var door := StaticBody3D.new()
		door.name = "CaveDoor"
		door.position = Vector3(0, 5.0, wz(35.0))
		var dm := MeshInstance3D.new()
		var db := BoxMesh.new()
		db.size = Vector3(12.0, 10.0, 2.0)
		dm.mesh = db
		dm.material_override = Tex.mat("rock", Color(0.65, 0.62, 0.7), 2.0)
		door.add_child(dm)
		for i in 3:
			var rm := MeshInstance3D.new()
			var rb := BoxMesh.new()
			rb.size = Vector3(1.6, 1.6, 0.1)
			rm.mesh = rb
			rm.material_override = Zones.mat(CCOL[SEQ[i]], 0.6)
			rm.position = Vector3(-3.5 + float(i) * 3.5, 1.5, 1.06)
			rm.rotation_degrees = Vector3(0, 0, 45)
			door.add_child(rm)
		var dcs := CollisionShape3D.new()
		dcs.name = "Col"
		var dbs := BoxShape3D.new()
		dbs.size = db.size
		dcs.shape = dbs
		door.add_child(dcs)
		root.add_child(door)
	# Piedras pequenas sobre la lava (las impares se desmoronan al pisarlas)
	var sx: Array = [0.0, -3.0, 2.0, -3.0, 3.0, -2.0, 1.0]
	for i in sx.size():
		var st := StaticBody3D.new()
		st.position = Vector3(float(sx[i]), -0.8, wz(79.0) - 0.0)
		st.position.z = -205.9 - 5.4 * float(i)
		var crumble: bool = (i % 2 == 1)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.0, 1.6, 3.0)
		mi.mesh = bm
		mi.material_override = Tex.mat("rock", Color(0.62, 0.36, 0.28) if crumble else Color(0.4, 0.38, 0.4), 1.0)
		st.add_child(mi)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(3.0, 1.6, 3.0)
		cs.shape = bs
		st.add_child(cs)
		var glow := Zones.deco_box(st, Vector3(0, 0.82, 0), Vector3(3.1, 0.04, 3.1), Color(1.0, 0.45, 0.1) if crumble else Color(0.25, 0.23, 0.25), Vector3.ZERO, 0.8 if crumble else 0.0)
		glow.name = "Top"
		if crumble:
			st.add_to_group("crumble")
			st.set_meta("t", 0.0)
			st.set_meta("down", 0.0)
		root.add_child(st)
	# Abismo de lava
	var lava := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(float(26 - 10 + 1) * CELL, 0.2, float(28 - 19 + 1) * CELL)
	lava.mesh = lb
	lava.material_override = Zones.mat(Color(1.0, 0.4, 0.08), 1.6)
	lava.position = Vector3((wx(10.0) + wx(26.0)) * 0.5, -5.8, (wz(19.0) + wz(28.0)) * 0.5)
	root.add_child(lava)
	for k in 3:
		var ll := OmniLight3D.new()
		ll.light_color = Color(1.0, 0.45, 0.15)
		ll.light_energy = 2.0
		ll.omni_range = 18.0
		ll.position = Vector3(-18.0 + float(k) * 18.0, -3.0, wz(23.5))
		root.add_child(ll)
	# Guarida de Aelo
	_lair(root, rng)
	Fx.hall(root, rng)
	Fx.spike_hall(root, rng)
	Fx.gruta(root, rng)
	Fx.crystal_room(root, rng, [Vector3(wx(13.0), 0, wz(43.0)), Vector3(wx(18.0), 0, wz(39.5)), Vector3(wx(23.0), 0, wz(43.0))], wz(35.0))
	Fx.pit(root, rng)
	Fx.lair(root, rng, cradle_pos())
	Fx.flush_glow(root)
	# Luces de las salas
	for lp in [Vector3(0, 7, wz(76.0)), Vector3(0, 7, wz(56.0)), Vector3(0, 7, wz(42.0)), Vector3(0, 7, wz(8.0)), Vector3(0, 7, wz(30.0))]:
		var l1 := OmniLight3D.new()
		l1.light_color = Color(1.0, 0.82, 0.6)
		l1.light_energy = 0.9
		l1.omni_range = 22.0
		l1.position = lp
		root.add_child(l1)
	Nature.flush(root)
	return {"spawn": Vector3(0, 1.1, -8.0)}


static func State_flag(f: String) -> bool:
	return State.flags.has(f)


static func _lair(root: Node3D, rng: RandomNumberGenerator) -> void:
	var cz: float = wz(8.0)
	# Nido de ramas bajo la arpia
	for k in 26:
		var a: float = rng.randf() * TAU
		var rr: float = rng.randf_range(1.0, 3.8)
		Zones.deco_box(root, Vector3(cos(a) * rr, 0.15 + rng.randf() * 0.3, cz + sin(a) * rr), Vector3(rng.randf_range(2.0, 3.6), 0.14, 0.16), Color(0.4, 0.28, 0.16).lerp(Color(0.55, 0.4, 0.22), rng.randf()), Vector3(rng.randf_range(-8, 8), rng.randf() * 180.0, rng.randf_range(-8, 8)))
	# Plumas, huesos y charcos de miel
	for k in 60:
		var a2: float = rng.randf() * TAU
		var r2: float = rng.randf_range(2.0, 22.0)
		var fp := Vector3(cos(a2) * r2, 0.04, cz + sin(a2) * r2)
		if cell(int(round(18.0 + fp.x / CELL)), int(round(79.0 + fp.z / CELL))) != 1:
			continue
		Nature.add("leaf", fp, Vector3(1.4, 1.0, 1.6), Vector3(0, rng.randf() * 360.0, 0), Color(0.18, 0.12, 0.22) if k % 3 else Color(0.5, 0.15, 0.25))
	for k in 5:
		var a3: float = float(k) * TAU / 5.0 + 0.4
		var hp := Vector3(cos(a3) * 10.0, 0.05, cz + sin(a3) * 10.0)
		Zones.deco_box(root, hp, Vector3(3.2, 0.06, 2.4), Color(1.0, 0.7, 0.15), Vector3(0, rng.randf() * 90.0, 0), 1.1)
	# Columnas de cristal alrededor
	for k in 8:
		var a4: float = float(k) * TAU / 8.0 + 0.2
		var pp := Vector3(cos(a4) * 22.5, 0.0, cz + sin(a4) * 22.5)
		if cell(int(round(18.0 + pp.x / CELL)), int(round(79.0 + pp.z / CELL))) != 1:
			continue
		Zones.cylinder(root, pp + Vector3(0, 2.0, 0), 0.9, 4.0, Color(0.42, 0.4, 0.44))
		Zones.deco_box(root, pp + Vector3(0, 4.8, 0), Vector3(0.7, 1.6, 0.7), Color(0.7, 0.4, 1.0), Vector3(0, 45, 12), 2.2)
	# Cuna del pequeno al fondo: madera, miel y mantas
	var cp: Vector3 = cradle_pos()
	Zones.box(root, cp + Vector3(0, 0.35, 0), Vector3(3.0, 0.7, 1.8), Color(0.5, 0.35, 0.2))
	Zones.deco_box(root, cp + Vector3(0, 0.78, 0), Vector3(2.7, 0.18, 1.5), Color(0.95, 0.8, 0.35), Vector3.ZERO, 0.5)
	Zones.deco_box(root, cp + Vector3(0, 0.95, 0.1), Vector3(1.6, 0.25, 1.0), Color(0.9, 0.85, 0.95))
	for sx in [-1.0, 1.0]:
		var s: float = sx
		Zones.deco_box(root, cp + Vector3(s * 1.45, 0.9, 0), Vector3(0.1, 1.3, 1.8), Color(0.45, 0.3, 0.18))
	var cl := OmniLight3D.new()
	cl.light_color = Color(1.0, 0.85, 0.5)
	cl.light_energy = 1.6
	cl.omni_range = 9.0
	cl.position = cp + Vector3(0, 2.2, 1.0)
	root.add_child(cl)
