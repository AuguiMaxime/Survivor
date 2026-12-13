extends SceneTree
## Banc d'essai de performance : partie en pilote automatique, horde au maximum, 6 armes ultimes,
## joueur invincible. Mesure le temps CPU moyen et le pire temps par image (scripts + physique + dessin).
## Usage : godot --headless --fixed-fps 60 --script res://tests/perf_test.gd -- [secondes=30] [zombies=400]
## Le rendu GPU n'est pas mesuré en mode headless : c'est la partie CPU (la plus chère sur mobile ici).

var _main: Node
var _frames := 0
var _seconds := 30
var _zombies := 400
var _last := 0
var _times: Array[float] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: _seconds = int(args[0])
	if args.size() > 1: _zombies = int(args[1])
	# Options de diagnostic : sansfx (pas d'effets), sanschiffres, sanssons.
	var a := OS.get_cmdline_user_args()
	Save.data.settings = Save.SETTINGS.duplicate()
	Save.data.settings.numbers = not "sanschiffres" in a
	Save.data.settings.sfx = not "sanssons" in a
	Save._settings_cache.clear()
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.autoplay = true
	_main.hero_override = "leo"
	_main.zone_override = 0
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	var now := Time.get_ticks_usec()
	if _frames == 2 and "sansfx" in OS.get_cmdline_user_args():
		_main.fx.queue_free()
	if _frames == 2:
		var p: Player = _main.player
		p.max_hp = 1e9
		p.hp = 1e9
		for id in ([] if "sansarmes" in OS.get_cmdline_user_args() else ["pistol", "saw", "laser", "pulse", "wrench", "flamethrower"]):
			if not p.weapons.has(id):
				p.add_weapon(id)
			p.weapons[id].level = Upgrades.ULTIMATE_LEVEL
		_main.elapsed = 6.0 * 60.0
	# Garde la horde pleine pour mesurer le pire cas.
	if _frames > 2:
		var missing: int = _zombies - _main.zombies_root.get_child_count()
		for i in mini(missing, 40):
			_main._spawn_zombie(_main._pick_type(), _main._random_offscreen_position() * Vector2(randf_range(0.3, 1.0), randf_range(0.3, 1.0)))
	# Diagnostic : cacher=World/Gems,Hud masque ces nœuds pour compter leurs appels de dessin.
	if _frames == 100:
		for n in OS.get_cmdline_user_args():
			if n.begins_with("cacher="):
				for part in n.trim_prefix("cacher=").split(",", false):
					_main.get_node(part).visible = false
	# On ignore les 2 premières secondes (chargement).
	if _frames > 120 and _last > 0:
		_times.append((now - _last) / 1000.0)
	_last = now
	if _frames >= _seconds * 60 + 120:
		_times.sort()
		var total := 0.0
		for t in _times:
			total += t
		var avg := total / _times.size()
		var p95 := _times[int(_times.size() * 0.95)]
		var worst := _times[-1]
		print("RENDU  appels de dessin=%d  objets=%d  primitives=%d" % [
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		print("PERF  tués/s=%d  zombies=%d  éclats=%d  projectiles=%d  image moyenne=%.2f ms  p95=%.2f ms  pire=%.2f ms" % [
			int(_main.kills / maxf(_main.elapsed - 360.0, 1.0)), _main.zombies_root.get_child_count(), _main.gems_root.get_child_count(),
			_main.projectiles_root.get_child_count(), avg, p95, worst])
		quit(0)
	return false
