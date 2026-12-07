extends SceneTree
## Test de fumée : lance une partie en pilote automatique pendant N secondes de jeu
## (le joueur tourne en rond et prend toujours la première carte), puis affiche un bilan.
## Usage : godot --headless --fixed-fps 60 --script res://tests/smoke_test.gd -- 120

var _main: Node
var _frames := 0
var _target_frames := 60 * 90


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_target_frames = int(args[0]) * 60
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.autoplay = true
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames % 600 == 0:
		_report("t=%ds" % (_frames / 60))
	if _frames >= _target_frames or _main.game_over:
		_report("FIN")
		var weapons := []
		for id in _main.player.weapons:
			weapons.append("%s:%d" % [id, _main.player.weapons[id].level])
		print("Armes : ", ", ".join(weapons), " | Passifs : ", _main.player.passives)
		quit(0)
	return false


func _report(tag: String) -> void:
	print("%s  temps=%.0fs  tués=%d  niveau=%d  pv=%.0f/%.0f  zombies=%d  éclats=%d  fps=%d" % [
		tag, _main.elapsed, _main.kills, _main.player.level, _main.player.hp, _main.player.max_hp,
		_main.zombies_root.get_child_count(), _main.gems_root.get_child_count(), Engine.get_frames_per_second()])
