extends RefCounted

const Fighter = preload("res://fighter.gd")
const HERO_NAME := "Aris"

static var party: Array = []
static var defeated: Dictionary = {}
static var defeat_t: Dictionary = {}
static var flags: Dictionary = {}
static var inventory: Array = []
static var cons: Dictionary = {}
static var dracmas: int = 0
static var last_zone: String = "beach"
static var last_pos: Vector3 = Vector3.ZERO
static var has_last: bool = false
static var slot: int = 1
static var playtime: float = 0.0

# Puntos de habilidad: valor de cada punto
const PT_VALUE := {"hp": 4.0, "mp": 2.0, "atk": 1.0, "def": 1.0, "mag": 1.0, "sdef": 1.0, "spd": 1.0, "crit": 0.5, "eva": 0.5}
const STAT_KEYS := ["hp", "mp", "atk", "def", "mag", "sdef", "spd", "crit", "eva"]
const STAT_NAMES := {"hp": "Vida", "mp": "PM", "atk": "Ataque", "def": "Defensa", "mag": "At. Especial", "sdef": "Def. Especial", "spd": "Velocidad", "crit": "Crítico %", "eva": "Evasión %"}

const ITEMS := {
	"palo": {"name": "Palo", "slot": "weapon", "wt": "palo", "desc": "Una rama firme. Mejor que nada.", "atk": 3, "spd": 1},
	"escudo_tablas": {"name": "Escudo de tablas", "slot": "shield", "desc": "Tablas del naufragio claveteadas a toda prisa.", "def": 3, "sdef": 1, "spd": -1},
	"casco_bronce": {"name": "Casco de bronce", "slot": "helmet", "desc": "El casco de un Curete. Abolla, pero protege.", "def": 2, "sdef": 3, "hp": 6},
	"zamarra": {"name": "Zamarra de pastor", "slot": "armor", "desc": "Piel de cabra curtida. Huele a cabra, pero abriga.", "def": 3, "sdef": 1, "hp": 8},
	"arco": {"name": "Arco de cazadora", "slot": "weapon", "wt": "arco", "desc": "Un arco ligero de madera de fresno.", "atk": 4, "spd": 2, "crit": 3},
	"peto_bronce": {"name": "Peto de bronce", "slot": "armor", "desc": "Un peto antiguo hallado en la cueva. Pesa, pero aguanta.", "def": 5, "sdef": 2, "hp": 10, "spd": -1},
	"lanza_cretense": {"name": "Lanza cretense", "slot": "weapon", "wt": "lanza", "desc": "Punta de bronce y asta de fresno. Alguien la dejó clavada en la roca.", "atk": 9, "crit": 2},
	"escudo_hoplita": {"name": "Escudo hoplita", "slot": "shield", "desc": "Redondo y pesado. Tiene plumas oscuras enganchadas.", "def": 5, "sdef": 3, "spd": -1},
	"yelmo_forja": {"name": "Yelmo de forja", "slot": "helmet", "desc": "Bronce recién martillado. Aún conserva el calor de la fragua.", "def": 4, "sdef": 3, "hp": 8},
	"espada_trueno": {"name": "Espada del trueno", "slot": "weapon", "wt": "espada", "desc": "Forjada por los cíclopes. El bronce zumba como antes de una tormenta.", "atk": 14, "crit": 4},
	"espada_ciclope": {"name": "Espada del cíclope", "slot": "weapon", "wt": "espada", "desc": "Hoja ancha que Brontes forjó con hierro de meteorito.", "atk": 18, "crit": 5},
	"yelmo_ciclope": {"name": "Yelmo del cíclope", "slot": "helmet", "desc": "Bronce grueso con un hueco para un solo ojo. A ti te sirve igual.", "def": 6, "sdef": 5, "hp": 12},
	"coraza_ciclope": {"name": "Coraza del cíclope", "slot": "armor", "desc": "Placas de forja superpuestas. Pesa, pero casi nada la atraviesa.", "def": 9, "sdef": 4, "hp": 20, "spd": -1},
	"escudo_ciclope": {"name": "Escudo del cíclope", "slot": "shield", "desc": "Un disco de bronce con el emblema de la forja.", "def": 8, "sdef": 5},
	"lanza_rayo": {"name": "Lanza del rayo", "slot": "weapon", "wt": "lanza", "desc": "Asta larga con una punta que chispea. Steropes la templó en plena tormenta.", "atk": 15, "spd": 2, "crit": 6},
	"daga_relampago": {"name": "Daga relámpago", "slot": "weapon", "wt": "daga", "desc": "Corta, rápida y con mal carácter.", "atk": 11, "spd": 4, "crit": 9},
	"escudo_ceniza": {"name": "Escudo de ceniza", "slot": "shield", "desc": "Arges lo apagó en agua del Estigia. Desvía hechizos como una pared.", "def": 5, "sdef": 9},
	"tunica_ceniza": {"name": "Túnica de ceniza", "slot": "armor", "desc": "Tejido oscuro y ligero, curtido en la fragua. Protege de la magia.", "def": 5, "sdef": 8, "hp": 15, "spd": 1},
	"espada_bronce": {"name": "Espada de bronce", "slot": "weapon", "wt": "espada", "desc": "Una hoja antigua con aire de leyenda.", "atk": 7, "crit": 3},
}
const CONSUMABLES := {
	"pocion": {"name": "Poción", "hp": 30, "desc": "Un frasco de brebaje de hierbas. Recupera 30 PV."},
	"elixir": {"name": "Elixir de la Tejedora", "hp": 80, "mp": 20, "desc": "Hierbas de Creta maceradas con miel. Recupera 80 PV y 20 PM."},
	"eter": {"name": "Éter", "mp": 10, "desc": "Un trago de néctar azul. Recupera 10 PM."},
}
const KEY_ITEMS := {
	"_libro": {"name": "Libro de mitología", "desc": "El libro que te trajo hasta aquí. Guarda tu viaje en el campamento."},
	"_cuerno": {"name": "Cuerno de Amaltea", "desc": "Te lleva al campamento desde los sitios tranquilos."},
	"_rayo": {"name": "Esquirla de rayo", "desc": "Un trozo de metal azulado que chispea. Los cíclopes dicen que es el comienzo de algo enorme."},
	"_diente": {"name": "Primer Diente del Tridente", "desc": "Una punta de bronce y coral, fría como el fondo del mar. Es la primera de tres piezas del Tridente de Poseidón. Late despacio, como un corazón."},
	"_pluma": {"name": "Pluma de Aelo", "desc": "Una pluma grande y oscura. Aún está tibia y huele a miel."},
	"_lino": {"name": "Lino de vela", "desc": "Rollos de lino azulado, tejido por la Tejedora de los campos. Resistirá cualquier viento. (Material del barco)"},
	"_brea": {"name": "Brea de pino", "desc": "Un bloque de brea negra del corazón del pantano, aún tibio. Sella cualquier casco contra el agua. (Material del barco)"},
	"_cedro": {"name": "Madera de cedro", "desc": "Una rama de cedro sagrado, recta, ligera y fragante. Cirbas dirá que no hay mejor madera para un casco. (Material del barco)"},
	"_pagina": {"name": "Página suelta", "desc": "Una hoja gastada que Nauplio guarda desde una tormenta. La letra no es de nadie conocido... pero el papel huele igual que tu libro."},
	"_lista_barco": {"name": "Lista del barco", "desc": "Para el barco de Cirbas: madera de cedro, brea de pino y lino de vela. Brea: marismas al OESTE del puerto. Lino: campos al ESTE. Cedro: monte alto al SURESTE. Cada sendero tiene una columna de luz."},
	"_diente2": {"name": "Segundo Diente del Tridente", "desc": "Una punta de nácar y coral, tibia como una marea. Nereo dice que el mar forjó el tridente antes de que existiera su dueño."},
	"_sello": {"name": "Sello antiguo", "desc": "Un sello grabado que abre una puerta olvidada."},
}
const SLOT_NAMES := {"weapon": "Arma", "helmet": "Casco", "armor": "Armadura", "shield": "Escudo"}

