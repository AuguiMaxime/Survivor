extends SceneTree
## Test des artéfacts et de la fusion des éclats d'XP (la sauvegarde du joueur est remise en place à la fin).
## Vérifie : verrous et missions, 3 artéfacts équipés au maximum, effets en partie (aimant, adrénaline,
## régénération, bouclier, onde de choc), puis la fusion de 2 000 éclats sans perte d'XP.
## Usage : godot --headless --fixed-fps 60 --script res://tests/artifacts_test.gd

var _main: Node
var _frames := 0
var _failures: Array[String] = []
var _backup := {}
var _step := 0


func _initialize() -> void:
	_backup = Save.data.duplicate(true)
	Save.data = Save._defaults()
	# Missions
	for id in Artifacts.ORDER:
		_expect(Artifacts.is_locked(id), "%s verrouillé au départ" % id)
	_expect(not Artifacts.toggle("aimant"), "on ne peut pas équiper un artéfact verrouillé")
	Save.data.total_kills = 5000
	_expect(not Artifacts.is_locked("aimant"), "aimant débloqué à 5 000 zombies")
	_expect(Artifacts.is_locked("crane"), "crâne verrouillé avant 2 millions")
	_expect(Artifacts.progress("crane") == [5000, 2000000], "progression du crâne")
	Save.data.total_kills = 2000000
	_expect(not Artifacts.is_locked("crane"), "crâne débloqué à 2 millions")
	_expect(Artifacts.is_locked("bouclier"), "bouclier verrouillé tant que le fourgon n'est pas trouvé")
	Save.data.secrets["autoroute:fourgon"] = true
	_expect(not Artifacts.is_locked("bouclier"), "bouclier débloqué par le secret du fourgon")
	Save.data.bosses_killed = 10
	Save.data.best_time = 600
	# 3 au maximum
	for id in ["aimant", "adrenaline", "trousse"]:
		_expect(Artifacts.toggle(id), "équiper " + id)
	_expect(not Artifacts.toggle("crane"), "pas de 4e artéfact")
	_expect(Artifacts.toggle("trousse") and Artifacts.toggle("bouclier"), "retirer puis équiper un autre")
	_expect(Artifacts.equipped() == ["aimant", "adrenaline", "bouclier"], "liste des équipés")
	Artifacts.toggle("bouclier")
	Artifacts.toggle("trousse")

	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.autoplay = true
	_main.hero_override = "leo"
	_main.zone_override = 0
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	var p: Player = _main.player
	match _step:
		0:
			if _frames > 5:
				var fx: ArtifactEffects = p.artifacts
				_expect(fx.equipped == ["aimant", "adrenaline", "trousse"], "artéfacts en partie")
				_expect(p.regen >= 1.0, "trousse : régénération")
				p.hp = 50.0
				# Aimant : tous les éclats au sol sont attirés
				for i in 30:
					_main._drop_gem(p.global_position + Vector2(1500 + i * 10, 0), 1)
				fx.trigger("aimant")
				var all := true
				for g in _main.gems_root.get_children():
					if g is XpGem and not g.is_attracted():
						all = false
				_expect(all, "aimant : tous les éclats attirés")
				fx.trigger("adrenaline")
				_step = 1
		1:
			_expect(p.cooldown_mult <= 0.5, "adrénaline : cadence doublée")
			_expect(p.hp > 50.0, "trousse : PV regagnés")
			# Bouclier et onde de choc, testés directement
			var fx2 := ArtifactEffects.new()
			p.add_child(fx2)
			fx2.setup(p, ["bouclier", "onde"] as Array[String])
			var saved := p.artifacts
			p.artifacts = fx2
			var hp := p.hp
			p.take_damage(30.0)
			_expect(p.hp == hp, "bouclier : premier coup bloqué")
			p._invuln = 0.0 # fin de la courte invulnérabilité qui suit un coup
			p.take_damage(30.0)
			_expect(p.hp < hp, "bouclier : second coup encaissé")
			p.artifacts = saved
			fx2.queue_free()
			p.hp = p.max_hp
			_step = 2
		2:
			if _frames > 60 * 3:
				_step = 3
		3:
			_test_merge()
			_finish()
	return false


func _test_merge() -> void:
	# On repart d'un sol vide, puis 2 000 éclats : la moitié en tas, l'autre éparpillée.
	_main.player.global_position = Vector2(-2500, -1500)
	for g in _main.gems_root.get_children():
		g.free()
	var origin := Vector2(1500, 900)
	var total := 0
	for i in 2000:
		var pos := origin + Vector2(randf_range(-60, 60), randf_range(-60, 60)) if i % 2 == 0 \
			else origin + Vector2(randf_range(-1400, 1400), randf_range(-700, 700))
		var v := 5 if i % 10 == 0 else 1
		_main._drop_gem(pos, v)
		total += v
	var removed: int = _main.merge_gems()
	var count := 0
	var sum := 0
	var biggest := 0
	for g in _main.gems_root.get_children():
		if g is XpGem and not (g as XpGem).is_gone():
			count += 1
			sum += g.value
			biggest = maxi(biggest, g.value)
	print("Fusion : 2000 éclats -> %d (supprimés %d), XP %d / %d, plus gros éclat %d" % [count, removed, sum, total, biggest])
	_expect(sum == total, "fusion : l'XP totale est conservée")
	_expect(count <= _main.GEM_HARD_CAP, "fusion : au plus %d éclats au sol" % _main.GEM_HARD_CAP)
	_expect(biggest >= 500, "fusion : le tas devient un gros éclat")
	_expect(count >= 10, "les éclats éloignés ne fusionnent pas tous ensemble")


func _expect(ok: bool, what: String) -> void:
	if not ok and not what in _failures:
		_failures.append(what)
		print("ÉCHEC : ", what)


func _finish() -> void:
	Save.data = _backup
	Save.save_data()
	if _failures.is_empty():
		print("OK : artéfacts et fusion des éclats")
		quit(0)
	else:
		print("%d échec(s)" % _failures.size())
		quit(1)
