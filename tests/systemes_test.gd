extends SceneTree
## Test des systèmes ajoutés en 0.3.0 (la sauvegarde du joueur est remise en place à la fin) :
## réserve d'objets (zombies, éclats, balles réutilisés), synergies, nouveaux objets passifs,
## bonus au sol (bombe, chrono, caisse), événements, Menace, améliorations du camp, sons synthétisés.
## Usage : godot --headless --fixed-fps 60 --script res://tests/systemes_test.gd

var _main: Node
var _frames := 0
var _failures: Array[String] = []
var _backup := {}


func _initialize() -> void:
	_backup = Save.data.duplicate(true)
	Save.data = Save._defaults()
	Save._settings_cache.clear()
	# Améliorations du camp et Menace (sans partie)
	Save.data.scrap = 100000
	_expect(Save.buy("revive"), "achat de Seconde chance")
	_expect(not Save.can_buy("revive"), "Seconde chance : un seul rang")
	for i in 6:
		Save.buy("armor")
	_expect(Save.rank("armor") == Save.max_rank("armor") and not Save.can_buy("armor"), "armure plafonnée à son rang max")
	_expect(Save.menace(0) == 0 and Save.menace_unlocked(0) == 0, "Menace verrouillée au départ")
	Save.data.menace_sel = 3
	_expect(Save.menace(0) == 0, "Menace choisie limitée à ce qui est débloqué")
	_expect(Save.unlock_menace(0, 0) and Save.menace_unlocked(0) == 1, "battre le boss débloque la Menace 1")
	_expect(Save.menace(0) == 1, "Menace 1 jouable")
	_expect(not Save.unlock_menace(0, 0), "rebattre le boss en Menace 0 ne débloque rien de plus")
	Save.data.menace_sel = 0
	# Sons : chaque son synthétisé n'est pas vide
	for s in Sfx.SOUNDS:
		_expect(Sfx._synth(s).size() > 100, "son « %s » synthétisé" % s)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.autoplay = true
	_main.hero_override = "leo"
	_main.zone_override = 0
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	var p: Player = _main.player
	match _frames:
		3:
			p.max_hp = 1e6
			p.hp = 1e6
			_expect(p.armor >= 3.0, "armure du camp appliquée")
			_expect(p.revives == 1, "Seconde chance chargée")
			# Réserve : 50 zombies tués puis 50 recréés = les mêmes nœuds
			for i in 50:
				_main._spawn_zombie("rodeur", p.global_position + Vector2(600 + i * 3, 0))
		5:
			var first: Array = _main.zombies_root.get_children().duplicate()
			for z in first:
				(z as Zombie).take_damage(1e6)
			set_meta("first", first)
		8:
			_expect(Pool.size("zombie") >= 50, "zombies morts rangés dans la réserve (%d)" % Pool.size("zombie"))
			var first: Array = get_meta("first")
			var reused := 0
			for i in 50:
				var z: Zombie = _main._spawn_zombie("coureur", p.global_position + Vector2(-600, i * 3))
				if z in first:
					reused += 1
					_expect(not z.is_dead() and z.hp == z.max_hp and z.type_id == "coureur", "zombie réutilisé remis à neuf")
			_expect(reused >= 45, "zombies réutilisés (%d / 50)" % reused)
		10:
			# Objets passifs
			var dmg := p.damage_mult
			p.apply_upgrade({"type": "passive", "id": "area", "level": 1})
			p.apply_upgrade({"type": "passive", "id": "crit", "level": 1})
			p.apply_upgrade({"type": "passive", "id": "cooldown", "level": 1})
			_expect(is_equal_approx(p.area_mult, 1.1), "Gros calibre : +10 % de zone")
			_expect(p.crit_chance > 0.08, "Œil de lynx : critiques")
			_expect(p.fire_rate_mult < 1.0, "Gâchette facile : cadence")
			_expect(p.damage_mult == dmg, "les autres stats ne bougent pas")
			# Synergies : proposées seulement quand les deux attaques sont au niveau 4
			p.add_weapon("flamethrower")
			p.weapons.pistol.level = 3
			p.weapons.flamethrower.level = 4
			_expect(not "incendiaire" in Upgrades.available_synergies(p), "synergie absente avant le niveau 4")
			p.weapons.pistol.level = 4
			_expect("incendiaire" in Upgrades.available_synergies(p), "synergie proposée au niveau 4")
			var found := false
			for i in 10:
				for c in Upgrades.roll_level_choices(p, 3):
					if c.type == "synergy":
						found = true
			_expect(found, "la carte de synergie sort aux montées de niveau")
			p.apply_upgrade({"type": "synergy", "id": "incendiaire", "level": 1})
			_expect(p.has_synergy("incendiaire") and not "incendiaire" in Upgrades.available_synergies(p), "synergie prise une seule fois")
			_expect(Upgrades.title_of({"type": "synergy", "id": "incendiaire", "level": 1}) == "Balles incendiaires", "titre de la carte de synergie")
		12:
			# Balles incendiaires : un zombie touché brûle
			var z: Zombie = _main._spawn_zombie("blinde", p.global_position + Vector2(120, 0))
			z.max_hp = 1e5
			z.hp = 1e5
			set_meta("target", z)
		90:
			var z: Zombie = get_meta("target")
			_expect(Zombie.damage_by_source.get("pistol", 0.0) > 0.0, "dégâts du pistolet comptés")
			_expect(z.burn_t > 0.0 or z.hp < z.max_hp, "le blindé a été touché")
			# Bonus : chrono puis bombe
			_main._on_pickup(_pickup("chrono"))
			_expect(Zombie.frozen, "chrono : zombies gelés")
			for i in 20:
				_main._spawn_zombie("rodeur", p.global_position + Vector2(200, -200 + i * 20))
			_main._on_pickup(_pickup("bombe"))
		94:
			var alive := 0
			for z in _main.zombies_root.get_children():
				if z != get_meta("target") and not (z as Zombie).is_dead() and (z as Node2D).global_position.distance_to(p.global_position) < 300.0:
					alive += 1
			_expect(alive == 0, "bombe : plus aucun zombie proche (%d)" % alive)
			var before: int = _main._pending_levels
			_main.autoplay = false
			_main._on_pickup(_pickup("caisse"))
			_expect(_main._pending_levels == before + 1, "caisse : une carte de niveau en plus")
			_main.autoplay = true
			_main.level_up_menu.call_deferred("pick_first")
		100:
			# Événements : chacun s'exécute sans erreur
			for e in ZombieTypes.EVENTS:
				_main._run_event(e, 5)
			var charging := 0
			for z in _main.zombies_root.get_children():
				if (z as Zombie).charge_t > 0.0:
					charging += 1
			_expect(charging >= 10, "ruée : les coureurs foncent tout droit (%d)" % charging)
		60 * 7:
			_expect(not Zombie.frozen, "chrono : le gel s'arrête après 5 s")
			_expect(_main._damage_summary(4) != "", "résumé des dégâts pour l'écran de fin")
			_finish()
	return false


func _pickup(kind: String) -> Pickup:
	var pk := Pickup.new()
	pk.kind = kind
	return pk


func _expect(ok: bool, what: String) -> void:
	if not ok and not what in _failures:
		_failures.append(what)
		print("ÉCHEC : ", what)


func _finish() -> void:
	Save.data = _backup
	Save._settings_cache.clear()
	Save.save_data()
	if _failures.is_empty():
		print("OK : réserve, synergies, objets, bonus, événements, Menace et sons")
		quit(0)
	else:
		print("%d échec(s)" % _failures.size())
		quit(1)
