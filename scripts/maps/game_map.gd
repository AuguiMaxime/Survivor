@tool
class_name GameMap
extends Node2D
## Une carte de zone : limites, sol, obstacles et objectifs secrets.
## Se modifie directement dans l'éditeur Godot (scènes du dossier res://maps/) :
## déplacer les nœuds à la souris, régler les valeurs dans l'inspecteur,
## et utiliser le panneau « Cartes » (extension editeur_cartes) pour ajouter des éléments.
##
## Structure d'une carte :
##   GameMap
##   ├── Obstacles   (MapObstacle : bâtiments, voitures, murs)
##   └── Objectifs   (SecretObjective, avec leurs SecretItem pour les objectifs « ramasser »)

## La carte en cours de partie (null au camp et dans l'éditeur).
static var current: GameMap

const TILE := 128.0
const WALL_THICKNESS := 400.0

@export var map_name := "Nouvelle carte":
	set(v):
		map_name = v
		queue_redraw()
## Taille de la carte en pixels, centrée sur l'origine. Le joueur fait 32 px de large.
@export var map_size := Vector2(4800, 4800):
	set(v):
		map_size = v.max(Vector2(1000, 1000))
		queue_redraw()
## Point de départ du joueur (croix blanche dans l'éditeur).
@export var player_start := Vector2.ZERO:
	set(v):
		player_start = v
		queue_redraw()
@export var ground_colors: PackedColorArray = PackedColorArray([Color("3b3a34"), Color("3e3d36"), Color("393832"), Color("403d34")]):
	set(v):
		ground_colors = v if not v.is_empty() else PackedColorArray([Color("3b3a34")])
		queue_redraw()
## Couleur des taches au sol (rouille, boue, herbe...).
@export var stain_color := Color(0.55, 0.3, 0.15, 0.25):
	set(v):
		stain_color = v
		queue_redraw()
@export var outside_color := Color("1d1c19")

var player: Node2D


## Le sol est découpé en blocs de CHUNK_TILES × CHUNK_TILES cases, dessinés une seule fois :
## le moteur n'affiche que les blocs visibles, sans rien recalculer à chaque image.
const CHUNK_TILES := 8


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_build_walls()
	_build_ground()


func _exit_tree() -> void:
	if current == self:
		current = null


## Appelé par la partie : branche la carte sur le joueur.
func start(p: Node2D) -> void:
	current = self
	player = p
	_objectives = objectives()
	for o in _objectives:
		o.start(self)
	_build_obstacle_grid()


# --- Grille « près d'un obstacle » ----------------------------------------------
## Les zombies loin de tout obstacle avancent sans le moteur physique (move_and_slide coûte cher
## à 400 zombies sur téléphone). Cette grille, calculée une fois, dit où un obstacle est proche.

const NEAR_CELL := 64.0
const NEAR_MARGIN := 70.0
var _near := {}
var _objectives: Array[SecretObjective] = []


func _build_obstacle_grid() -> void:
	_near.clear()
	var areas: Array[Rect2] = []
	for o in obstacles():
		var r := o.get_global_transform() * o.rect() # boîte englobante, même tourné
		areas.append(r.grow(NEAR_MARGIN))
	var b := bounds()
	var m := NEAR_MARGIN
	areas.append(Rect2(b.position.x - m, b.position.y - m, b.size.x + 2 * m, 2 * m))
	areas.append(Rect2(b.position.x - m, b.end.y - m, b.size.x + 2 * m, 2 * m))
	areas.append(Rect2(b.position.x - m, b.position.y - m, 2 * m, b.size.y + 2 * m))
	areas.append(Rect2(b.end.x - m, b.position.y - m, 2 * m, b.size.y + 2 * m))
	for r in areas:
		var c0 := Vector2i((r.position / NEAR_CELL).floor())
		var c1 := Vector2i((r.end / NEAR_CELL).floor())
		for y in range(c0.y, c1.y + 1):
			for x in range(c0.x, c1.x + 1):
				_near[Vector2i(x, y)] = true


## Un obstacle (ou un bord de la carte) est-il proche de ce point ?
func near_obstacle(p: Vector2) -> bool:
	return _near.has(Vector2i(floori(p.x / NEAR_CELL), floori(p.y / NEAR_CELL)))


