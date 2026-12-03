extends RefCounted

# Campos de Lino: laberinto de lino alto. Hay que hallar los tres husos perdidos
# en los callejones sin salida (con chorros de fuego en el camino) para abrir la verja
# del telar, donde espera la Tejedora.

const Zones = preload("res://zones.gd")
const Nature = preload("res://nature.gd")
const Fx = preload("res://cavefx.gd")
const Village = preload("res://village.gd")
const Brea = preload("res://brea.gd")
const Vfx = preload("res://vfx.gd")

const N := 13
const C := 5.0
const H := 3.0
const MID := 6
const SPINDLES := ["a", "b", "c"]


static func cell_pos(x: int, z: int) -> Vector3:
	return Vector3(float(x - MID) * C, 0, float(z - MID) * C)


static func _in_block(x: int, z: int) -> bool:
	return x >= MID - 1 and x <= MID + 1 and z >= MID - 1 and z <= MID + 1


static func build(root: Node3D) -> Dictionary:
	var env: Environment = Zones.environment(root, Color(0.62, 0.8, 0.95), Color(0.85, 0.85, 0.8), 0.9, 1.0, Color(1.0, 0.94, 0.8))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.55, 0.9)
	sky_mat.sky_horizon_color = Color(0.95, 0.93, 0.85)
	sky_mat.ground_horizon_color = Color(0.85, 0.85, 0.7)
	sky_mat.ground_bottom_color = Color(0.5, 0.55, 0.4)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.9, 0.92, 0.85)
	env.fog_density = 0.004
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	# ---------- Generar el laberinto (DFS) ----------
	var oh: Array = []  # paso entre (x,z) y (x,z+1)
	var ov: Array = []  # paso entre (x,z) y (x+1,z)
	for x in N:
		var ch: Array = []
		var cv: Array = []
		for z in N:
			ch.append(false)
			cv.append(false)
		oh.append(ch)
		ov.append(cv)
	var seen: Array = []
	for x in N:
		var col: Array = []
		for z in N:
			col.append(_in_block(x, z))
		seen.append(col)
	var stack: Array = [Vector2i(MID, N - 1)]
	seen[MID][N - 1] = true
	while not stack.is_empty():
		var cur: Vector2i = stack[stack.size() - 1]
		var nb: Array = []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = cur + d
			if q.x >= 0 and q.x < N and q.y >= 0 and q.y < N and not seen[q.x][q.y]:
				nb.append(q)
		if nb.is_empty():
			stack.pop_back()
			continue
		var nx: Vector2i = nb[rng.randi() % nb.size()]
		if nx.x != cur.x:
			ov[mini(nx.x, cur.x)][cur.y] = true
		else:
			oh[cur.x][mini(nx.y, cur.y)] = true
		seen[nx.x][nx.y] = true
		stack.append(nx)
	# Ciudadela: interior abierto, borde cerrado salvo la puerta (norte)
	for x in range(MID - 1, MID + 1):
		for z in range(MID - 1, MID + 2):
			ov[x][z] = true
	for x in range(MID - 1, MID + 2):
		for z in range(MID - 1, MID + 1):
			oh[x][z] = true
	# Dead-ends, distancias desde la entrada
	var dist: Dictionary = {}
	var par: Dictionary = {}
	var q2: Array = [Vector2i(MID, N - 1)]
	dist[Vector2i(MID, N - 1)] = 0
	while not q2.is_empty():
		var c: Vector2i = q2.pop_front()
		for d2 in _links(oh, ov, c):
			var nn: Vector2i = c + d2
			if not dist.has(nn) and not _in_block(nn.x, nn.y):
				dist[nn] = int(dist[c]) + 1
				par[nn] = c
				q2.append(nn)
	var dead: Array = []
	for k in dist.keys():
		var kv: Vector2i = k
		if _links(oh, ov, kv).size() == 1 and kv != Vector2i(MID, N - 1):
			dead.append(kv)
	dead.sort_custom(func(a, b): return int(dist[a]) > int(dist[b]))
	var picks: Array = []
	for dcell in dead:
		var ok: bool = true
		for pk in picks:
			if absi(dcell.x - pk.x) + absi(dcell.y - pk.y) < 8:
				ok = false
		if ok:
			picks.append(dcell)
		if picks.size() >= 4:
			break
	while picks.size() < 4 and dead.size() > picks.size():
		picks.append(dead[picks.size()])
	# ---------- Suelo, borde y campos ----------
	var half: float = float(N) * C * 0.5
	Zones.tbox(root, Vector3(0, -0.5, 5), Vector3(150, 1, 150), "grass", Color(0.6, 0.78, 0.45), 5.0)
	Zones.wall(root, Vector3(0, 3, -75.5), Vector3(150, 8, 1))
	Zones.wall(root, Vector3(0, 3, 80.5), Vector3(150, 8, 1))
	Zones.wall(root, Vector3(-75.5, 3, 5), Vector3(1, 8, 150))
	Zones.wall(root, Vector3(75.5, 3, 5), Vector3(1, 8, 150))
	for k in 260:
		var fx: float = rng.randf_range(-72.0, 72.0)
		var fz: float = rng.randf_range(-72.0, 78.0)
		if absf(fx) < half + 2.0 and fz > -half - 2.0 and fz < half + 2.0:
			continue
		Nature.add("blob", Vector3(fx, 0.5, fz), Vector3(0.18, 1.0, 0.18), Vector3.ZERO, Color(0.45, 0.62, 0.3))
		Nature.add("blob", Vector3(fx, 1.05, fz), Vector3(0.22, 0.22, 0.22), Vector3.ZERO, Color(0.35, 0.5, 0.95))
	# ---------- Muros de lino ----------
	for x in N:
		for z in range(-1, N):
			var closed: bool = true
			if z >= 0 and z < N - 1:
				closed = not oh[x][z]
			if z == N - 1 and x == MID:
				closed = false
			if z == -1:
				closed = true
			if closed and not (x == MID and z == MID - 2):
				_hedge(root, cell_pos(x, z) + Vector3(0, 0, C * 0.5), true, rng)
	for z in N:
		for x in range(-1, N):
			var closed2: bool = true
			if x >= 0 and x < N - 1:
				closed2 = not ov[x][z]
			if closed2:
				_hedge(root, cell_pos(x, z) + Vector3(C * 0.5, 0, 0), false, rng)
	# Verja del telar (se abre con los tres husos)
	var have: int = 0
	for s in SPINDLES:
		if Vfx.State_flag("huso_" + s):
			have += 1
	var gate_pos: Vector3 = cell_pos(MID, MID - 2) + Vector3(0, 0, C * 0.5)
	if have < 3:
		var gate := StaticBody3D.new()
		gate.name = "LinoGate"
		gate.position = gate_pos
		var gcs := CollisionShape3D.new()
		gcs.name = "Col"
		var gbs := BoxShape3D.new()
		gbs.size = Vector3(C, 3.5, 0.9)
		gcs.shape = gbs
		gate.add_child(gcs)
		Zones.deco_box(gate, Vector3(0, 1.7, 0), Vector3(C, 3.4, 0.5), Color(0.5, 0.36, 0.22))
		for k in 5:
			Zones.deco_box(gate, Vector3(-2.0 + float(k), 1.7, 0.3), Vector3(0.14, 3.2, 0.14), Color(0.3, 0.22, 0.14))
		for k in 3:
			var hole := Zones.deco_box(gate, Vector3(-1.5 + float(k) * 1.5, 2.4, 0.28), Vector3(0.45, 0.45, 0.1), Color(0.95, 0.8, 0.3), Vector3.ZERO, 0.0)
			hole.name = "Slot" + str(k)
			if k < have:
				hole.material_override = Zones.mat(Color(1.0, 0.85, 0.3), 2.0)
		root.add_child(gate)
	# ---------- Ciudadela: telar y Tejedora ----------
	Zones.tbox(root, Vector3(0, 0.0, 0), Vector3(14, 0.1, 14), "dirt", Color(0.8, 0.72, 0.55), 2.0)
	Village.house(root, Vector3(0, 0, -4.2), 7.0, 5.0, 3.8, Color(0.95, 0.92, 0.82), Color(0.75, 0.45, 0.3), Color(0.25, 0.4, 0.7), rng, 3)
	_loom(root, Vector3(-4.6, 0, 2.2))
	Village._npc(root, "Tejedora", Color(0.55, 0.4, 0.62), Vector3(0.0, 0, 2.5), "tejedora", 0.0)
	Fx.brazier(root, Vector3(-5.5, 0, 5.5), Color(1.0, 0.8, 0.4), true, 1.0)
	Fx.brazier(root, Vector3(5.5, 0, 5.5), Color(1.0, 0.8, 0.4), false, 1.0)
	# ---------- Husos y cofre ----------
	for i in 3:
		var sid: String = SPINDLES[i]
		if Vfx.State_flag("huso_" + sid):
			continue
		var cp: Vector2i = picks[i]
		var sp: Vector3 = cell_pos(cp.x, cp.y)
		_spindle(root, sp, sid)
		Zones.interact(root, sp + Vector3(0, 0, 0), "talk", "huso_" + sid, "RECOGER", "")
	if picks.size() > 3:
		var cc: Vector2i = picks[3]
		Zones.chest(root, cell_pos(cc.x, cc.y), "lino_c1", 0.0)
	# ---------- Fuego en el camino principal ----------
	var pth: Array = []
	var cur2: Vector2i = Vector2i(MID, MID - 2)
	while par.has(cur2):
		pth.append(cur2)
		cur2 = par[cur2]
	var fcount: int = 0
	for i in range(3, pth.size() - 2, 6):
		var fc: Vector2i = pth[i]
		var lk: Array = _links(oh, ov, fc)
		if lk.size() != 2:
			continue
		var along_z: bool = absi((lk[0] as Vector2i).y) == 1 and absi((lk[1] as Vector2i).y) == 1
		var off: Vector3 = Vector3(1.1, 0, 0) if along_z else Vector3(0, 0, 1.1)
		var ph: float = float(fcount) * 1.1
		Brea._flame(root, cell_pos(fc.x, fc.y) + off, ph)
		Brea._flame(root, cell_pos(fc.x, fc.y) - off, ph)
		fcount += 1
	# ---------- Entrada, cartel y molinos ----------
	Zones.portal(root, Vector3(0, 0, half + 12.0), "puerto", "Volver al puerto", Color(0.35, 0.7, 1.0))
	Zones.interact(root, Vector3(4.0, 0, half + 6.0), "talk", "lino_cartel", "LEER", "")
	Zones.deco_box(root, Vector3(4.0, 1.0, half + 6.0), Vector3(0.2, 2.0, 0.2), Color(0.4, 0.28, 0.16))
	Zones.deco_box(root, Vector3(4.0, 1.9, half + 6.05), Vector3(1.8, 0.9, 0.12), Color(0.8, 0.65, 0.4))
	for mp in [Vector3(-50, 0, -50), Vector3(50, 0, -50), Vector3(-52, 0, 38), Vector3(52, 0, 38)]:
		_mill(root, mp, rng)
	for k in 12:
		var a: float = float(k) * TAU / 12.0
		if k % 3 == 0:
			continue
		Nature.lush_tree(root, Vector3(cos(a) * 68.0, 0, sin(a) * 68.0 + 5.0), rng, false, 1.0)
	for tp in [Vector3(-3, 0, half + 5.0), Vector3(3, 0, half + 5.0)]:
		Vfx.torch_post(root, tp)
	Nature.mountain(root, Vector3(-150, -2, 0), 50.0, 40.0, rng, 0.4, false)
	Nature.mountain(root, Vector3(150, -2, 10), 50.0, 46.0, rng, 0.4, false)
	Nature.mountain(root, Vector3(0, -2, -170), 60.0, 40.0, rng, 0.4, false)
	Nature.clouds(rng, 10)
	Nature.flush(root)
	return {"spawn": Vector3(0, 1.1, half + 9.0)}


