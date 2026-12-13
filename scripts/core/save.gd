class_name Save
extends RefCounted
## Progression du compte, gardée entre les parties dans user://sauvegarde.json :
## XP de compte, ferraille, améliorations permanentes achetées, héros et zone choisis,
## objectifs secrets réussis et objets secrets ramassés (voir Secrets), artéfacts équipés (voir Artifacts).
## Tout est statique : on écrit Save.data, Save.buy("damage")... depuis n'importe quel script.

const PATH := "user://sauvegarde.json"

## Améliorations permanentes achetées avec la ferraille. Chaque rang coûte 50 % de plus.
## max : rang maximum (MAX_RANK par défaut).
const UPGRADES := {
	"max_hp": {"name": "PV max", "per_rank": 0.05, "label": "+5 % PV max", "base_cost": 100},
	"damage": {"name": "Dégâts", "per_rank": 0.03, "label": "+3 % dégâts", "base_cost": 150},
	"speed": {"name": "Vitesse", "per_rank": 0.02, "label": "+2 % vitesse", "base_cost": 120},
	"magnet": {"name": "Attraction", "per_rank": 0.08, "label": "+8 % rayon d'attraction", "base_cost": 80},
	"armor": {"name": "Armure", "per_rank": 0.5, "label": "-0,5 dégât par coup reçu", "base_cost": 140, "max": 6},
	"regen": {"name": "Récupération", "per_rank": 0.1, "label": "+0,1 PV par seconde", "base_cost": 130, "max": 5},
	"cooldown": {"name": "Cadence", "per_rank": 0.02, "label": "-2 % de temps de recharge", "base_cost": 180, "max": 8},
	"crit": {"name": "Précision", "per_rank": 0.01, "label": "+1 % de coups critiques", "base_cost": 160, "max": 8},
	"growth": {"name": "Croissance", "per_rank": 0.03, "label": "+3 % d'XP gagnée", "base_cost": 140},
	"greed": {"name": "Récupérateur", "per_rank": 0.05, "label": "+5 % de ferraille gagnée", "base_cost": 120},
	"revive": {"name": "Seconde chance", "per_rank": 1.0, "label": "Revivre une fois par partie (50 % PV)", "base_cost": 1500, "max": 1},
}
const MAX_RANK := 10

## Niveaux de Menace (comme une difficulté choisie) : débloqués zone par zone en battant le boss.
## Chaque niveau : PV des zombies +25 %, apparitions +15 %, ferraille et XP de compte +20 %.
const MAX_MENACE := 5

## Réglages (pause et camp).
const SETTINGS := {"sfx": true, "music": true, "vibration": true, "numbers": true, "shake": true}

## Niveau de compte -> déblocage (voir le game design).
const LEVEL_UNLOCKS := {
	3: "4e emplacement d'objet passif",
	5: "+1 relance par partie",
	8: "5e emplacement d'objet passif",
	15: "6e emplacement d'objet passif",
	20: "4 cartes au lieu de 3",
}

static var data := {}:
	get:
		if data.is_empty():
			load_data()
		return data


static func _defaults() -> Dictionary:
	return {"account_xp": 0, "account_level": 1, "scrap": 0, "upgrades": {}, "hero": "leo", "zone": 0,
		"total_kills": 0, "bosses_killed": 0, "best_time": 0,
		"secrets": {}, "secret_items": {}, "artifacts": [],
		"settings": SETTINGS.duplicate(), "menace": {}, "menace_sel": 0, "best_kills": 0, "runs": 0}


static func load_data() -> void:
	_settings_cache.clear()
	data = _defaults()
	if not FileAccess.file_exists(PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		for k in parsed:
			data[k] = parsed[k]


static func save_data() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


static func reset() -> void:
	data = _defaults()
	save_data()


# --- Améliorations ------------------------------------------------------

static func rank(id: String) -> int:
	return int(data.upgrades.get(id, 0))


static func bonus(id: String) -> float:
	return rank(id) * float(UPGRADES[id].per_rank)


static func cost(id: String) -> int:
	return int(round(UPGRADES[id].base_cost * pow(1.5, rank(id))))


static func max_rank(id: String) -> int:
	return int(UPGRADES[id].get("max", MAX_RANK))


static func can_buy(id: String) -> bool:
	return rank(id) < max_rank(id) and int(data.scrap) >= cost(id)


static func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	data.scrap = int(data.scrap) - cost(id)
	data.upgrades[id] = rank(id) + 1
	save_data()
	return true


# --- Réglages ------------------------------------------------------------

## Appelé très souvent (à chaque coup, chaque son) : on garde une copie, sans relire la sauvegarde.
static var _settings_cache := {}


static func setting(key: String) -> bool:
	if _settings_cache.is_empty():
		var st: Variant = data.get("settings", {})
		_settings_cache = SETTINGS.duplicate()
		if st is Dictionary:
			for k in st:
				_settings_cache[k] = bool(st[k])
	return bool(_settings_cache.get(key, true))


static func set_setting(key: String, value: bool) -> void:
	if not data.get("settings") is Dictionary:
		data.settings = SETTINGS.duplicate()
	data.settings[key] = value
	_settings_cache.clear()
	save_data()


# --- Menace ---------------------------------------------------------------

## Niveau de Menace le plus haut débloqué pour cette zone (0 = normal).
static func menace_unlocked(zone: int) -> int:
	return int((data.get("menace", {}) as Dictionary).get(str(zone), 0))


## Menace choisie pour la prochaine partie, limitée à ce qui est débloqué.
static func menace(zone: int) -> int:
	return clampi(int(data.get("menace_sel", 0)), 0, menace_unlocked(zone))


## Victoire contre le boss d'une zone à la Menace m : débloque m + 1.
static func unlock_menace(zone: int, m: int) -> bool:
	if not data.get("menace") is Dictionary:
		data.menace = {}
	var next := mini(m + 1, MAX_MENACE)
	if next > menace_unlocked(zone):
		data.menace[str(zone)] = next
		save_data()
		return true
	return false


# --- Compte -------------------------------------------------------------

static func level() -> int:
	return int(data.account_level)


static func xp_needed(lvl: int) -> int:
	return int(round(100.0 * pow(1.25, lvl - 1)))


static func passive_slots() -> int:
	var lvl := level()
	return 3 + int(lvl >= 3) + int(lvl >= 8) + int(lvl >= 15)


static func rerolls() -> int:
	return 1 + int(level() >= 5)


static func card_count() -> int:
	return 4 if level() >= 20 else 3


## Ajoute les gains d'une partie. Retourne la liste des déblocages obtenus.
static func add_run_rewards(account_xp: int, scrap: int, kills: int, bosses: int, time: int) -> Array[String]:
	var unlocked: Array[String] = []
	data.scrap = int(data.scrap) + scrap
	data.total_kills = int(data.total_kills) + kills
	data.bosses_killed = int(data.bosses_killed) + bosses
	data.best_time = maxi(int(data.best_time), time)
	data.best_kills = maxi(int(data.get("best_kills", 0)), kills)
	data.runs = int(data.get("runs", 0)) + 1
	data.account_xp = int(data.account_xp) + account_xp
	while int(data.account_xp) >= xp_needed(level()):
		data.account_xp = int(data.account_xp) - xp_needed(level())
		data.account_level = level() + 1
		unlocked.append("Niveau de compte %d" % level())
		if LEVEL_UNLOCKS.has(level()):
			unlocked.append(LEVEL_UNLOCKS[level()])
	save_data()
	return unlocked
