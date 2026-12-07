class_name Upgrades
extends RefCounted
## Catalogue des bonus proposés à chaque montée de niveau (armes et objets passifs).
## desc[i] décrit ce que donne le niveau i + 1.

const MAX_WEAPONS := 6
const MAX_PASSIVES := 6
const WEAPON_MAX_LEVEL := 8
const PASSIVE_MAX_LEVEL := 5

const WEAPONS := {
	"pistol": {
		"name": "Pistolet",
		"script": "res://scripts/weapons/pistol.gd",
		"desc": [
			"Tire vers le zombie le plus proche.",
			"+1 projectile.",
			"+5 dégâts.",
			"Cadence +25 %.",
			"+1 projectile.",
			"Les balles traversent 1 zombie de plus.",
			"+5 dégâts.",
			"+1 projectile, cadence +25 %.",
		],
	},
	"wrench": {
		"name": "Clé à molette",
		"script": "res://scripts/weapons/wrench.gd",
		"desc": [
			"Frappe circulaire autour de toi, repousse les zombies.",
			"Zone +20 %.",
			"+6 dégâts.",
			"Cadence +18 %.",
			"Zone +20 %.",
			"+8 dégâts.",
			"Cadence +18 %.",
			"+10 dégâts, recul doublé.",
		],
	},
	"molotov": {
		"name": "Cocktail Molotov",
		"script": "res://scripts/weapons/molotov.gd",
		"desc": [
			"Lancé vers la horde, laisse une flaque de feu.",
			"+1 cocktail.",
			"Flaques +25 % plus grandes.",
			"+3 dégâts de brûlure.",
			"Flaques +1 s.",
			"+1 cocktail.",
			"Cadence +25 %.",
			"+4 dégâts, flaques +25 % plus grandes.",
		],
	},
}

const PASSIVES := {
	"max_hp": {
		"name": "Cuir épais",
		"desc": "+20 PV max, et soigne 20 PV.",
	},
	"speed": {
		"name": "Baskets de course",
		"desc": "+10 % de vitesse.",
	},
	"damage": {
		"name": "Rage",
		"desc": "+10 % de dégâts pour toutes les armes.",
	},
}


## Tire `count` choix au hasard parmi les bonus encore possibles pour ce joueur.
static func roll_choices(player: Player, count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for id in WEAPONS:
		if player.weapons.has(id):
			var lvl: int = player.weapons[id].level
			if lvl < WEAPON_MAX_LEVEL:
				pool.append({"type": "weapon", "id": id, "level": lvl + 1})
		elif player.weapons.size() < MAX_WEAPONS:
			pool.append({"type": "weapon", "id": id, "level": 1})
	for id in PASSIVES:
		var lvl: int = player.passives.get(id, 0)
		if lvl < PASSIVE_MAX_LEVEL and (lvl > 0 or player.passives.size() < MAX_PASSIVES):
			pool.append({"type": "passive", "id": id, "level": lvl + 1})
	pool.shuffle()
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
			var prefix := "Nouvelle arme. " if choice.level == 1 else ""
			return prefix + str(w.desc[choice.level - 1])
		"passive":
			return str(PASSIVES[choice.id].desc)
		_:
			return "Soigne 40 PV."
