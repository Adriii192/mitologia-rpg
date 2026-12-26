extends Node3D

const Zones = preload("res://zones.gd")
const State = preload("res://state.gd")
const Battle = preload("res://battle.gd")
const Dialog = preload("res://dialog.gd")
const Fx = preload("res://fx.gd")
const Companion = preload("res://companion.gd")
const House = preload("res://house.gd")
const Monster = preload("res://monster.gd")
const Village = preload("res://village.gd")
const Cave = preload("res://cave.gd")
const Valley = preload("res://valley.gd")
const Forja = preload("res://forja.gd")
const Puerto = preload("res://puerto.gd")
const Cedro = preload("res://cedro.gd")
const Brea = preload("res://brea.gd")
const Lino = preload("res://lino.gd")
const Astillero = preload("res://astillero.gd")
const Isla = preload("res://isla.gd")
const Isla2 = preload("res://isla2.gd")
const Santuario = preload("res://santuario.gd")
const Campfx = preload("res://campfx.gd")
const Concha = preload("res://concha.gd")
const Arrecife = preload("res://arrecife.gd")
const Character = preload("res://character.gd")
const Menu = preload("res://menu.gd")

const SPEED := 6.0
const GRAVITY := 20.0
const JUMP_SPEED := 9.0
const JOY_RADIUS := 110.0
const BTN_RADIUS := 80.0

var gate_busy: bool = false
var player: CharacterBody3D
var cam_pivot: Node3D
var camera: Camera3D
var zone: Node3D
var current_zone: String = "beach"
var spawn_point := Vector3(0, 1.1, 8)
var yaw := 0.0
var pitch := -0.4
var joy_id := -1
var look_id := -1
var jump_id := -1
var act_id := -1
var joy_center := Vector2(220, 520)
var joy_pos := Vector2(220, 520)
var joy_vec := Vector2.ZERO
var jump_buffer := 0.0
var coyote := 0.0
var near_portal: Node3D = null
var traveling := false
var in_battle := false
var in_dialog := false
var in_menu := false
var cine_cam: Camera3D
var cine_active := false
var cine_skip := false
var cine_pos := Vector3.ZERO
var cine_extras: Array = []
var safe_pos := Vector3.ZERO
var cedro_cp := Vector3.ZERO
var cedro_wind := 0.0
var speed_mul := 1.0
var safe_t := 0.0
var cine_look := Vector3.ZERO
var skip_ui: Control
var house_info: Dictionary = {}
var held_book: Node3D
var walk_t := 0.0
var last_ppos := Vector3.ZERO
var anim_speed := 0.0
const H1_FLOOR := 4.6
var menu_layer: CanvasLayer
var menu_ui: Control
var locked := false
var battle = null
var dialog = null
var battle_enemy: Node3D = null
var companion: Node3D = null
var grace := 0.0
var hint_timer := 0.0
var ui: Control
var info_label: Label
var hud: Control
var hud_force: bool = false
var hero_portrait: Texture2D = null
var hero_portrait_tried: bool = false
var hint_label: Label
var fade: ColorRect
var cave_seq: Array = []
var isla_seq: Array = []
var reef_gates: Array = [false, false, false, false]
var hurt_cd: float = 0.0
var char_menu = null
var in_charmenu := false
var block_said := false
var player_model: Node3D
var choice_layer: CanvasLayer
var choice_ui: Control
var choice_title := ""
var choice_opts: Array = []
var in_choice := false
signal choice_done(idx: int)


func _ready() -> void:
	State.ensure_party()
	_build_player()
	_build_camera()
	_build_ui()
	if State.has_save():
		_show_menu()
	else:
		_new_game()


func _new_game() -> void:
	State.reset()
	State.ensure_party()
	_load_zone("house")
	_play_arrival()


func _show_menu() -> void:
	in_menu = true
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 30
	add_child(menu_layer)
	menu_ui = Control.new()
	menu_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_ui.draw.connect(_draw_menu)
	menu_layer.add_child(menu_ui)


func _menu_rects() -> Array:
	var v: Vector2 = _view()
	return [Rect2(v.x * 0.5 - 280.0, v.y * 0.5 - 10.0, 560.0, 110.0), Rect2(v.x * 0.5 - 280.0, v.y * 0.5 + 130.0, 560.0, 110.0)]


func _draw_menu() -> void:
	var v: Vector2 = _view()
	menu_ui.draw_rect(Rect2(Vector2.ZERO, v), Color(0.04, 0.05, 0.12, 1.0))
	var font: Font = ThemeDB.fallback_font
	menu_ui.draw_string(font, Vector2(0, v.y * 0.5 - 150.0), "MITOLOGÍA RPG", HORIZONTAL_ALIGNMENT_CENTER, v.x, 90, Color(0.95, 0.8, 0.35))
	menu_ui.draw_string(font, Vector2(0, v.y * 0.5 - 85.0), "Un viaje por el mundo de los mitos griegos", HORIZONTAL_ALIGNMENT_CENTER, v.x, 32, Color(0.8, 0.8, 0.9))
	var labels: Array = ["CONTINUAR", "NUEVA PARTIDA"]
	var rects: Array = _menu_rects()
	for i in 2:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.2, 0.28, 0.5, 0.95) if i == 0 else Color(0.35, 0.2, 0.2, 0.95)
		sb.border_color = Color(0.85, 0.7, 0.3)
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(18)
		var r: Rect2 = rects[i]
		menu_ui.draw_style_box(sb, r)
		menu_ui.draw_string(font, Vector2(r.position.x, r.position.y + 72.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 48, Color(1, 1, 1))


func _menu_touch(pos: Vector2) -> void:
	var rects: Array = _menu_rects()
	var r0: Rect2 = rects[0]
	var r1: Rect2 = rects[1]
	if r0.has_point(pos):
		_close_menu()
		_pick_slot(true)
	elif r1.has_point(pos):
		_close_menu()
		_pick_slot(false)


func _close_menu() -> void:
	in_menu = false
	menu_layer.queue_free()
	menu_layer = null


# Elige ranura en el menu inicial: para continuar (solo las ocupadas) o para empezar una partida nueva.
func _pick_slot(cont: bool) -> void:
	var opts: Array = []
	var ids: Array = []
	for n in range(1, State.SLOTS + 1):
		if cont and State.slot_info(n).is_empty():
			continue
		opts.append(State.slot_label(n))
		ids.append(n)
	opts.append("Volver")
	var idx: int = await _choose("Elige partida" if cont else "¿En qué ranura quieres jugar?", opts)
	if idx >= ids.size():
		_show_menu()
		return
	if cont:
		_continue_game(int(ids[idx]))
	else:
		State.slot = int(ids[idx])
		_new_game()


func _continue_game(n: int) -> void:
	var d: Dictionary = State.load_game(n)
	if d.is_empty():
		_show_hint("No se pudo cargar esa ranura", 3.0)
		_show_menu()
		return
	var z: String = str(d["zone"])
	_load_zone(z)
	if z != "camp" and z != "house":
		player.position = d["pos"] + Vector3(0, 0.3, 0)
		_place_companion()
	if State.flags.has("intro_done"):
		State.flags["hud_lv"] = true
		State.flags["hud_drac"] = true
	grace = 3.0
	_show_hint("Partida cargada", 2.5)


func _any_points() -> bool:
	for p in State.party:
		if p.free_pts > 0:
			return true
	return false


# El guardado ya no es automatico: solo se guarda con el libro del campamento.
func _autosave() -> void:
	return


func _save_book() -> void:
	var opts: Array = []
	for n in range(1, State.SLOTS + 1):
		opts.append(State.slot_label(n) + ("  ◄" if n == State.slot else ""))
	opts.append("Cancelar")
	var idx: int = await _choose("¿Dónde guardar?  (Ahora: %s · %d %%)" % [State.fmt_time(State.playtime), State.progress_pct()], opts)
	if idx >= State.SLOTS:
		return
	var n: int = idx + 1
	if n != State.slot and not State.slot_info(n).is_empty():
		var ok: int = await _choose("¿Sobrescribir la ranura %d?" % n, ["Sí, sobrescribir", "No"])
		if ok != 0:
			return
	State.slot = n
	State.save_game(current_zone, player.global_position)
	await _run_dialog([["", "Pasas una página del libro y las letras brillan un instante: vuestro viaje queda escrito."], ["", "Partida guardada en la ranura %d." % n]])


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if player != null and not in_battle:
			_autosave()


func _view() -> Vector2:
	return get_viewport().get_visible_rect().size


func _jump_pos() -> Vector2:
	return Vector2(_view().x - 170, _view().y - 170)


func _act_pos() -> Vector2:
	return Vector2(_view().x - 370, _view().y - 130)


const ZONE_TITLES := {"house": "Casa de Aris", "beach": "Playa del naufragio", "cap1": "Bosque de Creta", "cave": "Cueva del monte", "cap2": "Valle de las Forjas", "forja": "Forja de los Cíclopes", "puerto": "Puerto de Amnisos", "cedro": "Monte de los Cedros", "brea": "Marismas de Brea", "lino": "Campos de Lino", "village": "Aldea de Melisia", "camp": "Campamento", "isla": "Isla que Guarda", "isla2": "Sendero de Bronce", "arrecife": "Arrecife de Nereo", "concha": "Gran concha de Nereo"}


func _draw_hud() -> void:
	if State.party.size() == 0:
		return
	if in_battle or in_menu or in_charmenu or in_choice or traveling:
		return
	if cine_active and not hud_force:
		return
	var font: Font = ThemeDB.fallback_font
	var hero = State.party[0]
	var rows: Array = [hero.fname]
	if State.flags.has("hud_lv"):
		rows.append("Nivel %d" % hero.level)
	if State.flags.has("hud_drac"):
		rows.append("Dracmas: %d" % State.dracmas)
	var pic: float = 96.0
	var rh: float = 36.0
	var h: float = maxf(pic + 20.0, 20.0 + float(rows.size()) * rh + 10.0)
	var box := Rect2(16.0, 14.0, pic + 290.0, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.16, 0.82)
	sb.border_color = Color(0.85, 0.7, 0.3)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	hud.draw_style_box(sb, box)
	var pr := Rect2(box.position.x + 10.0, box.position.y + 10.0, pic, pic)
	if not hero_portrait_tried:
		hero_portrait_tried = true
		for ext in [".png", ".jpg", ".jpeg"]:
			if ResourceLoader.exists("res://portraits/aris" + ext):
				hero_portrait = load("res://portraits/aris" + ext) as Texture2D
				break
	if hero_portrait != null:
		hud.draw_texture_rect(hero_portrait, pr, false)
	else:
		var ps := StyleBoxFlat.new()
		ps.bg_color = Color(0.2, 0.4, 0.9)
		ps.set_corner_radius_all(12)
		hud.draw_style_box(ps, pr)
		hud.draw_string(font, Vector2(pr.position.x, pr.position.y + pic * 0.68), hero.fname.substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER, pic, 64, Color(1, 1, 1))
	var tx: float = pr.end.x + 16.0
	var y: float = box.position.y + 14.0 + 28.0
	for i in rows.size():
		var fs: int = 34 if i == 0 else 26
		var col := Color(1.0, 0.92, 0.6) if i == 0 else Color(1, 1, 1)
		hud.draw_string(font, Vector2(tx, y), str(rows[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		y += rh
	if not in_dialog and not locked:
		var title: String = str(ZONE_TITLES.get(current_zone, ""))
		if title != "":
			var tw: float = 30.0 + title.length() * 17.0
			var zr := Rect2(_view().x - tw - 40.0, 40.0, tw, 62.0)
			hud.draw_style_box(sb, zr)
			hud.draw_string(font, Vector2(zr.position.x, zr.position.y + 42.0), title, HORIZONTAL_ALIGNMENT_CENTER, zr.size.x, 28, Color(1, 0.95, 0.8))


func _menu_visible() -> bool:
	return current_zone != "house" and State.flags.has("intro_done")


func _menu_btn_rect() -> Rect2:
	return Rect2(_view().x - 210.0, 130.0, 170.0, 64.0)


func _default_joy_center() -> Vector2:
	return Vector2(220, _view().y - 200)


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = spawn_point
	var model: Node3D = Character.preset("Aris", Color(0.2, 0.4, 0.9))
	model.name = "Model"
	player_model = model
	model.position = Vector3(0, -0.9, 0)
	player.add_child(model)
	held_book = Node3D.new()
	held_book.visible = false
	held_book.position = Vector3(0, 0.3, -0.55)
	var hb := MeshInstance3D.new()
	var hbm := BoxMesh.new()
	hbm.size = Vector3(0.35, 0.5, 0.08)
	hb.mesh = hbm
	hb.material_override = Zones.mat(Color(0.08, 0.45, 0.5), 0.5)
	held_book.add_child(hb)
	player.add_child(held_book)
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	cs.shape = shape
	player.add_child(cs)
	add_child(player)


func _build_camera() -> void:
	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0, 6.0)
	cam_pivot.add_child(camera)
	camera.current = true


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw_ui)
	layer.add_child(ui)
	info_label = Label.new()
	info_label.visible = false
	layer.add_child(info_label)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)
	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 34)
	hint_label.add_theme_color_override("font_color", Color(1, 0.95, 0.7))
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hint_label.add_theme_constant_override("outline_size", 8)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hint_label.offset_left = -600
	hint_label.offset_right = 600
	hint_label.offset_top = 90
	hint_label.visible = false
	layer.add_child(hint_label)
	var skip_layer := CanvasLayer.new()
	skip_layer.layer = 25
	add_child(skip_layer)
	skip_ui = Control.new()
	skip_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skip_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_ui.draw.connect(_draw_skip)
	skip_ui.visible = false
	skip_layer.add_child(skip_ui)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	joy_center = _default_joy_center()
	joy_pos = joy_center
	ui.queue_redraw()


func _show_hint(text: String, secs: float) -> void:
	hint_label.text = text
	hint_label.visible = true
	hint_timer = secs


func _draw_button_text(text: String, center: Vector2, size: int = 26) -> void:
	var font := ThemeDB.fallback_font
	ui.draw_string(font, Vector2(center.x - BTN_RADIUS, center.y + 9), text, HORIZONTAL_ALIGNMENT_CENTER, BTN_RADIUS * 2.0, size, Color(1, 1, 1, 0.95))


func _draw_ui() -> void:
	if in_menu or in_battle or in_dialog or locked or in_charmenu or in_choice:
		return
	var a := 0.2
	if joy_id != -1:
		a = 0.45
	ui.draw_circle(joy_center, JOY_RADIUS, Color(1, 1, 1, a * 0.5))
	ui.draw_circle(joy_pos, 45.0, Color(1, 1, 1, a + 0.2))
	var ja := 0.3
	if jump_id != -1:
		ja = 0.55
	ui.draw_circle(_jump_pos(), BTN_RADIUS, Color(1, 1, 1, ja))
	_draw_button_text("SALTAR", _jump_pos())
	var mr: Rect2 = _menu_btn_rect()
	if not _menu_visible():
		mr = Rect2(-500, -500, 1, 1)
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.1, 0.12, 0.3, 0.7)
	msb.border_color = Color(0.9, 0.75, 0.35, 0.9)
	msb.set_border_width_all(3)
	msb.set_corner_radius_all(14)
	ui.draw_style_box(msb, mr)
	ui.draw_string(ThemeDB.fallback_font, Vector2(mr.position.x, mr.position.y + mr.size.y * 0.5 + 10.0), "MENÚ", HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, 30, Color(1, 1, 1))
	if _menu_visible() and _any_points():
		ui.draw_circle(mr.position + Vector2(mr.size.x - 6.0, 8.0), 13.0, Color(1.0, 0.3, 0.25))
	if near_portal != null:
		var aa := 0.45
		if act_id != -1:
			aa = 0.7
		ui.draw_circle(_act_pos(), BTN_RADIUS, Color(1, 0.85, 0.3, aa))
		_draw_button_text(str(near_portal.get_meta("button", "VIAJAR")), _act_pos())


func _load_zone(zone_name: String) -> void:
	if zone != null:
		remove_child(zone)
		zone.queue_free()
	companion = null
	cur_defs = []
	isla_seq = []
	zone = Node3D.new()
	add_child(zone)
	current_zone = zone_name
	var info: Dictionary
	if zone_name == "camp":
		info = Zones.build_camp(zone)
		if Santuario.available():
			Santuario.build(zone)
		if State.flags.has("barco_quest"):
			Astillero.build(zone, State.flags.has("barco_listo"))
			if State.flags.has("barco_listo"):
				Zones.interact(zone, Vector3(-11.5, 0, -11.0), "talk", "barco_camp", "EXAMINAR", "")
	elif zone_name == "beach":
		info = Zones.build_beach(zone)
	elif zone_name == "house":
		info = House.build(zone)
		house_info = info
	elif zone_name == "village":
		info = Village.build(zone)
	elif zone_name == "cap2":
		info = Valley.build(zone)
		_spawn_enemies(Valley.enemies())
	elif zone_name == "forja":
		info = Forja.build(zone)
		_spawn_enemies(Forja.enemies())
	elif zone_name == "lino":
		info = Lino.build(zone)
	elif zone_name == "brea":
		info = Brea.build(zone)
		_spawn_enemies(Brea.enemies())
	elif zone_name == "cedro":
		info = Cedro.build(zone)
	elif zone_name == "puerto":
		info = Puerto.build(zone)
		_spawn_enemies(Puerto.enemies())
	elif zone_name == "isla":
		info = Isla.build(zone)
	elif zone_name == "arrecife":
		info = Arrecife.build(zone)
		_spawn_enemies(Arrecife.enemies())
		reef_gates = [State.flags.has("arrecife_compuertas"), State.flags.has("arrecife_compuertas"), State.flags.has("arrecife_compuertas"), State.flags.has("arrecife_compuertas")]
	elif zone_name == "concha":
		info = Concha.build(zone)
	elif zone_name == "isla2":
		info = Isla2.build(zone)
		_spawn_enemies(Isla2.enemies())
	elif zone_name == "cave":
		info = Cave.build(zone)
		_spawn_enemies(Cave.enemies())
	else:
		info = Zones.build_cap1(zone)
		_spawn_enemies(Zones.cap1_enemies())
	if zone_name == "beach" or zone_name == "village":
		State.last_zone = zone_name
		State.has_last = false
	spawn_point = info["spawn"]
	safe_pos = spawn_point
	speed_mul = 1.0
	_scatter_loot(zone_name, spawn_point)
	player.position = spawn_point
	player.velocity = Vector3.ZERO
	player.scale = Vector3.ONE
	player.rotation = Vector3.ZERO
	held_book.visible = false
	Character.equip(player_model, State.party[0].equip)
	if zone_name != "house":
		_spawn_companion()
	near_portal = null
	var cl: Node = player.get_node_or_null("CaveLight")
	if zone_name == "cave":
		if cl == null:
			var pl := OmniLight3D.new()
			pl.name = "CaveLight"
			pl.light_color = Color(1.0, 0.9, 0.75)
			pl.light_energy = 1.2
			pl.omni_range = 13.0
			pl.position = Vector3(0, 2.2, 0)
			player.add_child(pl)
		cave_seq = []
	elif cl != null:
		cl.queue_free()
	ui.queue_redraw()


# ---------- Jarras y cofres extra repartidos por las zonas ----------
const LOOT_ZONES := {"cap1": [6, 1, 1.0], "village": [5, 1, 1.0], "cap2": [6, 1, 1.5], "puerto": [6, 1, 1.5], "lino": [4, 0, 1.5], "forja": [3, 0, 2.0], "isla": [5, 1, 2.5], "arrecife": [3, 0, 3.0]}


func _scatter_loot(zone_name: String, center: Vector3) -> void:
	if not LOOT_ZONES.has(zone_name):
		return
	await get_tree().physics_frame
	if current_zone != zone_name or zone == null or not is_instance_valid(zone):
		return
	var cfg: Array = LOOT_ZONES[zone_name]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(zone_name) + 77
	var space: PhysicsDirectSpaceState3D = zone.get_world_3d().direct_space_state
	var spots: Array = []
	var want: int = int(cfg[0]) + int(cfg[1])
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	for _t in 260:
		if spots.size() >= want:
			break
		var p := Vector3(center.x + rng.randf_range(-42.0, 42.0), 0, center.z + rng.randf_range(-42.0, 42.0))
		var rq := PhysicsRayQueryParameters3D.create(Vector3(p.x, 40.0, p.z), Vector3(p.x, -6.0, p.z))
		var hit: Dictionary = space.intersect_ray(rq)
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.95:
			continue
		var gp: Vector3 = hit["position"]
		if gp.y < -0.05 or gp.y > center.y + 8.0:
			continue
		var up: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(gp + Vector3(0, 0.3, 0), gp + Vector3(0, 6.0, 0)))
		if not up.is_empty():
			continue
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = shape
		sq.transform = Transform3D(Basis(), gp + Vector3(0, 0.95, 0))
		if not space.intersect_shape(sq, 1).is_empty():
			continue
		var ok: bool = true
		for s in spots:
			if (s as Vector3).distance_to(gp) < 7.0:
				ok = false
		for n in get_tree().get_nodes_in_group("portals"):
			if (n as Node3D).global_position.distance_to(gp) < 4.5:
				ok = false
		if gp.distance_to(center) < 5.0:
			ok = false
		if ok:
			spots.append(gp)
	for i in spots.size():
		var gp2: Vector3 = spots[i]
		if i < int(cfg[0]):
			Zones.jar(zone, gp2, "jr_%s_%d" % [zone_name, i])
		else:
			Zones.chest(zone, gp2, "xc_%s_%d" % [zone_name, i], rng.randf_range(0.0, 360.0))


func _break_jar(node: Node3D) -> void:
	var id: String = str(node.get_meta("id"))
	State.flags[id] = true
	var vis: Node = zone.get_node_or_null("Jar_" + id)
	if vis != null:
		vis.queue_free()
	_drop_interact(node)
	var f: float = float((LOOT_ZONES.get(current_zone, [0, 0, 1.0]) as Array)[2])
	var h: int = absi(hash(id))
	var dr: int = roundi((6.0 + float(h % 18)) * f)
	State.dracmas += dr
	var extra: String = ""
	if h % 5 == 0:
		State.add_cons("pocion", 1)
		extra = " y una poción"
	_show_hint("La jarra se rompe: +%d dracmas%s" % [dr, extra], 2.5)
	ui.queue_redraw()


func _spawn_companion() -> void:
	companion = Companion.build()
	zone.add_child(companion)
	_place_companion()


func _place_companion() -> void:
	if companion == null:
		return
	companion.position = player.position + Vector3(-2.0, -0.9, 1.5)


