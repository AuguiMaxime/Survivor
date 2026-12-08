@tool
class_name SecretItem
extends Node2D
## Objet à ramasser pour un objectif secret « Ramasser des objets ».
## À placer comme enfant d'un SecretObjective (sa position est relative à la zone,
## mais il peut être n'importe où sur la carte). Ramassé une fois pour toutes (sauvegardé).

const PICKUP_RADIUS := 46.0

## Ce que le joueur ramasse (affiché quand il le prend).
@export var item_name := "Pièce":
	set(v):
		item_name = v
		queue_redraw()
@export var color := Color("f2d64b"):
	set(v):
		color = v
		queue_redraw()

var collected := false
var _t := randf() * TAU


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or collected:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	if collected:
		return
	if Engine.is_editor_hint():
		AtlasArt.disc(self, Vector2.ZERO, 26.0, color)
		draw_circle(Vector2.ZERO, 26.0, Color.BLACK, false, 4.0)
		draw_string(ThemeDB.fallback_font, Vector2(-60, -40), item_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 28, color)
		var parent := get_parent() as Node2D
		if parent is SecretObjective:
			draw_line(Vector2.ZERO, -position, Color(color, 0.5), 3.0)
		return
	# En jeu : petit objet qui scintille, posé au sol.
	var bob := sin(_t * 3.0) * 3.0
	AtlasArt.disc(self, Vector2(0, 8), 13.0, Color(0, 0, 0, 0.3))
	draw_rect(Rect2(Vector2(-11, -11 + bob), Vector2(22, 22)), color.darkened(0.2))
	draw_rect(Rect2(Vector2(-11, -11 + bob), Vector2(22, 22)), Color.BLACK, false, 2.0)
	var glow := 0.5 + 0.5 * sin(_t * 5.0)
	draw_arc(Vector2(0, bob), 20.0 + glow * 6.0, 0.0, TAU, 24, Color(color, 0.35 + glow * 0.4), 3.0)
