@tool
class_name AtlasArt
## Atlas de sprites du jeu, généré une seule fois en mémoire au lancement d'une partie :
## zombies (par type, et version élite), ombre, éclats d'XP, disque blanc pour les effets.
## Les sprites des zombies sont générés une fois par type (et version élite).
## Afficher une texture (un seul quadrilatère) coûte bien moins cher au GPU et au CPU d'un
## téléphone que des dizaines de cercles et de traits redessinés par zombie à chaque image.
## Le dessin est fait pixel par pixel avec des formes lissées (anticrénelage), vers +X.

## Densité des pixels : texture deux fois plus fine que l'écran de référence (720 px), puis réduite.
const SCALE := 2.0

## Tous les sprites sont rangés dans UNE seule texture (atlas) : le moteur peut alors afficher
## toute la horde (corps + ombres) en un seul appel de dessin au lieu de 2 par zombie.
static var atlas: ImageTexture
static var _regions := {} # "type|elite" -> Rect2 (en pixels de l'atlas), "ombre" -> Rect2

const ATLAS_SIZE := 1024
const ELITE_RADIUS := 1.4
const ELITE_TINT := Color("c0392b")


## Rayon et couleur d'un zombie élite (partagé avec Zombie.setup).
static func elite_radius(r: float) -> float:
	return r * ELITE_RADIUS


static func elite_color(c: Color) -> Color:
	return c.lerp(ELITE_TINT, 0.35)


## Fabrique l'atlas au premier appel (~0,2 s sur PC, une seule fois grâce au cache).
## L'atlas est gardé dans user:// : il n'est recalculé qu'au premier lancement ou si les données
## des zombies / éclats changent (le nom du fichier contient une empreinte de ces données).
const VERSION := 1


static func _cache_path() -> String:
	var key := var_to_str([VERSION, ZombieTypes.TYPES, XpGem.TIERS, DISC_RADIUS, GEM_SIZE, SCALE])
	return "user://atlas_%x" % key.hash()


static func _load_cache() -> bool:
	var path := _cache_path()
	if not FileAccess.file_exists(path + ".png") or not FileAccess.file_exists(path + ".json"):
		return false
	var regions = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	var img := Image.load_from_file(path + ".png")
	if typeof(regions) != TYPE_DICTIONARY or img == null or img.is_empty():
		return false
	for k in regions:
		var r: Array = regions[k]
		_regions[k] = Rect2(r[0], r[1], r[2], r[3])
	atlas = ImageTexture.create_from_image(img)
	return true