const RESPAWN_SECS := 240.0
var cur_defs: Array = []
var respawn_t: float = 0.0


# Los enemigos vencidos reaparecen tras un rato (los jefes no).
func _is_defeated(id: String) -> bool:
	if not State.defeated.has(id):
		return false
	if id == "boss" or id == "campe" or id == "golem" or id == "talos" or id == "rey_cangrejo" or id == "nereo":
		return true
	var now: float = Time.get_unix_time_from_system()
	if not State.defeat_t.has(id):
		State.defeat_t[id] = now
	return now - float(State.defeat_t[id]) < RESPAWN_SECS


func _respawn_tick() -> void:
	var alive: Dictionary = {}
	for n in get_tree().get_nodes_in_group("enemies"):
		alive[str(n.get_meta("id"))] = true
	for d in cur_defs:
		var id: String = d[0]
		if alive.has(id) or not State.defeated.has(id) or _is_defeated(id):
			continue
		var hp: Vector3 = d[1]
		if Vector2(hp.x - player.global_position.x, hp.z - player.global_position.z).length() < 30.0:
			continue
		State.defeated.erase(id)
		State.defeat_t.erase(id)
		_spawn_enemies([d])


func _spawn_enemies(defs: Array) -> void:
	if defs.size() > 1 or cur_defs.is_empty():
		cur_defs = defs
	for d in defs:
		var id: String = d[0]
		if _is_defeated(id):
			continue
		var kinds: Array = d[2]
		var n := Node3D.new()
		var hp: Vector3 = d[1]
		n.position = Vector3(hp.x, Zones.ground_y(hp.x, hp.z), hp.z)
		n.add_to_group("enemies")
		n.set_meta("id", id)
		n.set_meta("kinds", kinds)
		n.set_meta("home", n.position)
		n.set_meta("state", "idle")
		n.set_meta("wt", randf_range(0.5, 3.0))
		n.set_meta("wtarget", n.position)
		n.set_meta("static", kinds.has("aelo") or kinds.has("campe") or kinds.has("golem") or kinds.has("talos") or kinds.has("cangrejo_rey") or kinds.has("nereo"))
		var body := Node3D.new()
		body.name = "Body"
		n.add_child(body)
		var wings: Array = []
		var top: float = 0.0
		for j in kinds.size():
			var kind: String = kinds[j]
			var ox: float = (j - (kinds.size() - 1) / 2.0) * 1.7
			var info: Dictionary = State.enemy_info(kind)
			var sc: float = float(info["scale"])
			var col: Color = info["color"]
			var mdl: Node3D = Monster.build(kind, col)
			mdl.scale = Vector3(sc, sc, sc)
			mdl.position = Vector3(ox, 0, 0)
			body.add_child(mdl)
			var wl: Node = mdl.find_child("WingL", true, false)
			var wr: Node = mdl.find_child("WingR", true, false)
			if wl != null:
				wings.append(wl)
				wings.append(wr)
			var th: float = Monster.height(kind) * sc
			top = maxf(top, th)
		var alert := Label3D.new()
		alert.name = "Alert"
		alert.text = "!"
		alert.font_size = 120
		alert.pixel_size = 0.01
		alert.modulate = Color(1.0, 0.85, 0.2)
		alert.outline_modulate = Color(0.5, 0.1, 0.0)
		alert.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		alert.position = Vector3(0, top + 0.9, 0)
		alert.visible = false
		n.add_child(alert)
		n.set_meta("wings", wings)
		zone.add_child(n)
		if kinds.has("arpia"):
			var tw := body.create_tween().set_loops()
			tw.tween_property(body, "position:y", 0.22, 0.45).set_trans(Tween.TRANS_SINE)
			tw.tween_property(body, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_SINE)


func _update_enemies(delta: float) -> void:
	if cine_active:
		return
	if current_zone != "cap1" and current_zone != "cave" and current_zone != "cap2" and current_zone != "forja" and current_zone != "puerto" and current_zone != "brea" and current_zone != "isla2" and current_zone != "arrecife":
		return
	var pp: Vector3 = player.global_position
	var tnow: float = Time.get_ticks_msec() / 1000.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var en := n as Node3D
		if en == null or en.is_queued_for_deletion():
			continue
		for w in en.get_meta("wings", []):
			var wn := w as Node3D
			if wn != null:
				var sgn: float = -1.0 if wn.name == "WingL" else 1.0
				wn.rotation.z = sgn * sin(tnow * 9.0) * 0.55
		if bool(en.get_meta("static", false)):
			continue
		var home: Vector3 = en.get_meta("home")
		var st: String = str(en.get_meta("state", "idle"))
		var pos: Vector3 = en.position
		var dpv := Vector2(pp.x - pos.x, pp.z - pos.z)
		var dp: float = dpv.length()
		var dhv := Vector2(home.x - pos.x, home.z - pos.z)
		var dh: float = dhv.length()
		var dir := Vector2.ZERO
		var spd: float = 0.0
		if st == "idle":
			if dp < 10.0 and absf(pp.y - pos.y) < 5.0 and grace <= 0.0 and tnow > float(en.get_meta("cool", 0.0)):
				st = "chase"
			else:
				var wt: float = float(en.get_meta("wt", 1.0)) - delta
				var wtar: Vector3 = en.get_meta("wtarget")
				if wt <= 0.0:
					var a: float = randf() * TAU
					var rr: float = randf_range(1.0, 3.5)
					wtar = Vector3(home.x + cos(a) * rr, 0, home.z + sin(a) * rr)
					en.set_meta("wtarget", wtar)
					wt = randf_range(2.0, 5.0)
				en.set_meta("wt", wt)
				var dw := Vector2(wtar.x - pos.x, wtar.z - pos.z)
				if dw.length() > 0.4:
					dir = dw.normalized()
					spd = 1.3
		elif st == "chase":
			if dp > 13.0 or dh > 22.0:
				st = "return"
				en.set_meta("cool", tnow + 6.0)
			else:
				dir = dpv.normalized()
				spd = 4.3
		elif st == "return":
			dir = dhv.normalized()
			spd = 5.0
			if dh < 0.7:
				st = "idle"
			elif dp < 5.0 and dh < 12.0 and grace <= 0.0 and tnow > float(en.get_meta("cool", 0.0)):
				st = "chase"
		if str(en.get_meta("state", "")) != st:
			en.set_meta("state", st)
			(en.get_node("Alert") as Node3D).visible = (st == "chase")
		pos.x += dir.x * spd * delta
		pos.z += dir.y * spd * delta
		if current_zone == "cap1":
			pos.x = clampf(pos.x, -47.0, 47.0)
			pos.z = clampf(pos.z, -29.0, 47.0)
		pos.y = Zones.ground_y(pos.x, pos.z)
		en.position = pos
		var body: Node3D = en.get_node("Body")
		if dir.length() > 0.01:
			body.rotation.y = lerp_angle(body.rotation.y, atan2(-dir.x, -dir.y), delta * 8.0)
		var gait: float = spd * 2.2
		for mdl2 in body.get_children():
			var beast: Node3D = mdl2.get_node_or_null("Beast") as Node3D
			if beast != null and beast.has_node("LegFL"):
				var sw: float = sin(tnow * (4.0 + spd * 1.5)) * 0.6 * minf(1.0, spd / 1.5)
				(beast.get_node("LegFL") as Node3D).rotation.x = sw
				(beast.get_node("LegBR") as Node3D).rotation.x = sw
				(beast.get_node("LegFR") as Node3D).rotation.x = -sw
				(beast.get_node("LegBL") as Node3D).rotation.x = -sw


# ---------- Diálogos e introducción ----------

func _release_touches() -> void:
	joy_id = -1
	look_id = -1
	jump_id = -1
	act_id = -1
	joy_vec = Vector2.ZERO
	joy_center = _default_joy_center()
	joy_pos = joy_center
	player.velocity = Vector3.ZERO
	ui.queue_redraw()


func _run_dialog(lines: Array) -> void:
	_release_touches()
	in_dialog = true
	dialog = Dialog.new()
	add_child(dialog)
	skip_ui.visible = true
	skip_ui.queue_redraw()
	dialog.start(lines)
	await dialog.finished
	dialog.queue_free()
	dialog = null
	in_dialog = false
	if not cine_active:
		skip_ui.visible = false
	ui.queue_redraw()


# ---------- Menu de personajes y elecciones ----------

func _open_char_menu(tutorial: bool = false, horn_tut: bool = false) -> void:
	if char_menu != null:
		return
	_release_touches()
	in_charmenu = true
	char_menu = Menu.new()
	add_child(char_menu)
	char_menu.open(_horn_available(), _horn_msg(), tutorial, horn_tut)
	char_menu.closed.connect(_close_char_menu)
	char_menu.horn_pressed.connect(_use_horn)
	ui.queue_redraw()


func _close_char_menu() -> void:
	if char_menu == null:
		return
	char_menu.queue_free()
	char_menu = null
	in_charmenu = false
	Character.equip(player_model, State.party[0].equip)
	_autosave()
	ui.queue_redraw()


func _use_horn() -> void:
	_close_char_menu()
	if current_zone == "camp":
		_travel("return")
	else:
		_travel("camp")


func _choose(title: String, opts: Array) -> int:
	_release_touches()
	in_choice = true
	choice_title = title
	choice_opts = opts
	choice_layer = CanvasLayer.new()
	choice_layer.layer = 35
	add_child(choice_layer)
	choice_ui = Control.new()
	choice_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	choice_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice_ui.draw.connect(_draw_choice)
	choice_layer.add_child(choice_ui)
	ui.queue_redraw()
	var idx: int = await choice_done
	choice_layer.queue_free()
	choice_layer = null
	in_choice = false
	ui.queue_redraw()
	return idx


func _choice_rect(i: int) -> Rect2:
	var v: Vector2 = _view()
	var w: float = 640.0
	var h: float = 84.0
	var total: float = float(choice_opts.size()) * (h + 14.0) + 90.0
	var y0: float = v.y * 0.5 - total * 0.5 + 90.0
	return Rect2(v.x * 0.5 - w * 0.5, y0 + float(i) * (h + 14.0), w, h)