func map_id() -> String:
	return scene_file_path.get_file().get_basename() if scene_file_path != "" else name


func bounds() -> Rect2:
	return Rect2(-map_size * 0.5, map_size)


## Ramène un point à l'intérieur de la carte (avec une marge).
func clamp_point(p: Vector2, margin := 40.0) -> Vector2:
	var b := bounds().grow(-margin)
	return p.clamp(b.position, b.end)


func objectives() -> Array[SecretObjective]:
	var result: Array[SecretObjective] = []
	_collect(self, result)
	return result


static func _collect(node: Node, result: Array[SecretObjective]) -> void:
	for c in node.get_children():
		if c is SecretObjective:
			result.append(c)
		_collect(c, result)


func obstacles() -> Array[MapObstacle]:
	var result: Array[MapObstacle] = []
	for c in find_children("*", "", true, false):
		if c is MapObstacle:
			result.append(c)
	return result


## Un zombie est mort à cette position (pour les objectifs « tuer dans la zone »).
func on_zombie_killed(pos: Vector2) -> void:
	for o in _objectives:
		o.on_kill(pos)


## Vérifie la carte : identifiants, indices, objets, récompenses. Retourne la liste des problèmes.
func check() -> Array[String]:
	var issues: Array[String] = []
	var ids := {}
	var b := bounds()
	for o in objectives():
		var label := "« %s »" % o.title
		if o.objective_id == "":
			issues.append("%s : identifiant vide." % label)
		elif ids.has(o.objective_id):
			issues.append("%s : identifiant « %s » déjà utilisé." % [label, o.objective_id])
		ids[o.objective_id] = true
		if o.hint.strip_edges() == "":
			issues.append("%s : pas d'indice pour le joueur." % label)
		if not b.has_point(o.position):
			issues.append("%s : la zone est hors de la carte." % label)
		if o.kind == SecretObjective.Kind.COLLECT:
			if o.items().is_empty():
				issues.append("%s : aucun objet à ramasser (ajouter des SecretItem dedans)." % label)
			for it in o.items():
				if not b.has_point(o.position + it.position):
					issues.append("%s : l'objet %s est hors de la carte." % [label, it.name])
		elif o.target <= 0:
			issues.append("%s : la cible (secondes ou zombies) doit être > 0." % label)
		var err := o.reward_error()
		if err != "":
			issues.append("%s : %s" % [label, err])
	if not b.has_point(player_start):
		issues.append("Le départ du joueur est hors de la carte.")
	return issues


# --- Murs invisibles sur les bords ------------------------------------------

func _build_walls() -> void:
	var b := bounds()
	var t := WALL_THICKNESS
	var rects := [
		Rect2(b.position.x - t, b.position.y - t, b.size.x + 2 * t, t), # haut
		Rect2(b.position.x - t, b.end.y, b.size.x + 2 * t, t), # bas
		Rect2(b.position.x - t, b.position.y, t, b.size.y), # gauche
		Rect2(b.end.x, b.position.y, t, b.size.y), # droite
	]
	var body := StaticBody2D.new()
	body.name = "Murs"
	body.collision_layer = 8 # « obstacles »
	body.collision_mask = 0
	for r in rects:
		var shape := RectangleShape2D.new()
		shape.size = r.size
		var cs := CollisionShape2D.new()
		cs.shape = shape
		cs.position = r.get_center()
		body.add_child(cs)
	add_child(body)


# --- Dessin du sol ------------------------------------------------------------

func _build_ground() -> void:
	var ground := Node2D.new()
	ground.name = "Sol"
	add_child(ground)
	move_child(ground, 0)
	var b := bounds()
	var size := TILE * CHUNK_TILES
	var cx0 := int(floor(b.position.x / size))
	var cx1 := int(ceil(b.end.x / size))
	var cy0 := int(floor(b.position.y / size))
	var cy1 := int(ceil(b.end.y / size))
	for cx in range(cx0, cx1):
		for cy in range(cy0, cy1):
			var chunk := Node2D.new()
			var origin := Vector2i(cx * CHUNK_TILES, cy * CHUNK_TILES)
			chunk.draw.connect(_draw_chunk.bind(chunk, origin))
			ground.add_child(chunk)
	var fence := Node2D.new()
	fence.name = "Grillage"
	fence.draw.connect(func() -> void: _draw_fence(fence, bounds()))
	add_child(fence)