static func _links(oh: Array, ov: Array, c: Vector2i) -> Array:
	var out: Array = []
	if c.y < N - 1 and oh[c.x][c.y]:
		out.append(Vector2i(0, 1))
	if c.y > 0 and oh[c.x][c.y - 1]:
		out.append(Vector2i(0, -1))
	if c.x < N - 1 and ov[c.x][c.y]:
		out.append(Vector2i(1, 0))
	if c.x > 0 and ov[c.x - 1][c.y]:
		out.append(Vector2i(-1, 0))
	return out


static func _hedge(root: Node3D, p: Vector3, along_x: bool, rng: RandomNumberGenerator) -> void:
	var len: float = C + 0.9
	var sz := Vector3(len, H, 0.9) if along_x else Vector3(0.9, H, len)
	Zones.wall(root, p + Vector3(0, H * 0.5, 0), sz)
	var g: Color = Color(0.16, 0.38, 0.14).lerp(Color(0.45, 0.5, 0.2), rng.randf() * 0.6)
	var core := Vector3(len - 0.3, H * 0.8, 0.6) if along_x else Vector3(0.6, H * 0.8, len - 0.3)
	Nature.add("cube", p + Vector3(0, H * 0.4, 0), core, Vector3.ZERO, g.darkened(0.25))
	var nb: int = int(len / 1.1)
	for j in nb:
		var u: float = (float(j) + 0.5) / float(nb) - 0.5
		var bo := Vector3(u * len, 0, 0) if along_x else Vector3(0, 0, u * len)
		var bs: float = rng.randf_range(0.95, 1.3)
		Nature.add("blob", p + bo + Vector3(rng.randf_range(-0.12, 0.12), H * 0.5, rng.randf_range(-0.12, 0.12)), Vector3(bs, H * rng.randf_range(0.8, 1.0), bs), Vector3(0, rng.randf() * 360.0, 0), g.lerp(Color(0.3, 0.55, 0.2), rng.randf() * 0.5))
	for k in 3:
		var t: float = (float(k) - 1.0) * (len * 0.3)
		var off := Vector3(t, 0, 0) if along_x else Vector3(0, 0, t)
		Nature.add("blob", p + off + Vector3(0, H + 0.05, 0), Vector3(0.32, 0.25, 0.32), Vector3.ZERO, Color(0.35, 0.5, 0.95))