func _draw_choice() -> void:
	var v: Vector2 = _view()
	choice_ui.draw_rect(Rect2(Vector2.ZERO, v), Color(0, 0, 0, 0.55))
	var font: Font = ThemeDB.fallback_font
	var r0: Rect2 = _choice_rect(0)
	choice_ui.draw_string(font, Vector2(0, r0.position.y - 30.0), choice_title, HORIZONTAL_ALIGNMENT_CENTER, v.x, 38, Color(1.0, 0.9, 0.5))
	for i in choice_opts.size():
		var r: Rect2 = _choice_rect(i)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.14, 0.2, 0.42, 0.97)
		sb.border_color = Color(0.85, 0.7, 0.3)
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(16)
		choice_ui.draw_style_box(sb, r)
		choice_ui.draw_string(font, Vector2(r.position.x, r.position.y + 54.0), str(choice_opts[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 30, Color(1, 1, 1))


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _play_intro() -> void:
	if State.flags.has("intro_done"):
		return
	_cine_start(false)
	fade.color = Color(0, 0, 0, 1)
	player.rotation.x = -PI * 0.5
	player.position.y = 0.45
	companion.position = Vector3(-7, 0, -2)
	companion.rotation.y = atan2(-7.0, -2.0)
	yaw = 0.0
	pitch = -0.3
	await _cw(0.5)
	await _cd([["", "Todo está oscuro... Solo se oye el mar."]])
	await _cfade(0.0, 1.6)
	var goal: Vector3 = Vector3(-2.0, 0, 4.6)
	companion.rotation.y = atan2(-(goal.x - companion.position.x), -(goal.z - companion.position.z))
	await _cmove(companion, "position", goal, 2.4)
	companion.rotation.y = PI
	await _cd([
		["Amaltea", "¡Eh! ¡Eh, tú! ¿Estás vivo? Venga, despierta, que las olas no esperan."],
		["", "Algo suave y húmedo te empuja el hombro."],
	])
	_cmove(player, "rotation:x", 0.0, 0.7)
	await _cmove(player, "position:y", 1.1, 0.7)
	await _cd([
		["Aris", "¿Qué...? ¿Dónde estoy? Estaba en mi cuarto... leyendo..."],
		["Aris", "Espera. Una cabra. Una cabra que habla. Esto es un sueño, seguro."],
		["Amaltea", "¿Cabra? ¡Soy una cabrita, sí, pero con mucho más pedigrí! Me llamo Amaltea, y no, no es un sueño."],
		["Aris", "Claro que es un sueño. Me habré dormido con el libro encima."],
		["", "Amaltea agacha la cabeza y le da un golpecito con uno de sus cuernos."],
		["Aris", "¡Ay! ...Vale. Eso ha dolido demasiado para ser un sueño."],
		["Amaltea", "Bienvenido a Creta, en los tiempos en que los dioses aún eran jóvenes. Pero dime, náufrago, ¿cómo te llamas?"],
		["Aris", "Aris. Me llamo Aris."],
		["Amaltea", "¿Aris...? Qué curioso. Ese nombre me suena muchísimo... como si lo hubiera gritado en medio de una batalla. Qué cosas tengo en la cabeza."],
		["Aris", "¿Creta? ¿Los dioses? ¿Estoy dentro de mi libro? ¿Y cómo vuelvo a casa?"],
		["Amaltea", "Pues... no tengo ni idea, la verdad. Solo sé que te encontré tirado en la arena con un libro brillando a tu lado."],
		["Amaltea", "Mira, al menos algo útil: este cuerno dorado se me rompió un día que cuidaba a un niño muy fuerte y muy travieso. Desde entonces da abundancia a quien lo sostiene."],
		["Amaltea", "Y, no sé por qué, también sé abrir un camino hasta un campamento seguro. Pero solo en sitios tranquilos: donde hay peligro, el cuerno se niega."],
		["Aris", "Un campamento... Vale. Esto es una locura, pero me gusta."],
		["Amaltea", "Antes de que te vayas, mira ahí arriba, a la izquierda: ese eres tú, Aris. Y ya que estamos, te cuento un par de cosas de este mundo."],
	])
	hud_force = true
	State.flags["hud_lv"] = true
	await _cd([["Amaltea", "Ese número es tu nivel. Cuanto más exploras y luchas, más sube, y más fuerte te haces."]])
	State.flags["hud_drac"] = true
	await _cd([
		["Amaltea", "Y esos son los dracmas: la moneda que se usa en esta época. Por aquí todo el mundo los lleva encima."],
		["Amaltea", "Pues date una vuelta por la playa. Yo me quedo cerca."],
	])
	hud_force = false
	player.rotation.x = 0.0
	player.position.y = 1.1
	companion.position = Vector3(-2.0, 0, 4.6)
	companion.rotation.y = PI
	fade.color = Color(0, 0, 0, 0)
	State.flags["intro_done"] = true
	_cine_end()
	_autosave()
	_show_hint("Explora la playa. Busca algo que te sirva en el bosque", 7.0)
	await get_tree().process_frame
	_open_char_menu(false, true)


func _horn_available() -> bool:
	if (current_zone == "cap1" or current_zone == "cave") and State.flags.has("cap1_done"):
		return true
	return State.flags.has("intro_done") and (current_zone == "beach" or current_zone == "village" or current_zone == "camp")


func _horn_msg() -> String:
	if current_zone == "house":
		return "Ahora no."
	return "Aquí hay demasiado peligro: Amaltea no puede abrir el camino."


func _camera_collision() -> void:
	var from: Vector3 = cam_pivot.global_position
	var want: Vector3 = cam_pivot.global_transform * Vector3(0, 0, 6.0)
	var q := PhysicsRayQueryParameters3D.create(from, want)
	q.exclude = [player.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	var z: float = 6.0
	if not hit.is_empty():
		var d: float = from.distance_to(hit["position"])
		z = clampf(d - 0.35, 0.8, 6.0)
	camera.position.z = lerpf(camera.position.z, z, 0.5)


func _do_action(node: Node3D) -> void:
	var action: String = str(node.get_meta("action", "travel"))
	if action == "travel":
		_travel(str(node.get_meta("target")))
	elif action == "talk":
		_talk(str(node.get_meta("id")))
	elif action == "brazier":
		_light_brazier(node)
	elif action == "chest":
		_open_chest(node)
	elif action == "jar":
		_break_jar(node)
	elif action == "fountain":
		_use_fountain()
	elif action == "tent":
		_use_tent()
	elif action == "save":
		_save_book()
	elif action == "gate2":
		_gate2()
	elif action == "crystal":
		_touch_crystal(str(node.get_meta("id")))
	elif action == "pet":
		_pet_dog(node)
	elif action == "end":
		_end_chapter()


func _barco_mats() -> int:
	var n: int = 0
	for f in ["cedro", "brea", "lino"]:
		if State.flags.has(f):
			n += 1
	return n


func _talk(id: String) -> void:
	var lines: Array = []
	if id == "papa":
		if State.flags.has("dinner"):
			lines = [["Papá", "Descansa, campeón. Mañana será otro día."]]
		else:
			lines = [["Papá", "Ey, campeón. ¿Ya has vuelto del cole? Luego en la cena me cuentas."], ["Aris", "Vale, papá."]]
	elif id == "mama":
		if State.flags.has("dinner"):
			lines = [["Mamá", "Buenas noches, cariño. Que duermas bien."]]
		else:
			lines = [["Mamá", "¡Hola, cariño! La cena casi está. Cuando huelas que está lista, pasa al comedor."], ["Aris", "Vale, mamá."]]
	elif id == "curete":
		lines = [
			["Curete", "Tres fuegos antiguos. Uno donde el sol se acuesta, otro donde despierta... y otro tan alto que solo llega quien trepa."],
			["Curete", "Y habla bajito, que las arpías tienen buen oído."],
		]
		State.flags["curete"] = true
	elif id == "anciano":
		if State.flags.has("sello"):
			lines = [["Anciano", "Tenéis el sello. Volved a la puerta de la cueva... y volved enteros, que el pan se enfría."]]
		else:
			lines = [
				["Anciano", "Un forastero... y una cabra que no deja de mirar mi pan. Bienvenidos a Melisia, muchacho."],
				["Aris", "Gracias. Estoy un poco... perdido. Un hombre con armadura, en el bosque, me habló de una cueva y de tres fuegos."],
				["Anciano", "Los fuegos. Los encendió mi abuelo y los apagaron las arpías. Y la cueva... de allí sale a veces un llanto que ni los truenos tapan."],
				["Anciano", "Los Curetes llevan siglos golpeando sus escudos para cubrirlo. Nadie sabe por quién llora."],
				["Aris", "¿Y por qué no entra nadie?"],
				["Anciano", "Porque la puerta tiene cuatro huecos. Los fuegos son tres. El cuarto es un sello, y lo guardamos aquí desde antes de que yo tuviera barba."],
				["Amaltea", "Esa marca... la he visto antes. Creo."],
				["Anciano", "Qué cosa más rara. Mi abuela hablaba de una cabra que no envejecía."],
				["Amaltea", "Qué cosas dice la gente. Yo soy una joven de aspecto saludable."],
				["Anciano", "No entrego un sello a un desconocido, muchacho. Pero mi nieta Nika conoce el monte mejor que nadie. Si ella confía en ti..."],
			]
	elif id == "aldeana":
		if not State.flags.has("sudadera_joke"):
			State.flags["sudadera_joke"] = true
			lines = [["Aldeana", "Perdona la pregunta, forastero... ¿Por qué vas vestido con un saco con capucha?"], ["Aris", "...Es una sudadera."], ["Aldeana", "Ah. Y esos zapatos... parecen hechos de nube."], ["Aris", "Son deportivas."], ["Amaltea", "Con más pedigrí que cualquier cosa que lleváis por aquí."]]
		else:
			lines = [["Aldeana", "El agua de la fuente del este sienta de maravilla. Dicen que cura hasta el mal humor."]]
	elif id.begins_with("huso_"):
		if not State.flags.has(id):
			State.flags[id] = true
			for n in get_tree().get_nodes_in_group("portals"):
				if str(n.get_meta("id", "")) == id:
					n.queue_free()
			var sp: Node = zone.get_node_or_null("Spindle_" + id.substr(5))
			if sp != null:
				sp.queue_free()
			var got: int = 0
			for k in ["a", "b", "c"]:
				if State.flags.has("huso_" + k):
					got += 1
			var msg: String = "¡Has recogido un huso de oro! (%d de 3)" % got
			if got >= 3:
				var gate: Node3D = zone.get_node_or_null("LinoGate") as Node3D
				if gate != null:
					(gate.get_node("Col") as CollisionShape3D).set_deferred("disabled", true)
					var gtw := gate.create_tween()
					gtw.tween_property(gate, "position:y", gate.position.y - 4.0, 2.0)
					gtw.tween_callback(gate.queue_free)
				msg = "Los tres husos están contigo. En algún lugar del laberinto, una verja de madera se abre."
			_show_hint(msg, 4.0)
			return
		lines = [["", "Ya tienes este huso."]]
	elif id == "lino_cartel":
		lines = [["", "Un cartel de madera, escrito con letra apretada:"], ["", "«Los tres husos de mi telar se los llevó el viento a los pasillos de lino. Quien me los devuelva se llevará el mejor lino de Creta. —La Tejedora»"], ["Amaltea", "Y el viento no se molestó ni en dejar un mapa."]]
	elif id == "tejedora":
		if State.flags.has("lino"):
			lines = [["Tejedora", "Que el viento os sea favorable, y las velas, firmes."]]
		else:
			State.flags["lino"] = true
			lines = [["Tejedora", "¡Mis husos! Hacía una eternidad que mis manos no tenían qué hacer. Llevad el lino que quisierais, y más."], ["Tejedora", "Este lino aguanta el viento de dos mares. Hilé este rollo la noche que oí hablar de un libro que cambiaba de página sin que nadie lo leyese."], ["Aris", "¿Un libro?"], ["Tejedora", "Habladurías de tejedora, muchacho. Lo que se hila a medianoche suele ser mentira. Suele."], ["", "¡Has conseguido: Lino de vela! (Materiales del barco: %d de 3)" % _barco_mats()]]
			if _barco_mats() >= 3:
				lines.append(["Nika", "¡Los tres! Cedro, brea y lino. Cirbas se va a poner como loco."])
	elif id == "cedro_arbol":
		if State.flags.has("cedro"):
			lines = [["", "El cedro susurra con el viento. Ya tienes su rama."]]
		else:
			State.flags["cedro"] = true
			lines = [["", "El cedro es más viejo que el puerto, que la aldea... quizá que el mar. Su madera huele a miel y a resina."], ["Aris", "Con permiso. Solo una rama."], ["Amaltea", "Si el árbol protesta, que conste que fue idea tuya."], ["", "Una rama cae suavemente en tus manos. ¡Has conseguido: Madera de cedro! (Materiales del barco: %d de 3)" % _barco_mats()], ["Nika", "Hay un portal brillante en una esquina de la cima: te baja directo al puerto. No hace falta saltar."]]
	elif id.begins_with("marea_"):
		_turn_wheel(int(id.trim_prefix("marea_")))
		return
	elif id == "tablilla_marea":
		lines = [["", "Una tablilla de coral grabada: «CUATRO PUERTAS CIERRAN EL AGUA. CADA RUEDA MUEVE SU PUERTA Y A LA VECINA DE DELANTE. LA ÚLTIMA SOLO SE MUEVE A SÍ MISMA.»"], ["Nika", "Y las luces de arriba dicen cuáles están abiertas. Qué considerado."], ["Amaltea", "Yo pensaba que las mareas se mandaban solas. Esto es trampa."]]
	elif id == "concha_triton":
		if State.flags.has("arrecife_compuertas"):
			lines = [["", "La concha gigante vibra con un canto grave. Aún permanece cerrada: Nereo espera a quien supere las pruebas del mar."], ["Amaltea", "O sea, que quedan deberes."]]
		else:
			lines = [["", "Una concha de varios pisos de altura, cerrada a cal y canto. Detrás se oye un canto lejano, como de caracola."], ["Aris", "Primero tendremos que pasar las compuertas."]]
	elif id == "tablilla_concha":
		lines = [["", "Tres grabados en nácar: UNA CONCHA QUE CANTA. UN ABISMO QUE SUBE Y BAJA. UNA PINZA QUE GUARDA LA PUERTA."], ["", "«TRES PRUEBAS PARA LLEGAR HASTA EL VIEJO. QUIEN LAS SUPERE, QUE ENTRE SIN MIEDO.»"], ["Nika", "Un cartel con tres avisos y ninguna pista. Típico."]]
	elif id == "concha_madre":
		await _play_song()
		return
	elif id.begins_with("shell_"):
		_touch_shell(int(id.substr(6)))
		return
	elif id == "rey_cangrejo":
		await _rey_wake()
		return
	elif id == "nereo_trono":
		await _nereo_wake()
		return
	elif id == "santuario":
		await _santuario()
		return
	elif id == "isla_arco":
		lines = [["", "Un arco de piedra gris, alto como tres hombres. Entre sus pilares tiembla una luz dorada que no proyecta sombras."], ["Aris", "Es la luz del dibujo de la página."], ["Amaltea", "Y no nos deja pasar. Qué educada."], ["", "En la piedra, a la altura de tu pecho, hay una hendidura con forma de página. Ahora mismo, el arco no responde."], ["Nika", "Habrá que buscar la manera de abrirlo. Esta isla guarda algo, y no quiere que lo cojan a la primera."]]
	elif id == "isla_menhir":
		lines = [["", "Letras antiguas, talladas a mano y pulidas por el viento: «QUIEN LLEGA POR EL MAR NO ES EXTRAÑO. QUIEN SE LLEVA ALGO, SÍ.»"], ["Aris", "Ese tipo de cartel que nadie lee hasta que es tarde."], ["", "Más abajo, con letra más pequeña: «EL MAR PARIÓ A LA LUNA. LA LUNA, AL SOL QUE LA ALCANZA. DESPIERTA A CADA UNO EN SU ORDEN.»"], ["Nika", "Hay tres piedras con gemas junto al camino. Mar, luna y sol."], ["Amaltea", "Y yo que creía que los acertijos eran cosa de esfinges."]]
	elif id.begins_with("isla_rune_"):
		_touch_rune(id.trim_prefix("isla_rune_"))
		return
	elif id == "talos_dormido":
		if State.flags.has("talos_done"):
			lines = [["", "Donde dormía Talos solo queda una plataforma de piedra, caliente aún, y un reguero de ícor dorado ya seco."]]
		else:
			lines = [["", "Un gigante de bronce, sentado y encogido sobre una plataforma, con las manos sobre las rodillas. Del tobillo derecho asoma un clavo del grosor de un brazo."], ["Amaltea", "No lo despertéis. De hecho, no lo miréis fijamente."], ["Nika", "Respira. Ese clavo es lo único que le sella el ícor. Si lo sacamos, despertará... pero también será vulnerable."], ["Aris", "Estamos aquí por la luz del arco. Y la luz está detrás de él."]]
			await _run_dialog(lines)
			var tidx: int = await _choose("¿Tirar del clavo y despertar a Talos?", ["Tirar del clavo", "Retroceder"])
			if tidx == 0:
				await _talos_wake()
			return
	elif id == "barco_camp":
		if State.flags.has("nauplio_isla"):
			await _barco_zarpar()
			return
		if State.flags.has("barco_visto"):
			lines = [["", "La Melisa cabecea suavemente aunque no haya agua. O quizá es la brisa."], ["Amaltea", "Zarpar aún no. Falta saber hacia dónde."]]
		else:
			State.flags["barco_visto"] = true
			lines = [["", "Subes a cubierta. La madera huele a cedro y a brea fresca."], ["", "En tu mochila, la Página suelta de Nauplio vibra un instante. Al sacarla, el papel está en blanco... y, despacio, aparece un trazo de tinta: una costa, y una luz muy pequeña."], ["Amaltea", "Eso no estaba antes."], ["Aris", "Creo que es una isla."], ["Nika", "Nauplio sabrá de qué isla se trata. Habrá que hablar con él en el puerto."]]
	elif id == "puerta_norte":
		lines = [["", "Un desprendimiento de rocas cierra el camino del norte. Detrás, el sendero se pierde entre pinos."], ["Nika", "Lleva al puerto de Amnisos. Se abrirá cuando haya paz en las Forjas, eso decía mi abuelo."]]
	elif id == "nauplio":
		if State.flags.has("barco_visto") and not State.flags.has("nauplio_isla"):
			State.flags["nauplio_isla"] = true
			lines = [["Nauplio", "¿Un barco con velas de lino de la Tejedora? Entonces el viejo mar vuelve a tener quien lo escuche."], ["Aris", "La página mostró una costa, y una luz pequeña."], ["Nauplio", "Una luz sobre una costa que no está en ningún mapa... Hay una isla de la que solo hablan los que han estado a punto de ahogarse. La llaman la Isla que Guarda."], ["Nauplio", "No puedo llevaros yo: las rodillas, ya sabes. Pero cuando el viento sople a favor, el libro os dirá cuándo zarpar."], ["Amaltea", "Qué bien. Misterio con retraso."]]
		elif State.flags.has("barco_listo"):
			lines = [["Nauplio", "Cirbas ha hecho milagros. Id, muchacho: el mar os espera."]]
		else:
			lines = [["Nauplio", "Cedro, brea y lino. Ese es el trato, y el mar no tiene prisa."], ["Nauplio", "Si tu libro responde a las islas, yo quiero estar vivo para verlo."]]
	elif id == "pescadora":
		lines = [["Pescadora", "Antes de las tormentas, las redes volvían llenas. Ahora vuelven con piedras que cantan."]]
	elif id == "mercader_p":
		lines = [["Mercader", "Aceite, vino, telas de las islas. Del otro lado del agua viene todo lo bueno, y casi nada llega ya."]]
	elif id == "nina_p":
		lines = [["Niña", "Los marineros dicen que hay una isla donde las estrellas se caen de noche. ¿Tú las has visto?"], ["Aris", "Todavía no."]]
	elif id == "posadero":
		lines = [["Posadero", "La Posada del Delfín tiene camas, sopa y silencio. Las cuatro cosas más caras del mundo."]]
	elif id == "marinero_p":
		lines = [["Marinero", "Mi barca lleva tres semanas sin salir. El mar está raro, como si escuchara."]]
	elif id == "templete":
		lines = [["", "Un templete de columnas blancas. El tridente de la estatua gotea, aunque lleva semanas sin llover."], ["Amaltea", "Mejor no tocar nada del vecino del mar."]]
	elif id == "derrumbe":
		lines = [["", "Un montón de rocas enormes cierra el sendero del este, justo donde acaba la fuente."], ["Aris", "Parece reciente. Pesan demasiado para moverlas."], ["Amaltea", "Y fíjate: están calientes. Las rocas, digo. Qué cosas."]]
	elif id == "tablilla_caminos":
		lines = [["", "Un cartel de madera con tres flechas pintadas a mano:"], ["", "OESTE (naranja): Marismas de Brea. Brea de pino.   ESTE (azul): Campos de Lino. Lino de vela.   SURESTE (verde): Monte de los Cedros. Madera de cedro."], ["Nika", "Cada sendero termina en un portal con una columna de luz del mismo color. No tiene pérdida."]]
	elif id == "pastor":
		lines = [["Pastor", "Mis cabras llevan desde anoche mirando hacia la cueva y sin comer. Y la tuya también mira, ¿te has fijado?"], ["Amaltea", "Yo miro lo que me da la gana."]]
	elif id == "aldeano":
		lines = [["Aldeano", "Anoche volví a oír el llanto. Mi mujer dice que es el viento."], ["Aldeano", "El viento no hipa."]]
	elif id == "curete_camp":
		var tl: int = int(State.flags.get("tent_lv", 1))
		if State.flags.has("barco_quest") and not State.flags.has("barco_listo"):
			if _barco_mats() >= 3:
				await _play_barco()
				return
			var falta: Array = []
			for pair in [["cedro", "cedro de monte alto"], ["brea", "brea de pino"], ["lino", "lino de vela"]]:
				if not State.flags.has(pair[0]):
					falta.append(pair[1])
			lines = [["Cirbas", "El esqueleto del barco ya tiene quilla. Me faltan %d cosas: %s." % [falta.size(), ", ".join(falta)]], ["Cirbas", "Nauplio sabrá dónde buscarlas. Y la lista que te dio, ¿la tienes?"]]
		elif State.flags.has("barco_listo"):
			lines = [["Cirbas", "El barco está listo. Cuando sepáis hacia dónde, yo me encargo de que flote."]]
			if tl >= 2:
				lines.append(["Cirbas", "Y si queréis, en mi taller refuerzo vuestro equipo."])
		elif tl < 4:
			lines = [["Cirbas", "La tienda aguanta, pero con dracmas puedo mejorarla: más lona, más mantas, mejor sueño. Habla con la tienda cuando quieras."], ["Amaltea", "Y que haya paja para mí."]]
		else:
			lines = [["Cirbas", "Esta tienda ya es un palacio. Si vienen más manos al campamento, habrá trabajo para todos."]]
		if tl >= 2:
			await _run_dialog(lines)
			await _workshop()
			return
	elif id == "brontes":
		if State.flags.has("forja_done"):
			lines = [["Brontes", "Id al campamento. En cuanto me despeje los brazos, el yunque será vuestro."]]
		else:
			lines = [["Brontes", "No te acerques a Campe, pequeño. Su cola parte columnas."]]
	elif id == "steropes":
		if State.flags.has("forja_done"):
			lines = [["Steropes", "Os seguimos en cuanto salgáis. Y recordad: el puerto, al norte."]]
		else:
			lines = [["Steropes", "Si te oye gritar, te trae un regalo. Con dientes."]]
	elif id == "arges":
		if State.flags.has("forja_done"):
			lines = [["Arges", "Qué raro es no oír cadenas. Casi las echo de menos."]]
		else:
			lines = [["Arges", "Con una sola vista se ven muchas cosas, y ninguna buena."]]
	elif id == "brontes_camp":
		if not State.flags.has("forja_camp"):
			State.flags["forja_camp"] = true
			await _run_dialog([["Brontes", "Ya tengo yunque, martillo y tres hermanos que no callan. Trae dracmas y forjaremos equipo digno."], ["Amaltea", "Qué gente tan útil."]])
		await _shop("Forja de Brontes", [["item", "espada_ciclope", 220], ["item", "yelmo_ciclope", 160], ["item", "escudo_ciclope", 200], ["item", "coraza_ciclope", 260]], "Brontes")
		return
	elif id == "tejedora_camp":
		if not State.flags.has("tejedora_camp_vista"):
			State.flags["tejedora_camp_vista"] = true
			await _run_dialog([["Tejedora", "Me quedó lino de sobra y ningún telar donde tejerlo. Aquí hay hogueras, gente y una cabra con opiniones. Me quedo."], ["Amaltea", "Bienvenida. Las opiniones son gratis."], ["Tejedora", "Mis hierbas no. Pero para vosotros, precio de amigos."]])
		await _shop("Provisiones de la Tejedora", [["cons", "pocion", 20], ["cons", "eter", 30], ["cons", "elixir", 70]], "Tejedora")
		return
	elif id == "steropes_camp":
		if not State.flags.has("steropes_camp_vista"):
			State.flags["steropes_camp_vista"] = true
			await _run_dialog([["Steropes", "Yo trabajo el trueno: armas ligeras y rápidas. Dicen que en el norte hay un puerto con un marino que busca un libro; no es asunto mío, pero el viento no deja de repetirlo."]])
		await _shop("Armas de Steropes", [["item", "daga_relampago", 180], ["item", "lanza_rayo", 240]], "Steropes")
		return
	elif id == "arges_camp":
		if not State.flags.has("arges_camp_vista"):
			State.flags["arges_camp_vista"] = true
			await _run_dialog([["Arges", "Es la primera hoguera que me calienta en siglos. Me gusta. Aunque la cabra me mira raro."], ["Amaltea", "Es mi mirada normal."], ["Arges", "Yo trabajo la ceniza: cosas que paran la magia. Si me traéis dracmas, claro."]])
		await _shop("Taller de Arges", [["item", "escudo_ceniza", 190], ["item", "tunica_ceniza", 230]], "Arges")
		return
	elif id == "nino":
		lines = [["Niño", "¡Qué cabra más bonita! Tiene cara de saber cosas."], ["Amaltea", "Este niño tiene muy buen ojo."]]
	if lines.is_empty():
		return
	await _run_dialog(lines)
	if id == "anciano" and not State.flags.has("sello"):
		State.flags["elder_met"] = true
		await _play_recruit()
	if id == "curete":
		_show_hint("Enciende los tres fuegos antiguos para abrir la cueva", 6.0)
		_autosave()


# ---------- Cinematicas ----------

func _play_curete() -> void:
	State.flags["curete_cine"] = true
	var cur: Node3D = zone.get_node_or_null("Curete")
	if cur == null:
		return
	var cp: Vector3 = cur.position
	_cine_start()
	player.position = Vector3(1.6, Zones.ground_y(1.6, 40.2) + 1.1, 40.2)
	player.velocity = Vector3.ZERO
	companion.position = Vector3(0.1, Zones.ground_y(0.1, 41.9), 41.9)
	_face(player, cp.x - 1.6, cp.z - 40.2)
	_face(companion, cp.x - 0.1, cp.z - 41.9)
	var gy0: float = Zones.ground_y(0, 42)
	_cset(Vector3(-4.0, gy0 + 2.2, 47.0), Vector3(1.0, gy0 + 1.3, 40.0))
	await _cd([["", "El bosque de Creta huele a resina, a tomillo y a tierra mojada. Entre los helechos, algo se mueve."]])
	await _ccam(Vector3(-1.4, gy0 + 1.7, 44.6), Vector3(3.4, gy0 + 1.3, 38.0), 2.4)
	if not cine_skip:
		await _cw(0.5)
	_face(cur, 1.6 - cp.x, 40.2 - cp.z)
	await _cd([
		["Curete", "¡Chist! Baja la voz, forastero."],
		["Aris", "¿Por qué? ¿Quién nos va a oír?"],
		["Curete", "Las arpías. Vigilan este bosque y no soportan ni el ruido ni las visitas."],
		["Amaltea", "Mira qué amable es el vecindario."],
		["Curete", "Si te ven, te persiguen. Corre o planta cara, tú sabrás. Pero no te dejes arrinconar."],
		["Curete", "Al fondo, en el monte, hay una cueva sellada con una puerta de piedra. Solo se abre con tres fuegos antiguos."],
		["Curete", "Uno donde el sol se acuesta. Otro donde despierta. Y otro tan alto que ni las arpías se molestan en vigilarlo."],
		["Amaltea", "Eso último suena a mi terreno."],
		["Aris", "¿Y qué hay dentro de la cueva?"],
		["Curete", "Algo que nadie debe oír llorar."],
	])
	State.flags["curete"] = true
	_cine_end()
	_show_hint("No hay caminos: solo huellas entre los árboles. Explora el bosque", 6.0)
	_autosave()


func _play_village() -> void:
	State.flags["village_seen"] = true
	_cine_start()
	_cset(Vector3(-20.0, 10.0, 64.0), Vector3(0, 1.5, 30.0))
	await _ccam(Vector3(18.0, 6.5, 46.0), Vector3(0, 2.0, 10.0), 5.0)
	await _cd([
		["", "Melisia: casas blancas, puertas azules y olivos por todas partes. Huele a pan recién hecho."],
		["Amaltea", "Pan. Hay pan. No me mires así: yo ya había decidido que este sitio me caía bien."],
		["Aris", "Qué raro... Nadie ha levantado la vista. Es como si no nos hubieran visto llegar."],
		["Amaltea", "O como si llevaran mucho tiempo sin esperar a nadie."],
		["Aris", "Vamos a echar un vistazo. Con cuidado."],
	])
	_cine_end()
	_show_hint("Explora la aldea y habla con la gente", 6.0)
	_autosave()


const TENT_HP := [0, 15, 35, 70, 9999]
const TENT_MP := [0, 4, 10, 20, 9999]
const TENT_COST := [0, 0, 40, 120, 300]


const UP_MAX := 5


# Taller de Cirbas: refuerza el equipo puesto (arma +2 ATK, resto +1 DEF por nivel)
func _workshop() -> void:
	while true:
		var opts: Array = []
		var refs: Array = []
		for p in State.party:
			for sl in ["weapon", "helmet", "armor", "shield"]:
				var id: String = str(p.equip[sl])
				if id == "" or not State.ITEMS.has(id):
					continue
				var lv: int = int(State.flags.get("up_" + id, 0))
				if lv >= UP_MAX:
					continue
				refs.append(id)
				opts.append("%s: %s  nv %d → %d  (%d dr.)" % [p.fname, State.ITEMS[id]["name"], lv, lv + 1, 50 * (lv + 1)])
		if refs.is_empty():
			await _run_dialog([["Cirbas", "No veo nada que reforzar. Equipad algo desde el MENÚ, o ya está todo al máximo."]])
			return
		opts.append("Salir")
		var pick: int = await _choose("Taller de Cirbas  |  Dracmas: %d" % State.dracmas, opts)
		if pick >= refs.size() or pick < 0:
			return
		var iid: String = str(refs[pick])
		var lv2: int = int(State.flags.get("up_" + iid, 0))
		var cost: int = 50 * (lv2 + 1)
		if State.dracmas < cost:
			await _run_dialog([["Cirbas", "Me faltan dracmas para el material (%d). Vuelve con la bolsa más llena." % cost]])
			continue
		State.dracmas -= cost
		State.flags["up_" + iid] = lv2 + 1
		for q in State.party:
			State.refresh(q)
		ui.queue_redraw()
		await _run_dialog([["Cirbas", "¡Listo! «%s» queda como nuevo. Mejor que nuevo." % str(State.ITEMS[iid]["name"])]])
		_autosave()


func _use_tent() -> void:
	var lv: int = int(State.flags.get("tent_lv", 0))
	if lv == 0:
		await _run_dialog([["", "La tienda está rota: faltan varas y la lona se cae a trozos. Alguien con buenas manos podría arreglarla."]])
		return
	while true:
		lv = int(State.flags.get("tent_lv", 1))
		var opts: Array = []
		var rest_txt: String = "Descansar (+%d PV, +%d PM)" % [TENT_HP[lv], TENT_MP[lv]]
		if lv >= 4:
			rest_txt = "Descansar (vida y PM al máximo)"
		opts.append(rest_txt)
		if lv < 4:
			opts.append("Mejorar tienda: %d dracmas" % TENT_COST[lv + 1])
		opts.append("Salir")
		var pick: int = await _choose("Tienda nivel %d  |  Dracmas: %d" % [lv, State.dracmas], opts)
		if pick == 0:
			for p in State.party:
				p.hp = mini(p.max_hp, p.hp + TENT_HP[lv])
				p.mp = mini(p.max_mp, p.mp + TENT_MP[lv])
			var tw := create_tween()
			tw.tween_property(fade, "color:a", 1.0, 0.5)
			await tw.finished
			await _wait(0.5)
			var tw2 := create_tween()
			tw2.tween_property(fade, "color:a", 0.0, 0.5)
			await tw2.finished
			ui.queue_redraw()
			await _run_dialog([["", "Duermes un rato junto al fuego. Te sientes mejor."]])
			_autosave()
			return
		elif pick == 1 and lv < 4:
			var cost: int = TENT_COST[lv + 1]
			if State.dracmas < cost:
				await _run_dialog([["", "No tienes suficientes dracmas (%d). Los enemigos del bosque sueltan algunas." % cost]])
			else:
				State.dracmas -= cost
				State.flags["tent_lv"] = lv + 1
				Zones.camp_tent(zone, lv + 1)
				ui.queue_redraw()
				await _run_dialog([["Cirbas", "¡Hecho! Mira qué tienda más digna. Ahora se descansa mejor."]])
				_autosave()
		else:
			return


func _play_elder_report() -> void:
	var el: Node3D = zone.get_node_or_null("Anciano")
	if el == null:
		return
	State.flags["elder_report"] = true
	_cine_start()
	var ep: Vector3 = el.position
	player.position = Vector3(ep.x + 1.5, 1.1, ep.z + 7.0)
	player.velocity = Vector3.ZERO
	_face(player, ep.x - player.position.x, ep.z - player.position.z)
	if companion != null:
		companion.position = player.position + Vector3(-1.6, -0.9, 0.8)
		_face(companion, ep.x - companion.position.x, ep.z - companion.position.z)
	_face(el, player.position.x - ep.x, player.position.z - ep.z)
	_cine_nika(player.position + Vector3(-3.0, -1.1, 0.0), ep)
	_cset(Vector3(ep.x + 6.0, 2.6, ep.z + 9.5), Vector3(ep.x, 1.5, ep.z + 2.5))
	await _cd([
		["Anciano", "Los vigías vieron huir a las arpías esta mañana. Dime, forastero, ¿es verdad?"],
		["Aris", "La gran arpía ya no volverá a molestar a nadie."],
		["Anciano", "Tantos años con miedo... Melisia os debe más de lo que puede pagar."],
		["Anciano", "Y ahora el derrumbe del camino de la fuente está despejado. Ese sendero lleva a las Forjas, un lugar del que nadie vuelve desde hace generaciones."],
		["Nika", "Abuelo, voy a acompañarlos. No solo hasta la cueva: hasta donde haga falta."],
		["Anciano", "Lo sabía desde el día que cogiste ese arco. Ve, hija. Pero piensa en el monte, no en el miedo."],
		["Nika", "Alguien tiene que mantener con vida a este chico... y lejos de mi delantal a su cabra."],
		["Amaltea", "Sigo diciendo que es una muestra de cariño."],
		["Anciano", "Id con los dioses. Que la luz de Melisia os acompañe en este viaje."],
	])
	_cine_end()
	_show_hint("El camino al este, junto a la fuente, ya está libre", 6.0)
	_autosave()


func _play_nauplio() -> void:
	var nau: Node3D = zone.get_node_or_null("Nauplio")
	if nau == null:
		return
	State.flags["nauplio_met"] = true
	_cine_start()
	var np: Vector3 = nau.position
	player.position = Vector3(0.0, 1.1, np.z + 6.0)
	player.velocity = Vector3.ZERO
	_face(player, np.x - player.position.x, np.z - player.position.z)
	if companion != null:
		companion.position = player.position + Vector3(-1.6, -0.9, 0.8)
		_face(companion, np.x - companion.position.x, np.z - companion.position.z)
	_face(nau, player.position.x - np.x, player.position.z - np.z)
	_cine_nika(player.position + Vector3(1.6, -1.1, 1.2), np)
	_cset(Vector3(-5.0, 2.4, np.z + 4.0), Vector3(np.x, 1.5, np.z))
	await _cd([
		["Nauplio", "Quietos ahí. Esa cara de no haber dormido... y ese libro bajo el brazo. Hacía años que no veía uno igual."],
		["Aris", "¿Este libro? ¿Lo conoce?"],
		["Nauplio", "Conozco el papel. Una tormenta me dejó una hoja suelta en cubierta, hace ya mucho. La letra no es de nadie que yo sepa. Toma, mírala."],
		["", "Aris recibe una página gastada. Al acercarla al libro, el papel se calienta un instante... y se enfría de golpe."],
		["Amaltea", "Ay. No me mires así. Yo solo estoy aquí por el paisaje."],
		["Nauplio", "No me debes explicaciones, muchacho. Quédatela. A mí ya me pesa la vista, pero a ti quizá te sirva."],
		["Aris", "¿Y su barco? Parece..."],
		["Nauplio", "Partido por la mitad. Un golpe de mar, un mal día. Aquí no queda nadie que sepa hacer uno nuevo, ni madera que valga."],
		["Nika", "En el campamento tenemos a Cirbas, que es carpintero. Si le consigues los materiales, quizá..."],
		["Nauplio", "Cedro de monte alto, brea de pino viejo y lino para la vela. Y sé dónde: la brea, en las marismas al OESTE, siguiendo la costa bajo los acantilados. El lino, en los campos al ESTE, pasado el mercado. Y el cedro, en el monte más alto del SURESTE: allí solo llega quien salta."],
		["Nauplio", "Mira hacia los extremos del puerto cuando caiga el sol: cada sendero tiene una luz que se ve desde lejos. Y hay un cartel junto al camino por el que habéis llegado."],
		["Nauplio", "Cuando tengáis las tres, el mar será vuestro. Y quizá las islas respondan a tu libro, muchacho."],
	])
	State.flags["pagina"] = true
	State.flags["barco_quest"] = true
	_cine_end()
	_show_hint("Nuevo: Página suelta y Lista del barco (MENÚ > Mochila > Clave)", 7.0)
	_autosave()


func _play_curete_exit() -> void:
	State.flags["curete_joined"] = true
	_cine_start()
	var gy: float = Zones.ground_y(0.0, -29.0)
	player.position = Vector3(0.0, gy + 1.1, -29.0)
	player.velocity = Vector3.ZERO
	companion.position = Vector3(-1.4, gy, -29.6)
	_face(player, 0.0, 1.0)
	_face(companion, 0.7, 1.0)
	var cur: Node3D = Companion.person(Color(0.62, 0.45, 0.22), "Cirbas")
	cur.name = "CureteCamp"
	cur.position = Vector3(9.0, Zones.ground_y(9.0, -16.0), -16.0)
	zone.add_child(cur)
	_cine_nika(Vector3(-2.8, gy, -29.2), Vector3(1.5, gy, -26.0))
	_cset(Vector3(0.0, gy + 2.6, -23.0), Vector3(0.0, gy + 1.4, -30.0))
	await _cd([["", "Una luz dorada os escupe fuera de la cueva. Entre los árboles reluce algo metálico: alguien se acerca, mirando atrás a cada paso."]])
	await _cwalk(cur, Vector3(1.5, Zones.ground_y(1.5, -26.0), -26.0), 4.0)
	await _cd([
		["Curete", "¡No ataquéis! Soy yo... el del bosque. El que os mandó bajar la voz."],
		["Aris", "¡Curete! ¿Qué haces aquí?"],
		["Nika", "¿Ese es el del escudo? Lo oí golpear desde la aldea durante años."],
		["Curete", "Os esperaba. Vi caer a la gran arpía... y el bosque entero respiró. Hacía años que no lo oía respirar."],
		["Curete", "Mis hermanos Curetes se fueron hace mucho. Yo me quedé golpeando el escudo, solo, por si acaso. Dentro de esa cueva duerme algo que hay que proteger, y yo ya no podía hacerlo solo."],
		["Aris", "Por cierto, no sé cómo te llamas. \"Curete\" es el nombre de tu pueblo, ¿no?"],
		["Curete", "Sí... los Curetes. Yo me llamo Cirbas. Soy buen carpintero y mejor herrero."],
		["Cirbas", "Una cosa más: mientras estabais dentro, he apartado todas las piedras que cerraban el camino junto a la fuente de la aldea. Ya podéis pasar hacia el este."],
		["Amaltea", "¡Qué manitas! Pues ven con nosotros, Cirbas. Tenemos un campamento: fuego, sitio de sobra y una cabra encantadora."],
		["Cirbas", "¿Un campamento? ...Iré. Tomad mi casco; ya no me hace falta esconderme."],
	])
	State.give_item("casco_bronce")
	await _cd([["", "¡Has recibido: Casco de bronce! Equípalo desde el MENÚ."]])
	await _cwalk(cur, Vector3(8.0, Zones.ground_y(8.0, -20.0), -20.0), 2.5)
	cur.queue_free()
	_cine_end()
	_show_hint("Cirbas irá al campamento. Abre el MENÚ y usa el cuerno cuando quieras", 7.0)
	_autosave()


func _barco_zarpar() -> void:
	var first_isla: bool = not State.flags.has("isla_llegada")
	var lines: Array = []
	if first_isla:
		lines = [["", "La Página de Nauplio vibra en tu mochila. La costa dibujada ya no está quieta: parece cabecear con el oleaje."], ["Amaltea", "El viento ha cambiado. Hasta yo lo noto, y soy una cabra."]]
	elif State.flags.has("talos_done") and not State.flags.has("arrecife_llegada"):
		lines = [["", "La Página se reescribe sola, con tinta color turquesa: una gran concha, un mar claro y una palabra: NEREO."], ["Nauplio", "Eso es un arrecife, y de los traicioneros. Yo llevo el timón; vosotros, los ojos bien abiertos."], ["Amaltea", "Huelo sal vieja. Más vieja que yo, y mira que es difícil."]]
	else:
		lines = [["", "La Melisa espera, con la vela recogida."]]
	await _run_dialog(lines)
	var dests: Array = ["Isla que Guarda"]
	var ids: Array = ["isla"]
	if State.flags.has("talos_done"):
		dests.append("Arrecife de Nereo")
		ids.append("arrecife")
	dests.append("Todavía no")
	var idx: int = await _choose("¿Adónde zarpar?", dests)
	if idx >= ids.size():
		return
	var dest: String = str(ids[idx])
	if dest == "isla" and first_isla:
		await _play_viaje()
	elif dest == "arrecife" and not State.flags.has("arrecife_llegada"):
		await _play_viaje_arrecife()
	else:
		_travel(dest, false)


# Mueve el barco y a la tripulacion a la vez que la camara los sigue.
func _sail(boat: Node3D, to: Vector3, dur: float, crew: Array, cam_a: Vector3, cam_b: Vector3, look: Vector3) -> void:
	var p0: Vector3 = boat.position
	var apply := func(t: float) -> void:
		var p: Vector3 = p0.lerp(to, t)
		boat.position = p
		boat.rotation.z = sin(p.z * 0.35) * 0.025
		for c in crew:
			(c[0] as Node3D).position = p + (c[1] as Vector3)
		_cset(p + cam_a.lerp(cam_b, t), p + look)
	if cine_skip:
		apply.call(1.0)
		return
	var tw := create_tween()
	tw.tween_method(apply, 0.0, 1.0, dur)
	while tw.is_running() and not cine_skip:
		await get_tree().process_frame
	if cine_skip:
		tw.kill()
	apply.call(1.0)


func _play_viaje() -> void:
	_cine_start()
	await _cfade(1.0, 0.8)
	_load_zone("isla")
	var env: Environment = null
	for we in zone.find_children("*", "WorldEnvironment", true, false):
		env = (we as WorldEnvironment).environment
	if env != null:
		env.fog_density = 0.02
	var boat: Node3D = Puerto._boat(zone, Vector3(0, -0.35, -300.0), 180.0, 12.0, 4.0, null, false)
	boat.name = "Melisa"
	var dy: float = 1.15
	var nk: Node3D = _cine_nika(Vector3(0.9, 0, 0), Vector3(0, 0, 100))
	var crew: Array = [[player, Vector3(-0.8, dy + 1.1, 3.0)], [companion, Vector3(0.1, dy, 4.3)]]
	if nk != null:
		crew.append([nk, Vector3(1.0, dy, 2.0)])
	_face(player, 0.0, 1.0)
	if companion != null:
		_face(companion, 0.0, 1.0)
	var p0 := Vector3(0, -0.35, -300.0)
	for c in crew:
		(c[0] as Node3D).position = p0 + (c[1] as Vector3)
	_cset(p0 + Vector3(8.0, 3.6, -3.0), p0 + Vector3(0, 2.2, 3.0))
	await _cfade(0.0, 1.2)
	await _cd([
		["Nika", "Nunca había visto el mar tan quieto."],
		["Amaltea", "El mar de las historias siempre está quieto. Justo antes."],
		["Aris", "¿Antes de qué?"],
		["Amaltea", "No lo sé. Me ha salido solo."],
	])
	await _sail(boat, Vector3(0, -0.35, -170.0), 7.0, crew, Vector3(8.0, 3.6, -3.0), Vector3(-7.0, 3.0, 4.0), Vector3(0, 2.2, 3.0))
	await _cd([
		["", "Aris saca la Página. La costa dibujada se ha acercado un dedo, igual que el barco al horizonte."],
		["Nika", "Llevamos horas sin ver una gaviota."],
		["Amaltea", "Las gaviotas tienen más sentido común que nosotros."],
	])
	await _sail(boat, Vector3(0, -0.35, -70.0), 7.0, crew, Vector3(-7.0, 3.0, 4.0), Vector3(0.0, 3.0, 12.0), Vector3(0, 2.4, 3.0))
	if env != null:
		if cine_skip:
			env.fog_density = 0.004
		else:
			var ftw := create_tween()
			ftw.tween_property(env, "fog_density", 0.004, 3.0)
			await ftw.finished
	_cset(Vector3(0, 4.0, -64.0), Vector3(0, 6.0, 40.0))
	await _cd([
		["Aris", "Ahí está. La luz."],
		["Nika", "La niebla no se ha levantado... se ha apartado."],
		["Amaltea", "Esas piedras en fila... me suenan. Me suenan muchísimo, que es peor."],
		["Aris", "¿De antes del libro?"],
		["Amaltea", "De antes de todo. Eso es lo que me da miedo."],
	])
	await _sail(boat, Vector3(0, -0.35, -22.0), 6.0, crew, Vector3(9.0, 3.4, -4.0), Vector3(9.0, 3.4, -4.0), Vector3(0, 2.2, 5.0))
	await _cfade(1.0, 0.8)
	boat.position = Vector3(0, -0.35, -22.0)
	boat.rotation.z = 0.0
	if nk != null:
		nk.position = Vector3(1.6, 0, 6.0)
		_face(nk, 0.0, 1.0)
	player.position = Vector3(0, 1.1, 10.0)
	player.velocity = Vector3.ZERO
	_place_companion()
	_face(player, 0.0, 1.0)
	_cset(Vector3(-6.0, 2.6, -2.0), Vector3(0, 2.0, 24.0))
	State.flags["isla_llegada"] = true
	yaw = PI
	await _cd([["", "Echan el ancla. La arena es plateada, como si alguien la hubiera lavado con luna."]])
	await _cfade(0.0, 1.0)
	await _cd([
		["Nika", "Pisamos tierra que ningún mapa conoce."],
		["Aris", "Y alguien ha puesto piedras en fila para recibirnos."],
		["Amaltea", "O para advertirnos. Yo siempre dudo."],
	])
	var bt := create_tween().set_loops()
	bt.tween_property(boat, "position:y", -0.23, 2.0).set_trans(Tween.TRANS_SINE)
	bt.tween_property(boat, "position:y", -0.43, 2.4).set_trans(Tween.TRANS_SINE)
	_cine_end()
	_show_hint("Explora la isla. Al fondo del camino brilla una luz", 7.0)
	_autosave()


func _play_barco() -> void:
	_cine_start()
	player.position = Vector3(-8.0, 1.1, -7.0)
	player.velocity = Vector3.ZERO
	_face(player, -8.0, -7.0)
	if companion != null:
		companion.position = Vector3(-6.5, 0, -5.5)
		_face(companion, -9.0, -9.0)
	_cine_nika(Vector3(-9.4, 0.0, -4.6), Vector3(-17, 0, -15))
	_cset(Vector3(-4.5, 3.2, -3.0), Vector3(-15.5, 1.2, -14.0))
	await _cd([
		["Aris", "Cirbas, lo tenemos todo: cedro, brea y lino."],
		["Cirbas", "...Dioses. Cedro de monte alto, brea fraguada sola y un lino que huele a lluvia. Con esto hasta yo hago un barco decente."],
		["Amaltea", "¿Solo decente?"],
		["Cirbas", "Vale, bueno. Uno magnífico. Dadme unos días y no me hagáis preguntas."],
	])
	fade.color = Color(0, 0, 0, 0)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.8)
	await tw.finished
	Astillero.build(zone, true)
	await _cd([["", "Pasan tres días de sierra, martillo y brea. Se oye a Cirbas tararear canciones que ya nadie recuerda."]])
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 1.0)
	await tw2.finished
	_cset(Vector3(-5.0, 3.5, -4.0), Vector3(-17.0, 2.2, -15.0))
	await _cd([
		["Cirbas", "Aquí la tenéis. Doce varas de proa a popa, casco de cedro, calafateada con la brea y vela de lino. Aguantaría el mar de Poseidón en uno de sus días malos."],
		["Nika", "Es preciosa."],
		["Amaltea", "Yo propongo llamarla «La Cabra Orgullosa»."],
		["Cirbas", "Ya tiene nombre: la Melisa, como las abejas de la cueva. Y la cabra, a bordo, ocupa su sitio como los demás."],
		["Aris", "¿Y hacia dónde?"],
		["Cirbas", "Eso lo decide el libro, no yo. Yo solo hago que flote."],
	])
	State.flags["barco_listo"] = true
	Zones.interact(zone, Vector3(-11.5, 0, -11.0), "talk", "barco_camp", "EXAMINAR", "")
	_cine_end()
	_show_hint("¡La Melisa está lista! Examínala junto al astillero del campamento", 7.0)
	_autosave()


func _play_curete_camp() -> void:
	State.flags["tent_built"] = true
	_cine_start()
	player.position = Vector3(1.5, 1.1, 5.5)
	player.velocity = Vector3.ZERO
	companion.position = Vector3(-0.7, 0, 6.2)
	_face(player, -1.5, -13.0)
	_face(companion, 0.7, -13.0)
	var cur: Node3D = Companion.person(Color(0.62, 0.45, 0.22), "Cirbas")
	cur.name = "CureteCamp"
	cur.position = Vector3(-6.2, 0, -2.2)
	zone.add_child(cur)
	_cset(Vector3(-2.0, 2.6, 4.0), Vector3(-8.0, 1.4, -5.0))
	await _cd([
		["Cirbas", "Ya estoy aquí. Esa tienda rota puede volver a ser una tienda; dadme un momento."],
		["", "Cirbas trabaja un buen rato con martillo y cuerdas... y la tienda se levanta de nuevo."],
	])
	State.flags["tent_lv"] = 1
	Zones.camp_tent(zone, 1)
	cur.position = Vector3(-4.6, 0, -2.6)
	cur.rotation.y = deg_to_rad(-40.0)
	Zones.interact(zone, cur.position, "talk", "curete_camp", "HABLAR", "")
	await _cd([
		["Cirbas", "Ya está. Podéis descansar en ella: duerme uno y se repone. Con dracmas puedo ampliarla para que se descanse mejor."],
		["Aris", "Gracias, Cirbas."],
	])
	_cine_end()
	_show_hint("Acércate a la tienda y toca TIENDA para descansar o mejorarla", 7.0)
	_autosave()


func _play_camp_first() -> void:
	State.flags["camp_seen"] = true
	_cine_start()
	player.position = Vector3(0.0, 1.1, 7.0)
	player.velocity = Vector3.ZERO
	companion.position = Vector3(-1.6, 0, 6.6)
	_face(player, 0.0, -1.0)
	_face(companion, 1.0, -1.0)
	_cset(Vector3(0.0, 3.2, 13.0), Vector3(0.0, 1.2, 2.0))
	await _cd([
		["Amaltea", "Ta-chán. Bienvenido al campamento: un rincón seguro que el cuerno abre solo para nosotros."],
		["Aris", "Esto es... de verdad una locura. Aunque, para ser un campamento, está bastante vacío."],
		["Amaltea", "Por eso voy a hacerte un pequeño recorrido. Será corto, te lo prometo."],
	])
	await _ccam(Vector3(2.0, 2.6, 4.0), Vector3(0.0, 0.6, 0.0), 2.2)
	await _cd([["Amaltea", "Esta es la hoguera. Nunca se apaga, hagas lo que hagas. Es lo único que funciona bien por aquí."]])
	await _ccam(Vector3(-1.0, 3.2, 3.0), Vector3(-8.0, 1.2, -6.0), 2.4)
	if int(State.flags.get("tent_lv", 0)) >= 1:
		await _cd([["Amaltea", "Y esa es la tienda: aquí se descansa y se recuperan fuerzas. Con dracmas se puede mejorar."]])
	else:
		await _cd([
			["Amaltea", "Y eso del fondo era una tienda. Ahora es más bien... una idea de tienda."],
			["Aris", "Parece que la hubiera pisado un toro."],
			["Amaltea", "No me mires a mí. Cuando esté arreglada, podréis descansar y recuperar fuerzas aquí."],
		])
	await _ccam(Vector3(2.0, 2.4, 3.0), Vector3(6.0, 1.0, -4.0), 2.2)
	await _cd([
		["Amaltea", "Y ahí, sobre esa piedra plana, hay sitio de sobra. ¿No traías un libro contigo?"],
		["Aris", "Sí... apareció a mi lado en la playa, brillando. No sé si es buena idea soltarlo."],
		["Amaltea", "Déjalo ahí. Cada vez que quieras guardar tu viaje, vuelve al campamento y pasa una página: el libro recordará todo lo que hayas hecho."],
	])
	var stand: Node3D = Zones.camp_book(zone)
	stand.scale = Vector3(0.01, 0.01, 0.01)
	var ptw := create_tween()
	ptw.tween_property(stand, "scale", Vector3(1, 1, 1), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _cw(1.0)
	await _cd([
		["", "Aris deja el libro sobre la piedra. Las páginas brillan con una luz cálida."],
		["Aris", "Vale... Entonces para guardar tengo que volver aquí, al campamento."],
		["Amaltea", "Exacto. Y, Aris... este sitio necesita tu ayuda. Hay que arreglarlo y darle vidilla: tienda, herramientas, quizá algún vecino."],
		["Amaltea", "Yo sola con un cuerno no puedo. Tú, con dracmas y buen ánimo, sí."],
		["Aris", "Cuenta conmigo."],
		["Amaltea", "Toma, unas provisiones que guardo aquí: dos frasquitos de poción y uno de éter."],
		["", "Has recibido: 2 Pociones y 1 Éter. Los encontrarás en el MENÚ, pestaña Bolsa."],
	])
	State.add_cons("pocion", 2)
	State.add_cons("eter", 1)
	_cine_end()
	_show_hint("Para guardar la partida, toca el libro del campamento", 7.0)


func _walk_legs(a: Node3D, moving: bool, t: float, amp: float) -> void:
	var legs: Array = a.get_meta("legs", []) as Array
	for i in legs.size():
		var lg := legs[i] as Node3D
		if lg == null:
			continue
		var tgt: float = sin(t * 9.0 + float(i % 2) * PI + float(i / 2) * PI * 0.5) * amp if moving else 0.0
		lg.rotation.x = lerpf(lg.rotation.x, tgt, 0.3)


func _update_wander(delta: float) -> void:
	var tnow: float = Time.get_ticks_msec() / 1000.0
	var pp: Vector3 = player.global_position
	for n in get_tree().get_nodes_in_group("wander"):
		var a := n as Node3D
		if a == null:
			continue
		var home: Vector3 = a.get_meta("home") as Vector3
		var r: float = float(a.get_meta("r"))
		var sp: float = float(a.get_meta("sp"))
		var wait: float = float(a.get_meta("wait", 0.0))
		var moving: bool = false
		if wait > 0.0:
			a.set_meta("wait", wait - delta)
			var hd: Node3D = a.get_node_or_null("Rig/Head") as Node3D
			if hd != null:
				hd.rotation.x = lerpf(hd.rotation.x, 0.35 + sin(tnow * 2.0 + float(a.get_meta("ph"))) * 0.08, 0.1)
		else:
			var tg: Vector3 = a.get_meta("tgt", home) as Vector3
			var d: Vector3 = tg - a.position
			d.y = 0.0
			if d.length() < 0.25:
				a.set_meta("wait", randf_range(1.5, 5.0))
				var ang: float = randf() * TAU
				var rad: float = randf() * r
				a.set_meta("tgt", home + Vector3(cos(ang) * rad, 0, sin(ang) * rad))
			else:
				var yaw: float = atan2(d.x, d.z)
				a.rotation.y = lerp_angle(a.rotation.y, yaw, minf(1.0, delta * 4.0))
				a.position += d.normalized() * sp * delta
				moving = true
		_walk_legs(a, moving, tnow, 0.5)
	for n in get_tree().get_nodes_in_group("dogs"):
		var dg := n as Node3D
		if dg == null:
			continue
		var home2: Vector3 = dg.get_meta("home") as Vector3
		var to_p: Vector3 = pp - dg.position
		to_p.y = 0.0
		var dist: float = to_p.length()
		var mv: bool = false
		var tail := dg.get_meta("tail") as Node3D
		if dist < 16.0 and dist > 1.7:
			var spd: float = 5.0 if dist > 5.0 else 3.0
			dg.rotation.y = lerp_angle(dg.rotation.y, atan2(to_p.x, to_p.z), minf(1.0, delta * 8.0))
			dg.position += to_p.normalized() * spd * delta
			mv = true
		elif dist <= 1.7:
			dg.rotation.y = lerp_angle(dg.rotation.y, atan2(to_p.x, to_p.z), minf(1.0, delta * 8.0))
		elif dist > 24.0 and dg.position.distance_to(home2) > 1.0:
			var back: Vector3 = home2 - dg.position
			back.y = 0.0
			dg.rotation.y = lerp_angle(dg.rotation.y, atan2(back.x, back.z), minf(1.0, delta * 4.0))
			dg.position += back.normalized() * 3.0 * delta
			mv = true
		_walk_legs(dg, mv, tnow * 1.6, 0.7)
		if tail != null:
			var happy: bool = dist < 8.0
			tail.rotation.y = sin(tnow * (22.0 if happy else 6.0)) * (0.7 if happy else 0.25)


func _pet_dog(dg: Node3D) -> void:
	var parent := dg.get_parent() as Node3D
	var lines: Array = [["", "Te agachas y rascas al perrito tras las orejas. Mueve la cola tan fuerte que se le va el cuerpo entero."], ["Aris", "¡Qué bueno eres! ¿Quién es un buen chico?"], ["", "El perro te lame la mano y se tumba panza arriba para que sigas. Te sientes mejor."]]
	if State.flags.has("dog_petted"):
		lines = [["", "El perrito cierra los ojos y suspira feliz mientras lo acaricias."]]
	State.flags["dog_petted"] = true
	if parent != null:
		for k in 6:
			var h := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.09
			sm.height = 0.18
			h.mesh = sm
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(1.0, 0.35, 0.5)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			h.material_override = m
			h.position = dg.position + Vector3(randf_range(-0.4, 0.4), 1.3, randf_range(-0.4, 0.4))
			parent.add_child(h)
			var tw := create_tween()
			tw.tween_property(h, "position:y", h.position.y + 1.4, 1.6)
			tw.parallel().tween_property(m, "albedo_color:a", 0.0, 1.6)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tw.tween_callback(h.queue_free)
	await _run_dialog(lines)


func _gate2() -> void:
	if not State.flags.has("gate2_open"):
		State.flags["gate2_open"] = true
		await _run_dialog([
			["", "Una puerta colosal, mucho más alta que cualquier casa. Sobre ella, un único ojo grabado brilla como una brasa."],
			["Aris", "Esto no lo ha hecho nadie normal. Mira el tamaño de esa puerta."],
			["", "Del otro lado llegan golpes lentos y profundos. Cada uno hace temblar las piedras."],
			["Amaltea", "Yo propongo no llamar. Ni tocar. Ni mirar mucho."],
			["", "El ojo parpadea. Las hojas de la puerta se abren solas, lentas, soltando una bocanada de aire ardiente."],
		])
	await _travel("forja")


func _update_forja() -> void:
	var pp: Vector3 = player.global_position
	if pp.z < -56.0 and not State.flags.has("campe_seen") and not State.defeated.has("campe") and not cine_active and not in_battle:
		State.flags["campe_seen"] = true
		_run_dialog([
			["", "Al fondo, tres gigantes de un solo ojo, encadenados a las vigas. Delante, enroscada sobre sí misma, una criatura de escamas verdes abre un ojo."],
			["Brontes", "¡Atrás, pequeños! Esa es Campe, la carcelera. Lleva siglos sin dormir y no sabe lo que es la piedad."],
			["Aris", "¿Cíclopes? ¿Encadenados?"],
			["Arges", "Cada día que pasa pesan más las cadenas..."],
			["Nika", "Pues habrá que quitárselas. Con permiso de la lagarta."],
			["Amaltea", "Yo propongo hablar. Con tacto. Y desde bastante lejos."],
		])


func _campe_defeated() -> void:
	_cine_start()
	player.position = Vector3(0.0, 1.1, -86.0)
	player.velocity = Vector3.ZERO
	_face(player, 0.0, -1.0)
	if companion != null:
		companion.position = Vector3(-1.3, 0.0, -85.0)
		_face(companion, 0.0, -1.0)
	_cine_nika(Vector3(2.0, 0.0, -85.0), Vector3(0, 0, -101.0))
	_cset(Vector3(0.0, 5.5, -80.0), Vector3(0.0, 4.5, -101.0))
	await _cd([
		["", "Campe cae con un rugido que hace llover polvo del techo. De su cinturón se suelta un aro con tres llaves de bronce."],
		["Aris", "Estas deben de ser."],
	])
	Forja.free_cyclopes(zone)
	await _cd([
		["", "Los grilletes se abren uno a uno. Las cadenas caen con un estruendo de campana."],
		["Brontes", "...Hacía tanto que no sentía mis propios brazos. Soy Brontes, el Trueno. Os debemos más de lo que podemos pagar."],
		["Steropes", "Yo soy Steropes, el Relámpago. Y ese que llora de alegría es Arges, el Resplandor."],
		["Arges", "No lloro. Es la ceniza, que se me mete en el ojo."],
		["Aris", "¿Quién os encerró aquí?"],
		["Brontes", "El soberano de los cielos de entonces. Temía lo que forjáramos: un arma capaz de derribarlo. Y tenía razón."],
		["Amaltea", "Un arma... para alguien que aún duerme en una cuna."],
		["Steropes", "¿Una cuna? ...Hueles a miel, cabrita. Y a alguien muy pequeño."],
		["Amaltea", "Hay cosas que no sé explicar todavía."],
		["Brontes", "Entonces escucha: aún no es la hora del rayo. Le falta un metal que no se encuentra en Creta. Guarda esta esquirla; chispea cuando está cerca de lo que busca."],
		["Brontes", "Y toma esta espada. El bronce zumba como el aire antes de una tormenta."],
	])
	State.give_item("espada_trueno")
	State.flags["rayo"] = true
	await _cd([["", "¡Has conseguido: Espada del trueno y Esquirla de rayo! Míralas en el MENÚ."]])
	await _cd([
		["Nika", "Ya no tenéis casa, ¿verdad? En nuestro campamento hay hoguera, sitio de sobra y un carpintero que no calla."],
		["Arges", "¿Un herrero siempre es bien recibido?"],
		["Aris", "Un herrero como vosotros, aún más."],
		["Steropes", "Una cosa más antes de ir. El ojo de la puerta ya no mira al valle: mira al norte, hacia un puerto donde aún cruzan barcos hacia las islas."],
		["Steropes", "Los vientos hablan de un marino que lleva años buscando un libro como el que lleváis encima."],
		["Aris", "¿Mi libro?"],
		["Steropes", "Los vientos hablan, muchacho. A veces se equivocan. A veces no."],
	])
	State.flags["ciclopes_joined"] = true
	State.flags["forja_done"] = true
	_cine_end()
	_show_hint("Los cíclopes irán al campamento. Abre el MENÚ y usa el cuerno cuando quieras", 7.0)
	_autosave()


func _touch_rune(id: String) -> void:
	if State.flags.has("isla_arco"):
		return
	isla_seq.append(id)
	Isla.set_rune(zone, id, true)
	var ok: bool = true
	for i in isla_seq.size():
		if str(isla_seq[i]) != str(Isla.SEQ[i]):
			ok = false
	if not ok:
		isla_seq = []
		for k in Isla.SEQ:
			Isla.set_rune(zone, str(k), false)
		_show_hint("Las gemas se apagan. El orden no era ese. Relee el menhir.", 4.0)
		return
	if isla_seq.size() == Isla.SEQ.size():
		State.flags["isla_arco"] = true
		_show_hint("Las tres gemas arden a la vez y el arco se abre.", 4.0)
		Isla.open_arch(zone)
		return
	_show_hint("La gema se enciende... (%d de 3)" % isla_seq.size(), 2.5)


func _touch_crystal(id: String) -> void:
	if State.flags.has("cave_door"):
		return
	cave_seq.append(id)
	Cave.set_crystal(zone, id, true)
	var ok: bool = true
	for i in cave_seq.size():
		if str(cave_seq[i]) != str(Cave.SEQ[i]):
			ok = false
	if not ok:
		cave_seq = []
		for k in Cave.SEQ:
			Cave.set_crystal(zone, str(k), false)
		_show_hint("Los cristales se apagan de golpe. El orden no era ese. Mira los símbolos de la pared.", 4.0)
		return
	if cave_seq.size() == Cave.SEQ.size():
		State.flags["cave_door"] = true
		_show_hint("Los tres cristales vibran y la puerta de piedra se abre.", 4.0)
		var door: Node3D = zone.get_node_or_null("CaveDoor") as Node3D
		if door != null:
			(door.get_node("Col") as CollisionShape3D).set_deferred("disabled", true)
			var tw := door.create_tween()
			tw.tween_property(door, "position:y", door.position.y - 11.0, 2.5)
			tw.tween_callback(door.queue_free)
		return
	_show_hint("El cristal se enciende... (%d de 3)" % cave_seq.size(), 2.5)


func _update_crumble(delta: float, t: float, pp: Vector3) -> void:
	# Piedras que se desmoronan sobre la lava
	for n in get_tree().get_nodes_in_group("crumble"):
		var cr := n as StaticBody3D
		var cp2: Vector3 = cr.global_position
		var dn: float = float(cr.get_meta("down"))
		if dn > 0.0:
			dn -= delta
			cr.set_meta("down", dn)
			if dn <= 0.0:
				cr.visible = true
				cr.get_child(1).set_deferred("disabled", false)
				cr.set_meta("t", 0.0)
			continue
		var top_y: float = cp2.y + float(cr.get_meta("half", 0.8))
		var on: bool = absf(pp.x - cp2.x) < 1.7 and absf(pp.z - cp2.z) < 1.7 and pp.y > top_y + 0.1 and pp.y < top_y + 2.4
		var ct: float = float(cr.get_meta("t"))
		ct = ct + delta if on else maxf(0.0, ct - delta * 0.5)
		cr.set_meta("t", ct)
		cr.position.x += sin(t * 60.0) * 0.01 * minf(1.0, ct)
		if ct > 0.9:
			cr.visible = false
			cr.get_child(1).set_deferred("disabled", true)
			cr.set_meta("down", 3.5)


func _update_checkpoints(drop: float) -> void:
	var pp: Vector3 = player.global_position
	# Puntos de control en las zonas de descanso
	for n in get_tree().get_nodes_in_group("cedro_cp"):
		var c: Vector3 = (n as Node3D).global_position
		if Vector2(pp.x - c.x, pp.z - c.z).length() < 3.6 and absf(pp.y - c.y - 0.9) < 1.6 and player.is_on_floor():
			if cedro_cp.distance_to(c + Vector3(0, 1.1, 0)) > 1.0:
				cedro_cp = c + Vector3(0, 1.1, 0)
				if c.y > 1.0:
					_show_hint("Punto de control alcanzado.", 2.5)
	# Caida al vacio: vuelta al ultimo descanso
	if pp.y < cedro_cp.y - drop and not cine_active:
		player.global_position = cedro_cp + Vector3(0, 0.3, 0)
		player.velocity = Vector3.ZERO
		_show_hint("¡Has caído! Vuelves al último descanso.", 2.5)
		var tw0 := create_tween()
		fade.color = Color(1, 1, 1, 0.5)
		tw0.tween_property(fade, "color:a", 0.0, 0.5)


func _update_flames(delta: float, t: float, pp: Vector3) -> void:
	# Chorros de fuego intermitentes
	for n in get_tree().get_nodes_in_group("flames"):
		var fl := n as Node3D
		var ph: float = fmod(t + float(fl.get_meta("phase")), 3.6)
		var on: bool = ph > 2.4
		var warn: bool = ph > 1.8 and not on
		var jet := fl.get_node("Jet") as Node3D
		jet.scale = jet.scale.lerp(Vector3(1, 1, 1) if on else Vector3(0.05, 0.05, 0.05) if not warn else Vector3(0.25, 0.25, 0.25), minf(1.0, delta * 18.0))
		if on and hurt_cd <= 0.0 and Vector2(pp.x - fl.global_position.x, pp.z - fl.global_position.z).length() < 1.5 and absf(pp.y - fl.global_position.y) < 3.0:
			hurt_cd = 1.4
			for p in State.party:
				p.hp = maxi(1, p.hp - maxi(2, int(p.max_hp * 0.1)))
			var away: Vector3 = Vector3(pp.x - fl.global_position.x, 0, pp.z - fl.global_position.z).normalized()
			player.global_position += away * 1.8 + Vector3(0, 0.2, 0)
			player.velocity = Vector3.ZERO
			_show_hint("¡Fuego! Cruza cuando se apaguen las llamas.", 2.5)
			var tw := create_tween()
			fade.color = Color(0.9, 0.3, 0.0, 0.4)
			tw.tween_property(fade, "color:a", 0.0, 0.5)


func _update_lino(delta: float) -> void:
	var pp: Vector3 = player.global_position
	var t: float = Time.get_ticks_msec() / 1000.0
	hurt_cd = maxf(0.0, hurt_cd - delta)
	_update_flames(delta, t, pp)
	if pp.z < 41.0 and not State.flags.has("lino_hint") and not cine_active:
		State.flags["lino_hint"] = true
		_run_dialog([["Amaltea", "Un laberinto de lino. Qué manera tan elegante de perderse."], ["Nika", "Recuerda los pasillos que ya probaste. Y no pises donde salten llamas."]])


func _update_brea(delta: float) -> void:
	var pp: Vector3 = player.global_position
	var t: float = Time.get_ticks_msec() / 1000.0
	hurt_cd = maxf(0.0, hurt_cd - delta)
	_update_crumble(delta, t, pp)
	_update_checkpoints(4.5)
	# Pozas de brea: frenan
	var slow: bool = false
	if pp.y < 1.6 and player.is_on_floor():
		for n in get_tree().get_nodes_in_group("tar"):
			var c: Vector3 = (n as Node3D).global_position
			var hs: Vector3 = n.get_meta("half")
			if absf(pp.x - c.x) < hs.x and absf(pp.z - c.z) < hs.z:
				slow = true
	speed_mul = lerpf(speed_mul, 0.45 if slow else 1.0, minf(1.0, delta * 8.0))
	_update_flames(delta, t, pp)
	# Pistas y jefe
	if pp.z < 44.0 and pp.z > 38.0 and not State.flags.has("brea_hint") and not cine_active:
		State.flags["brea_hint"] = true
		_run_dialog([["Nika", "Mira las llamas: avisan antes de salir, se ponen rojas. Cruza justo cuando se apaguen."], ["Amaltea", "Y no te pares en las piedras oscuras, que se hunden. Es una opinión de cabra."]])
	if pp.z < -44.0 and not State.flags.has("golem_seen") and not State.defeated.has("golem") and not cine_active and not in_battle:
		State.flags["golem_seen"] = true
		_run_dialog([["", "En el centro del pantano, una montaña de brea negra se incorpora. Dos ojos naranjas se abren despacio."], ["Amaltea", "Eso no es una poza. Eso es un vecino."], ["Aris", "Lo que nos hace falta está justo debajo de él."]])


func _golem_defeated() -> void:
	_cine_start()
	player.position = Vector3(0.0, 1.1, -54.0)
	player.velocity = Vector3.ZERO
	_face(player, 0.0, -1.0)
	if companion != null:
		companion.position = Vector3(-1.4, 0.0, -53.0)
		_face(companion, 0.0, -1.0)
	_cine_nika(Vector3(1.8, 0.0, -53.0), Vector3(0, 0, -66.0))
	_cset(Vector3(0.0, 4.5, -48.0), Vector3(0.0, 1.5, -66.0))
	await _cd([
		["", "El golem se deshace en un charco humeante. Donde estaba queda un bloque de brea negra, aún tibio."],
		["Nika", "Brea de pino viejo... y se ha fraguado sola. Mi abuelo lo llamaba oro de marinero."],
		["Amaltea", "Pues ese 'oro' huele a calcetín quemado."],
	])
	State.flags["brea"] = true
	_cine_end()
	_show_hint("¡Has conseguido: Brea de pino! (Materiales del barco: %d de 3)" % _barco_mats(), 6.0)
	_autosave()


# Tienda del campamento: stock = [[tipo ("item" o "cons"), id, precio], ...]
func _shop(title: String, stock: Array, who: String) -> void:
	while true:
		var opts: Array = []
		for e in stock:
			var nm: String = ""
			var tag: String = ""
			if e[0] == "item":
				nm = str(State.ITEMS[e[1]]["name"])
				if State.inventory.has(str(e[1])):
					tag = "  (ya lo tienes)"
			else:
				nm = str(State.CONSUMABLES[e[1]]["name"])
				tag = "  (tienes %d)" % int(State.cons.get(str(e[1]), 0))
			opts.append("%s: %d dracmas%s" % [nm, int(e[2]), tag])
		opts.append("Salir")
		var pick: int = await _choose("%s  |  Dracmas: %d" % [title, State.dracmas], opts)
		if pick >= stock.size():
			return
		var it: Array = stock[pick]
		var price: int = int(it[2])
		if it[0] == "item" and State.inventory.has(str(it[1])):
			await _run_dialog([[who, "Ese ya lo tienes. Equípalo desde el MENÚ."]])
		elif State.dracmas < price:
			await _run_dialog([[who, "Te faltan dracmas (%d). Los enemigos suelen soltar algunas." % price]])
		elif it[0] == "cons" and int(State.cons.get(str(it[1]), 0)) >= State.MAX_STACK:
			await _run_dialog([[who, "No te caben más."]])
		else:
			State.dracmas -= price
			if it[0] == "item":
				State.give_item(str(it[1]))
			else:
				State.add_cons(str(it[1]), 1)
			ui.queue_redraw()
			_autosave()


func _turn_wheel(i: int) -> void:
	if State.flags.has("arrecife_compuertas"):
		return
	Arrecife.spin_wheel(zone, i)
	for g in Arrecife.WHEELS[i]:
		reef_gates[g] = not bool(reef_gates[g])
		Arrecife.set_gate(zone, int(g), bool(reef_gates[g]))
	var all_open: bool = true
	for g in reef_gates:
		if not bool(g):
			all_open = false
	if all_open:
		State.flags["arrecife_compuertas"] = true
		Zones.portal(zone, Vector3(0, 0, Arrecife.CONCH_Z - 12.0), "concha", "Entrar en la gran concha", Color(0.5, 0.9, 1.0))
		_show_hint("Las cuatro compuertas están abiertas. La calzada llega hasta la gran concha", 5.0)
		_autosave()


func _play_viaje_arrecife() -> void:
	_cine_start()
	await _cfade(1.0, 0.8)
	_load_zone("arrecife")
	var env: Environment = null
	for we in zone.find_children("*", "WorldEnvironment", true, false):
		env = (we as WorldEnvironment).environment
	var sky_mat: ProceduralSkyMaterial = null
	if env != null:
		env.fog_light_color = Color(0.35, 0.38, 0.46)
		env.fog_density = 0.03
		if env.sky != null:
			sky_mat = env.sky.sky_material as ProceduralSkyMaterial
		if sky_mat != null:
			sky_mat.sky_top_color = Color(0.12, 0.14, 0.2)
			sky_mat.sky_horizon_color = Color(0.3, 0.33, 0.4)
	var boat: Node3D = Puerto._boat(zone, Vector3(0, -0.55, -300.0), 180.0, 12.0, 4.0, null, false)
	boat.name = "Melisa"
	var dy: float = 1.0
	var nk: Node3D = _cine_nika(Vector3(0.9, 0, 0), Vector3(0, 0, 100))
	var nau: Node3D = Companion.person(Color(0.3, 0.45, 0.65), "Nauplio")
	zone.add_child(nau)
	var crew: Array = [[player, Vector3(-0.8, dy + 1.1, 3.0)], [companion, Vector3(0.1, dy, 4.3)], [nau, Vector3(0.0, dy, -3.8)]]
	if nk != null:
		crew.append([nk, Vector3(1.0, dy, 2.0)])
	_face(player, 0.0, 1.0)
	if companion != null:
		_face(companion, 0.0, 1.0)
	_face(nau, 0.0, 1.0)
	var p0 := Vector3(0, -0.55, -300.0)
	for c in crew:
		(c[0] as Node3D).position = p0 + (c[1] as Vector3)
	_cset(p0 + Vector3(8.0, 3.6, -3.0), p0 + Vector3(0, 2.2, 3.0))
	await _cfade(0.0, 1.2)
	await _cd([
		["Nauplio", "¡Agarraos a lo que sea! Esta tormenta no estaba en mis cartas."],
		["Nika", "¡Ni en las mías, y yo no tengo!"],
		["Amaltea", "¡Aris! ¡La página! ¡Está pintando olas!"],
		["Aris", "¡Sujétala tú, yo me agarro al mástil!"],
	])
	if env != null and not cine_skip:
		for k in 3:
			env.ambient_light_energy = 3.0
			await get_tree().create_timer(0.08).timeout
			env.ambient_light_energy = 0.7
			await get_tree().create_timer(0.25).timeout
	await _sail(boat, Vector3(0, -0.55, -190.0), 7.0, crew, Vector3(8.0, 3.6, -3.0), Vector3(-7.0, 3.0, 4.0), Vector3(0, 2.2, 3.0))
	await _cd([
		["", "El viento cambia de golpe. Las nubes se abren como una cortina y el mar queda liso, de un turquesa imposible."],
		["Nauplio", "Eso no ha sido el tiempo. Eso ha sido... una bienvenida."],
		["Amaltea", "Las bienvenidas con rayos las manda alguien con ganas de impresionar."],
	])
	if env != null:
		if cine_skip:
			env.fog_density = 0.0035
			env.fog_light_color = Color(0.8, 0.9, 0.96)
			if sky_mat != null:
				sky_mat.sky_top_color = Color(0.25, 0.5, 0.85)
				sky_mat.sky_horizon_color = Color(0.85, 0.92, 0.98)
		else:
			var ftw := create_tween().set_parallel(true)
			ftw.tween_property(env, "fog_density", 0.0035, 4.0)
			ftw.tween_property(env, "fog_light_color", Color(0.8, 0.9, 0.96), 4.0)
			if sky_mat != null:
				ftw.tween_property(sky_mat, "sky_top_color", Color(0.25, 0.5, 0.85), 4.0)
				ftw.tween_property(sky_mat, "sky_horizon_color", Color(0.85, 0.92, 0.98), 4.0)
	await _sail(boat, Vector3(0, -0.55, -80.0), 7.0, crew, Vector3(-7.0, 3.0, 4.0), Vector3(0.0, 3.0, 12.0), Vector3(0, 2.4, 3.0))
	_cset(Vector3(0, 4.0, -74.0), Vector3(0, 5.0, 60.0))
	await _cd([
		["Nika", "Mirad al fondo: una concha del tamaño de una casa."],
		["Aris", "Y una calzada que se mete en el mar. Alguien lo ha dispuesto todo."],
		["Amaltea", "Esa canción... la oigo desde aquí. Es de agua vieja, y tiene dueño."],
		["Nauplio", "Yo me quedo con la Melisa. Si algo sale mal, gritad: tengo buena voz y mal oído."],
	])
	await _sail(boat, Vector3(0, -0.55, -14.0), 6.0, crew, Vector3(9.0, 3.4, -4.0), Vector3(9.0, 3.4, -4.0), Vector3(0, 2.2, 5.0))
	await _cfade(1.0, 0.8)
	boat.position = Vector3(0, -0.55, -14.0)
	boat.rotation.z = 0.0
	if nk != null:
		nk.position = Vector3(1.6, 0, 6.0)
		_face(nk, 0.0, 1.0)
	nau.position = Vector3(0.0, 0.45, -14.0)
	player.position = Vector3(0, 1.1, 8.0)
	player.velocity = Vector3.ZERO
	_place_companion()
	_face(player, 0.0, 1.0)
	_cset(Vector3(-6.0, 2.6, -2.0), Vector3(0, 2.0, 24.0))
	State.flags["arrecife_llegada"] = true
	yaw = PI
	await _cd([["", "Nauplio echa el ancla y la Melisa se queda mecida a pocos pasos del embarcadero."]])
	await _cfade(0.0, 1.0)
	await _cd([
		["Aris", "Cuatro puertas de agua, una concha cerrada y un canto que no deja de sonar."],
		["Nika", "Empecemos por lo que esté a mano."],
	])
	var bt := create_tween().set_loops()
	bt.tween_property(boat, "position:y", -0.43, 2.0).set_trans(Tween.TRANS_SINE)
	bt.tween_property(boat, "position:y", -0.63, 2.4).set_trans(Tween.TRANS_SINE)
	_cine_end()
	_show_hint("Explora el embarcadero. Hay cuatro ruedas junto a la calzada", 7.0)
	_autosave()


func _santuario() -> void:
	var nuevos: Array = []
	for r in State.RELICS.keys():
		if State.flags.has(str(State.RELICS[r]["flag"])) and not State.flags.has(r):
			nuevos.append(r)
	var lines: Array = []
	if nuevos.is_empty():
		if State.flags.has("rel_diente") or State.flags.has("rel_pluma") or State.flags.has("rel_rayo"):
			lines = [["", "Las reliquias de vuestro viaje velan el campamento. El altar se ensancha con cada una."], ["Amaltea", "Tiene aspecto de que le cabrán más. A estas cosas les gusta llegar en grupo."]]
		else:
			lines = [["", "Un altar de piedra bajo un tejado de columnas. Parece esperar algo."]]
		await _run_dialog(lines)
		return
	if not State.flags.has("santuario_visto"):
		State.flags["santuario_visto"] = true
		lines.append(["Cirbas", "Lo levanté mientras buscabais. Un altar para lo que el libro os traiga. Cada reliquia tendrá su pedestal, y si hace falta más sitio, lo ampliamos."])
	for r in nuevos:
		State.flags[r] = true
		lines.append(["", "Dejas «%s» sobre el altar. Un pedestal se alza para recibirla y su gema se enciende. (%s para todo el grupo)" % [State.RELICS[r]["name"], State.RELICS[r]["text"]]])
	for p in State.party:
		State.refresh(p)
	Santuario.build(zone)
	await _run_dialog(lines)


var concha_seq: Array = []
var song_busy: bool = false


func _play_song() -> void:
	if State.flags.has("prueba_canto"):
		_show_hint("La concha madre calla, satisfecha.", 2.5)
		return
	if song_busy:
		return
	song_busy = true
	_show_hint("La concha madre canta: fíjate en qué conchas brillan y en qué orden", 4.0)
	for k in Concha.SEQ:
		if current_zone != "concha":
			song_busy = false
			return
		Concha.set_shell(zone, int(k), true)
		await _wait(0.8)
		Concha.set_shell(zone, int(k), false)
		await _wait(0.35)
	song_busy = false


func _touch_shell(i: int) -> void:
	if State.flags.has("prueba_canto") or song_busy:
		return
	concha_seq.append(i)
	Concha.set_shell(zone, i, true)
	var ok: bool = true
	for k in concha_seq.size():
		if int(concha_seq[k]) != int(Concha.SEQ[k]):
			ok = false
	if not ok:
		concha_seq = []
		for k2 in 4:
			Concha.set_shell(zone, k2, false)
		_show_hint("Las conchas se apagan con un quejido. Escucha de nuevo a la concha madre.", 4.0)
		return
	if concha_seq.size() == Concha.SEQ.size():
		State.flags["prueba_canto"] = true
		Concha.open_song(zone)
		_show_hint("Las cuatro conchas cantan a coro y el muro de agua se abre.", 4.5)
		_autosave()
		return
	_show_hint("La concha canta... (%d de %d)" % [concha_seq.size(), Concha.SEQ.size()], 2.0)


func _update_concha(delta: float) -> void:
	var pp: Vector3 = player.global_position
	var t: float = Time.get_ticks_msec() / 1000.0
	_update_crumble(delta, t, pp)
	_update_checkpoints(4.5)
	if pp.z > 110.0 and pp.y > -1.0 and not State.flags.has("prueba_marea"):
		State.flags["prueba_marea"] = true
		_show_hint("Has cruzado el abismo: prueba de las mareas superada", 4.0)
		_autosave()


func _rey_wake() -> void:
	if State.flags.has("prueba_rey"):
		return
	await _run_dialog([["", "Entre corales de colores duerme un cangrejo del tamaño de una casa, con una corona de espinas doradas. Una pinza cubre el camino al trono."], ["Amaltea", "Es enorme. Es muy, muy enorme. ¿Hace falta pelear?"], ["Nika", "Es la tercera prueba. Si pasamos de largo, nos parte por la mitad."]])
	var idx: int = await _choose("¿Despertar al cangrejo rey?", ["Despertarlo", "Retroceder"])
	if idx != 0:
		return
	var k: Node = zone.get_node_or_null("ReyDormido")
	if k != null:
		k.queue_free()
	for n in get_tree().get_nodes_in_group("portals"):
		if str(n.get_meta("id", "")) == "rey_cangrejo":
			n.remove_from_group("portals")
			n.queue_free()
	near_portal = null
	_spawn_enemies([["rey_cangrejo", Vector3(0, 0, Concha.ARENA_Z), ["cangrejo_rey"]]])
	var boss: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if str(e.get_meta("id", "")) == "rey_cangrejo":
			boss = e as Node3D
	if boss != null:
		_start_battle(boss)


func _rey_defeated() -> void:
	State.flags["prueba_rey"] = true
	Concha.open_throne(zone)
	await _run_dialog([["", "El cangrejo rey se retira entre burbujas, tan ofendido como una corona caída. Al fondo, el muro del trono se disuelve."], ["Amaltea", "Ha perdido la corona y la dignidad. Yo le diría que no se lo tome a pecho."], ["Nika", "Tercera prueba. Ahora el viejo."]])
	_autosave()


func _nereo_wake() -> void:
	if State.flags.has("nereo_done"):
		return
	_cine_start()
	player.position = Vector3(0.0, 1.1, Concha.THRONE_Z - 12.0)
	player.velocity = Vector3.ZERO
	_face(player, 0.0, 1.0)
	if companion != null:
		companion.position = Vector3(-1.6, 0.0, Concha.THRONE_Z - 13.0)
		_face(companion, 0.0, 1.0)
	_cine_nika(Vector3(1.8, 0.0, Concha.THRONE_Z - 13.0), Vector3(0, 0, Concha.THRONE_Z))
	_cset(Vector3(-6.0, 3.0, Concha.THRONE_Z - 15.0), Vector3(0, 3.0, Concha.THRONE_Z + 1.5))
	await _cd([
		["Nereo", "Un muchacho, una cabra y una joven con el pelo salado. Y mi arrecife entero cruzado sin pedir permiso."],
		["Aris", "Buscamos lo que guardas. El libro nos ha traído hasta aquí."],
		["Nereo", "El libro. Ya... Un viejo del mar ve pasar muchas cosas por la corriente, y las páginas que se escriben solas pesan más que las demás."],
		["Amaltea", "¿Nos estás llamando pesados?"],
		["Nereo", "Os llamo insistentes. Es peor."],
	])
	_ccam(Vector3(-3.0, 2.2, Concha.THRONE_Z - 7.0), Vector3(0, 3.6, Concha.THRONE_Z + 1.5), 2.0)
	await _cw(2.0)
	await _cd([
		["Nereo", "Guardo el Segundo Diente. El mar lo forjó antes de que su dueño naciera siquiera, y no saldrá de mis manos sin que mostréis que podéis cargar con él."],
		["Nika", "¿Antes de que su dueño naciera?"],
		["Nereo", "El mar recuerda lo que aún no ha ocurrido. Es su defecto y su gracia. Defendeos."],
	])
	var ph: Node = zone.get_node_or_null("NereoTrono")
	if ph != null:
		ph.queue_free()
	for n in get_tree().get_nodes_in_group("portals"):
		if str(n.get_meta("id", "")) == "nereo_trono":
			n.remove_from_group("portals")
			n.queue_free()
	near_portal = null
	_spawn_enemies([["nereo", Vector3(0, 0, Concha.THRONE_Z - 5.0), ["nereo"]]])
	_cine_end()
	var boss: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if str(e.get_meta("id", "")) == "nereo":
			boss = e as Node3D
	if boss != null:
		_start_battle(boss)


func _nereo_defeated() -> void:
	_cine_start()
	player.position = Vector3(0.0, 1.1, Concha.THRONE_Z - 12.0)
	player.velocity = Vector3.ZERO
	_face(player, 0.0, 1.0)
	if companion != null:
		companion.position = Vector3(-1.6, 0.0, Concha.THRONE_Z - 13.0)
		_face(companion, 0.0, 1.0)
	_cine_nika(Vector3(1.8, 0.0, Concha.THRONE_Z - 13.0), Vector3(0, 0, Concha.THRONE_Z))
	_cset(Vector3(-5.0, 2.8, Concha.THRONE_Z - 11.0), Vector3(0, 2.0, Concha.THRONE_Z - 4.0))
	await _cd([
		["Nereo", "...Bien. Hacía eras que nadie me sentaba en el suelo."],
		["Aris", "No queremos quitarte nada que no quieras darnos."],
		["Nereo", "Lo sé. Por eso lo vais a recibir. Tomad el Segundo Diente."],
	])
	State.flags["nereo_done"] = true
	State.flags["diente2"] = true
	await _cd([
		["", "Una punta de nácar y coral flota hasta tus manos, tibia como una marea."],
		["", "¡Has conseguido: Segundo Diente del Tridente!"],
		["Nereo", "Os falta el último. El mar guarda lo que no quiere que se encuentre, y allí no se llega caminando: hay que hundirse."],
		["Nika", "Hundirnos. Estupendo."],
		["Amaltea", "Con lo poco que me gusta el agua. Otra vez."],
	])
	_cine_end()
	_show_hint("El Segundo Diente está en Artefactos. Llévalo al altar del campamento", 7.0)
	_autosave()


func _talos_wake() -> void:
	_cine_start()
	player.position = Vector3(0.0, 1.1, 100.0)
	player.velocity = Vector3.ZERO
	_face(player, 0.0, 1.0)
	if companion != null:
		companion.position = Vector3(-1.6, 0.0, 99.0)
		_face(companion, 0.0, 1.0)
	_cine_nika(Vector3(1.8, 0.0, 99.0), Vector3(0, 0, 118))
	_cset(Vector3(-7.0, 3.0, 96.0), Vector3(0, 4.0, 118.0))
	await _cd([
		["Aris", "Allá voy... A la de tres."],
		["Amaltea", "Yo cuento hasta dos y salgo corriendo."],
	])
	_ccam(Vector3(-4.0, 1.4, 104.0), Vector3(0.9, 0.5, 118.0), 1.6)
	await _cw(1.8)
	await _cd([["", "El clavo sale con un chirrido que hace temblar toda la arena. De la herida mana ícor dorado."]])
	for k in 8:
		_cset(Vector3(-7.0 + randf_range(-0.3, 0.3), 3.0 + randf_range(-0.3, 0.3), 96.0), Vector3(0, 4.0, 118.0))
		await _cw(0.07)
	await _cd([
		["", "Dos ojos de fragua se abren. El gigante se pone en pie, y la sombra le cubre media arena."],
		["Talos", "NADIE... SE LLEVA... LO QUE LA ISLA GUARDA."],
		["Nika", "Habla. Genial."],
		["Amaltea", "Yo esto ya lo he vivido. O lo viviré. ¡Con el libro nunca sé!"],
		["Aris", "¡Preparaos!"],
	])
	for nm in ["TalosDormido", "TalosWall"]:
		var tn: Node = zone.get_node_or_null(nm)
		if tn != null:
			tn.queue_free()
	_spawn_enemies([["talos", Vector3(0, 0, 114.0), ["talos"]]])
	_cine_end()
	var boss: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if str(e.get_meta("id", "")) == "talos":
			boss = e as Node3D
	if boss != null:
		_start_battle(boss)


func _talos_defeated() -> void:
	_cine_start()
	player.position = Vector3(0.0, 1.1, 104.0)
	player.velocity = Vector3.ZERO
	_face(player, 0.0, 1.0)
	if companion != null:
		companion.position = Vector3(-1.6, 0.0, 103.0)
		_face(companion, 0.0, 1.0)
	_cine_nika(Vector3(1.8, 0.0, 103.0), Vector3(0, 0, 116))
	_cset(Vector3(-5.0, 3.2, 100.0), Vector3(0, 1.5, 116.0))
	await _cd([
		["", "Talos se arrodilla. Los ojos de fragua se apagan despacio, como brasas bajo ceniza."],
		["Talos", "Lo... hicisteis. Nadie... lo había hecho. Mi misión era... vigilar. Ya puedo... descansar."],
		["Aris", "No queremos robar nada. Solo necesitamos lo que guardas."],
		["Talos", "Era para quien llegara... con el mar... en la sangre. Llévalo, hijo del libro."],
	])
	State.flags["talos_done"] = true
	State.flags["diente"] = true
	await _cd([
		["", "Del pecho del gigante se desprende una punta de bronce y coral. Brilla fría en tu mano y late despacio, como un corazón."],
		["", "¡Has conseguido: Primer Diente del Tridente de Poseidón!"],
		["Amaltea", "Tres dientes tiene un tridente. Y yo que pensaba que ya habíamos acabado."],
		["Nika", "Si es de Poseidón, el mar tendrá algo que decir. Y el libro también."],
		["Aris", "Entonces, a seguir. Pero antes... descansemos."],
	])
	_cine_end()
	_show_hint("El Diente del Tridente está en el menú, en Artefactos. Volverá a pesar en el campamento", 7.0)
	_autosave()


func _update_isla2(delta: float) -> void:
	var pp: Vector3 = player.global_position
	var t: float = Time.get_ticks_msec() / 1000.0
	hurt_cd = maxf(0.0, hurt_cd - delta)
	_update_crumble(delta, t, pp)
	_update_flames(delta, t, pp)
	_update_checkpoints(4.5)


func _update_cedro(delta: float) -> void:
	var pp: Vector3 = player.global_position
	var t: float = Time.get_ticks_msec() / 1000.0
	_update_crumble(delta, t, pp)
	_update_checkpoints(7.0)
	# Rafagas de viento en el tercer tramo
	if pp.y > 26.0 and pp.y < 40.0 and not cine_active and not in_dialog:
		var ph: float = fmod(t, 6.0)
		if ph > 4.2 and ph < 5.4:
			if not State.flags.has("cedro_viento"):
				State.flags["cedro_viento"] = true
				_run_dialog([["Amaltea", "¿Eso es viento? ¡Agarrad lo que sea! Yo estoy a cuatro patas, por si sirve."]])
			player.global_position += Vector3(cos(t * 0.7), 0, sin(t * 0.7)).normalized() * 3.2 * delta
	if pp.y > 8.0 and not State.flags.has("cedro_hint"):
		State.flags["cedro_hint"] = true
		_show_hint("Los descansos guardan tu progreso. Las piedras rojizas se desmoronan: no te detengas.", 5.0)


func _update_cave(delta: float) -> void:
	var pp: Vector3 = player.global_position
	var t: float = Time.get_ticks_msec() / 1000.0
	hurt_cd = maxf(0.0, hurt_cd - delta)
	_update_crumble(delta, t, pp)
	# Trampas de pinchos: seguro / aviso / pinchos
	for n in get_tree().get_nodes_in_group("traps"):
		var tr := n as Node3D
		var ph: float = fmod(t + float(tr.get_meta("phase")), 4.0)
		var sp := tr.get_node("Spikes") as Node3D
		var plate := tr.get_node("Plate") as MeshInstance3D
		var up: bool = ph > 2.8
		sp.position.y = lerpf(sp.position.y, 0.0 if up else -1.0, minf(1.0, delta * 20.0))
		var warn: bool = ph > 2.0 and not up
		plate.material_override = Zones.mat(Color(1.0, 0.35, 0.1), 1.5) if warn else Zones.mat(Color(0.2, 0.18, 0.2))
		if up and hurt_cd <= 0.0 and absf(pp.x - tr.global_position.x) < 6.0 and absf(pp.z - tr.global_position.z) < 1.8 and pp.y < 1.3:
			hurt_cd = 1.6
			for p in State.party:
				p.hp = maxi(1, p.hp - maxi(2, int(p.max_hp * 0.12)))
			player.global_position += Vector3(0, 0.3, 4.5)
			player.velocity = Vector3.ZERO
			_show_hint("¡Pinchos! Espera a que bajen y cruza con calma.", 2.5)
			var tw := create_tween()
			fade.color = Color(0.8, 0.0, 0.0, 0.45)
			tw.tween_property(fade, "color:a", 0.0, 0.5)
	# Puntos de control
	if pp.z < Cave.wz(17.5):
		spawn_point = Vector3(0, 1.1, Cave.wz(17.0))
	elif pp.z < Cave.wz(31.5) and pp.z > Cave.wz(29.5) and State.flags.has("cave_door"):
		spawn_point = Vector3(0, 1.1, Cave.wz(30.5))
	elif pp.z > Cave.wz(36.0) and pp.z < Cave.wz(47.0) and State.flags.has("cave_door"):
		spawn_point = Vector3(0, 1.1, Cave.wz(34.0))
	# Pistas y encuentros
	if pp.z < Cave.wz(48.5) and pp.z > Cave.wz(46.5) and not State.flags.has("cave_hint1") and not cine_active:
		State.flags["cave_hint1"] = true
		_run_dialog([["Aris", "Tres cristales y tres símbolos en la pared. Seguro que el orden importa."], ["Amaltea", "Qué observador. Yo habría empezado a darles golpes."]])
	if pp.z < Cave.wz(33.0) and pp.z > Cave.wz(30.5) and not State.flags.has("cave_hint2") and not cine_active:
		State.flags["cave_hint2"] = true
		_run_dialog([["Amaltea", "Ahí abajo hay lava. Yo saltaría... bueno, tú saltarías. Yo me quedo mirando."], ["Aris", "Gracias por el apoyo."]])
	if pp.z < Cave.wz(14.5) and not State.flags.has("aelo_seen") and not State.defeated.has("boss") and not cine_active:
		State.flags["aelo_seen"] = true
		_run_dialog([["", "Entre plumas, ramas y miel, una enorme sombra se alza sobre un nido."], ["Aelo", "¡CHSSS! ¡Callaos, ratones sin plumas! ¡Vais a despertarle!"], ["Amaltea", "...¿Despertar a quién?"], ["Aelo", "¡NADIE PASA! ¡LARGO, O OS DEJO MÁS CALVOS QUE UN HUEVO!"]])


func _use_fountain() -> void:
	State.heal_all()
	await _run_dialog([["", "El agua fresca de la fuente te devuelve las fuerzas. Vida y PM restaurados."]])
	_autosave()


func _cwalk(node: Node3D, to: Vector3, dur: float) -> void:
	var model: Node3D = node.get_child(0)
	_face(node, to.x - node.position.x, to.z - node.position.z)
	if cine_skip:
		node.position = to
		return
	var tw := create_tween()
	tw.tween_property(node, "position", to, dur)
	var t: float = 0.0
	while tw.is_running() and not cine_skip:
		await get_tree().process_frame
		t += get_process_delta_time() * 10.0
		Character.animate(model, t, 1.0)
	tw.kill()
	node.position = to
	Character.animate(model, 0.0, 0.0)


func _play_recruit() -> void:
	var el: Node3D = zone.get_node_or_null("Anciano")
	if el == null:
		return
	_cine_start()
	var nika: Node3D = Companion.person(Color(0.2, 0.6, 0.35), "Nika")
	nika.name = "Nika"
	nika.position = Vector3(-14.0, 0, -22.0)
	zone.add_child(nika)
	_cset(Vector3(7.0, 2.8, -13.0), Vector3(-1.0, 1.5, -20.0))
	await _cwalk(nika, Vector3(-2.2, 0, -21.0), 3.2)
	_face(nika, el.position.x - nika.position.x, el.position.z - nika.position.z)
	_face(el, nika.position.x - el.position.x, nika.position.z - el.position.z)
	await _cd([
		["Nika", "¡Abuelo! He oído que un forastero quiere ir a la cueva. ¿Está loco?"],
		["Aris", "Es lo que me han dicho."],
		["Nika", "Ni siquiera tienes un arco."],
		["Aris", "Tengo... ¿muchas ganas?"],
		["Nika", "Con ganas no se espanta a una arpía."],
		["Amaltea", "Me gusta esta chica."],
		["Nika", "...Vale. Voy contigo, aunque sea para que no te maten delante de mí. Y por cierto, tu cabra me está comiendo el delantal."],
		["Amaltea", "Es una muestra de cariño."],
		["Anciano", "Llevad el sello. Y volved los dos de una pieza."],
		["", "Nika se une al grupo. ¡Has recibido el Sello de Melisia!"],
	])
	nika.queue_free()
	State.flags["nika"] = true
	State.flags["sello"] = true
	State.add_nika()
	_cine_end()
	_show_hint("Con el sello, la puerta de la cueva podrá abrirse", 6.0)
	_autosave()


func _skip_rect() -> Rect2:
	return Rect2(_view().x - 300.0, 24.0, 270.0, 90.0)


func _draw_skip() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	sb.border_color = Color(1, 1, 1, 0.8)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	var r: Rect2 = _skip_rect()
	skip_ui.draw_style_box(sb, r)
	skip_ui.draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.position.y + 58.0), "SALTAR >>", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 36, Color(1, 1, 1))