func _draw() -> void:
	var b := bounds()
	if Engine.is_editor_hint():
		_draw_editor(b)
		return
	# Hors de la carte : un grand fond uni (dessiné une fois).
	draw_rect(b.grow(4000.0), outside_color)


func _draw_chunk(c: Node2D, origin: Vector2i) -> void:
	var b := bounds()
	for x in range(origin.x, origin.x + CHUNK_TILES):
		for y in range(origin.y, origin.y + CHUNK_TILES):
			var h := _hash(x, y)
			var pos := Vector2(x, y) * TILE
			var tile := Rect2(pos, Vector2(TILE, TILE)).intersection(b)
			if tile.size.x <= 0.0 or tile.size.y <= 0.0:
				continue
			c.draw_rect(tile, ground_colors[h % ground_colors.size()])
			if not b.encloses(Rect2(pos, Vector2(TILE, TILE))):
				continue
			if h % 7 == 0:
				var a := pos + Vector2(20 + h % 60, 20 + (h / 7) % 60)
				# Fissure : traits fins (regroupés par le moteur, contrairement aux traits épais).
				var crack := Color(0, 0, 0, 0.45)
				c.draw_line(a, a + Vector2(18, 10), crack)
				c.draw_line(a + Vector2(18, 10), a + Vector2(30, 4), crack)
				c.draw_line(a + Vector2(30, 4), a + Vector2(46, 16), crack)
			elif h % 11 == 0:
				AtlasArt.disc(c, pos + Vector2(64, 64), 10.0 + h % 18, stain_color)
			elif h % 13 == 0:
				c.draw_rect(Rect2(pos + Vector2(30 + h % 50, 40 + h % 40), Vector2(14, 8)), Color(0.25, 0.25, 0.22))


## Grillage autour de la carte.
func _draw_fence(c: Node2D, b: Rect2) -> void:
	AtlasArt.frame(c, b, Color("8a8577"), 6.0)
	AtlasArt.frame(c, b.grow(10), Color(0, 0, 0, 0.4), 4.0)
	var step := 160.0
	var x := b.position.x
	while x <= b.end.x:
		AtlasArt.disc(c, Vector2(x, b.position.y), 7.0, Color("5e5a50"))
		AtlasArt.disc(c, Vector2(x, b.end.y), 7.0, Color("5e5a50"))
		x += step
	var y := b.position.y
	while y <= b.end.y:
		AtlasArt.disc(c, Vector2(b.position.x, y), 7.0, Color("5e5a50"))
		AtlasArt.disc(c, Vector2(b.end.x, y), 7.0, Color("5e5a50"))
		y += step


func _draw_editor(b: Rect2) -> void:
	draw_rect(b, ground_colors[0])
	var grid := 512.0
	var x := ceilf(b.position.x / grid) * grid
	while x < b.end.x:
		draw_line(Vector2(x, b.position.y), Vector2(x, b.end.y), Color(1, 1, 1, 0.06), 2.0)
		x += grid
	var y := ceilf(b.position.y / grid) * grid
	while y < b.end.y:
		draw_line(Vector2(b.position.x, y), Vector2(b.end.x, y), Color(1, 1, 1, 0.06), 2.0)
		y += grid
	draw_rect(b, Color("e07b2a"), false, 12.0)
	var font := ThemeDB.fallback_font
	draw_string(font, b.position + Vector2(24, -24), "%s  (%d × %d px)" % [map_name, map_size.x, map_size.y],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color("e07b2a"))
	# Départ du joueur
	draw_line(player_start + Vector2(-40, -40), player_start + Vector2(40, 40), Color.WHITE, 6.0)
	draw_line(player_start + Vector2(-40, 40), player_start + Vector2(40, -40), Color.WHITE, 6.0)
	draw_string(font, player_start + Vector2(-60, 80), "Départ", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)


func _hash(x: int, y: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663)
	return absi(h) % 1000003
