class_name Artifacts
extends RefCounted
## Artéfacts : bonus passifs équipés au camp avant une partie (3 au maximum).
## Ils ne s'achètent jamais : chacun se débloque en réussissant sa mission.
## Missions :
##   stat   : un total du compte (zombies tués, boss tués, meilleur temps, niveau de compte, secrets réussis)
##   secret : réussir l'objectif secret d'une carte dont la récompense est cet artéfact
##            (SecretObjective avec la récompense « Artéfact » et reward_id = id de l'artéfact)
## Les effets sont appliqués en partie par ArtifactEffects (scripts/artifact_effects.gd).

const MAX_EQUIPPED := 3

const ORDER := ["aimant", "adrenaline", "trousse", "onde", "lunettes", "bouclier", "patte", "crane"]

## period : secondes entre deux déclenchements (0 = effet permanent).
const ARTIFACTS := {
	"aimant": {"name": "Aimant de fortune", "color": Color("4aa3e8"),
		"effect": "Toutes les 2 min, tous les éclats d'XP au sol volent vers toi.",
		"period": 120.0,
		"mission": {"stat": "total_kills", "goal": 5000, "text": "Tuer 5 000 zombies au total"}},
	"adrenaline": {"name": "Seringue d'adrénaline", "color": Color("f2d64b"),
		"effect": "Toutes les 30 s, cadence de tir doublée pendant 6 s.",
		"period": 30.0, "duration": 6.0, "cooldown_mult": 0.5,
		"mission": {"stat": "bosses_killed", "goal": 10, "text": "Vaincre 10 boss ou mini-boss"}},
	"trousse": {"name": "Trousse de secours", "color": Color("5cc26b"),
		"effect": "Régénère 1 PV par seconde.",
		"regen": 1.0,
		"mission": {"stat": "best_time", "goal": 600, "text": "Survivre 10 minutes en une partie"}},
	"onde": {"name": "Grenade à onde de choc", "color": Color("e8604a"),
		"effect": "Toutes les 45 s, une onde repousse et blesse les zombies autour de toi.",
		"period": 45.0, "radius": 320.0, "damage": 40.0,
		"mission": {"stat": "total_kills", "goal": 25000, "text": "Tuer 25 000 zombies au total"}},
	"lunettes": {"name": "Lunettes de chantier", "color": Color("e0a02a"),
		"effect": "+30 % de rayon d'attraction et +10 % d'XP.",
		"magnet": 0.3, "xp": 0.1,
		"mission": {"stat": "account_level", "goal": 5, "text": "Atteindre le niveau de compte 5"}},
	"bouclier": {"name": "Bouclier anti-émeute", "color": Color("9aa7b8"),
		"effect": "Toutes les 20 s, bloque entièrement le prochain coup reçu.",
		"period": 20.0,
		"mission": {"secret": true, "text": "Le ramasser quelque part sur l'Autoroute"}},
	"patte": {"name": "Patte de lapin", "color": Color("c9a0dc"),
		"effect": "+1 relance de cartes par partie.",
		"rerolls": 1,
		"mission": {"stat": "secrets", "goal": 3, "text": "Réussir 3 objectifs secrets"}},
	"crane": {"name": "Crâne du Roi Rouillé", "color": Color("b8402e"),
		"effect": "+25 % de dégâts.",
		"damage": 0.25,
		"mission": {"stat": "total_kills", "goal": 2000000, "text": "Tuer 2 000 000 de zombies au total"}},
}


static func stat_value(stat: String) -> int:
	match stat:
		"account_level":
			return Save.level()
		"secrets":
			return Save.data.secrets.size()
	return int(Save.data.get(stat, 0))


## Progression de la mission : [valeur actuelle, objectif].
static func progress(id: String) -> Array[int]:
	var m: Dictionary = ARTIFACTS[id].mission
	if m.has("secret"):
		return [0 if is_locked(id) else 1, 1]
	return [mini(stat_value(m.stat), int(m.goal)), int(m.goal)]


static func is_locked(id: String) -> bool:
	if Save.data.get("artifacts_unlocked_all", false):
		return false # débloqués par le bouton de test (versions debug)
	var m: Dictionary = ARTIFACTS[id].mission
	if m.has("secret"):
		for d in Secrets.catalog():
			if d.reward == SecretObjective.Reward.ARTIFACT and d.reward_id == id and Secrets.is_done(d.key):
				return false
		return true
	return stat_value(m.stat) < int(m.goal)


static func unlocked() -> Array[String]:
	var result: Array[String] = []
	for id in ORDER:
		if not is_locked(id):
			result.append(id)
	return result


## Artéfacts équipés (les verrouillés ou inconnus sont retirés).
static func equipped() -> Array[String]:
	var result: Array[String] = []
	for id in Save.data.get("artifacts", []):
		if ARTIFACTS.has(id) and not is_locked(id) and not id in result and result.size() < MAX_EQUIPPED:
			result.append(id)
	return result


static func is_equipped(id: String) -> bool:
	return id in equipped()


## Équipe ou retire un artéfact. Retourne false si c'est impossible (verrouillé, déjà 3 équipés).
static func toggle(id: String) -> bool:
	var list := equipped()
	if id in list:
		list.erase(id)
	elif is_locked(id) or list.size() >= MAX_EQUIPPED:
		return false
	else:
		list.append(id)
	Save.data.artifacts = list
	Save.save_data()
	return true


## Somme d'une valeur permanente (regen, damage, magnet, xp, rerolls) sur les artéfacts équipés.
static func total(key: String) -> float:
	var t := 0.0
	for id in equipped():
		t += float(ARTIFACTS[id].get(key, 0.0))
	return t