const SKILLS := {
	"golpe": {"name": "Golpe heroico", "cost": 4, "kind": "single", "power": 1.8, "stat": "atk", "desc": "Un golpe potente a un enemigo."},
	"embestida": {"name": "Embestida de escudo", "cost": 5, "kind": "single", "power": 1.6, "stat": "def", "desc": "Daño según tu Defensa."},
	"lluvia": {"name": "Lluvia de flechas", "cost": 6, "kind": "all", "power": 0.8, "stat": "atk", "desc": "Flechas a todos los enemigos."},
	"certero": {"name": "Tiro certero", "cost": 5, "kind": "single", "power": 2.2, "stat": "atk", "desc": "Un disparo muy preciso."},
}

# Datos base y crecimiento por personaje
const CHARS := {
	"Aris": {
		"base": {"hp": 56.0, "mp": 10.0, "atk": 8.0, "def": 8.0, "mag": 4.0, "sdef": 5.0, "spd": 5.0, "crit": 4.0, "eva": 2.0},
		"gain": {"hp": 6.0, "mp": 1.0, "atk": 0.8, "def": 1.4, "mag": 0.5, "sdef": 0.9, "spd": 0.5, "crit": 0.0, "eva": 0.0},
		"skills": [["golpe", 5], ["embestida", 9], ["", 99]],
		"color": Color(0.2, 0.4, 0.9),
		"role": "Guardián",
		"strong": "Su fuerte es la defensa y la vida: aguanta los golpes del grupo.",
		"aff": {"slots": ["shield", "armor"], "bonus": {"def": 3, "sdef": 2}, "text": "Por cada escudo o armadura equipados: +3 Defensa y +2 Def. Especial."},
	},
	"Nika": {
		"base": {"hp": 40.0, "mp": 14.0, "atk": 8.0, "def": 3.0, "mag": 7.0, "sdef": 5.0, "spd": 9.0, "crit": 8.0, "eva": 6.0},
		"gain": {"hp": 4.0, "mp": 1.6, "atk": 1.0, "def": 0.5, "mag": 1.1, "sdef": 0.7, "spd": 1.0, "crit": 0.0, "eva": 0.0},
		"skills": [["lluvia", 1], ["certero", 6], ["", 99]],
		"color": Color(0.2, 0.7, 0.4),
		"role": "Arquera",
		"strong": "Rápida y precisa: destaca en velocidad, crítico y ataque a distancia.",
		"wield": ["arco"],
		"aff": {"weapons": ["arco"], "bonus": {"atk": 3, "crit": 5}, "text": "Con un arco equipado: +3 Ataque y +5% Crítico."},
	},
}


