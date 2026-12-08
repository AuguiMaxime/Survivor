class_name ArtifactEffects
extends Node2D
## Effets en partie des artéfacts équipés au camp (voir scripts/data/artifacts.gd).
## Enfant du joueur : les bonus permanents sont appliqués au démarrage, les effets à minuterie
## (aimant, adrénaline, onde de choc, bouclier) sont déclenchés ici.

signal triggered(id: String)

var player: Player
var equipped: Array[String] = []
var timers := {} # id -> secondes avant le prochain déclenchement
var adrenaline_left := 0.0
var shield_ready := false
var _wave_t := 0.0 # animation de l'onde de choc


## Applique les bonus permanents des artéfacts et prépare les minuteries.
func setup(p: Player, ids: Array[String]) -> void:
	player = p
	equipped = ids
	for id in ids:
		var a: Dictionary = Artifacts.ARTIFACTS[id]
		player.regen += float(a.get("regen", 0.0))
		player.damage_mult *= 1.0 + float(a.get("damage", 0.0))
		player.xp_mult *= 1.0 + float(a.get("xp", 0.0))
		if a.has("magnet"):
			player.set_pickup_radius(player.pickup_radius * (1.0 + float(a.magnet)))
		if float(a.get("period", 0.0)) > 0.0:
			timers[id] = float(a.period)
	shield_ready = "bouclier" in ids


func has(id: String) -> bool:
	return id in equipped


## Temps restant avant le prochain déclenchement (pour le HUD).
func time_left(id: String) -> float:
	return float(timers.get(id, 0.0))


func _physics_process(delta: float) -> void:
	if player == null or player.is_dead:
		return
	if adrenaline_left > 0.0:
		adrenaline_left -= delta
	for id in timers:
		if id == "bouclier" and shield_ready:
			continue # la minuterie ne repart qu'une fois le bouclier utilisé
		timers[id] -= delta
		if timers[id] <= 0.0:
			timers[id] += float(Artifacts.ARTIFACTS[id].period)
			trigger(id)
	if _wave_t > 0.0:
		_wave_t -= delta
	queue_redraw()


func trigger(id: String) -> void:
	var a: Dictionary = Artifacts.ARTIFACTS[id]
	match id:
		"aimant":
			for g in get_tree().get_nodes_in_group("gems"):
				(g as XpGem).attract(player)
		"adrenaline":
			adrenaline_left = float(a.duration)
		"onde":
			var r := float(a.radius)
			for z in get_tree().get_nodes_in_group("zombies"):
				var zz := z as Zombie
				var d := zz.global_position - player.global_position
				if d.length() < r:
					zz.last_hit_by = "onde"
					zz.take_damage(float(a.damage) * player.damage_mult, d.normalized(), 600.0)
			_wave_t = 0.4
		"bouclier":
			shield_ready = true
	triggered.emit(id)


## Multiplicateur de cadence (adrénaline) appliqué au temps de recharge des armes.
func cooldown_mult() -> float:
	return float(Artifacts.ARTIFACTS.adrenaline.cooldown_mult) if adrenaline_left > 0.0 else 1.0


## Appelé quand le joueur va prendre un coup : true si le bouclier l'absorbe.
func absorb_hit() -> bool:
	if not shield_ready:
		return false
	shield_ready = false
	timers["bouclier"] = float(Artifacts.ARTIFACTS.bouclier.period)
	return true


func _draw() -> void:
	if shield_ready:
		draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 32, Color(Artifacts.ARTIFACTS.bouclier.color, 0.8), 4.0)
	if _wave_t > 0.0:
		var r := float(Artifacts.ARTIFACTS.onde.radius) * (1.0 - _wave_t / 0.4)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(Artifacts.ARTIFACTS.onde.color, _wave_t / 0.4), 8.0)
