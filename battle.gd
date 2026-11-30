extends CanvasLayer

signal chosen
signal finished(result: String)

const STAGE_OFFSET := Vector3(500, 0, 0)
const Character = preload("res://character.gd")
const Monster = preload("res://monster.gd")
const State = preload("res://state.gd")
const CAM_POS := Vector3(3.4, 3.4, 9.6)
const CAM_LOOK := Vector3(-0.4, 0.7, -2.0)

class FloatText:
	var text: String = ""
	var pos: Vector2 = Vector2.ZERO
	var t: float = 0.0
	var color: Color = Color(1, 1, 1)

var party: Array = []
var enemies: Array = []
var current = null
var state: String = "intro"
var message: String = ""
var pick_kind: String = ""
var pick_target = null
var pending: String = ""
var pending_skill: String = ""
var pick_skill: String = ""
var chars: Dictionary = {}
var busy: Dictionary = {}
var gold_gain: int = 0
var t_anim: float = 0.0
var target_side: String = "enemy"
var floats: Array = []
var fled: bool = false
static var speed: int = 1
static var auto_mode: bool = false
var speed_open: bool = false
const SPEEDS := [1, 2, 4, 8, 16]
var ui: Control
var menu_labels: Array = ["Atacar", "Habilidad", "Defender", "Huir"]

var stage: Node3D = null
var cam: Camera3D = null
var prev_cam: Camera3D = null
var models: Dictionary = {}
var homes: Dictionary = {}
var body_mats: Dictionary = {}


func setup(p_party: Array, p_enemies: Array, host: Node3D, p_cam: Camera3D) -> void:
	party = p_party
	enemies = p_enemies
	prev_cam = p_cam
	layer = 20
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw_ui)
	add_child(ui)
	Engine.time_scale = float(speed)
	_build_stage(host)
	_run()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if stage != null and is_instance_valid(stage):
		stage.queue_free()
	if prev_cam != null and is_instance_valid(prev_cam) and prev_cam.is_inside_tree():
		prev_cam.make_current()


# ---------- Escenario 3D ----------

