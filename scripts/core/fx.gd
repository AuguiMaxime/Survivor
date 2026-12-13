class_name Fx
extends Node2D
## Effets visuels « jetables » de toute la partie, dessinés par UN seul nœud (et un seul pour le sol) :
## étincelles et éclaboussures à la mort des zombies, chiffres de dégâts, arcs électriques, anneaux.
## Rien n'est un nœud : de simples tableaux parcourus une fois par image, et tous les disques viennent
## de l'atlas (AtlasArt.disc), donc le moteur les regroupe en quelques appels de dessin.
## Plafonds stricts (MAX_*) : sur un téléphone, mieux vaut perdre une étincelle qu'une image.

const MAX_PARTICLES := 300
const MAX_NUMBERS := 36
const MAX_DECALS := 90
const MAX_RINGS := 12
const MAX_ARCS := 16
const NUMBER_LIFE := 0.6
## Une seule taille pour tous les chiffres : une seule texture de glyphes, donc un seul appel de dessin.
const NUMBER_SIZE := 24
const DECAL_LIFE := 7.0

static var instance: Fx

## Sol : éclaboussures qui s'effacent (dessinées sous les zombies).
var floor_layer: FxFloor

# Particules : tableaux parallèles (bien plus légers que des dictionnaires).
var _p_pos := PackedVector2Array()
var _p_vel := PackedVector2Array()
var _p_life := PackedFloat32Array()
var _p_max := PackedFloat32Array()
var _p_size := PackedFloat32Array()
var _p_col := PackedColorArray()

# Chiffres de dégâts
var _n_pos := PackedVector2Array()
var _n_life := PackedFloat32Array()
var _n_text := PackedStringArray()
var _n_col := PackedColorArray()
var _n_size := PackedInt32Array()
var _numbers_this_frame := 0

# Anneaux (onde, montée de niveau, cri du hurleur) : [centre, rayon max, vie, vie max, couleur, épaisseur]
var _rings: Array = []
# Arcs électriques : [points (PackedVector2Array), vie]
var _arcs: Array = []

var _font: Font


func _ready() -> void:
	instance = self
	z_index = 5
	_font = UiStyle.bold_font()
	floor_layer = FxFloor.new()
	floor_layer.name = "FxSol"
	floor_layer.z_index = -3
	get_parent().add_child.call_deferred(floor_layer)


func _exit_tree() -> void:
	if instance == self:
		instance = null


static func settings_numbers() -> bool:
	return bool(Save.setting("numbers"))


# --- API ----------------------------------------------------------------------

## Gerbe de particules (mort d'un zombie, impact...).
static func burst(pos: Vector2, color: Color, count := 8, speed := 220.0, size := 5.0, life := 0.45) -> void:
	if instance == null:
		return
	instance._burst(pos, color, count, speed, size, life)


## Chiffre de dégâts au-dessus d'un zombie. Les coups critiques sont plus gros et jaunes.
static func number(pos: Vector2, amount: float, crit := false) -> void:
	if instance == null or not settings_numbers():
		return
	instance._number(pos, amount, crit)


## Texte flottant (soin, ferraille...).
static func text(pos: Vector2, txt: String, color: Color, size := 30) -> void:
	if instance == null:
		return
	instance._add_number(pos, txt, color, size)


static func splat(pos: Vector2, color: Color, r := 16.0) -> void:
	if instance == null or instance.floor_layer == null:
		return
	instance.floor_layer.add(pos, color, r)


static func ring(pos: Vector2, radius: float, color: Color, life := 0.4, width := 8.0) -> void:
	if instance == null or instance._rings.size() >= MAX_RINGS:
		return
	instance._rings.append([pos, radius, life, life, color, width])


## Arc électrique en zigzag de a vers b.
static func arc(a: Vector2, b: Vector2) -> void:
	if instance == null or instance._arcs.size() >= MAX_ARCS:
		return
	var pts := PackedVector2Array([a])
	var n := 6
	var side := (b - a).orthogonal().normalized()
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + side * randf_range(-14.0, 14.0))
	pts.append(b)
	instance._arcs.append([pts, 0.18])


# --- Interne ------------------------------------------------------------------

func _burst(pos: Vector2, color: Color, count: int, speed: float, size: float, life: float) -> void:
	for i in count:
		if _p_pos.size() >= MAX_PARTICLES:
			return # plafond atteint : on n'en ajoute plus
		var v := Vector2.RIGHT.rotated(randf() * TAU) * speed * randf_range(0.35, 1.0)
		_p_pos.append(pos)
		_p_vel.append(v)
		var l := life * randf_range(0.7, 1.15)
		_p_life.append(l)
		_p_max.append(l)
		_p_size.append(size * randf_range(0.6, 1.3))
		_p_col.append(color)