static func _mk_hero(n: String):
	var f = Fighter.new()
	var c: Dictionary = CHARS[n]
	f.fname = n
	f.kind = n
	f.color = c["color"]
	f.base = (c["base"] as Dictionary).duplicate()
	f.gain = (c["gain"] as Dictionary).duplicate()
	f.skill_defs = (c["skills"] as Array).duplicate(true)
	for k in STAT_KEYS:
		f.pts[k] = 0
	if n == "Nika":
		f.equip["weapon"] = "arco"
		give_item("arco")
	refresh(f)
	f.hp = f.max_hp
	f.mp = f.max_mp
	return f


static func item_bonus(f, key: String) -> float:
	var total: float = 0.0
	for slot in f.equip.keys():
		var id: String = str(f.equip[slot])
		if id != "" and ITEMS.has(id):
			total += float((ITEMS[id] as Dictionary).get(key, 0))
			var up: int = int(flags.get("up_" + id, 0))
			if up > 0:
				if str((ITEMS[id] as Dictionary)["slot"]) == "weapon":
					if key == "atk":
						total += 2.0 * float(up)
				elif key == "def":
					total += float(up)
	return total


const STAT_DESC := {
	"hp": "Vida: los golpes que aguantas antes de caer.",
	"mp": "PM: puntos de magia; se gastan al usar habilidades.",
	"atk": "Ataque: el daño de tus golpes y flechas.",
	"def": "Defensa: reduce el daño físico que recibes.",
	"mag": "At. Especial: el poder de las habilidades mágicas.",
	"sdef": "Def. Especial: reduce el daño mágico que recibes.",
	"spd": "Velocidad: quien tiene más actúa antes en el combate.",
	"crit": "Crítico %: probabilidad de hacer un golpe crítico (más daño).",
	"eva": "Evasión %: probabilidad de esquivar un ataque.",
}


# Plus por afinidad: el fuerte de cada personaje (n = piezas adecuadas equipadas)
static func aff_count(f) -> int:
	if f.is_enemy or not CHARS.has(f.kind):
		return 0
	var a: Dictionary = (CHARS[f.kind] as Dictionary).get("aff", {})
	if a.is_empty():
		return 0
	var n: int = 0
	if a.has("slots"):
		for sl in a["slots"]:
			if str(f.equip.get(str(sl), "")) != "":
				n += 1
	if a.has("weapons"):
		if (a["weapons"] as Array).has(str(f.equip.get("weapon", ""))):
			n += 1
	return n