func _stage_box(pos: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	mi.material_override = m
	mi.position = pos
	stage.add_child(mi)


func _stage_column(pos: Vector3, height: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 0.6
	cm.height = height
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.88, 0.8)
	mi.material_override = m
	mi.position = pos + Vector3(0, height * 0.5, 0)
	stage.add_child(mi)


func _party_home(i: int) -> Vector3:
	var n: int = party.size()
	return Vector3((i - (n - 1) * 0.5) * 2.6 - 1.6, 0.0, 2.5)


func _enemy_home(i: int) -> Vector3:
	var n: int = enemies.size()
	return Vector3((i - (n - 1) * 0.5) * 3.2 + 0.6, 0.0, -3.8)


func _mesh_node(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, f, track: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	if track:
		body_mats[f].append(m)
	return mi


func _sphere(r: float) -> SphereMesh:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	return sm


func _capsule(r: float, h: float) -> CapsuleMesh:
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	return cm


func _cone(r: float, h: float) -> CylinderMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = r
	cm.height = h
	return cm


func _collect_mats(n: Node, f) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.material_override is StandardMaterial3D:
			var m: StandardMaterial3D = (mi.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
			mi.material_override = m
			body_mats[f].append(m)
	for c in n.get_children():
		_collect_mats(c, f)


func _make_model(f) -> Node3D:
	body_mats[f] = []
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	if f.is_enemy:
		var info: Dictionary = State.enemy_info(f.kind)
		var mdl: Node3D = Monster.build(f.kind, f.color)
		var sc: float = float(info["scale"])
		if f.kind == "aelo":
			sc = 1.6
		root.scale = Vector3(sc, sc, sc)
		if f.kind == "jabali" or f.kind == "lobo":
			mdl.scale = Vector3(1.25, 1.25, 1.25)
		body.add_child(mdl)
		_collect_mats(mdl, f)
		chars[f] = mdl
		root.rotation.y = PI
	else:
		var hm: Node3D = Character.preset(str(f.fname), f.color)
		hm.scale = Vector3(1.25, 1.25, 1.25)
		Character.equip(hm, f.equip)
		body.add_child(hm)
		_collect_mats(hm, f)
		chars[f] = hm
	return root


func _build_stage(host: Node3D) -> void:
	stage = Node3D.new()
	host.add_child(stage)
	stage.position = STAGE_OFFSET
	_stage_box(Vector3(0, -0.5, 0), Vector3(90, 1, 90), Color(0.42, 0.55, 0.3))
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 11.0
	dm.bottom_radius = 11.0
	dm.height = 0.06
	disc.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.6, 0.54, 0.4)
	disc.material_override = dmat
	disc.position = Vector3(0, 0.02, -1.0)
	stage.add_child(disc)
	for i in 7:
		_stage_column(Vector3(-13.0 + i * 4.33, 0, -15.0), 6.0)
	_stage_column(Vector3(-15, 0, -4), 6.0)
	_stage_column(Vector3(15, 0, -4), 6.0)
	for i in party.size():
		var m: Node3D = _make_model(party[i])
		stage.add_child(m)
		m.position = _party_home(i)
		models[party[i]] = m
		homes[party[i]] = m.position
	for i in enemies.size():
		var m2: Node3D = _make_model(enemies[i])
		stage.add_child(m2)
		m2.position = _enemy_home(i)
		models[enemies[i]] = m2
		homes[enemies[i]] = m2.position
	cam = Camera3D.new()
	cam.fov = 55.0
	stage.add_child(cam)
	cam.look_at_from_position(CAM_POS, CAM_LOOK)
	var rot: Vector3 = cam.rotation
	cam.position = CAM_POS + Vector3(0, 2.5, 6.0)
	cam.rotation = rot
	cam.make_current()
	var tw := create_tween()
	tw.tween_property(cam, "position", CAM_POS, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _screen_of(f) -> Vector2:
	if cam == null or not cam.is_inside_tree() or not models.has(f):
		return _v() * 0.5
	var m: Node3D = models[f]
	return cam.unproject_position(m.global_position + Vector3(0, 1.1, 0))


func _head_of(f) -> Vector2:
	if cam == null or not cam.is_inside_tree() or not models.has(f):
		return _v() * 0.5
	var m: Node3D = models[f]
	return cam.unproject_position(m.global_position + Vector3(0, 2.5, 0))


# ---------- Medidas de pantalla ----------

func _v() -> Vector2:
	return get_viewport().get_visible_rect().size


func _s() -> float:
	return _v().y / 1080.0


func _party_rect(i: int) -> Rect2:
	var s := _s()
	var v := _v()
	var w: float = minf(300.0 * s, (v.x * 0.55) / 4.0 - 20.0 * s)
	var h: float = 230.0 * s
	return Rect2(30.0 * s + i * (w + 20.0 * s), v.y - h - 30.0 * s, w, h)


func _menu_rect(i: int) -> Rect2:
	var s := _s()
	var v := _v()
	var bw: float = 340.0 * s
	var bh: float = 105.0 * s
	var gap: float = 20.0 * s
	var x0: float = v.x - (2.0 * bw + gap) - 40.0 * s
	var y0: float = v.y - (2.0 * bh + gap) - 30.0 * s
	var col: int = i % 2
	var row: int = int(floor(i / 2.0))
	return Rect2(x0 + col * (bw + gap), y0 + row * (bh + gap), bw, bh)


func _cancel_rect() -> Rect2:
	var a: Rect2 = _menu_rect(2)
	var b: Rect2 = _menu_rect(3)
	return Rect2(a.position, Vector2(b.end.x - a.position.x, a.size.y))


func _pos_of(t) -> Vector2:
	return _head_of(t) + Vector2(0, 20)


# ---------- Bucle ----------

func _process(delta: float) -> void:
	for p in party:
		if p.flash > 0.0:
			p.flash -= delta
	for e in enemies:
		if e.flash > 0.0:
			e.flash -= delta
	for f in body_mats.keys():
		var flashing: bool = f.flash > 0.0
		for m in body_mats[f]:
			m.emission_enabled = flashing
			m.emission = Color(1, 1, 1)
			m.emission_energy_multiplier = 1.2
	t_anim += delta
	for p in party:
		if models.has(p):
			var body: Node3D = models[p].get_child(0)
			var target_rot: float = 0.0
			var target_y: float = 0.0
			if p.hp <= 0:
				target_rot = -PI * 0.5
				target_y = 0.35
			body.rotation.x = lerp_angle(body.rotation.x, target_rot, delta * 8.0)
			body.position.y = lerpf(body.position.y, target_y, delta * 8.0)
			if p.hp > 0 and not busy.get(p, false):
				_hero_stance(p, delta)
	for e in enemies:
		if models.has(e) and e.hp > 0 and not busy.get(e, false):
			_enemy_idle(e, delta)
	var keep: Array = []
	for ft in floats:
		ft.t += delta
		ft.pos = Vector2(ft.pos.x, ft.pos.y - 70.0 * delta)
		if ft.t < 1.0:
			keep.append(ft)
	floats = keep
	if ui != null:
		ui.queue_redraw()


func _float(text: String, pos: Vector2, color: Color) -> void:
	var ft := FloatText.new()
	ft.text = text
	ft.pos = pos
	ft.color = color
	floats.append(ft)


func _say(text: String, secs: float) -> void:
	message = text
	await get_tree().create_timer(secs).timeout


func _all_dead(arr: Array) -> bool:
	for x in arr:
		if x.hp > 0:
			return false
	return true


# ---------- Animaciones ----------

func _arm(f, right: bool) -> Node3D:
	return chars[f].get_node("Body/" + ("ArmR" if right else "ArmL")) as Node3D


func _leg(f, right: bool) -> Node3D:
	return chars[f].get_node("Body/" + ("LegR" if right else "LegL")) as Node3D


# Postura de combate: piernas separadas, cuerpo girado y arma al frente
func _hero_stance(p, delta: float) -> void:
	var ch: Node3D = chars[p]
	var wk: String = Character.weapon_kind(str(p.equip.get("weapon", "")))
	var r_t: float = 0.7
	var l_t: float = 0.5
	if wk == "melee":
		r_t = 1.0
	elif wk == "bow":
		r_t = 1.5
		l_t = 1.0
	var k: float = minf(1.0, delta * 8.0)
	_arm(p, true).rotation.x = lerpf(_arm(p, true).rotation.x, r_t + sin(t_anim * 2.2) * 0.04, k)
	_arm(p, false).rotation.x = lerpf(_arm(p, false).rotation.x, l_t, k)
	_leg(p, false).rotation.x = lerpf(_leg(p, false).rotation.x, -0.32, k)
	_leg(p, true).rotation.x = lerpf(_leg(p, true).rotation.x, 0.34, k)
	ch.rotation.y = lerp_angle(ch.rotation.y, 0.35, k)
	ch.rotation.x = lerp_angle(ch.rotation.x, 0.0, k)
	var bd: Node3D = ch.get_node("Body") as Node3D
	bd.position.y = lerpf(bd.position.y, -0.05 + sin(t_anim * 2.4) * 0.02, k)


func _enemy_idle(e, delta: float) -> void:
	var ch: Node3D = chars[e]
	var k: float = minf(1.0, delta * 8.0)
	var beast: Node3D = ch.get_node_or_null("Beast") as Node3D
	if beast != null:
		beast.rotation.x = lerpf(beast.rotation.x, 0.0, k)
		beast.position.y = sin(t_anim * 3.0 + float(e.spd)) * 0.02
	var fly: Node3D = ch.get_node_or_null("Fly") as Node3D
	if fly != null:
		fly.position.y = lerpf(fly.position.y, 0.9 + sin(t_anim * 2.5 + float(e.spd)) * 0.12, k)
		fly.rotation.x = lerpf(fly.rotation.x, 0.0, k)
		for wn in ["WingL", "WingR"]:
			var w: Node3D = fly.get_node_or_null(wn) as Node3D
			if w != null:
				var sg: float = -1.0 if wn == "WingL" else 1.0
				w.rotation.z = sg * sin(t_anim * 8.0) * 0.5


func _run_cycle(f, t: float) -> void:
	var ch: Node3D = chars[f]
	if not f.is_enemy:
		Character.animate(ch, t, 1.0)
		return
	var beast: Node3D = ch.get_node_or_null("Beast") as Node3D
	if beast != null:
		var s: float = sin(t) * 0.7
		for n in ["LegFL", "LegBR"]:
			(beast.get_node(n) as Node3D).rotation.x = s
		for n2 in ["LegFR", "LegBL"]:
			(beast.get_node(n2) as Node3D).rotation.x = -s


func _tw(node: Object, prop: String, to, dur: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(node, prop, to, dur).set_trans(Tween.TRANS_QUAD)
	return tw


func _arrow() -> Node3D:
	var a := Node3D.new()
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.018
	cm.bottom_radius = 0.018
	cm.height = 0.9
	shaft.mesh = cm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.8, 0.72, 0.5)
	shaft.material_override = sm
	shaft.rotation_degrees = Vector3(90, 0, 0)
	a.add_child(shaft)
	var tip := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.0
	tm.bottom_radius = 0.045
	tm.height = 0.14
	tip.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.7, 0.7, 0.75)
	tip.material_override = tmat
	tip.rotation_degrees = Vector3(-90, 0, 0)
	tip.position = Vector3(0, 0, -0.5)
	a.add_child(tip)
	var fe := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(0.12, 0.01, 0.16)
	fe.mesh = fb
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.85, 0.2, 0.2)
	fe.material_override = fm
	fe.position = Vector3(0, 0, 0.38)
	a.add_child(fe)
	return a


func _fly_arrow(from: Vector3, to: Vector3, dur: float) -> void:
	var a: Node3D = _arrow()
	stage.add_child(a)
	a.position = from
	a.look_at(stage.to_global(to), Vector3.UP)
	var tw := create_tween()
	tw.tween_property(a, "position", to, dur)
	await tw.finished
	a.queue_free()


func _anim_attack(att, tgt) -> void:
	busy[att] = true
	var m: Node3D = models[att]
	var tm: Node3D = models[tgt]
	var dir: Vector3 = tm.position - m.position
	dir.y = 0.0
	var bow: bool = (not att.is_enemy) and Character.weapon_kind(str(att.equip.get("weapon", ""))) == "bow"
	if bow:
		await _shoot(att, tgt)
		return
	var dest: Vector3 = tm.position - dir.normalized() * (1.9 if not att.is_enemy else 2.1)
	var tw := _tw(m, "position", dest, 0.34)
	var t: float = 0.0
	while tw.is_running():
		await get_tree().process_frame
		t += get_process_delta_time() * 15.0
		_run_cycle(att, t)
	await _swing(att)


func _swing(att) -> void:
	var ch: Node3D = chars[att]
	if not att.is_enemy:
		var armr: Node3D = _arm(att, true)
		var punch: bool = str(att.equip.get("weapon", "")) == ""
		_leg(att, false).rotation.x = -0.5
		_leg(att, true).rotation.x = 0.5
		var tw := create_tween().set_parallel(true)
		tw.tween_property(armr, "rotation:x", 1.0 if punch else 2.8, 0.17)
		tw.tween_property(ch, "rotation:x", 0.18, 0.17)
		tw.tween_property(ch, "rotation:y", 0.0, 0.17)
		await tw.finished
		var tw2 := create_tween().set_parallel(true)
		tw2.tween_property(armr, "rotation:x", 1.6 if punch else 0.6, 0.1)
		tw2.tween_property(ch, "rotation:x", -0.3, 0.1)
		await tw2.finished
	else:
		var beast: Node3D = ch.get_node_or_null("Beast") as Node3D
		var fly: Node3D = ch.get_node_or_null("Fly") as Node3D
		if beast != null:
			var tw3 := create_tween()
			tw3.tween_property(beast, "rotation:x", 0.5, 0.18)
			await tw3.finished
			var tw4 := create_tween()
			tw4.tween_property(beast, "rotation:x", -0.4, 0.09)
			await tw4.finished
		elif fly != null:
			var tw5 := create_tween().set_parallel(true)
			tw5.tween_property(fly, "position:y", 2.3, 0.2)
			tw5.tween_property(fly, "rotation:x", 0.5, 0.2)
			await tw5.finished
			var tw6 := create_tween().set_parallel(true)
			tw6.tween_property(fly, "position:y", 0.5, 0.1)
			tw6.tween_property(fly, "rotation:x", -0.7, 0.1)
			await tw6.finished


func _shoot(att, tgt) -> void:
	busy[att] = true
	var m: Node3D = models[att]
	var tm: Node3D = models[tgt]
	var ch: Node3D = chars[att]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_arm(att, true), "rotation:x", 1.55, 0.15)
	tw.tween_property(_arm(att, false), "rotation:x", 1.5, 0.15)
	tw.tween_property(ch, "rotation:y", 0.0, 0.15)
	await tw.finished
	await get_tree().create_timer(0.12).timeout
	var tw2 := create_tween()
	tw2.tween_property(_arm(att, false), "rotation:x", 0.9, 0.08)
	var from: Vector3 = m.position + Vector3(0.1, 1.9, -0.9)
	var to: Vector3 = tm.position + Vector3(0, 1.3, 0)
	await _fly_arrow(from, to, 0.22)


