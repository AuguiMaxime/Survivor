extends SceneTree
## Test des cartes et des objectifs secrets (la sauvegarde du joueur est remise en place à la fin).
## Vérifie chaque carte (comme le bouton « Vérifier la carte »), les verrous des héros et attaques,
## puis réussit les 3 secrets de la Banlieue en partie : ramasser, tuer dans la zone, rester dans la zone.
## Usage : godot --headless --fixed-fps 60 --script res://tests/secrets_test.gd

var _main: Node
var _frames := 0
var _failures: Array[String] = []
var _backup := {}
var _step := 0
var _items: Array[SecretItem] = []
var _scrap_before := 0


func _initialize() -> void:
	_backup = Save.data.duplicate(true)
	Save.data = Save._defaults()
	for i in ZombieTypes.ZONES.size():
		var m: GameMap = (load(ZombieTypes.ZONES[i].map) as PackedScene).instantiate()
		var issues := m.check()
		_expect(issues.is_empty(), "carte %s : %s" % [m.map_name, issues])
		_expect(m.objectives().size() >= 2, "carte %s : au moins 2 secrets" % m.map_name)
		print("Carte %s : %d secrets, %d obstacles" % [m.map_name, m.objectives().size(), m.obstacles().size()])
		m.free()
	for h in ["ines", "sam", "kara"]:
		_expect(Secrets.is_hero_locked(h), "%s verrouillée au départ" % h)
	_expect(not Secrets.is_hero_locked("leo"), "Léo libre")
	_expect(Secrets.is_weapon_locked("molotov") and Secrets.is_weapon_locked("laser"), "Molotov et laser verrouillés")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.autoplay = true
	_main.hero_override = "leo"
	_main.zone_override = 0
	root.add_child(_main)


func _objective(id: String) -> SecretObjective:
	for o in _main.map.objectives():
		if o.objective_id == id:
			return o
	return null


func _process(_delta: float) -> bool:
	_frames += 1
	_main.player.hp = _main.player.max_hp # invincible pendant le test
	match _step:
		0:
			if _frames > 5:
				for c in Upgrades.roll_chest_choices(_main.player, 10):
					_expect(c.id != "molotov" and c.id != "laser", "pas d'attaque verrouillée dans un coffre")
				_items = _objective("radio").items()
				_step = 1
		1: # ramasser les pièces de radio une par une
			if _frames % 10 == 0:
				if _items.is_empty():
					_expect(_objective("radio").done, "radio réussie")
					_expect(not Secrets.is_hero_locked("ines"), "Inès débloquée")
					_step = 2
				else:
					_main.player.global_position = _items.pop_back().global_position
		2: # tuer 120 zombies sur le parking
			var parking := _objective("parking")
			for i in parking.target:
				_main.map.on_zombie_killed(parking.global_position + Vector2(50, 0))
			_expect(parking.done, "parking réussi")
			_expect(not Secrets.is_weapon_locked("molotov"), "Molotov débloqué")
			_expect(_main.player.weapons.has("molotov"), "Molotov donné tout de suite")
			_scrap_before = int(Save.data.scrap)
			_step = 3
		3: # rester dans la serre
			var serre := _objective("serre")
			_main.player.global_position = serre.global_position
			if serre.done:
				_expect(int(Save.data.scrap) == _scrap_before + serre.reward_amount, "ferraille de la serre")
				_expect(Secrets.done_count(0) == 3, "3 secrets sur 3 dans la Banlieue")
				_step = 4
			elif _frames > 60 * 60:
				_expect(false, "serre réussie en moins d'une minute")
				_step = 4
		4:
			_main.open_map()
			_step = 5
		5:
			_expect(_main.map_view.visible, "la carte s'ouvre")
			_finish()
	return false


func _expect(ok: bool, what: String) -> void:
	if not ok and not what in _failures:
		_failures.append(what)
		print("ÉCHEC : ", what)


func _finish() -> void:
	Save.data = _backup
	Save.save_data()
	if _failures.is_empty():
		print("OK : cartes et objectifs secrets")
		quit(0)
	else:
		print("%d échec(s)" % _failures.size())
		quit(1)