func _cine_start(use_cam: bool = true) -> void:
	cine_active = true
	cine_skip = false
	locked = true
	_release_touches()
	if use_cam:
		if cine_cam == null:
			cine_cam = Camera3D.new()
			add_child(cine_cam)
		cine_cam.fov = 60.0
		cine_cam.current = true
	skip_ui.visible = true
	skip_ui.queue_redraw()
	for e in get_tree().get_nodes_in_group("enemies"):
		(e as Node3D).visible = false


func _cine_nika(pos: Vector3, look: Vector3) -> Node3D:
	if not State.flags.has("nika"):
		return null
	var n: Node3D = Companion.person(Color(0.2, 0.6, 0.35), "Nika")
	n.name = "NikaCine"
	n.position = pos
	zone.add_child(n)
	_face(n, look.x - pos.x, look.z - pos.z)
	cine_extras.append(n)
	return n


func _cine_end() -> void:
	for x in cine_extras:
		if is_instance_valid(x):
			x.queue_free()
	cine_extras.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		(e as Node3D).visible = true
	if player_model != null:
		player_model.rotation.y = 0.0
	cine_active = false
	cine_skip = false
	locked = false
	camera.current = true
	skip_ui.visible = false
	ui.queue_redraw()


func _capply() -> void:
	cine_cam.global_position = cine_pos
	cine_cam.look_at(cine_look, Vector3.UP)