static func aff_bonus(f, key: String) -> float:
	var n: int = aff_count(f)
	if n == 0:
		return 0.0
	var a: Dictionary = (CHARS[f.kind] as Dictionary)["aff"]
	return float((a["bonus"] as Dictionary).get(key, 0)) * float(n)


# Reliquias depositadas en el santuario del campamento: bonus para todo el grupo.
const RELICS := {
	"rel_pluma": {"name": "Pluma de Aelo", "flag": "pluma", "bonus": {"spd": 3.0, "eva": 2.0}, "text": "+3 velocidad, +2 % esquiva"},
	"rel_rayo": {"name": "Esquirla de rayo", "flag": "rayo", "bonus": {"mag": 4.0, "sdef": 2.0}, "text": "+4 ataque especial, +2 def. especial"},
	"rel_diente": {"name": "Primer Diente del Tridente", "flag": "diente", "bonus": {"hp": 20.0, "def": 3.0}, "text": "+20 PV, +3 defensa"},
	"rel_diente2": {"name": "Segundo Diente del Tridente", "flag": "diente2", "bonus": {"mag": 3.0, "sdef": 3.0, "crit": 2.0}, "text": "+3 ataque especial, +3 def. especial, +2 % crítico"},
}


static func relic_bonus(key: String) -> float:
	var t: float = 0.0
	for r in RELICS.keys():
		if flags.has(r):
			t += float(RELICS[r]["bonus"].get(key, 0.0))
	return t


static func stat_value(f, key: String) -> float:
	var lv: float = float(f.level - 1)
	return float(f.base.get(key, 0.0)) + float(f.gain.get(key, 0.0)) * lv + float(f.pts.get(key, 0)) * float(PT_VALUE[key]) + item_bonus(f, key) + aff_bonus(f, key) + relic_bonus(key)


# Recalcula los valores efectivos de un heroe
static func refresh(f) -> void:
	if f.is_enemy:
		return
	f.max_hp = roundi(stat_value(f, "hp"))
	f.max_mp = roundi(stat_value(f, "mp"))
	f.atk = roundi(stat_value(f, "atk"))
	f.defense = roundi(stat_value(f, "def"))
	f.mag = roundi(stat_value(f, "mag"))
	f.sdef = roundi(stat_value(f, "sdef"))
	f.spd = roundi(stat_value(f, "spd"))
	f.crit = stat_value(f, "crit")
	f.eva = stat_value(f, "eva")
	f.hp = mini(f.hp, f.max_hp)
	f.mp = mini(f.mp, f.max_mp)


static func ensure_party() -> void:
	if party.size() > 0:
		return
	party.append(_mk_hero(HERO_NAME))


static func add_nika() -> void:
	for p in party:
		if p.fname == "Nika":
			return
	var n = _mk_hero("Nika")
	for i in range(1, party[0].level):
		n.level_up()
	refresh(n)
	n.hp = n.max_hp
	n.mp = n.max_mp
	party.append(n)


static func add_cons(id: String, n: int) -> void:
	cons[id] = int(cons.get(id, 0)) + n


static func give_item(id: String) -> void:
	if not inventory.has(id):
		inventory.append(id)


# Tipos de arma que puede usar cada personaje (sin lista = cualquiera)
static func can_equip(f, id: String) -> bool:
	var it: Dictionary = ITEMS[id]
	if str(it["slot"]) != "weapon" or f.is_enemy or not CHARS.has(f.kind):
		return true
	var w: Array = (CHARS[f.kind] as Dictionary).get("wield", [])
	return w.is_empty() or w.has(str(it.get("wt", "")))


static func equip_item(f, id: String) -> void:
	var slot: String = str((ITEMS[id] as Dictionary)["slot"])
	f.equip[slot] = id
	refresh(f)


static func unequip(f, slot: String) -> void:
	f.equip[slot] = ""
	refresh(f)


# ¿Alguien del grupo lleva ya este objeto?
static func equipped_by(id: String):
	for p in party:
		for s in p.equip.keys():
			if str(p.equip[s]) == id:
				return p
	return null