func _anim_back(att) -> void:
	var m: Node3D = models[att]
	var d: Vector3 = homes[att] - m.position
	var tw := _tw(m, "position", homes[att], 0.28)
	var t: float = 0.0
	while tw.is_running():
		await get_tree().process_frame
		t += get_process_delta_time() * 15.0
		if d.length() > 0.4:
			_run_cycle(att, t)
	busy[att] = false


func _anim_cast(f, rain: bool) -> void:
	busy[f] = true
	var ch: Node3D = chars[f]
	if f.is_enemy:
		await _anim_hop(f)
		busy[f] = false
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_arm(f, true), "rotation:x", 2.9, 0.22)
	tw.tween_property(_arm(f, false), "rotation:x", 2.9, 0.22)
	tw.tween_property(ch, "rotation:y", 0.0, 0.2)
	await tw.finished
	if rain:
		for e in enemies:
			if e.hp > 0:
				var tp: Vector3 = models[e].position + Vector3(0, 1.0, 0)
				_fly_arrow(tp + Vector3(randf_range(-0.5, 0.5), 8.0, 1.0), tp, 0.4)
		await get_tree().create_timer(0.45).timeout
	else:
		await get_tree().create_timer(0.3).timeout
	busy[f] = false


func _anim_hop(f) -> void:
	var m: Node3D = models[f]
	var base: Vector3 = homes[f]
	var tw := create_tween()
	tw.tween_property(m, "position", base + Vector3(0, 0.7, 0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "position", base, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished


func _shake(f) -> void:
	var m: Node3D = models[f]
	var base: Vector3 = m.position
	var tw := create_tween()
	tw.tween_property(m, "position", base + Vector3(0.18, 0, 0), 0.04)
	tw.tween_property(m, "position", base + Vector3(-0.18, 0, 0), 0.06)
	tw.tween_property(m, "position", base + Vector3(0.1, 0, 0), 0.05)
	tw.tween_property(m, "position", base, 0.04)


func _die_anim(f) -> void:
	if not f.is_enemy:
		return
	var body: Node3D = models[f].get_child(0)
	var tw0 := create_tween()
	tw0.tween_property(body, "rotation:z", 1.4, 0.22)
	await tw0.finished
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector3(0.01, 0.01, 0.01), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tw.finished
	models[f].visible = false


# ---------- Flujo del combate ----------

func _turn_order() -> Array:
	var all: Array = []
	for f in party:
		if f.hp > 0:
			all.append(f)
	for e in enemies:
		if e.hp > 0:
			all.append(e)
	var keyed: Array = []
	for f in all:
		keyed.append([float(f.spd) + randf() * 2.5, f])
	keyed.sort_custom(func(x, y): return x[0] > y[0])
	var out: Array = []
	for k in keyed:
		out.append(k[1])
	return out


func _run() -> void:
	state = "anim"
	message = "¡Un grupo enemigo os corta el paso!"
	await get_tree().create_timer(1.1).timeout
	while true:
		for f in _turn_order():
			if f.hp <= 0:
				continue
			if _all_dead(enemies):
				break
			if _all_dead(party):
				break
			if f.is_enemy:
				await _enemy_turn(f)
			else:
				await _player_turn(f)
				if fled:
					finished.emit("flee")
					return
		if _all_dead(enemies):
			await _win()
			return
		if _all_dead(party):
			await _lose()
			return


func _player_turn(f) -> void:
	current = f
	f.defending = false
	f.mp = mini(f.max_mp, f.mp + 1)
	if auto_mode:
		state = "anim"
		message = "%s actúa (automático)..." % f.fname
		await get_tree().create_timer(0.35).timeout
		if auto_mode:
			_auto_pick(f)
		else:
			state = "menu"
			message = "%s: ¿qué hacemos?" % f.fname
			await chosen
	else:
		state = "menu"
		message = "%s: ¿qué hacemos?" % f.fname
		await chosen
	await _resolve_player(f)


# Decision automatica de un personaje (modo automatico)
func _auto_pick(f) -> void:
	var living: Array = []
	for e in enemies:
		if e.hp > 0:
			living.append(e)
	pick_skill = ""
	pick_target = null
	pending_skill = ""
	if living.is_empty():
		pick_kind = "defend"
		return
	# curar a un aliado herido si se puede
	for id in f.known_skills():
		var sk: Dictionary = State.SKILLS[id]
		if str(sk["kind"]) == "heal" and f.mp >= int(sk["cost"]):
			for a in party:
				if a.hp > 0 and float(a.hp) / float(a.max_hp) < 0.4:
					pick_kind = "skill"
					pick_skill = id
					pick_target = a
					return
	if float(f.hp) / float(f.max_hp) < 0.2 and randf() < 0.5:
		pick_kind = "defend"
		return
	# objetivo: el enemigo mas debil
	var tgt = living[0]
	for e in living:
		if e.hp < tgt.hp:
			tgt = e
	# mejor habilidad ofensiva con PM suficientes
	var best: String = ""
	var best_pw: float = 0.0
	for id2 in f.known_skills():
		var sk2: Dictionary = State.SKILLS[id2]
		if str(sk2["kind"]) == "heal" or f.mp < int(sk2["cost"]):
			continue
		var pw: float = float(sk2["power"])
		if str(sk2["kind"]) == "all":
			pw *= float(living.size())
		if pw > best_pw:
			best_pw = pw
			best = id2
	if best != "" and best_pw > 1.3:
		pick_kind = "skill"
		pick_skill = best
		pick_target = tgt
		return
	pick_kind = "attack"
	pick_target = tgt


func _resolve_player(f) -> void:
	if pick_kind == "defend":
		f.defending = true
		await _say("%s se pone en guardia." % f.fname, 0.8)
	elif pick_kind == "flee":
		if randf() < 0.6:
			fled = true
			await _say("¡Escapáis del combate!", 1.0)
		else:
			await _say("No hay forma de huir...", 0.9)
	elif pick_kind == "attack":
		var t = pick_target
		await _say("%s ataca a %s." % [f.fname, t.fname], 0.3)
		await _anim_attack(f, t)
		await _do_damage(f, t, 1.0)
		await _anim_back(f)
	elif pick_kind == "skill":
		var sk: Dictionary = State.SKILLS[pick_skill]
		f.mp -= int(sk["cost"])
		await _say("%s usa %s." % [f.fname, str(sk["name"])], 0.4)
		var stat: String = str(sk["stat"])
		var power: float = float(sk["power"])
		if str(sk["kind"]) == "all":
			await _anim_cast(f, str(f.fname) == "Nika")
			for e in enemies:
				if e.hp > 0:
					await _do_damage(f, e, power, stat)
		elif str(sk["kind"]) == "heal":
			var ally = pick_target
			await _anim_cast(f, false)
			var amt: int = int(f.mag * power) + randi_range(0, 3)
			ally.hp = mini(ally.max_hp, ally.hp + amt)
			ally.flash = 0.0
			_float("+%d" % amt, _pos_of(ally), Color(0.4, 1.0, 0.5))
			await get_tree().create_timer(0.7).timeout
		else:
			await _anim_attack(f, pick_target)
			await _do_damage(f, pick_target, power, stat)
			await _anim_back(f)


func _enemy_turn(e) -> void:
	var living: Array = []
	for p in party:
		if p.hp > 0:
			living.append(p)
	if living.is_empty():
		return
	var t = living[randi() % living.size()]
	await _say("%s ataca a %s." % [e.fname, t.fname], 0.3)
	await _anim_attack(e, t)
	await _do_damage(e, t, 1.0)
	await _anim_back(e)


func _do_damage(att, tgt, mult: float, stat: String = "atk") -> void:
	if tgt.hp <= 0:
		return
	if randf() * 100.0 < tgt.eva:
		_float("Esquiva", _pos_of(tgt), Color(0.6, 0.9, 1.0))
		await get_tree().create_timer(0.55).timeout
		return
	var off: float = float(att.atk)
	var dfn: float = float(tgt.defense)
	if stat == "mag":
		off = float(att.mag)
		dfn = float(tgt.sdef)
	elif stat == "def":
		off = float(att.defense) * 1.3
	var raw: float = off * mult * randf_range(0.9, 1.1)
	var crit: bool = randf() * 100.0 < att.crit
	if crit:
		raw *= 1.5
	var d: int = maxi(1, int(round(raw - dfn * 0.5)))
	if tgt.defending:
		d = maxi(1, int(d * 0.5))
	tgt.hp = maxi(0, tgt.hp - d)
	tgt.flash = 0.35
	_shake(tgt)
	var txt: String = str(d)
	var col: Color = Color(1, 1, 1)
	if crit:
		txt += "!"
		col = Color(1.0, 0.85, 0.3)
	_float(txt, _pos_of(tgt), col)
	await get_tree().create_timer(0.55).timeout
	if tgt.hp <= 0:
		await _say("%s cae derrotado." % tgt.fname, 0.4)
		await _die_anim(tgt)


func _win() -> void:
	state = "anim"
	Engine.time_scale = 1.0
	var total: int = 0
	var gold: int = 0
	for e in enemies:
		total += e.xp_reward
		gold += e.gold_reward
	State.dracmas += gold
	gold_gain = gold
	await _say("¡Victoria! %d de experiencia y %d dracmas." % [total, gold], 1.5)
	for p in party:
		if p.hp <= 0:
			p.hp = maxi(1, int(p.max_hp * 0.25))
		else:
			p.hp = mini(p.max_hp, p.hp + int(p.max_hp * 0.2))
			p.mp = mini(p.max_mp, p.mp + int(p.max_mp * 0.15))
		p.xp += total
		while p.xp >= p.xp_needed():
			p.xp -= p.xp_needed()
			var old_hp: int = p.max_hp
			p.level_up()
			State.refresh(p)
			p.hp = mini(p.max_hp, p.hp + (p.max_hp - old_hp))
			await _say("¡%s sube al nivel %d! (+%d puntos de habilidad)" % [p.fname, p.level, 10 if p.level % 10 == 0 else 5], 1.4)
	finished.emit("win")


func _lose() -> void:
	state = "anim"
	Engine.time_scale = 1.0
	await _say("Todo el grupo ha caído... Despertáis en el campamento.", 1.8)
	finished.emit("lose")


# ---------- Entrada táctil ----------

func _nearest(list: Array, pos: Vector2):
	var best = null
	var best_d: float = 170.0 * _s()
	for x in list:
		if x.hp <= 0:
			continue
		var d: float = _screen_of(x).distance_to(pos)
		if d < best_d:
			best_d = d
			best = x
	return best


func _speed_rect() -> Rect2:
	var s: float = _s()
	return Rect2(40.0 * s, 140.0 * s, 330.0 * s, 46.0 * s)


func _auto_rect() -> Rect2:
	var s: float = _s()
	return Rect2(40.0 * s, 196.0 * s, 330.0 * s, 46.0 * s)


func _speed_opt_rect(i: int) -> Rect2:
	var s: float = _s()
	return Rect2((386.0 + float(i) * 84.0) * s, 140.0 * s, 76.0 * s, 46.0 * s)


func handle_touch(pos: Vector2) -> void:
	if _auto_rect().has_point(pos):
		auto_mode = not auto_mode
		if auto_mode and current != null and (state == "menu" or state == "skills" or state == "target"):
			_auto_pick(current)
			state = "anim"
			chosen.emit()
		return
	if _speed_rect().has_point(pos):
		speed_open = not speed_open
		return
	if speed_open:
		for i in SPEEDS.size():
			if _speed_opt_rect(i).has_point(pos):
				speed = int(SPEEDS[i])
				Engine.time_scale = float(speed)
				speed_open = false
				return
		speed_open = false
	if state == "menu":
		for i in 4:
			if _menu_rect(i).has_point(pos):
				_menu_pick(i)
				return
	elif state == "skills":
		for i in 4:
			if _menu_rect(i).has_point(pos):
				_skill_pick(i)
				return
	elif state == "target":
		if _cancel_rect().has_point(pos):
			state = "menu"
			message = "%s: ¿qué hacemos?" % current.fname
			return
		if target_side == "enemy":
			var e = _nearest(enemies, pos)
			if e != null:
				_confirm(e)
		else:
			for i in party.size():
				var p = party[i]
				if p.hp > 0 and _party_rect(i).has_point(pos):
					_confirm(p)
					return
			var a = _nearest(party, pos)
			if a != null:
				_confirm(a)


func _skill_pick(i: int) -> void:
	if i == 3:
		state = "menu"
		message = "%s: ¿qué hacemos?" % current.fname
		return
	var d: Array = current.skill_defs
	if i >= d.size():
		return
	var id: String = str(d[i][0])
	if id == "" or current.level < int(d[i][1]):
		message = "Todavía no has desbloqueado esta habilidad."
		return
	var sk: Dictionary = State.SKILLS[id]
	if current.mp < int(sk["cost"]):
		message = "No tienes PM suficientes."
		return
	pending = "skill"
	pending_skill = id
	if str(sk["kind"]) == "all":
		_confirm(null)
	elif str(sk["kind"]) == "heal":
		_ask_target("ally")
	else:
		_ask_target("enemy")


func _menu_pick(i: int) -> void:
	if i == 0:
		pending = "attack"
		_ask_target("enemy")
	elif i == 1:
		if current.known_skills().is_empty():
			message = "Aún no conoces ninguna habilidad. ¡Sube de nivel!"
			return
		state = "skills"
		message = "Elige una habilidad."
	elif i == 2:
		pending = "defend"
		_confirm(null)
	else:
		pending = "flee"
		_confirm(null)


func _ask_target(side: String) -> void:
	if side == "enemy":
		var living: Array = []
		for e in enemies:
			if e.hp > 0:
				living.append(e)
		if living.size() == 1:
			_confirm(living[0])
			return
	target_side = side
	state = "target"
	message = "Toca a tu objetivo."


func _confirm(t) -> void:
	pick_kind = pending
	pick_skill = pending_skill
	pick_target = t
	state = "anim"
	chosen.emit()


# ---------- Dibujo 2D ----------

func _panel(r: Rect2, fill: Color, border: Color, bw: int = 3) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(14)
	ui.draw_style_box(sb, r)


func _text(text: String, r: Rect2, size: float, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	ui.draw_string(font, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(size), color)


func _text_outlined(text: String, r: Rect2, size: float, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var pos := Vector2(r.position.x, r.position.y + r.size.y * 0.5 + size * 0.35)
	ui.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(size), 8, Color(0, 0, 0, 0.9))
	ui.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(size), color)


func _text_left(text: String, pos: Vector2, size: float, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	ui.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), color)


func _bar(r: Rect2, frac: float, color: Color) -> void:
	ui.draw_rect(r, Color(0, 0, 0, 0.6))
	var f: float = clampf(frac, 0.0, 1.0)
	ui.draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), color)