func _cset(pos: Vector3, look: Vector3) -> void:
	cine_pos = pos
	cine_look = look
	_capply()


func _ccam(pos: Vector3, look: Vector3, dur: float) -> void:
	var p0: Vector3 = cine_pos
	var l0: Vector3 = cine_look
	if cine_skip:
		_cset(pos, look)
		return
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		cine_pos = p0.lerp(pos, t)
		cine_look = l0.lerp(look, t)
		_capply(), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE)
	while tw.is_running() and not cine_skip:
		await get_tree().process_frame
	if cine_skip:
		tw.kill()
	_cset(pos, look)


func _cmove(node: Node, prop: String, to, dur: float) -> void:
	if cine_skip:
		node.set_indexed(prop, to)
		return
	var tw := create_tween()
	tw.tween_property(node, prop, to, dur)
	while tw.is_running() and not cine_skip:
		await get_tree().process_frame
	if cine_skip:
		tw.kill()
	node.set_indexed(prop, to)


func _cw(secs: float) -> void:
	var t: float = 0.0
	while t < secs and not cine_skip:
		await get_tree().process_frame
		t += get_process_delta_time()


func _cd(lines: Array) -> void:
	if cine_skip:
		return
	await _run_dialog(lines)


func _cfade(to_a: float, dur: float) -> void:
	await _cmove(fade, "color:a", to_a, dur)