static func _save_cache(img: Image) -> void:
	var path := _cache_path()
	var regions := {}
	for k in _regions:
		var r: Rect2 = _regions[k]
		regions[k] = [r.position.x, r.position.y, r.size.x, r.size.y]
	img.save_png(path + ".png")
	var f := FileAccess.open(path + ".json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(regions))


static func ensure_atlas() -> void:
	if atlas != null:
		return
	if not Engine.is_editor_hint() and _load_cache():
		return
	var img := Image.create_empty(ATLAS_SIZE, ATLAS_SIZE, false, Image.FORMAT_RGBA8)
	var cursor := Vector2i(2, 2)
	var row_h := 0
	var items: Array = [["ombre", null]]
	for id in ZombieTypes.TYPES:
		items.append([id, false])
		items.append([id, true])
	for i in XpGem.TIERS.size():
		items.append(["eclat", i])
	items.append(["disque", null])
	for it in items:
		var part: Image
		if it[0] == "ombre":
			part = _shadow_image()
		elif it[0] == "disque":
			part = _render([["c", Vector2.ZERO, DISC_RADIUS, Color.WHITE]], DISC_RADIUS + 1.0)
		elif it[0] == "eclat":
			part = _render(_gem_shapes(XpGem.TIERS[it[1]][1], it[1] == 0), GEM_SIZE * 1.25 + 2.0)
		else:
			var d: Dictionary = ZombieTypes.TYPES[it[0]]
			var r: float = d.radius
			var c: Color = d.color
			if it[1]:
				r = elite_radius(r)
				c = elite_color(c)
			part = _render(_shapes(it[0], d.behavior, r, c, it[1]), r * 2.2 + 4.0)
		var w := part.get_width()
		var h := part.get_height()
		if cursor.x + w + 2 > ATLAS_SIZE:
			cursor = Vector2i(2, cursor.y + row_h + 2)
			row_h = 0
		img.blit_rect(part, Rect2i(0, 0, w, h), cursor)
		var key: String = it[0] if it[1] == null else "%s|%s" % [it[0], it[1]]
		_regions[key] = Rect2(cursor, Vector2(w, h))
		cursor.x += w + 2
		row_h = maxi(row_h, h)
	atlas = ImageTexture.create_from_image(img)
	if not Engine.is_editor_hint():
		_save_cache(img)


static func atlas_texture() -> Texture2D:
	ensure_atlas()
	return atlas


## Zone de l'atlas du corps de ce type de zombie (vu de dessus, tourné vers la droite).
static func body_region(type_id: String, elite: bool) -> Rect2:
	ensure_atlas()
	return _regions.get("%s|%s" % [type_id, elite], _regions["rodeur|false"])


const DISC_RADIUS := 32.0


## Disque plein lissé, dessiné depuis l'atlas : remplace draw_circle() pour les effets (balles,
## flammes, flaques...). Un draw_circle() est un polygone que le moteur dessine à part, alors que
## les rectangles d'une même texture sont regroupés en un seul appel de dessin.
static func disc(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	ensure_atlas()
	var region: Rect2 = _regions["disque"]
	var k := (DISC_RADIUS + 1.0) / DISC_RADIUS
	ci.draw_texture_rect_region(atlas, Rect2(center - Vector2(r, r) * k, Vector2(r, r) * 2.0 * k), region, color)


## Contour de rectangle fait de 4 rectangles pleins (draw_rect non rempli = polygone, non regroupé).
static func frame(ci: CanvasItem, r: Rect2, color: Color, w: float) -> void:
	ci.draw_rect(Rect2(r.position.x - w / 2.0, r.position.y - w / 2.0, r.size.x + w, w), color)
	ci.draw_rect(Rect2(r.position.x - w / 2.0, r.end.y - w / 2.0, r.size.x + w, w), color)
	ci.draw_rect(Rect2(r.position.x - w / 2.0, r.position.y + w / 2.0, w, r.size.y - w), color)
	ci.draw_rect(Rect2(r.end.x - w / 2.0, r.position.y + w / 2.0, w, r.size.y - w), color)


## Taille de référence d'un éclat d'XP dans l'atlas (le plus gros), réduit à l'affichage.
const GEM_SIZE := 22.0


static func gem_region(tier: int) -> Rect2:
	ensure_atlas()
	return _regions["eclat|%d" % tier]


static func _gem_shapes(c: Color, glow: bool) -> Array:
	var s: Array = []
	if glow:
		s.append(["c", Vector2.ZERO, GEM_SIZE * 1.15, Color(c, 0.25)])
	s.append(["d", Vector2.ZERO, GEM_SIZE, c.lightened(0.5)])
	s.append(["d", Vector2.ZERO, GEM_SIZE - 3.0, c])
	s.append(["d", Vector2(-GEM_SIZE * 0.12, -GEM_SIZE * 0.2), GEM_SIZE * 0.35, Color(1, 1, 1, 0.45)])
	return s


static func shadow_region() -> Rect2:
	ensure_atlas()
	return _regions["ombre"]


static func _shadow_image() -> Image:
	var n := 64
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
			img.set_pixel(x, y, Color(0, 0, 0, clampf((1.0 - d) * 2.2, 0.0, 1.0) * 0.45))
	return img


# Formes : ["c", centre, rayon, couleur] disque ; ["r", centre, rayon, épaisseur, couleur] anneau ;
# ["s", a, b, demi-épaisseur, couleur] trait à bouts ronds. Dessinées dans l'ordre.
static func _shapes(type_id: String, behavior: String, r: float, c: Color, elite: bool) -> Array:
	var eye := Color("b6ff3b") if not elite else Color("ff4d3a")
	var dark := c.darkened(0.5)
	var f := Vector2.RIGHT
	var side := Vector2.DOWN
	var s: Array = []
	if type_id == "chien":
		s.append(["s", -f * r * 1.2, f * r * 1.2, r * 0.65 + 1.5, dark])
		s.append(["s", -f * r * 1.2, f * r * 1.2, r * 0.65, c])
		s.append(["c", f * r * 1.3, r * 0.7 + 1.5, dark])
		s.append(["c", f * r * 1.3, r * 0.7, c.lightened(0.08)])
		s.append(["c", f * r * 1.6 + side * 4.0, 2.4, eye])
		s.append(["c", f * r * 1.6 - side * 4.0, 2.4, eye])
		if elite:
			s.append(["r", Vector2.ZERO, r * 1.2, 3.0, Color("ff4d3a")])
		return s
	var arm := r * 1.25
	var arm_c := c.darkened(0.3)
	s.append(["s", side * r * 0.6, side * r * 0.6 + f * arm, 3.0, arm_c])
	s.append(["s", -side * r * 0.6, -side * r * 0.6 + f * arm * 0.85, 3.0, arm_c])
	s.append(["c", Vector2.ZERO, r, c])
	# Reflet sur le dessus de la tête et contour sombre : volume et lisibilité dans la horde.
	s.append(["c", -f * r * 0.15 - side * r * 0.2, r * 0.55, Color(c.lightened(0.25), 0.35)])
	if elite:
		s.append(["r", Vector2.ZERO, r + 2.0, 3.5, Color("ff4d3a")])
	else:
		s.append(["r", Vector2.ZERO, r - 1.0, 2.5, dark])
	if behavior == "exploder":
		s.append(["c", side * r * 0.4, r * 0.25, Color("c7d36b")])
		s.append(["c", -side * r * 0.3 - f * 5.0, r * 0.2, Color("c7d36b")])
	if behavior == "spitter":
		s.append(["c", f * r * 0.7, r * 0.3, Color("9be07a")])
	if behavior == "screamer":
		# Bouche grande ouverte
		s.append(["c", f * r * 0.62, r * 0.38, Color("2a0c10")])
		s.append(["c", f * r * 0.7, r * 0.22, Color("c23a4a")])
	if type_id == "blinde":
		# Plaques de blindage et visière
		s.append(["r", Vector2.ZERO, r * 0.78, 4.0, Color("aab3b8")])
		s.append(["s", -side * r * 0.5 + f * r * 0.35, side * r * 0.5 + f * r * 0.35, 3.0, Color("2b3034")])
		for k in 4:
			s.append(["c", Vector2.RIGHT.rotated(PI / 4.0 + k * PI / 2.0) * r * 0.78, 2.6, Color("dfe5ea")])
	var e := f * r * 0.45
	s.append(["c", e + side * r * 0.3, 3.4, Color(eye, 0.35)])
	s.append(["c", e - side * r * 0.3, 3.4, Color(eye, 0.35)])
	s.append(["c", e + side * r * 0.3, 2.4, eye])
	s.append(["c", e - side * r * 0.3, 2.4, eye])
	return s


static func _render(shapes: Array, half: float) -> Image:
	var n := int(ceil(half * 2.0 * SCALE))
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var center := Vector2(n, n) / 2.0
	for sh in shapes:
		var box := _bounds(sh)
		var x0 := clampi(int(floor((box.position.x) * SCALE + center.x)), 0, n - 1)
		var x1 := clampi(int(ceil((box.end.x) * SCALE + center.x)), 0, n - 1)
		var y0 := clampi(int(floor((box.position.y) * SCALE + center.y)), 0, n - 1)
		var y1 := clampi(int(ceil((box.end.y) * SCALE + center.y)), 0, n - 1)
		var col: Color = sh[-1]
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var p := (Vector2(x + 0.5, y + 0.5) - center) / SCALE
				var cover := clampf(0.5 - _dist(sh, p) * SCALE, 0.0, 1.0)
				if cover <= 0.0:
					continue
				var a := col.a * cover
				var dst := img.get_pixel(x, y)
				var out_a := a + dst.a * (1.0 - a)
				if out_a <= 0.0:
					continue
				var rgb := (Vector3(col.r, col.g, col.b) * a + Vector3(dst.r, dst.g, dst.b) * dst.a * (1.0 - a)) / out_a
				img.set_pixel(x, y, Color(rgb.x, rgb.y, rgb.z, out_a))
	return img


static func _bounds(sh: Array) -> Rect2:
	match sh[0]:
		"c":
			return Rect2(sh[1] - Vector2.ONE * sh[2], Vector2.ONE * sh[2] * 2.0).grow(1.0)
		"d":
			return Rect2(sh[1] - Vector2(0.7, 1.0) * sh[2], Vector2(1.4, 2.0) * sh[2]).grow(1.0)
		"r":
			var rr: float = sh[2] + sh[3] / 2.0
			return Rect2(sh[1] - Vector2.ONE * rr, Vector2.ONE * rr * 2.0).grow(1.0)
		_:
			var a: Vector2 = sh[1]
			var b: Vector2 = sh[2]
			var w: float = sh[3]
			return Rect2(a.min(b), (a - b).abs()).grow(w + 1.0)


## Distance signée au bord de la forme (négative à l'intérieur), en px de l'écran de référence.
static func _dist(sh: Array, p: Vector2) -> float:
	match sh[0]:
		"c":
			return p.distance_to(sh[1]) - float(sh[2])
		"d":
			# Losange (largeur 0,7 × hauteur) : distance approchée, suffisante pour lisser le bord.
			var q: Vector2 = (p - sh[1]).abs()
			var hs: float = sh[2]
			return (q.x / 0.7 + q.y - hs) * 0.58
		"r":
			return absf(p.distance_to(sh[1]) - float(sh[2])) - float(sh[3]) / 2.0
		_:
			var a: Vector2 = sh[1]
			var b: Vector2 = sh[2]
			var ab := b - a
			var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			return p.distance_to(a + ab * t) - float(sh[3])