## Retrait rapide : la dernière particule prend la place (l'ordre n'a pas d'importance).
func _remove_particle(i: int) -> void:
	var last := _p_pos.size() - 1
	if i != last:
		_p_pos[i] = _p_pos[last]
		_p_vel[i] = _p_vel[last]
		_p_life[i] = _p_life[last]
		_p_max[i] = _p_max[last]
		_p_size[i] = _p_size[last]
		_p_col[i] = _p_col[last]
	_p_pos.resize(last)
	_p_vel.resize(last)
	_p_life.resize(last)
	_p_max.resize(last)
	_p_size.resize(last)
	_p_col.resize(last)


func _number(pos: Vector2, amount: float, crit: bool) -> void:
	# Pas plus de 6 nouveaux chiffres par image : au-delà c'est illisible et coûteux.
	if _numbers_this_frame >= 6 and not crit:
		return
	var txt := str(int(round(amount))) if amount >= 1.0 else "1"
	if crit:
		txt += "!"
	_add_number(pos + Vector2(randf_range(-10, 10), -18), txt, Color("ffd23f") if crit else Color(1, 1, 1, 0.95), NUMBER_SIZE)


func _add_number(pos: Vector2, txt: String, color: Color, size: int) -> void:
	_numbers_this_frame += 1
	if _n_pos.size() >= MAX_NUMBERS:
		_n_pos.remove_at(0)
		_n_life.remove_at(0)
		_n_text.remove_at(0)
		_n_col.remove_at(0)
		_n_size.remove_at(0)
	_n_pos.append(pos)
	_n_life.append(NUMBER_LIFE)
	_n_text.append(txt)
	_n_col.append(color)
	_n_size.append(size)


func _process(delta: float) -> void:
	_numbers_this_frame = 0
	var i := _p_pos.size() - 1
	while i >= 0:
		_p_life[i] -= delta
		if _p_life[i] <= 0.0:
			_remove_particle(i)
		else:
			_p_pos[i] += _p_vel[i] * delta
			_p_vel[i] *= 0.9
		i -= 1
	i = _n_pos.size() - 1
	while i >= 0:
		_n_life[i] -= delta
		if _n_life[i] <= 0.0:
			_n_pos.remove_at(i)
			_n_life.remove_at(i)
			_n_text.remove_at(i)
			_n_col.remove_at(i)
			_n_size.remove_at(i)
		else:
			_n_pos[i] += Vector2(0, -55.0 * delta)
		i -= 1
	for r in _rings:
		r[2] -= delta
	_rings = _rings.filter(func(r: Array) -> bool: return r[2] > 0.0)
	for a in _arcs:
		a[1] -= delta
	_arcs = _arcs.filter(func(a: Array) -> bool: return a[1] > 0.0)
	if not _p_pos.is_empty() or not _n_pos.is_empty() or not _rings.is_empty() or not _arcs.is_empty():
		queue_redraw()
	elif _drawn_something:
		queue_redraw()


var _drawn_something := false


func _draw() -> void:
	_drawn_something = false
	for i in _p_pos.size():
		var k := _p_life[i] / _p_max[i]
		var c := _p_col[i]
		c.a *= k
		AtlasArt.disc(self, _p_pos[i], _p_size[i] * (0.5 + 0.5 * k), c)
		_drawn_something = true
	for r in _rings:
		var k: float = 1.0 - r[2] / r[3]
		var c: Color = r[4]
		draw_arc(r[0], r[1] * (0.25 + 0.75 * k), 0.0, TAU, 40, Color(c, c.a * (1.0 - k)), r[5] * (1.0 - k * 0.5))
		_drawn_something = true
	for a in _arcs:
		var alpha: float = clampf(a[1] / 0.18, 0.0, 1.0)
		draw_polyline(a[0], Color(0.55, 0.85, 1.0, 0.5 * alpha), 7.0)
		draw_polyline(a[0], Color(0.95, 1.0, 1.0, alpha), 2.5)
		_drawn_something = true
	# Chiffres : toutes les ombres d'abord, puis tous les textes. Alterner les deux (ou changer
	# de transformation entre chaque chiffre) casserait le regroupement en un seul appel de dessin.
	for pass_i in 2:
		for i in _n_pos.size():
			var k := _n_life[i] / NUMBER_LIFE
			var c := _n_col[i]
			c.a *= clampf(k * 2.0, 0.0, 1.0)
			var size := _n_size[i]
			var w := size * 0.3 * _n_text[i].length() # largeur approchée : évite de mesurer le texte
			# Petit « saut » vers le haut à l'apparition.
			var p := _n_pos[i] + Vector2(-w, -maxf(0.0, (k - 0.8)) * 40.0)
			if pass_i == 0:
				# Ombre portée (même texture de glyphes que le texte : pas de contour, qui en utilise une autre).
				draw_string(_font, p + Vector2(2, 2), _n_text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, c.a * 0.85))
			else:
				draw_string(_font, p, _n_text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
			_drawn_something = true