func _face(node: Node3D, dx: float, dz: float) -> void:
	if bool(node.get_meta("fwd_pz", false)):
		node.rotation.y = atan2(dx, dz)
	else:
		node.rotation.y = atan2(-dx, -dz)


func _check_house_triggers() -> void:
	var p: Vector3 = player.global_position
	if State.flags.has("arrival") and not State.flags.has("dinner"):
		if p.x > 5.5 and p.x < 13.5 and p.z > 3.0 and p.z < 13.5 and p.y < 2.5:
			_play_dinner()
	elif State.flags.has("dinner") and not State.flags.has("book_seen"):
		if p.y > 4.0 and p.x > 5.0 and p.x < 13.5 and p.z > 1.0 and p.z < 13.5:
			_play_book()


func _play_arrival() -> void:
	State.flags["arrival"] = true
	_cine_start()
	fade.color = Color(0, 0, 0, 1)
	var door: Node3D = house_info["door"]
	door.visible = false
	player.position = Vector3(0, 1.0, 31)
	player.rotation = Vector3.ZERO
	yaw = 0.0
	pitch = -0.3
	_cset(Vector3(9, 2.4, 37), Vector3(0, 3.0, 14))
	await _cd([["", "Viernes por la tarde. El sol se esconde tras los tejados del barrio."]])
	await _cfade(0.0, 1.2)
	_ccam(Vector3(4.5, 1.7, 25.5), Vector3(0, 1.4, 18), 3.6)
	await _cmove(player, "position", Vector3(0, 1.0, 18.5), 3.4)
	await _cd([["Aris", "Otro día de cole terminado. Por fin en casa."]])
	_ccam(Vector3(0.5, 2.0, 21.5), Vector3(0, 1.6, 12), 2.4)
	await _cmove(player, "position", Vector3(0, 1.0, 10.5), 2.8)
	await _cd([["Aris", "¡Ya estoy en casa!"], ["Mamá", "¡Hola, cariño! Estoy en la cocina. Ve poniéndote cómodo."]])
	player.position = Vector3(0, 1.0, 10.5)
	player.rotation = Vector3.ZERO
	door.visible = true
	(door.get_node("Body/Col") as CollisionShape3D).disabled = false
	spawn_point = Vector3(0, 1.0, 10.5)
	yaw = 0.0
	_cine_end()
	_show_hint("Explora la casa. Mamá está en la cocina y papá en el salón", 8.0)


