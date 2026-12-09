class_name GridBackground
extends Control
## Fond des menus : noir, grille verte discrète et halo vert en haut (dessiné une fois).


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiStyle.BG)
	# Halo vert en haut de l'écran (cercles concentriques très transparents)
	var c := Vector2(size.x * 0.5, -size.y * 0.05)
	for i in 8:
		draw_circle(c, size.x * (0.95 - i * 0.1), Color(UiStyle.GREEN, 0.018))
	var step := 48.0
	var x := fmod(size.x * 0.5, step)
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(UiStyle.NEON, 0.035), 1.0)
		x += step
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(UiStyle.NEON, 0.035), 1.0)
		y += step
	# Assombrit le bas pour la lisibilité
	draw_rect(Rect2(0, size.y * 0.7, size.x, size.y * 0.3), Color(0, 0, 0, 0.25))
