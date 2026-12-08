class_name Upgrades
extends RefCounted
## Catalogue des attaques et des objets passifs.
## Une attaque monte du niveau 1 au niveau 8 ; le niveau 9 la transforme en arme ultime.
## Les nouvelles attaques s'obtiennent dans les coffres des boss, pas aux montées de niveau.

const MAX_WEAPONS := 6
const WEAPON_MAX_LEVEL := 8
const ULTIMATE_LEVEL := 9
const PASSIVE_MAX_LEVEL := 5

## desc[i] décrit ce que donne le niveau i + 1.
const WEAPONS := {
	"pistol": {
		"name": "Pistolet",
		"script": "res://scripts/weapons/pistol.gd",
		"desc": ["Une balle vers le zombie le plus proche.", "+1 balle.", "+5 dégâts.", "Cadence +25 %.",
			"+1 balle.", "Les balles traversent 1 zombie de plus.", "+5 dégâts.", "+1 balle, cadence +25 %."],
		"ultimate": "Double Aigle",
		"ultimate_desc": "Deux pistolets : balles doublées, qui traversent 3 zombies.",
	},
	"wrench": {
		"name": "Clé à molette",
		"script": "res://scripts/weapons/wrench.gd",
		"desc": ["Un coup en arc devant toi, qui repousse.", "Arc +20 % plus large.", "+8 dégâts.", "Cadence +18 %.",
			"Portée +20 %.", "+10 dégâts.", "Cadence +18 %.", "+12 dégâts, recul doublé."],
		"ultimate": "Tornade d'acier",
		"ultimate_desc": "Deux clés tournent sans arrêt autour de toi.",
	},
	"saw": {
		"name": "Disque de scie",
		"script": "res://scripts/weapons/saw.gd",
		"desc": ["Un disque qui rebondit sur les bords de l'écran et traverse les zombies.", "+1 rebond.",
			"+6 dégâts.", "+1 disque.", "Disques +25 % plus gros.", "+2 rebonds.", "+8 dégâts.", "+1 disque."],
		"ultimate": "Scie folle",
		"ultimate_desc": "3 disques géants qui rebondissent sans limite pendant 6 s.",
	},
	"pulse": {
		"name": "Pulsation",
		"script": "res://scripts/weapons/pulse.gd",
		"desc": ["Une onde de dégâts autour de toi.", "Rayon +15 %.", "+6 dégâts.", "Cadence +20 %.",
			"Rayon +15 %.", "+8 dégâts.", "Cadence +20 %.", "+10 dégâts, rayon +15 %."],
		"ultimate": "Onde de choc",
		"ultimate_desc": "Rayon doublé, l'onde repousse fortement les zombies.",
	},
	"flamethrower": {
		"name": "Lance-flammes",
		"script": "res://scripts/weapons/flamethrower.gd",
		"desc": ["Un cône de feu continu devant toi.", "Portée +20 %.", "+2 dégâts par brûlure.", "Cône +25 % plus large.",
			"+2 dégâts par brûlure.", "Portée +20 %.", "Brûle 25 % plus vite.", "+3 dégâts, cône +25 %."],
		"ultimate": "Souffle du dragon",
		"ultimate_desc": "Cône immense qui laisse le sol en feu.",
	},
	"laser": {
		"name": "Laser",
		"script": "res://scripts/weapons/laser.gd",
		"desc": ["Un rayon qui traverse tout sur sa ligne.", "+8 dégâts.", "Rayon +40 % plus large.", "Cadence +20 %.",
			"+1 rayon.", "+12 dégâts.", "Cadence +20 %.", "+1 rayon, +12 dégâts."],
		"ultimate": "Rayon orbital",
		"ultimate_desc": "Deux lasers tournent en permanence autour de toi.",
	},
	"molotov": {
		"name": "Cocktail Molotov",
		"script": "res://scripts/weapons/molotov.gd",
		"desc": ["Lancé vers la horde, laisse une flaque de feu.", "+1 cocktail.", "Flaques +25 % plus grandes.",
			"+3 dégâts de brûlure.", "Flaques +1 s.", "+1 cocktail.", "Cadence +25 %.", "+4 dégâts, flaques +25 %."],
		"ultimate": "Napalm",
		"ultimate_desc": "Les flaques grandissent et brûlent 2 s de plus.",
	},
}

const PASSIVES := {
	"max_hp": {"name": "Cuir épais", "desc": "+20 PV max, et soigne 20 PV."},
	"speed": {"name": "Baskets de course", "desc": "+10 % de vitesse."},
	"damage": {"name": "Rage", "desc": "+10 % de dégâts pour toutes les attaques."},
}


## Cartes de montée de niveau : améliorer une attaque possédée ou un objet passif.
static func roll_level_choices(player: Player, count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for id in player.weapons:
		var lvl: int = player.weapons[id].level
		if lvl < ULTIMATE_LEVEL:
			pool.append({"type": "weapon", "id": id, "level": lvl + 1})
	for id in PASSIVES:
		var lvl: int = player.passives.get(id, 0)
		if lvl < PASSIVE_MAX_LEVEL and (lvl > 0 or player.passives.size() < player.passive_slots):
			pool.append({"type": "passive", "id": id, "level": lvl + 1})
	return _pick(pool, count)


## Coffre de boss : une nouvelle attaque (hors attaques verrouillées par un secret), ou 2 niveaux d'un coup si les 6 emplacements sont pris.
static func roll_chest_choices(player: Player, count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	if player.weapons.size() < MAX_WEAPONS:
		for id in WEAPONS:
			if not player.weapons.has(id) and not Secrets.is_weapon_locked(id):
				pool.append({"type": "weapon", "id": id, "level": 1})
	if pool.is_empty():
		for id in player.weapons:
			var lvl: int = player.weapons[id].level
			if lvl < ULTIMATE_LEVEL:
				pool.append({"type": "weapon", "id": id, "level": mini(lvl + 2, ULTIMATE_LEVEL)})
	return _pick(pool, count)


static func _pick(pool: Array[Dictionary], count: int) -> Array[Dictionary]:
	pool.shuffle()
	# L'arme ultime est toujours proposée quand elle est disponible.
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.level == ULTIMATE_LEVEL and b.level != ULTIMATE_LEVEL)
	var result: Array[Dictionary] = []
	for i in mini(count, pool.size()):
		result.append(pool[i])
	if result.is_empty():
		result.append({"type": "heal", "id": "heal", "level": 1})
	return result


static func title_of(choice: Dictionary) -> String:
	match choice.type:
		"weapon":
			var w: Dictionary = WEAPONS[choice.id]
			if choice.level == ULTIMATE_LEVEL:
				return "ARME ULTIME : " + str(w.ultimate)
			return w.name if choice.level == 1 else "%s  niv. %d" % [w.name, choice.level]
		"passive":
			var p: Dictionary = PASSIVES[choice.id]
			return p.name if choice.level == 1 else "%s  niv. %d" % [p.name, choice.level]
		_:
			return "Conserves"


static func description_of(choice: Dictionary) -> String:
	match choice.type:
		"weapon":
			var w: Dictionary = WEAPONS[choice.id]
			if choice.level == ULTIMATE_LEVEL:
				return str(w.ultimate_desc)
			var prefix := "Nouvelle attaque. " if choice.level == 1 else ""
			return prefix + str(w.desc[choice.level - 1])
		"passive":
			return str(PASSIVES[choice.id].desc)
		_:
			return "Soigne 40 PV."
