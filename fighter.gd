extends RefCounted

# Luchador (heroe o enemigo). Los valores "efectivos" (max_hp, atk, defense...)
# los recalcula State.refresh() a partir de nivel, puntos repartidos y equipo.

var fname: String = ""
var kind: String = ""
var is_enemy: bool = false
var level: int = 1
var xp: int = 0
var hp: int = 30
var mp: int = 10
var max_hp: int = 30
var max_mp: int = 10
var atk: int = 8
var defense: int = 3
var mag: int = 5
var sdef: int = 3
var spd: int = 5
var crit: float = 5.0
var eva: float = 2.0
var base: Dictionary = {}
var gain: Dictionary = {}
var pts: Dictionary = {}
var free_pts: int = 0
var pend: Dictionary = {}   # puntos repartidos aun sin aceptar (se pueden quitar con "-")
var equip: Dictionary = {"weapon": "", "helmet": "", "armor": "", "shield": ""}
var skill_defs: Array = []   # [[id, nivel_de_desbloqueo], ...] (3 huecos)
var color: Color = Color(1, 1, 1)
var xp_reward: int = 0
var gold_reward: int = 0
var defending: bool = false
var flash: float = 0.0


func xp_needed() -> int:
	return 30 + 14 * level + 6 * level * level


func level_up() -> void:
	level += 1
	free_pts += 10 if level % 10 == 0 else 5


# Habilidades desbloqueadas (ids) segun el nivel
func known_skills() -> Array:
	var out: Array = []
	for d in skill_defs:
		if level >= int(d[1]) and str(d[0]) != "":
			out.append(str(d[0]))
	return out
