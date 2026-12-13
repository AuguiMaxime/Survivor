class_name Juice
extends RefCounted
## « Game feel » : secousses de caméra, micro-arrêts sur les gros coups et vibrations du téléphone.
## Les secousses passent par ShakeCamera (la caméra du joueur) ; tout est réglable dans la pause.


## Secoue la caméra. amount : 0,1 (petit choc) à 1 (énorme explosion).
static func shake(amount: float) -> void:
	if not bool(Save.setting("shake")):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	var cam := tree.root.get_viewport().get_camera_2d() as ShakeCamera
	if cam:
		cam.add_trauma(amount)


## Ralentit le temps une fraction de seconde (mort d'un boss, gros coup reçu) : le coup « pèse ».
static func hitstop(duration := 0.06, scale := 0.05) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or Engine.time_scale < 1.0:
		return
	Engine.time_scale = scale
	# Minuterie en temps réel (ignore time_scale), qui tourne même en pause.
	tree.create_timer(duration, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


## Vibration courte (Android). Nécessite la permission VIBRATE (export_presets.cfg).
static func vibrate(ms := 30) -> void:
	if bool(Save.setting("vibration")) and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
