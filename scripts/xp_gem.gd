class_name XpGem
extends Area2D
## Éclat d'XP lâché par un zombie. Attiré par le joueur quand il entre dans son rayon d'attraction.
## Quand beaucoup d'éclats traînent au même endroit, Main les fusionne en un seul éclat qui vaut
## leur somme (voir Main._merge_gems) : la couleur et la taille suivent la valeur.

## Valeur minimale -> couleur (bleu, vert, rouge, violet pour les grosses fusions).
const TIERS := [[100, Color("b06ae8")], [25, Color("e04b4b")], [5, Color("5cc26b")], [1, Color("4aa3e8")]]

var value := 1
var _target: Player
var _speed := 0.0

## Son des éclats : la note monte quand on en ramasse beaucoup d'affilée (petite récompense sonore).
static var _combo := 0
static var _combo_ms := 0


func set_value(v: int) -> void:
	value = v
	queue_redraw()


## Remise à zéro d'un éclat réutilisé (Pool).
func reset(v: int) -> void:
	_target = null
	_speed = 0.0
	set_physics_process(false)
	set_value(v)


## Ramassé ou fusionné : rendu à la réserve.
func is_gone() -> bool:
	return has_meta("_pooled") or not is_inside_tree()


func _ready() -> void:
	# Un éclat posé au sol ne fait rien : on ne le met à jour qu'une fois attiré par le joueur.
	set_physics_process(_target != null)


func attract(player: Player) -> void:
	_target = player
	set_physics_process(true)


func is_attracted() -> bool:
	return _target != null


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	_speed = minf(_speed + 1800.0 * delta, 1400.0)
	var to_target := _target.global_position - global_position
	if to_target.length() < 20.0:
		_target.add_xp(value)
		var now := Time.get_ticks_msec()
		_combo = _combo + 1 if now - _combo_ms < 700 else 0
		_combo_ms = now
		Sfx.play("gem", 1.0 + minf(_combo * 0.025, 1.0))
		_target = null
		set_physics_process(false)
		Pool.release("gem", self)
		return
	global_position += to_target.normalized() * _speed * delta


static func color_for(v: int) -> Color:
	for t in TIERS:
		if v >= int(t[0]):
			return t[1]
	return TIERS[-1][1]


static func size_for(v: int) -> float:
	if v <= 1:
		return 7.0
	return minf(7.0 + 3.0 * log(float(v)) / log(5.0) * 1.2, 22.0)


## Dessiné depuis l'atlas partagé : tous les éclats s'affichent en un seul appel de dessin.
func _draw() -> void:
	var tier := TIERS.size() - 1
	for i in TIERS.size():
		if value >= int(TIERS[i][0]):
			tier = i
			break
	var region := AtlasArt.gem_region(tier)
	var k := size_for(value) / AtlasArt.GEM_SIZE
	var size := region.size / AtlasArt.SCALE * k
	draw_texture_rect_region(AtlasArt.atlas_texture(), Rect2(-size / 2.0, size), region)