static func enemy_info(kind: String) -> Dictionary:
	if kind == "arpia":
		return {"name": "Arpía", "color": Color(0.55, 0.25, 0.65), "scale": 1.0, "hp": 24, "atk": 9, "def": 2, "sdef": 2, "spd": 7, "xp": 16, "dr": 8, "crit": 4.0, "eva": 6.0}
	if kind == "aelo":
		return {"name": "Arpía Aelo", "color": Color(0.8, 0.2, 0.35), "scale": 1.9, "hp": 150, "atk": 14, "def": 5, "sdef": 4, "spd": 6, "xp": 100, "dr": 60, "crit": 6.0, "eva": 3.0}
	if kind == "golem":
		return {"name": "Golem de brea", "color": Color(0.12, 0.1, 0.12), "scale": 1.5, "hp": 340, "atk": 20, "def": 8, "sdef": 6, "spd": 6, "xp": 260, "dr": 150, "crit": 6.0, "eva": 2.0}
	if kind == "campe":
		return {"name": "Campe", "color": Color(0.25, 0.4, 0.3), "scale": 1.5, "hp": 260, "atk": 18, "def": 7, "sdef": 6, "spd": 7, "xp": 220, "dr": 120, "crit": 6.0, "eva": 3.0}
	if kind == "talos":
		return {"name": "Talos", "color": Color(0.72, 0.46, 0.2), "scale": 1.7, "hp": 520, "atk": 24, "def": 10, "sdef": 8, "spd": 6, "xp": 420, "dr": 300, "crit": 6.0, "eva": 2.0}
	if kind == "cangrejo_rey":
		return {"name": "Cangrejo rey", "color": Color(0.95, 0.5, 0.4), "scale": 1.6, "hp": 380, "atk": 21, "def": 15, "sdef": 4, "spd": 5, "xp": 280, "dr": 180, "crit": 4.0, "eva": 1.0}
	if kind == "nereo":
		return {"name": "Nereo, el Viejo del Mar", "color": Color(0.45, 0.7, 0.65), "scale": 1.5, "hp": 680, "atk": 26, "def": 11, "sdef": 13, "spd": 8, "xp": 560, "dr": 400, "crit": 6.0, "eva": 3.0}
	if kind == "cangrejo":
		return {"name": "Cangrejo de arrecife", "color": Color(0.85, 0.35, 0.3), "scale": 1.3, "hp": 48, "atk": 12, "def": 7, "sdef": 3, "spd": 4, "xp": 26, "dr": 12, "crit": 3.0, "eva": 1.0}
	if kind == "medusa":
		return {"name": "Medusa de cristal", "color": Color(0.55, 0.6, 0.95), "scale": 1.2, "hp": 40, "atk": 11, "def": 2, "sdef": 9, "spd": 6, "xp": 24, "dr": 11, "crit": 4.0, "eva": 5.0}
	if kind == "lobo":
		return {"name": "Lobo", "color": Color(0.5, 0.5, 0.55), "scale": 1.0, "hp": 24, "atk": 9, "def": 2, "sdef": 1, "spd": 8, "xp": 15, "dr": 6, "crit": 8.0, "eva": 4.0}
	return {"name": "Jabalí", "color": Color(0.38, 0.27, 0.2), "scale": 1.0, "hp": 30, "atk": 9, "def": 4, "sdef": 1, "spd": 4, "xp": 15, "dr": 6, "crit": 3.0, "eva": 1.0}


static func make_enemy(kind: String):
	var i: Dictionary = enemy_info(kind)
	var f = Fighter.new()
	f.is_enemy = true
	f.kind = kind
	f.fname = str(i["name"])
	f.color = i["color"]
	f.max_hp = int(i["hp"])
	f.hp = f.max_hp
	f.atk = int(i["atk"])
	f.defense = int(i["def"])
	f.sdef = int(i["sdef"])
	f.spd = int(i["spd"])
	f.crit = float(i["crit"])
	f.eva = float(i["eva"])
	f.xp_reward = int(i["xp"])
	f.gold_reward = int(i["dr"])
	return f


static func reset() -> void:
	party = []
	defeated = {}
	defeat_t = {}
	flags = {}
	inventory = []
	cons = {}
	dracmas = 0
	last_zone = "beach"
	last_pos = Vector3.ZERO
	has_last = false
	playtime = 0.0


static func heal_all() -> void:
	for p in party:
		p.hp = p.max_hp
		p.mp = p.max_mp
		p.defending = false


