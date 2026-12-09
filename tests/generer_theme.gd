extends SceneTree
## Régénère ui/theme.tres (thème global noir et vert) depuis UiStyle.build_theme().
## À relancer après avoir modifié la palette dans scripts/ui/ui_style.gd :
##   godot --headless --script res://tests/generer_theme.gd


func _initialize() -> void:
	var err := ResourceSaver.save(UiStyle.build_theme(), "res://ui/theme.tres")
	print("ui/theme.tres : ", "OK" if err == OK else "erreur %d" % err)
	quit(0 if err == OK else 1)