func _set_night() -> void:
	var env: Environment = house_info["env"]
	var sky: ProceduralSkyMaterial = house_info["sky"]
	var sun: DirectionalLight3D = house_info["sun"]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sky, "sky_top_color", Color(0.02, 0.03, 0.09), 1.5)
	tw.tween_property(sky, "sky_horizon_color", Color(0.08, 0.1, 0.22), 1.5)
	tw.tween_property(sky, "ground_horizon_color", Color(0.06, 0.07, 0.12), 1.5)
	tw.tween_property(sky, "ground_bottom_color", Color(0.02, 0.03, 0.05), 1.5)
	tw.tween_property(env, "ambient_light_color", Color(0.4, 0.42, 0.6), 1.5)
	tw.tween_property(env, "ambient_light_energy", 0.4, 1.5)
	tw.tween_property(sun, "light_energy", 0.05, 1.5)


func _play_dinner() -> void:
	State.flags["dinner"] = true
	_cine_start()
	var papa: Node3D = house_info["papa"]
	var mama: Node3D = house_info["mama"]
	await _cfade(1.0, 0.5)
	papa.position = Vector3(12.0, -0.45, 8.5)
	papa.rotation.y = -PI * 0.5
	mama.position = Vector3(6.0, -0.45, 8.5)
	mama.rotation.y = PI * 0.5
	player.position = Vector3(9.0, 0.45, 10.4)
	player.rotation = Vector3.ZERO
	_cset(Vector3(9.0, 2.7, 3.4), Vector3(9.0, 1.2, 8.6))
	await _cfade(0.0, 0.6)
	_ccam(Vector3(7.6, 2.3, 4.4), Vector3(9.0, 1.3, 8.8), 6.0)
	await _cd([
		["", "En la mesa humea una cena que huele de maravilla."],
		["Mamá", "Siéntate, Aris. ¿Qué tal el colegio hoy?"],
		["Aris", "Bien, normal. Hoy nos han devuelto el examen de historia."],
		["Papá", "¿Y bien? No nos dejes con la intriga."],
		["Aris", "Un ocho y medio. Tocaba Grecia antigua... casi me lo sabía de memoria."],
		["Mamá", "¡Ocho y medio! Qué orgullo. Lo de los dioses y los héroes siempre se te ha dado bien."],
	])
	_ccam(Vector3(10.6, 2.2, 4.8), Vector3(8.6, 1.3, 9.0), 6.0)
	await _cd([
		["Papá", "Eso es de familia. ¿Y los amigos, qué tal?"],
		["Aris", "Dani quiere que vaya el sábado a su casa a jugar."],
		["Mamá", "Claro, pero antes ordenas tu cuarto. Parece que ha pasado un huracán."],
		["Papá", "Más bien un tornado con calcetines."],
		["Aris", "¡Eh! Que está ordenado a mi manera."],
		["", "Entre risas y platos vacíos, la cena llega a su fin."],
		["Mamá", "Venga, hijo, a la cama, que ya es tarde. Yo recojo."],
		["Papá", "Descansa, campeón."],
		["Aris", "Buenas noches, papá. Buenas noches, mamá."],
	])
	await _cfade(1.0, 0.6)
	papa.position = Vector3(-8.4, -0.4, 5.2)
	papa.rotation.y = -PI * 0.5
	mama.position = Vector3(6.5, 0, -12.2)
	mama.rotation.y = PI
	player.position = Vector3(7.2, 1.0, 5.4)
	player.rotation = Vector3.ZERO
	yaw = 0.0
	_set_night()
	await _cw(0.4)
	await _cfade(0.0, 0.6)
	_cine_end()
	_show_hint("Sube a tu habitación por las escaleras del vestíbulo", 8.0)