func _marker(head: Vector2, s: float, color: Color) -> void:
	var bob: float = sin(Time.get_ticks_msec() / 150.0) * 6.0 * s
	var p: Vector2 = head + Vector2(0, -70.0 * s + bob)
	ui.draw_colored_polygon(PackedVector2Array([p + Vector2(-20, -24) * s, p + Vector2(20, -24) * s, p + Vector2(0, 8) * s]), color)


func _draw_ui() -> void:
	var v: Vector2 = _v()
	var s: float = _s()
	ui.draw_rect(Rect2(0, v.y * 0.72, v.x, v.y * 0.28), Color(0.02, 0.03, 0.08, 0.55))

	var mr := Rect2(40.0 * s, 30.0 * s, v.x - 80.0 * s, 100.0 * s)
	_panel(mr, Color(0.08, 0.1, 0.2, 0.92), Color(0.8, 0.7, 0.3))
	_text(message, mr, 38.0 * s, Color(1, 1, 1))

	var sr: Rect2 = _speed_rect()
	_panel(sr, Color(0.08, 0.1, 0.2, 0.9), Color(0.8, 0.7, 0.3) if speed > 1 else Color(0.45, 0.5, 0.7), 3)
	_text("Velocidad de combate: x%d  %s" % [speed, "◄" if speed_open else "►"], sr, 22.0 * s, Color(1, 1, 1))
	var ar: Rect2 = _auto_rect()
	_panel(ar, Color(0.08, 0.1, 0.2, 0.9), Color(0.5, 1.0, 0.5) if auto_mode else Color(0.45, 0.5, 0.7), 3)
	_text("Combate: %s" % ("AUTOMÁTICO" if auto_mode else "Manual"), ar, 22.0 * s, Color(0.7, 1.0, 0.7) if auto_mode else Color(1, 1, 1))
	if speed_open:
		for i in SPEEDS.size():
			var orr: Rect2 = _speed_opt_rect(i)
			var cur: bool = int(SPEEDS[i]) == speed
			_panel(orr, Color(0.3, 0.38, 0.65, 0.95) if cur else Color(0.08, 0.1, 0.2, 0.92), Color(1.0, 0.85, 0.3) if cur else Color(0.45, 0.5, 0.7), 3)
			_text("x%d" % int(SPEEDS[i]), orr, 24.0 * s, Color(1, 1, 1))
	var picking_enemy: bool = state == "target" and target_side == "enemy"
	for e in enemies:
		if e.hp <= 0:
			continue
		var head: Vector2 = _head_of(e)
		var w: float = 190.0 * s
		_text_outlined(e.fname, Rect2(head.x - w * 0.5, head.y - 52.0 * s, w, 36.0 * s), 30.0 * s, Color(1, 1, 1))
		_bar(Rect2(head.x - w * 0.5, head.y - 14.0 * s, w, 16.0 * s), float(e.hp) / float(e.max_hp), Color(0.85, 0.2, 0.2))
		if picking_enemy:
			_marker(head, s, Color(1.0, 0.9, 0.3))

	var picking_ally: bool = state == "target" and target_side == "ally"
	if current != null and (state == "menu" or state == "target") and current.hp > 0:
		_marker(_head_of(current), s, Color(1.0, 0.85, 0.3))
	for i in party.size():
		var p = party[i]
		var r: Rect2 = _party_rect(i)
		var off := Vector2.ZERO
		if p.flash > 0.0:
			off = Vector2(randf_range(-8.0, 8.0), 0)
		var rr := Rect2(r.position + off, r.size)
		var fill: Color = Color(0.1, 0.13, 0.25, 0.95)
		var border: Color = Color(0.35, 0.4, 0.6)
		if p.hp <= 0:
			fill = Color(0.12, 0.12, 0.12, 0.95)
		if p == current and (state == "menu" or state == "target"):
			border = Color(1.0, 0.85, 0.3)
		if picking_ally and p.hp > 0:
			border = Color(0.4, 1.0, 1.0)
			_marker(_head_of(p), s, Color(0.4, 1.0, 1.0))
		_panel(rr, fill, border, 4)
		var x: float = rr.position.x + 16.0 * s
		_text_left("%s  Nv%d" % [p.fname, p.level], Vector2(x, rr.position.y + 44.0 * s), 30.0 * s, Color(1, 1, 1))
		_text_left("PV %d/%d" % [p.hp, p.max_hp], Vector2(x, rr.position.y + 90.0 * s), 24.0 * s, Color(0.9, 0.9, 0.9))
		_bar(Rect2(x, rr.position.y + 100.0 * s, rr.size.x - 32.0 * s, 20.0 * s), float(p.hp) / float(p.max_hp), Color(0.3, 0.85, 0.35))
		_text_left("PM %d/%d" % [p.mp, p.max_mp], Vector2(x, rr.position.y + 152.0 * s), 24.0 * s, Color(0.9, 0.9, 0.9))
		_bar(Rect2(x, rr.position.y + 162.0 * s, rr.size.x - 32.0 * s, 20.0 * s), float(p.mp) / float(maxi(p.max_mp, 1)), Color(0.3, 0.55, 0.95))
		var xpf: float = float(p.xp) / float(p.xp_needed())
		_bar(Rect2(x, rr.position.y + 200.0 * s, rr.size.x - 32.0 * s, 10.0 * s), xpf, Color(0.8, 0.7, 0.3))

	if state == "menu" and current != null:
		for i in 4:
			var r: Rect2 = _menu_rect(i)
			var label: String = menu_labels[i]
			var disabled: bool = false
			if i == 1:
				disabled = current.known_skills().is_empty()
				label = "Habilidad" if not disabled else "Habilidad ?"
			var fill: Color = Color(0.15, 0.2, 0.4, 0.95)
			var tcol: Color = Color(1, 1, 1)
			if disabled:
				fill = Color(0.15, 0.15, 0.18, 0.95)
				tcol = Color(0.55, 0.55, 0.6)
			_panel(r, fill, Color(0.8, 0.7, 0.3))
			_text(label, r, 28.0 * s, tcol)
	elif state == "skills" and current != null:
		for i in 4:
			var r2: Rect2 = _menu_rect(i)
			var label2: String = "Volver"
			var dis2: bool = false
			if i < 3:
				var dd: Array = current.skill_defs[i]
				var sid: String = str(dd[0])
				if sid == "" or current.level < int(dd[1]):
					label2 = "?"
					dis2 = true
				else:
					var sk: Dictionary = State.SKILLS[sid]
					label2 = "%s (%d PM)" % [str(sk["name"]), int(sk["cost"])]
					dis2 = current.mp < int(sk["cost"])
			var fill2: Color = Color(0.15, 0.2, 0.4, 0.95)
			var tc2: Color = Color(1, 1, 1)
			if i == 3:
				fill2 = Color(0.3, 0.12, 0.12, 0.95)
			elif dis2:
				fill2 = Color(0.15, 0.15, 0.18, 0.95)
				tc2 = Color(0.55, 0.55, 0.6)
			_panel(r2, fill2, Color(0.8, 0.7, 0.3))
			_text(label2, r2, 26.0 * s, tc2)
	elif state == "target":
		_panel(_cancel_rect(), Color(0.3, 0.12, 0.12, 0.95), Color(0.9, 0.5, 0.4))
		_text("Cancelar", _cancel_rect(), 32.0 * s, Color(1, 1, 1))

	var font: Font = ThemeDB.fallback_font
	for ft in floats:
		var a: float = clampf(1.0 - ft.t, 0.0, 1.0)
		var fc: Color = Color(ft.color.r, ft.color.g, ft.color.b, a)
		var p2: Vector2 = Vector2(ft.pos.x - 40.0 * s, ft.pos.y)
		ui.draw_string_outline(font, p2, ft.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(56.0 * s), 8, Color(0, 0, 0, a))
		ui.draw_string(font, p2, ft.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(56.0 * s), fc)