const SLOTS := 3
const LEGACY_PATH := "user://partida.cfg"
const MILESTONES := ["intro_done", "palo", "boss_done", "curete_joined", "camp_seen", "cuna_done", "village_seen", "nika", "cap1_done", "cap2_enter", "forja_enter", "forja_done", "ciclopes_joined", "puerto_enter", "nauplio_met", "lino", "brea", "cedro", "barco_listo", "nauplio_isla", "isla_llegada", "isla_arco", "talos_done", "arrecife_llegada", "arrecife_compuertas", "prueba_canto", "prueba_marea", "prueba_rey", "nereo_done"]
const MAX_LEVEL := 99
const MAX_DRACMAS := 999999
const MAX_STACK := 99
const WORLD_LIMIT := 400.0
# Firma anti-manipulacion: no es seguridad absoluta (juego offline) pero detecta ediciones del archivo.
const _SIG_KEY := "aris-melisa-7f3a91c2e04b"


static func slot_path(n: int) -> String:
	return "user://partida_%d.cfg" % clampi(n, 1, SLOTS)


# La partida antigua (un solo archivo) pasa a la ranura 1.
static func migrate_legacy() -> void:
	if FileAccess.file_exists(LEGACY_PATH) and not FileAccess.file_exists(slot_path(1)):
		var da := DirAccess.open("user://")
		if da != null:
			da.rename("partida.cfg", "partida_1.cfg")


static func has_save() -> bool:
	migrate_legacy()
	for n in range(1, SLOTS + 1):
		if FileAccess.file_exists(slot_path(n)):
			return true
	return false


static func _pct_from(fl) -> int:
	var c: int = 0
	if typeof(fl) == TYPE_DICTIONARY:
		for m in MILESTONES:
			if fl.has(m):
				c += 1
	return int(round(100.0 * float(c) / float(MILESTONES.size())))


# ---------- Diario de misiones ----------
# Cada mision: [titulo, [[paso, hecho, pista], ...], completada]
static func quest_log() -> Array:
	var f := flags
	var out: Array = []
	if f.has("intro_done") and not f.has("cap1_done"):
		var st: Array = [
			["Entrar en la cueva del monte", f.has("cave_enter"), "Está al fondo del Bosque de Creta, siguiendo el sendero desde la aldea."],
			["Abrir la puerta de las tres torres", f.has("cave_door"), "Cada torre tiene una gema (roja, azul y dorada). Los grabados del suelo indican el orden."],
			["Derrotar a la gran arpía", f.has("boss_done"), "Su guarida está al fondo de la cueva, tras la puerta."],
			["Averiguar quién llora en la cuna", f.has("cuna_done"), "Acércate a la cuna al fondo de la cueva."]]
		out.append(["El llanto de la cueva", st, false])
	if f.has("cap2_enter") and not f.has("ciclopes_joined"):
		var st2: Array = [
			["Cruzar la puerta del ojo", f.has("forja_enter"), "Está al norte del Valle de las Forjas, con un ojo grabado."],
			["Cruzar el puente roto de la Forja", f.has("campe_seen"), "Hay huecos: salta con carrerilla. Los braseros marcan el camino."],
			["Derrotar a Campe, la carcelera", defeated.has("campe") or f.has("forja_done"), "Está al fondo de la Forja, delante de los gigantes."],
			["Liberar a los cíclopes", f.has("ciclopes_joined"), "Habla con Brontes, Steropes y Arges."]]
		out.append(["Los gigantes encadenados", st2, false])
	if f.has("barco_quest"):
		var st3: Array = [
			["Madera de cedro", f.has("cedro"), "Monte de los Cedros, al SURESTE del puerto (columna de luz verde). Sube en espiral hasta el cedro de la cima; allí hay un portal para bajar."],
			["Brea de pino", f.has("brea"), "Marismas de Brea, al OESTE del puerto (columna de luz naranja). La brea está en el centro del pantano."],
			["Lino de vela", f.has("lino"), "Campos de Lino, al ESTE del puerto (columna de luz azul). La Tejedora del campo te lo da."],
			["Llevar los materiales a Cirbas", f.has("barco_listo"), "Cirbas está junto a la tienda, en el campamento."]]
		out.append(["Un barco para el libro", st3, f.has("barco_listo")])
	if f.has("barco_listo"):
		var st4: Array = [
			["Zarpar hacia la Isla que Guarda", f.has("isla_llegada"), "Habla con Nauplio en el puerto, o sube al barco del embarcadero."],
			["Abrir el arco con las runas", f.has("isla_arco"), "Toca las piedras rúnicas de la playa en el orden que cuenta el cartel del camino."],
			["Derrotar a Talos", f.has("talos_done"), "El gigante de bronce duerme al final del Sendero de Bronce."]]
		out.append(["La Isla que Guarda", st4, f.has("talos_done")])
	if f.has("talos_done"):
		var st5: Array = [
			["Llegar al Arrecife de Nereo", f.has("arrecife_llegada"), "Navega de nuevo desde el embarcadero y elige el arrecife."],
			["Abrir las cuatro compuertas", f.has("arrecife_compuertas"), "Hay cuatro ruedas junto a la calzada. Cada una abre varias compuertas."],
			["Prueba del canto", f.has("prueba_canto"), "En la concha: escucha a la concha madre y repite el orden tocando las cuatro conchas."],
			["Prueba de las mareas", f.has("prueba_marea"), "Cruza las piedras sobre el abismo. Las rojizas se hunden: no te pares."],
			["Prueba del cangrejo rey", f.has("prueba_rey"), "Está en la sala redonda, antes del trono."],
			["Hablar con Nereo", f.has("nereo_done"), "Su trono está al fondo de la concha."]]
		out.append(["El Arrecife de Nereo", st5, f.has("nereo_done")])
	var pend: Array = []
	for r in RELICS.keys():
		if f.has(str(RELICS[r]["flag"])) and not f.has(str(r)):
			pend.append(str(RELICS[r]["name"]))
	if not pend.is_empty():
		out.append(["Reliquias por depositar", [["Dejar en el altar del campamento: " + ", ".join(pend), false, "El altar está al este del campamento, junto a las columnas."]], false])
	return out