func _play_book() -> void:
	State.flags["book_seen"] = true
	_cine_start()
	var book: Node3D = house_info["book"]
	var floor_y: float = H1_FLOOR + 0.9
	player.rotation = Vector3.ZERO
	player.position = Vector3(5.0, floor_y, 8.0)
	_face(player, 1.0, -0.2)
	_cset(Vector3(13.2, 7.6, 12.8), Vector3(6.5, 5.6, 6.5))
	await _cd([["", "La casa está en silencio. Tu habitación, como siempre."]])
	_ccam(Vector3(9.0, 6.9, 8.5), Vector3(8.8, 5.5, 1.0), 3.5)
	_face(player, 3.0, -5.4)
	await _cmove(player, "position", Vector3(8.4, floor_y, 2.6), 3.2)
	_face(player, 0.0, -1.0)
	await _cd([
		["", "En la estantería están los libros de siempre... pero hay uno que no encaja."],
		["Aris", "Este libro... no recuerdo haberlo visto antes aquí."],
		["Aris", "¿Mamá?"],
		["", "Nadie responde. Abajo solo se oye el murmullo lejano de la tele."],
		["Aris", "Nada, da igual."],
	])
	book.visible = false
	held_book.visible = true
	_ccam(Vector3(9.4, 6.4, 4.6), Vector3(8.8, 5.9, 2.0), 1.6)
	await _cd([
		["", "En la cubierta, en letras doradas, pone: «Mitología griega»."],
		["Aris", "Mitología griega... qué casualidad."],
	])
	_ccam(Vector3(7.6, 7.4, 9.0), Vector3(11.5, 5.4, 11.8), 3.0)
	_face(player, 3.0, 8.6)
	await _cmove(player, "position", Vector3(10.4, floor_y, 11.8), 3.0)
	_face(player, 1.0, 0.0)
	await _cmove(player, "position", Vector3(11.3, floor_y - 0.3, 11.8), 0.6)
	await _cw(0.3)
	var lie := create_tween().set_parallel(true)
	lie.tween_property(player, "rotation:z", -PI * 0.5, 0.9)
	lie.tween_property(player, "position", Vector3(12.0, H1_FLOOR + 1.1, 11.8), 0.9)
	while lie.is_running() and not cine_skip:
		await get_tree().process_frame
	if cine_skip:
		lie.kill()
	await _cd([
		["Aris", "Solo un capítulo..."],
		["", "Abres el libro. Las letras empiezan a moverse solas sobre el papel."],
		["", "De pronto, el libro brilla."],
	])
	if not cine_skip:
		held_book.position = Vector3(0.6, 1.2, 0)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.85, 0.4)
		glow.light_energy = 0.5
		glow.omni_range = 9.0
		glow.position = Vector3(12.0, H1_FLOOR + 2.4, 11.8)
		zone.add_child(glow)
		var sparks: Array = []
		for i in 30:
			var s := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.07
			sm.height = 0.14
			s.mesh = sm
			s.material_override = Zones.mat(Color(1.0, 0.85, 0.4), 3.0)
			var ang: float = randf() * TAU
			var r: float = randf_range(1.5, 3.2)
			s.position = Vector3(12.0 + cos(ang) * r, H1_FLOOR + randf_range(0.4, 3.0), 11.8 + sin(ang) * r)
			zone.add_child(s)
			sparks.append(s)
		var fxt := create_tween().set_parallel(true)
		fxt.tween_property(glow, "light_energy", 9.0, 2.6)
		for s in sparks:
			fxt.tween_property(s, "position", Vector3(12.0, H1_FLOOR + 2.0, 11.8), randf_range(1.6, 2.6)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		fxt.tween_property(player, "scale", Vector3(0.05, 0.05, 0.05), 2.4).set_delay(0.4)
		while fxt.is_running() and not cine_skip:
			await get_tree().process_frame
		if cine_skip:
			fxt.kill()
		fade.color = Color(1, 1, 1, 0)
		await _cfade(1.0, 1.0)
	fade.color = Color(0, 0, 0, 1)
	_cine_end()
	_load_zone("beach")
	_play_intro()


# ---------- Capitulo 1 ----------

func _drop_interact(node: Node3D) -> void:
	node.remove_from_group("portals")
	node.queue_free()
	near_portal = null
	ui.queue_redraw()


func _light_brazier(node: Node3D) -> void:
	var id: String = str(node.get_meta("id"))
	State.flags[id] = true
	_drop_interact(node)
	Zones.refresh_cap1(zone)
	var n: int = 0
	for k in ["b1", "b2", "b3"]:
		if State.flags.has(k):
			n += 1
	if n < 3:
		_show_hint("Fuegos encendidos: %d/3" % n, 3.5)
		_autosave()
		return
	State.flags["fires_done"] = true
	if State.flags.has("sello"):
		await _open_gate()
		return
	await _run_dialog([
		["", "El tercer fuego prende. Se oye un crujido profundo, como si la montaña despertara... pero la puerta no cede."],
		["Aris", "Hay un cuarto hueco en la puerta, con una marca grabada. Y los fuegos eran tres."],
		["Amaltea", "Esa marca me suena. Y huelo humo de chimenea... hacia el oeste."],
	])
	_show_hint("Falta algo para abrir la puerta de la cueva", 6.0)
	_autosave()


func _open_gate() -> void:
	gate_busy = true
	await _run_dialog([["", "Aris acerca el sello de Melisia al cuarto hueco. Encaja con un chasquido y la montaña despierta."], ["Amaltea", "Eso ha sonado a puerta. A puerta grande."]])
	State.flags["gate_open"] = true
	Zones.refresh_cap1(zone)
	_show_hint("La puerta de la cueva se ha abierto", 5.0)
	_autosave()


func _open_chest(node: Node3D) -> void:
	var id: String = str(node.get_meta("id"))
	State.flags[id] = true
	_drop_interact(node)
	var lid: Node3D = zone.get_node_or_null("Chest_" + id + "/Lid") as Node3D
	if lid != null:
		Zones.open_lid(lid)
	if id.begins_with("xc_"):
		var hh: int = absi(hash(id))
		var zf: float = float((LOOT_ZONES.get(current_zone, [0, 0, 1.0]) as Array)[2])
		var dr: int = roundi((50.0 + float(hh % 40)) * zf)
		State.dracmas += dr
		State.add_cons("pocion", 2)
		State.add_cons("eter", 1 + hh % 2)
		await _run_dialog([["", "Un cofre olvidado, con polvo de siglos y una bolsa de monedas."], ["", "¡Has conseguido: %d dracmas, 2 Pociones y Éter!" % dr]])
		_autosave()
		return
	if id == "palo_chest":
		State.give_item("palo")
		State.flags["palo"] = true
		var blk: Node = zone.get_node_or_null("ForestBlock")
		if blk != null:
			blk.queue_free()
		await _run_dialog([
			["", "Entre algas secas y arena, el cofre guarda un palo largo y firme, liso de tanto mar."],
			["Aris", "Un palo. No es una espada, pero es mejor que ir con las manos vacías."],
			["Amaltea", "Te sienta bien. Tiene un aire de héroe de segunda... pero de héroe."],
			["", "¡Has conseguido: Palo! Abre el MENÚ y equípalo."],
		])
		_open_char_menu(true)
		await char_menu.tutorial_done
		State.flags["tutorial_equip"] = true
		_autosave()
		return
	if id == "val_c1":
		State.give_item("yelmo_forja")
		State.add_cons("pocion", 2)
		await _run_dialog([["", "Detrás del círculo de rocas, un yelmo de bronce todavía tibio y dos frascos de poción."], ["Amaltea", "Alguien lo escondió bien. O las rocas se juntaron a charlar."], ["", "¡Has conseguido: Yelmo de forja y 2 Pociones!"]])
		return
	if id == "cedro_c1":
		State.add_cons("eter", 3)
		State.add_cons("pocion", 3)
		State.dracmas += 350
		await _run_dialog([["", "Entre las raíces del cedro, un cofre cubierto de musgo con ofrendas de marineros antiguos."], ["", "¡Has conseguido: 3 Éter, 3 Pociones y 350 dracmas!"]])
		return
	if id == "puerto_c1":
		State.add_cons("pocion", 4)
		State.add_cons("eter", 2)
		State.dracmas += 200
		await _run_dialog([["", "Entre rocas pulidas por el mar, un cofre medio hundido en la arena con un frasco de sal... y una bolsa de monedas."], ["Amaltea", "Los piratas de antaño sí que sabían esconder el botín."], ["", "¡Has conseguido: 4 Pociones, 2 Éter y 200 dracmas!"]])
		return
	if id == "forja_c1":
		State.add_cons("pocion", 3)
		State.add_cons("eter", 3)
		State.dracmas += 150
		await _run_dialog([["", "En un nicho, una caja de herramientas gigante con frascos del tamaño de un jarrón... y una bolsa de monedas."], ["Amaltea", "Los cíclopes sí que saben guardar lo importante."], ["", "¡Has conseguido: 3 Pociones, 3 Éter y 150 dracmas!"]])
		return
	if id == "cave_c1":
		State.add_cons("pocion", 3)
		State.add_cons("eter", 2)
		await _run_dialog([["", "Entre huesos de cabra y telarañas hay un petate con tres frascos de poción y dos de éter."], ["", "¡Has conseguido: 3 Pociones y 2 Éter! Mira en la BOLSA."]])
		return
	if id == "cave_c2":
		State.give_item("peto_bronce")
		await _run_dialog([["", "Un peto de bronce verdoso, olvidado por algún soldado con muy mala suerte."], ["", "¡Has conseguido: Peto de bronce! Equípalo desde el MENÚ."]])
		return
	if id == "cave_c3":
		State.give_item("lanza_cretense")
		await _run_dialog([["", "Sobre la plataforma, rodeado de lava, había un cofre con una lanza de bronce."], ["Amaltea", "Qué sitio tan sensato para guardar una lanza."], ["", "¡Has conseguido: Lanza cretense! Equípala desde el MENÚ."]])
		return
	if id == "cave_boss":
		State.give_item("escudo_hoplita")
		State.flags["pluma"] = true
		await _run_dialog([["", "Bajo el nido, un escudo redondo con plumas oscuras enganchadas. Y una pluma enorme, todavía tibia."], ["", "¡Has conseguido: Escudo hoplita y Pluma de Aelo!"]])
		return
	if id == "chest1":
		State.give_item("escudo_tablas")
		await _run_dialog([["", "Bajo un montón de hojas hay un escudo de tablas, claveteado a toda prisa. Alguien lo escondió con prisa y con cariño."], ["", "¡Has conseguido: Escudo de tablas! Equípalo desde el MENÚ."]])
		_autosave()
		return


func _boss_defeated() -> void:
	State.flags["boss_done"] = true
	await _run_dialog([
		["", "La gran arpía cae entre un remolino de plumas oscuras y se desvanece con un chillido."],
		["Aris", "¿Estáis todos bien? ...Creo que ahora sí que ha sido real."],
		["Amaltea", "Del fondo de la cueva viene una luz. Y un sonido muy bajito... como de hipo."],
	])
	if current_zone == "cave":
		Zones.chest(zone, Vector3(-9.0, 0.0, Cave.wz(5.0)), "cave_boss", 60.0)
		Zones.interact(zone, Cave.cradle_pos() + Vector3(0, 0, 2.0), "end", "fin", "ACERCARSE", "")


func _end_chapter() -> void:
	_cine_start()
	var cp: Vector3 = Cave.cradle_pos()
	var gp: float = cp.y
	player.position = cp + Vector3(0.6, 1.1, 3.2)
	player.velocity = Vector3.ZERO
	_face(player, cp.x - player.position.x, cp.z - player.position.z)
	if companion != null:
		companion.position = cp + Vector3(-0.9, 0.0, 3.0)
		_face(companion, 0.9, -3.0)
	_cine_nika(cp + Vector3(2.2, 0.0, 3.8), cp)
	_cset(cp + Vector3(4.0, 2.6, 7.5), cp + Vector3(0.0, 0.9, 0.0))
	await _cd([
		["", "Al fondo de la cueva, en una cuna hecha de ramas y miel, un bebé se mueve entre las mantas y se ríe."],
		["Nika", "Un bebé... ¿Quién deja a un niño en una cueva llena de arpías?"],
		["Amaltea", "...Lo conozco."],
		["Aris", "¿Que lo conoces?"],
		["Amaltea", "Es Zeus. Lo sé. Pero no sé cómo lo sé. Tengo la cabeza llena de niebla, como un sueño que se escapa al despertar."],
	])
	var ad: Node3D = Companion.person(Color(0.8, 0.6, 0.65), "Adrastea")
	ad.name = "Adrastea"
	var ida: Node3D = Companion.person(Color(0.55, 0.7, 0.8), "Ida")
	ida.name = "Ida"
	ad.position = cp + Vector3(-2.0, 0.0, 13.0)
	ida.position = cp + Vector3(1.5, 0.0, 14.0)
	zone.add_child(ad)
	zone.add_child(ida)
	await _cd([["", "Unos pasos suaves se acercan por el túnel. Dos mujeres entran con una jarra y un cesto de higos, sin prisa, como quien llega a casa."]])
	_cset(cp + Vector3(2.0, 2.6, 9.0), cp + Vector3(-0.5, 1.2, 4.0))
	ida.position = cp + Vector3(-0.5, 0.0, 14.0)
	await _cwalk(ad, cp + Vector3(-1.9, 0.0, 1.6), 2.6)
	await _cwalk(ida, cp + Vector3(1.4, 0.0, 1.8), 1.8)
	_face(ad, player.position.x - ad.position.x, player.position.z - ad.position.z)
	_face(ida, player.position.x - ida.position.x, player.position.z - ida.position.z)
	_cset(cp + Vector3(3.0, 1.7, 6.0), cp + Vector3(-0.3, 1.1, 1.8))
	await _cd([
		["Adrastea", "¡Amaltea! Menos mal, empezábamos a preocuparnos. Se oyó el chillido desde el valle... ¿Han sido estos jóvenes?"],
		["Ida", "Entonces les debemos mucho más de lo que podemos decir. Dinos, Amaltea, ¿cómo está el pequeño Zeus?"],
		["Amaltea", "Lo sabía. Sabía que os conocía a las dos. Pero... ¿cómo es posible? Si yo..."],
		["Adrastea", "¿Ocurre algo, Amaltea? Estás pálida, y hay que darle de mamar pronto."],
		["Ida", "Crece deprisa. Algún día tendrá que conocer su verdadero origen, y hay que estar preparadas para su reacción."],
		["Amaltea", "Perdonadme. Es como si ya hubiera vivido este momento y alguien me lo hubiera borrado de la memoria."],
		["Ida", "Quédate esta noche con nosotras y lo hablamos. Él te necesita."],
		["Amaltea", "No puedo. Algo me dice que mi camino sigue con ellos... y que las respuestas están lejos de esta cueva."],
		["Adrastea", "Entonces déjanos leche para el niño, y nosotras lo cuidaremos. No es la primera vez que lo hacemos."],
		["", "Amaltea deja con ellas una jarra de leche dorada, suficiente para muchos días. El cuerno brilla un instante."],
		["Ida", "Id con cuidado, forasteros. Y volved a contarnos lo que descubráis."],
		["Aris", "Amaltea, ¿estás bien?"],
		["Amaltea", "Luego te cuento lo poco que sé. Vamos fuera; una luz nos sacará de aquí."],
	])
	State.flags["cap1_done"] = true
	State.flags["cuna_done"] = true
	if current_zone == "cave":
		Zones.portal(zone, cp + Vector3(0, 0, 5.0), "cap1", "Salir de la cueva", Color(1.0, 0.95, 0.7))
	_cine_end()
	_autosave()
	_show_hint("Una luz dorada te sacará de la cueva", 6.0)


# ---------- Combate ----------

func _start_battle(enemy_node: Node3D) -> void:
	in_battle = true
	battle_enemy = enemy_node
	_release_touches()
	var enemies: Array = []
	var kinds: Array = enemy_node.get_meta("kinds")
	for k in kinds:
		enemies.append(State.make_enemy(str(k)))
	var counts: Dictionary = {}
	for e in enemies:
		counts[e.fname] = int(counts.get(e.fname, 0)) + 1
	var seen: Dictionary = {}
	for e in enemies:
		if int(counts[e.fname]) > 1:
			var base: String = e.fname
			var idx: int = int(seen.get(base, 0))
			seen[base] = idx + 1
			e.fname = "%s %s" % [base, "ABC"[idx]]
	battle = Battle.new()
	add_child(battle)
	battle.finished.connect(_on_battle_finished)
	battle.setup(State.party, enemies, zone, camera)


func _on_battle_finished(result: String) -> void:
	if battle != null:
		battle.queue_free()
		battle = null
	in_battle = false
	if battle_enemy != null and is_instance_valid(battle_enemy):
		if result == "win":
			State.defeated[str(battle_enemy.get_meta("id"))] = true
			State.defeat_t[str(battle_enemy.get_meta("id"))] = Time.get_unix_time_from_system()
			battle_enemy.queue_free()
		elif result == "flee":
			grace = 4.0
			battle_enemy.set_meta("state", "return")
			battle_enemy.set_meta("cool", Time.get_ticks_msec() / 1000.0 + 12.0)
			(battle_enemy.get_node("Alert") as Node3D).visible = false
			var away: Vector3 = player.global_position - battle_enemy.global_position
			away.y = 0.0
			if away.length() < 0.1:
				away = Vector3(0, 0, 1)
			player.global_position += away.normalized() * 4.0
	var won_id: String = ""
	if battle_enemy != null and is_instance_valid(battle_enemy) and result == "win":
		won_id = str(battle_enemy.get_meta("id"))
	battle_enemy = null
	if result == "lose":
		State.has_last = false
		for p in State.party:
			p.hp = maxi(1, int(p.max_hp * 0.6))
			p.mp = p.max_mp
		await _travel("camp", false)
	ui.queue_redraw()
	if won_id == "boss":
		await _boss_defeated()
	if won_id == "campe":
		await _campe_defeated()
	if won_id == "golem":
		await _golem_defeated()
	if won_id == "talos":
		await _talos_defeated()
	if won_id == "rey_cangrejo":
		await _rey_defeated()
	if won_id == "nereo":
		await _nereo_defeated()
	_autosave()


# ---------- Viajes ----------

func _travel(target: String, remember: bool = true) -> void:
	if traveling:
		return
	traveling = true
	var dest: String = target
	var use_pos: bool = false
	if target == "camp" and remember:
		State.last_zone = current_zone
		State.last_pos = player.global_position
		State.has_last = true
	elif target == "return":
		dest = State.last_zone
		use_pos = State.has_last
	var from_zone: String = current_zone
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	await tw.finished
	_load_zone(dest)
	if dest == "cap1" and from_zone == "village":
		player.position = Vector3(-41.0, Zones.ground_y(-41.0, -27.0) + 1.1, -27.0)
		yaw = deg_to_rad(-90.0)
		spawn_point = player.position
		_place_companion()
	if dest == "village" and from_zone == "cap2":
		player.position = Vector3(58.5, 1.1, 10.0)
		yaw = deg_to_rad(90.0)
		spawn_point = player.position
		_place_companion()
	if dest == "lino":
		yaw = 0.0
	if dest == "puerto" and from_zone == "lino":
		player.position = Vector3(55.0, 1.1, 92.0)
		yaw = PI * 0.5
		spawn_point = player.position
		_place_companion()
	if dest == "brea":
		yaw = 0.0
		cedro_cp = player.position
		speed_mul = 1.0
	if dest == "puerto" and from_zone == "brea":
		player.position = Vector3(-55.0, 1.1, 70.0)
		yaw = -PI * 0.5
		spawn_point = player.position
		_place_companion()
	if dest == "isla2" or dest == "concha":
		yaw = 0.0
		cedro_cp = player.position
		concha_seq = []
	if dest == "arrecife" and from_zone == "concha":
		player.position = Vector3(0.0, 1.1, 106.0)
		yaw = 0.0
		spawn_point = player.position
		_place_companion()
	if dest == "cedro":
		yaw = PI * 0.5
		cedro_cp = player.position
		cedro_wind = 0.0
	if dest == "puerto" and from_zone == "cedro":
		player.position = Vector3(55.0, 1.1, 66.0)
		yaw = PI * 0.5
		spawn_point = player.position
		_place_companion()
	if dest == "puerto" and from_zone == "village":
		player.position = Vector3(0.0, 1.1, 100.0)
		yaw = 0.0
		spawn_point = player.position
		_place_companion()
	if dest == "village" and from_zone == "puerto":
		player.position = Vector3(0.0, 1.1, -58.0)
		yaw = PI
		spawn_point = player.position
		_place_companion()
	if dest == "cap2" and from_zone == "forja":
		player.position = Vector3(0.0, 1.1, -90.0)
		yaw = PI
		spawn_point = player.position
		_place_companion()
	if dest == "cap1" and from_zone == "cave":
		player.position = Vector3(0.0, Zones.ground_y(0.0, -29.0) + 1.1, -29.0)
		yaw = 0.0
		spawn_point = player.position
		_place_companion()
	if dest == "beach" and from_zone == "cap1":
		player.position = Vector3(0.0, 1.1, 46.0)
		yaw = 0.0
		spawn_point = player.position
		_place_companion()
	if use_pos:
		player.position = State.last_pos + Vector3(0, 0.3, 0)
		_place_companion()
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 0.35)
	await tw2.finished
	traveling = false
	_autosave()
	if current_zone == "village" and not State.flags.has("village_seen"):
		await _play_village()
	if current_zone == "camp" and not State.flags.has("camp_seen"):
		await _play_camp_first()
	if current_zone == "camp" and State.flags.has("curete_joined") and not State.flags.has("tent_built"):
		await _play_curete_camp()
	if current_zone == "camp" and State.flags.has("ciclopes_joined") and not State.flags.has("hall_seen"):
		State.flags["hall_seen"] = true
		await _run_dialog([["", "Mientras estabais fuera, Cirbas y los cíclopes han levantado una gran tienda al este del campamento, con mostrador, fragua y todo."], ["Amaltea", "Y caminos con antorchas. Esto ya parece un pueblo, y no un campamento de náufragos."]])
	if current_zone == "village" and State.flags.has("cap1_done") and State.flags.has("curete_joined") and not State.flags.has("elder_report"):
		await _play_elder_report()
	if current_zone == "cap1" and from_zone == "cave" and State.flags.has("cap1_done") and not State.flags.has("curete_joined"):
		await _play_curete_exit()
	if current_zone == "cedro" and not State.flags.has("cedro_enter"):
		State.flags["cedro_enter"] = true
		await _run_dialog([["Amaltea", "Una espiral de piedras flotando hacia las nubes. Evidentemente, el cedro está en lo más alto. Evidentemente."], ["Nika", "Los marineros decían que solo se llega saltando. Y que no sirve mirar abajo."], ["Aris", "Entonces no miraré abajo."]])
	if current_zone == "puerto" and not State.flags.has("puerto_enter"):
		State.flags["puerto_enter"] = true
		await _run_dialog([["", "El camino baja entre pinos y huele a sal. Abajo, entre tejados blancos, asoman los mástiles de un puerto."], ["Amaltea", "Por fin algo que no escupe fuego."], ["Nika", "Amnisos. Mi abuelo me trajo de niña. Ya entonces decía que aquí llegan las historias antes que los barcos."]])
	if current_zone == "forja" and not State.flags.has("forja_enter"):
		State.flags["forja_enter"] = true
		await _run_dialog([["", "El portón se cierra a vuestra espalda. Dentro hace un calor de horno: el aire tiembla sobre un lago de lava, y de lado a lado lo cruza un puente roto."], ["Nika", "Si esto fuera mi casa, ya habría abierto una ventana."], ["Amaltea", "Yo propongo no mirar abajo. Ni arriba. Ni al frente."]])
	if current_zone == "cap2" and not State.flags.has("cap2_enter"):
		State.flags["cap2_enter"] = true
		await _run_dialog([["", "Más allá de la aldea el aire cambia: huele a hierro caliente y a ceniza. El suelo está tibio bajo las botas."], ["Aris", "¿Oyes eso? Como... martillazos. Muy lejos, y muy grandes."], ["Amaltea", "Yo no oigo nada. Qué casualidad que justo ahora se me hayan puesto las orejas planas."]])
	if current_zone == "village" and State.flags.has("cap1_done") and not State.flags.has("east_open"):
		State.flags["east_open"] = true
		_show_hint("El derrumbe del este se ha despejado: hay un camino desde la fuente", 7.0)
	if current_zone == "cave" and not State.flags.has("cave_enter"):
		State.flags["cave_enter"] = true
		await _run_dialog([["", "Dentro hace frío y huele a miel rancia y a plumas mojadas. Las antorchas crepitan solas."], ["Amaltea", "Qué acogedor. Mira por dónde pisas, que aquí no hay moqueta."]])
	if current_zone == "cap1" and not State.flags.has("cap1_enter"):
		State.flags["cap1_enter"] = true
		await _run_dialog([["", "El bosque de Creta huele a pino y a tierra húmeda. Todo está demasiado silencioso."], ["Amaltea", "Qué raro... normalmente aquí no se calla ni un grillo."]])


func _input(event: InputEvent) -> void:
	if in_menu:
		if event is InputEventScreenTouch and event.pressed:
			_menu_touch(event.position)
		return
	if in_choice:
		if event is InputEventScreenTouch and event.pressed:
			for i in choice_opts.size():
				if _choice_rect(i).has_point(event.position):
					choice_done.emit(i)
					break
		return
	if char_menu != null:
		if event is InputEventScreenTouch and event.pressed:
			char_menu.handle_touch(event.position)
		return
	if (cine_active or in_dialog) and event is InputEventScreenTouch and event.pressed:
		if _skip_rect().has_point(event.position):
			if cine_active:
				cine_skip = true
			if dialog != null:
				dialog.abort()
			return
	if in_battle:
		if event is InputEventScreenTouch and event.pressed and battle != null:
			battle.handle_touch(event.position)
		return
	if in_dialog:
		if event is InputEventScreenTouch and event.pressed and dialog != null:
			dialog.handle_touch()
		return
	if locked:
		return
	var half := _view().x * 0.5
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			if pos.distance_to(_jump_pos()) < BTN_RADIUS * 1.2 and jump_id == -1:
				jump_id = event.index
				jump_buffer = 0.15
			elif _menu_visible() and _menu_btn_rect().has_point(pos):
				_open_char_menu()
			elif near_portal != null and pos.distance_to(_act_pos()) < BTN_RADIUS * 1.2 and act_id == -1:
				act_id = event.index
				_do_action(near_portal)
			elif pos.x < half and joy_id == -1:
				joy_id = event.index
				joy_center = pos
				joy_pos = pos
				joy_vec = Vector2.ZERO
			elif pos.x >= half and look_id == -1:
				look_id = event.index
		else:
			if event.index == jump_id:
				jump_id = -1
			elif event.index == act_id:
				act_id = -1
			elif event.index == joy_id:
				joy_id = -1
				joy_vec = Vector2.ZERO
				joy_center = _default_joy_center()
				joy_pos = joy_center
			elif event.index == look_id:
				look_id = -1
		ui.queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == joy_id:
			var d: Vector2 = event.position - joy_center
			if d.length() > JOY_RADIUS:
				d = d.normalized() * JOY_RADIUS
			joy_pos = joy_center + d
			joy_vec = d / JOY_RADIUS
			ui.queue_redraw()
		elif event.index == look_id:
			yaw -= event.relative.x * 0.005
			pitch = clampf(pitch - event.relative.y * 0.005, -1.3, -0.1)


func _physics_process(delta: float) -> void:
	if not in_battle:
		_camera_collision()
	if traveling or in_battle or in_dialog or locked or in_charmenu or in_choice:
		return
	var dir := Vector3(joy_vec.x, 0, joy_vec.y).rotated(Vector3.UP, yaw)
	var vel := player.velocity
	vel.x = dir.x * SPEED * speed_mul
	vel.z = dir.z * SPEED * speed_mul
	if player.is_on_floor() and vel.y <= 0.0:
		coyote = 0.12
		vel.y = 0.0
	else:
		coyote -= delta
		vel.y -= GRAVITY * delta
	jump_buffer -= delta
	if jump_buffer > 0.0 and coyote > 0.0:
		vel.y = JUMP_SPEED
		jump_buffer = 0.0
		coyote = 0.0
	player.velocity = vel
	player.move_and_slide()
	if dir.length() > 0.1:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-dir.x, -dir.z), delta * 10.0)
	if player_model != null and absf(player_model.rotation.y) > 0.001:
		player_model.rotation.y = 0.0
	# Ultimo punto seguro (suelo firme) para volver si se atraviesa el mapa
	if player.is_on_floor():
		safe_t -= delta
		if safe_t <= 0.0:
			safe_t = 1.0
			safe_pos = player.position
	var gyc: float = 0.0
	if current_zone == "cap1" or current_zone == "village":
		gyc = Zones.ground_y(player.position.x, player.position.z)
	if player.position.y < (-4.5 if (current_zone == "cave" or current_zone == "forja") else -15.0) or ((current_zone == "cap1" or current_zone == "village") and player.position.y < gyc - 6.0):
		player.position = safe_pos if safe_pos != Vector3.ZERO and current_zone != "cave" else spawn_point
		player.velocity = Vector3.ZERO


func _update_companion(delta: float) -> void:
	if companion == null or not is_instance_valid(companion) or locked or in_dialog:
		return
	var desired: Vector3 = player.global_position + Vector3(-1.9, 0.0, 1.7).rotated(Vector3.UP, yaw)
	var to_goal: Vector3 = desired - companion.global_position
	to_goal.y = 0.0
	var dist: float = to_goal.length()
	var moving: bool = false
	if dist > 14.0:
		_place_companion()
		return
	if dist > 0.35:
		var speed: float = minf(9.0, dist * 4.0 + 1.0)
		companion.global_position += to_goal.normalized() * minf(speed * delta, dist)
		moving = true
		var target_yaw: float = atan2(-to_goal.x, -to_goal.z)
		companion.rotation.y = lerp_angle(companion.rotation.y, target_yaw, delta * 8.0)
	else:
		companion.rotation.y = lerp_angle(companion.rotation.y, yaw, delta * 4.0)
	var ground_y: float = player.global_position.y - 0.9
	companion.global_position.y = lerpf(companion.global_position.y, ground_y, delta * 8.0)
	var body: Node3D = companion.get_child(0)
	var hop: float = 0.0
	if moving:
		hop = absf(sin(Time.get_ticks_msec() / 110.0)) * 0.12
	body.position.y = lerpf(body.position.y, hop, delta * 14.0)


func _animate_player(delta: float) -> void:
	var model: Node3D = player.get_node_or_null("Model")
	if model == null:
		return
	var d: Vector3 = player.global_position - last_ppos
	last_ppos = player.global_position
	d.y = 0.0
	var sp: float = 0.0
	if delta > 0.0 and d.length() < 3.0:
		sp = clampf(d.length() / delta / SPEED, 0.0, 1.0)
	anim_speed = lerpf(anim_speed, sp, 0.25)
	walk_t += delta * (6.0 + anim_speed * 6.0)
	Character.animate(model, walk_t, anim_speed)


var camp_clock: float = Campfx.start_clock()
var camp_tick: float = 0.0


func _process(delta: float) -> void:
	if not in_menu:
		State.playtime += delta
	if current_zone == "camp" and not in_battle:
		camp_clock += delta
		camp_tick -= delta
		if camp_tick <= 0.0:
			camp_tick = 0.2
			Campfx.cycle(fmod(camp_clock / Campfx.CYCLE, 1.0))
	if current_zone == "house":
		Fx.mirror_update(camera, get_viewport())
	_animate_player(delta)
	cam_pivot.global_position = player.global_position + Vector3(0, 1.5, 0)
	cam_pivot.rotation = Vector3(pitch, yaw, 0)
	grace = maxf(0.0, grace - delta)
	respawn_t -= delta
	if respawn_t <= 0.0:
		respawn_t = 5.0
		if not in_battle and not cur_defs.is_empty():
			_respawn_tick()
	if hint_timer > 0.0:
		hint_timer -= delta
		if hint_timer <= 0.0:
			hint_label.visible = false
	hud.queue_redraw()
	if in_battle or traveling:
		return
	_update_companion(delta)
	if current_zone == "village":
		_update_wander(delta)
	if locked or in_dialog or in_charmenu or in_choice:
		return
	var found: Node3D = null
	for n in get_tree().get_nodes_in_group("portals"):
		var p := n as Node3D
		var dx := p.global_position.x - player.global_position.x
		var dz := p.global_position.z - player.global_position.z
		if Vector2(dx, dz).length() < 2.4 and absf(p.global_position.y - player.global_position.y) < 2.2:
			found = p
	if found != near_portal:
		near_portal = found
		ui.queue_redraw()
	if current_zone == "house" and not cine_active:
		_check_house_triggers()
	if current_zone == "beach" and State.flags.has("intro_done") and not State.flags.has("palo") and not cine_active:
		var bz: float = player.global_position.z
		if bz > 43.5 and not block_said:
			block_said = true
			_run_dialog([["Aris", "No puedo adentrarme así en el bosque... Debo explorar más esta zona."], ["Amaltea", "Con las manos vacías ni a un conejo asustas. Mira por la playa: las rocas, los restos del barco..."]])
		elif bz < 38.0:
			block_said = false
	if current_zone == "cave":
		_update_enemies(delta)
		_update_cave(delta)
	if current_zone == "cedro":
		_update_cedro(delta)
	if current_zone == "lino":
		_update_lino(delta)
	if current_zone == "isla2":
		_update_enemies(delta)
		_update_isla2(delta)
	if current_zone == "arrecife":
		_update_enemies(delta)
	if current_zone == "concha":
		_update_concha(delta)
	if current_zone == "brea":
		_update_enemies(delta)
		_update_brea(delta)
	if current_zone == "cap2":
		_update_enemies(delta)
	if current_zone == "puerto":
		_update_enemies(delta)
		if not State.flags.has("nauplio_met") and player.global_position.z < -6.0 and not cine_active and not in_battle:
			_play_nauplio()
	if current_zone == "forja":
		_update_enemies(delta)
		_update_forja()
	if current_zone == "cap1":
		_update_enemies(delta)
		if not State.flags.has("curete_cine") and player.global_position.z < 41.0 and not cine_active:
			_play_curete()
		if State.flags.has("fires_done") and State.flags.has("sello") and not gate_busy and player.global_position.z < -20.0 and not cine_active:
			_open_gate()
	if grace <= 0.0:
		for n in get_tree().get_nodes_in_group("enemies"):
			var en := n as Node3D
			if en == null or en.is_queued_for_deletion():
				continue
			var ex: float = en.global_position.x - player.global_position.x
			var ez: float = en.global_position.z - player.global_position.z
			if Vector2(ex, ez).length() < 2.6 and absf(en.global_position.y - player.global_position.y) < 3.0:
				_start_battle(en)
				break
