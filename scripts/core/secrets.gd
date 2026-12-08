class_name Secrets
extends RefCounted
## Objectifs secrets des cartes : ce qui est fait, les objets ramassés et les déblocages.
## La liste des objectifs vient directement des cartes (res://maps/) : un héros ou une attaque
## donné en récompense par un objectif est verrouillé tant que cet objectif n'est pas réussi.

static var _catalog: Array[Dictionary] = []


## Tous les objectifs de toutes les zones (chargés une fois depuis les cartes).
static func catalog() -> Array[Dictionary]:
	if _catalog.is_empty():
		for i in ZombieTypes.ZONES.size():
			var path: String = ZombieTypes.ZONES[i].get("map", "")
			if path == "" or not ResourceLoader.exists(path):
				continue
			var m: GameMap = (load(path) as PackedScene).instantiate()
			for o in m.objectives():
				_catalog.append(o.describe(m.map_id(), i))
			m.free()
	return _catalog


static func zone_objectives(zone_index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for d in catalog():
		if d.zone == zone_index:
			result.append(d)
	return result


static func done_count(zone_index: int) -> int:
	var n := 0
	for d in zone_objectives(zone_index):
		if is_done(d.key):
			n += 1
	return n


static func is_done(key: String) -> bool:
	return Save.data.secrets.has(key)


static func is_item_collected(key: String, item: String) -> bool:
	return Save.data.secret_items.has(key + "/" + item)


static func collect_item(key: String, item: String) -> void:
	Save.data.secret_items[key + "/" + item] = true
	Save.save_data()


static func items_collected(key: String) -> int:
	var n := 0
	for k in Save.data.secret_items:
		if str(k).begins_with(key + "/"):
			n += 1
	return n


## Marque l'objectif comme réussi et donne la récompense. Retourne le texte de la récompense.
static func complete(key: String, o: SecretObjective) -> String:
	Save.data.secrets[key] = true
	if o.reward == SecretObjective.Reward.SCRAP:
		Save.data.scrap = int(Save.data.scrap) + o.reward_amount
	Save.save_data()
	return reward_text(o.reward, o.reward_id, o.reward_amount)


static func reward_text(reward: int, id: String, amount: int) -> String:
	match reward:
		SecretObjective.Reward.HERO:
			return "Nouveau héros : " + str(Heroes.HEROES.get(id, {}).get("name", id))
		SecretObjective.Reward.WEAPON:
			return "Nouvelle attaque : " + str(Upgrades.WEAPONS.get(id, {}).get("name", id))
		SecretObjective.Reward.ARTIFACT:
			return "Nouvel artéfact : " + str(Artifacts.ARTIFACTS.get(id, {}).get("name", id))
	return "+%d ferraille" % amount


## L'objectif qui débloque ce héros ou cette attaque, s'il n'est pas encore réussi ({} sinon).
static func locking_objective(reward: int, id: String) -> Dictionary:
	var found := {}
	for d in catalog():
		if d.reward == reward and d.reward_id == id:
			if is_done(d.key):
				return {}
			found = d
	return found


static func is_hero_locked(id: String) -> bool:
	return not locking_objective(SecretObjective.Reward.HERO, id).is_empty()


static func is_weapon_locked(id: String) -> bool:
	return not locking_objective(SecretObjective.Reward.WEAPON, id).is_empty()