static func progress_pct() -> int:
	return _pct_from(flags)


static func fmt_time(t: float) -> String:
	var m: int = int(t / 60.0)
	return "%d h %02d min" % [m / 60, m % 60]


# Lee y verifica un archivo de guardado; devuelve null si no existe o esta manipulado.
static func _read(path: String) -> ConfigFile:
	var raw: String = FileAccess.get_file_as_string(path)
	if raw == "":
		return null
	var nl: int = raw.find("\n")
	var body: String = raw
	if nl > 0 and raw.substr(0, nl).length() == 64 and not raw.begins_with("["):
		body = raw.substr(nl + 1)
		if _sign(body) != raw.substr(0, nl):
			return null
	# (partidas antiguas sin firma se aceptan una vez y se vuelven a guardar firmadas)
	var cf := ConfigFile.new()
	if cf.parse(body) != OK:
		return null
	return cf


# Datos para mostrar en la ranura: {} si esta vacia o danada.
static func slot_info(n: int) -> Dictionary:
	var cf: ConfigFile = _read(slot_path(n))
	if cf == null:
		return {}
	var arr = cf.get_value("s", "party", [])
	var lv: int = 1
	if typeof(arr) == TYPE_ARRAY and arr.size() > 0 and typeof(arr[0]) == TYPE_DICTIONARY:
		lv = clampi(int(arr[0].get("lv", 1)), 1, MAX_LEVEL)
	return {"time": maxf(float(cf.get_value("s", "playtime", 0.0)), 0.0), "pct": _pct_from(cf.get_value("s", "flags", {})), "lv": lv}


static func slot_label(n: int) -> String:
	var d: Dictionary = slot_info(n)
	if d.is_empty():
		return "Ranura %d  ·  Vacía" % n
	return "Ranura %d  ·  %s  ·  %d %%  ·  Nv %d" % [n, fmt_time(d["time"]), d["pct"], d["lv"]]


static func _sign(body: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update((_SIG_KEY + body + _SIG_KEY).to_utf8_buffer())
	return ctx.finish().hex_encode()


static func save_game(zone: String, pos: Vector3) -> void:
	var cf := ConfigFile.new()
	var arr: Array = []
	for p in party:
		arr.append({"lv": p.level, "xp": p.xp, "hp": p.hp, "mp": p.mp, "pts": p.pts, "free": p.free_pts, "equip": p.equip})
	cf.set_value("s", "party", arr)
	cf.set_value("s", "defeated", defeated)
	cf.set_value("s", "flags", flags)
	cf.set_value("s", "inventory", inventory)
	cf.set_value("s", "dracmas", dracmas)
	cf.set_value("s", "cons", cons)
	cf.set_value("s", "zone", zone)
	cf.set_value("s", "pos", pos)
	cf.set_value("s", "last_zone", last_zone)
	cf.set_value("s", "last_pos", last_pos)
	cf.set_value("s", "has_last", has_last)
	cf.set_value("s", "playtime", playtime)
	var body: String = cf.encode_to_text()
	var f := FileAccess.open(slot_path(slot) + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_line(_sign(body))
	f.store_string(body)
	f.close()
	var da := DirAccess.open("user://")
	if da != null:
		da.rename("partida_%d.cfg.tmp" % slot, "partida_%d.cfg" % slot)


static func _pts_earned(level: int) -> int:
	var t: int = 0
	for l in range(2, level + 1):
		t += 10 if l % 10 == 0 else 5
	return t


static func _clean_pos(v) -> Vector3:
	if typeof(v) != TYPE_VECTOR3:
		return Vector3.ZERO
	var p: Vector3 = v
	if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z)) or p.length() > WORLD_LIMIT:
		return Vector3.ZERO
	return p