static func _spindle(root: Node3D, p: Vector3, sid: String) -> void:
	var g := Node3D.new()
	g.name = "Spindle_" + sid
	g.position = p
	root.add_child(g)
	Zones.cylinder(g, Vector3(0, 0.25, 0), 0.7, 0.5, Color(0.5, 0.46, 0.42))
	var sp := Zones.deco_box(g, Vector3(0, 1.4, 0), Vector3(0.14, 1.6, 0.14), Color(0.95, 0.8, 0.3), Vector3(0, 0, 10), 1.6)
	Zones.deco_box(g, Vector3(0, 1.0, 0), Vector3(0.6, 0.28, 0.6), Color(0.9, 0.7, 0.25), Vector3(0, 45, 0), 1.2)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.4)
	l.light_energy = 0.9
	l.omni_range = 7.0
	l.position = Vector3(0, 1.8, 0)
	g.add_child(l)
	var tw := g.create_tween().set_loops()
	tw.tween_property(sp, "rotation_degrees:y", 360.0, 3.0).from(0.0)


static func _loom(root: Node3D, p: Vector3) -> void:
	for sx in [-1.2, 1.2]:
		Zones.box(root, p + Vector3(sx, 1.2, 0), Vector3(0.25, 2.4, 0.25), Color(0.45, 0.32, 0.2))
	Zones.box(root, p + Vector3(0, 2.4, 0), Vector3(2.8, 0.25, 0.25), Color(0.45, 0.32, 0.2))
	Zones.box(root, p + Vector3(0, 0.3, 0), Vector3(2.8, 0.25, 0.25), Color(0.45, 0.32, 0.2))
	for k in 12:
		Zones.deco_box(root, p + Vector3(-1.1 + float(k) * 0.2, 1.35, 0), Vector3(0.03, 1.9, 0.03), Color(0.9, 0.9, 0.82))
	Zones.deco_box(root, p + Vector3(0, 1.0, 0.05), Vector3(2.3, 1.0, 0.04), Color(0.35, 0.5, 0.9))


static func _mill(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	Zones.tbox(root, p + Vector3(0, 4.0, 0), Vector3(5.0, 8.0, 5.0), "plaster", Color(0.95, 0.93, 0.85), 2.0)
	Zones.deco_box(root, p + Vector3(0, 8.6, 0), Vector3(6.0, 1.4, 6.0), Color(0.72, 0.4, 0.28))
	var hub := Node3D.new()
	hub.position = p + Vector3(0, 7.0, 3.2)
	root.add_child(hub)
	for k in 4:
		var blade := Node3D.new()
		blade.rotation_degrees = Vector3(0, 0, float(k) * 90.0)
		hub.add_child(blade)
		Zones.deco_box(blade, Vector3(0, 3.2, 0), Vector3(0.3, 6.4, 0.2), Color(0.4, 0.28, 0.16))
		Zones.deco_box(blade, Vector3(0.8, 3.6, 0.0), Vector3(1.4, 4.6, 0.06), Color(0.95, 0.93, 0.85))
	var tw := hub.create_tween().set_loops()
	tw.tween_property(hub, "rotation_degrees:z", 360.0, 12.0 + rng.randf() * 4.0).from(0.0)
