extends SceneTree
## Test de fumée : lance une partie en pilote automatique pendant N secondes de jeu
## (le joueur fuit les zombies et prend toujours la première carte), puis affiche un bilan.
## Usage : godot --headless --fixed-fps 60 --script res://tests/smoke_test.gd -- <secondes> [héros] [zone] [boss] [ultimes]
##   boss    : fait apparaître Le Gros, La Cracheuse puis Le Boucher pendant la partie
##   ultimes : donne 6 attaques déjà en arme ultime

var _main: Node
var _frames := 0
var _target_frames := 60 * 90
var _bosses := false
var _ultimates := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_target_frames = int(args[0]) * 60
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.autoplay = true
	if args.size() > 1: _main.hero_override = args[1]
	if args.size() > 2: _main.zone_override = int(args[2])
	_bosses = "boss" in args
	_ultimates = "ultimes" in args
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2 and _ultimates:
		for id in Upgrades.WEAPONS:
			if _main.player.weapons.size() >= Upgrades.MAX_WEAPONS and not _main.player.weapons.has(id):
				continue
			if not _main.player.weapons.has(id):
				_main.player.add_weapon(id)
			_main.player.weapons[id].level = Upgrades.ULTIMATE_LEVEL
	if _bosses:
		if _frames == 60 * 5: _main.spawn_boss("gros")
		if _frames == 60 * 25: _main.spawn_boss("cracheuse")
		if _frames == 60 * 45: _main.spawn_boss("boucher")
	if _frames % 600 == 0:
		_report("t=%ds" % (_frames / 60))
	if _frames >= _target_frames or _main.game_over:
		_report("FIN")
		var weapons := []
		for id in _main.player.weapons:
			weapons.append("%s:%d" % [id, _main.player.weapons[id].level])
		print("Héros : ", _main.player.hero_id, " | Armes : ", ", ".join(weapons), " | Passifs : ", _main.player.passives,
			" | Boss tués : ", _main.run_bosses, " | XP compte : ", _main.run_account_xp, " | Ferraille : ", _main.run_scrap)
		quit(0)
	return false


func _report(tag: String) -> void:
	print("%s  temps=%.0fs  tués=%d  niveau=%d  pv=%.0f/%.0f  zombies=%d  fps=%d" % [
		tag, _main.elapsed, _main.kills, _main.player.level, _main.player.hp, _main.player.max_hp,
		_main.zombies_root.get_child_count(), Engine.get_frames_per_second()])