# Devuelve {"zone": String, "pos": Vector3} o un diccionario vacio si falla o esta manipulado.
static func load_game(n: int) -> Dictionary:
	var cf: ConfigFile = _read(slot_path(n))
	if cf == null:
		return {}
	slot = clampi(n, 1, SLOTS)
	playtime = maxf(float(cf.get_value("s", "playtime", 0.0)), 0.0)
	party = []
	var fl = cf.get_value("s", "flags", {})
	flags = {}
	if typeof(fl) == TYPE_DICTIONARY:
		for k in fl.keys():
			if typeof(k) == TYPE_STRING and k.length() < 40 and (typeof(fl[k]) == TYPE_BOOL or typeof(fl[k]) == TYPE_INT):
				flags[k] = fl[k]
	ensure_party()
	if flags.has("nika"):
		party.append(_mk_hero("Nika"))
	var arr = cf.get_value("s", "party", [])
	if typeof(arr) != TYPE_ARRAY:
		arr = []
	for i in mini(arr.size(), party.size()):
		if typeof(arr[i]) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = arr[i]
		var p = party[i]
		p.level = clampi(int(d.get("lv", 1)), 1, MAX_LEVEL)
		p.xp = maxi(int(d.get("xp", 0)), 0)
		var sp = d.get("pts", {})
		if typeof(sp) != TYPE_DICTIONARY:
			sp = {}
		var spent: int = 0
		for k in STAT_KEYS:
			p.pts[k] = maxi(int(sp.get(k, 0)), 0)
			spent += p.pts[k]
		var earned: int = _pts_earned(p.level)
		if spent > earned:
			for k in STAT_KEYS:
				p.pts[k] = 0
			spent = 0
		p.free_pts = clampi(int(d.get("free", 0)), 0, earned - spent)
		var se = d.get("equip", {})
		if typeof(se) != TYPE_DICTIONARY:
			se = {}
		for s in p.equip.keys():
			var id: String = str(se.get(s, ""))
			p.equip[s] = id if (ITEMS.has(id) and ITEMS[id]["slot"] == s and can_equip(p, id)) else ""
		refresh(p)
		p.hp = clampi(int(d.get("hp", p.max_hp)), 1, p.max_hp)
		p.mp = clampi(int(d.get("mp", p.max_mp)), 0, p.max_mp)
	defeated = {}
	var df = cf.get_value("s", "defeated", {})
	if typeof(df) == TYPE_DICTIONARY:
		for k in df.keys():
			if typeof(k) == TYPE_STRING and k.length() < 60:
				defeated[k] = df[k]
	inventory = []
	var inv = cf.get_value("s", "inventory", [])
	if typeof(inv) == TYPE_ARRAY:
		for id in inv:
			var sid: String = str(id)
			if (ITEMS.has(sid) or KEY_ITEMS.has(sid)) and not inventory.has(sid):
				inventory.append(sid)
	dracmas = clampi(int(cf.get_value("s", "dracmas", 0)), 0, MAX_DRACMAS)
	cons = {}
	var cn = cf.get_value("s", "cons", {})
	if typeof(cn) == TYPE_DICTIONARY:
		for k in cn.keys():
			if CONSUMABLES.has(str(k)):
				cons[str(k)] = clampi(int(cn[k]), 0, MAX_STACK)
	last_zone = str(cf.get_value("s", "last_zone", "beach"))
	if last_zone == "cap1":
		last_zone = "beach"
	last_pos = _clean_pos(cf.get_value("s", "last_pos", Vector3.ZERO))
	has_last = bool(cf.get_value("s", "has_last", false))
	return {"zone": str(cf.get_value("s", "zone", "beach")), "pos": _clean_pos(cf.get_value("s", "pos", Vector3.ZERO))}
