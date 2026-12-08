class_name Horde
## Recherches rapides de zombies pour les armes, faites par le moteur physique (code natif)
## au lieu de parcourir les 400 zombies en GDScript à chaque tir.
## Les zombies et les boss sont sur la couche physique 2 (« zombies »).

const ZOMBIE_LAYER := 2
const MAX_RESULTS := 512

static var _circle := CircleShape2D.new()
static var _capsule := CapsuleShape2D.new()
static var _query: PhysicsShapeQueryParameters2D


static func _params(shape: Shape2D, xform: Transform2D) -> PhysicsShapeQueryParameters2D:
	if _query == null:
		_query = PhysicsShapeQueryParameters2D.new()
		_query.collision_mask = ZOMBIE_LAYER
		_query.collide_with_areas = false
		_query.collide_with_bodies = true
	_query.shape = shape
	_query.transform = xform
	return _query


static func _space(from: Node) -> PhysicsDirectSpaceState2D:
	if from == null or not from.is_inside_tree():
		return null
	return (from as CanvasItem).get_world_2d().direct_space_state if from is CanvasItem else null


static func _collect(from: Node, params: PhysicsShapeQueryParameters2D) -> Array[Zombie]:
	var result: Array[Zombie] = []
	var space := _space(from)
	if space == null:
		return result
	for hit in space.intersect_shape(params, MAX_RESULTS):
		var z := hit.collider as Zombie
		if z != null and not z.is_dead():
			result.append(z)
	return result


## Zombies dont le cercle touche le cercle (center, radius).
static func in_radius(from: Node, center: Vector2, radius: float) -> Array[Zombie]:
	_circle.radius = maxf(radius, 1.0)
	return _collect(from, _params(_circle, Transform2D(0.0, center)))


## Zombies qui touchent le segment [a, b] épaissi de half_width (rayon laser).
static func on_segment(from: Node, a: Vector2, b: Vector2, half_width: float) -> Array[Zombie]:
	var d := b - a
	_capsule.radius = maxf(half_width, 1.0)
	_capsule.height = d.length() + half_width * 2.0
	return _collect(from, _params(_capsule, Transform2D(d.angle() - PI / 2.0, (a + b) * 0.5)))


## Zombie le plus proche dans max_range (null s'il n'y en a pas). Cherche d'abord près du joueur.
static func nearest(from: Node, center: Vector2, max_range: float) -> Zombie:
	var r := minf(250.0, max_range)
	while true:
		var best: Zombie = null
		var best_d := INF
		for z in in_radius(from, center, r):
			var d := center.distance_squared_to(z.global_position)
			if d < best_d:
				best_d = d
				best = z
		if best != null and best_d <= max_range * max_range:
			return best
		if r >= max_range:
			return null
		r = minf(r * 2.0, max_range)
	return null
