@tool
class_name HudIcon
extends Control
## Petites icônes vectorielles du HUD et des menus (dessinées en code, aucune image).
## kind : "pause", "carte", "crane", "chrono", "coeur", "eclat", "ferraille", "cadenas", "etoile".

@export var kind := "pause":
	set(v):
		kind = v
		queue_redraw()
@export var color := UiStyle.NEON:
	set(v):
		color = v
		queue_redraw()


static func make(k: String, c: Color, s := 32.0) -> HudIcon:
	var i := HudIcon.new()
	i.kind = k
	i.color = c
	i.custom_minimum_size = Vector2(s, s)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return i


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) / 2.0
	var c := o + Vector2(s, s) / 2.0
	var u := s / 32.0 # unité : l'icône est dessinée sur une grille de 32
	match kind:
		"pause":
			draw_rect(Rect2(c + Vector2(-9, -11) * u, Vector2(6, 22) * u), color)
			draw_rect(Rect2(c + Vector2(3, -11) * u, Vector2(6, 22) * u), color)
		"carte":
			var pts := PackedVector2Array([Vector2(-13, -9), Vector2(-4, -12), Vector2(4, -9), Vector2(13, -12),
				Vector2(13, 9), Vector2(4, 12), Vector2(-4, 9), Vector2(-13, 12), Vector2(-13, -9)])
			for i in pts.size():
				pts[i] = c + pts[i] * u
			draw_polyline(pts, color, 2.5 * u, true)
			draw_line(c + Vector2(-4, -12) * u, c + Vector2(-4, 9) * u, color, 2.0 * u, true)
			draw_line(c + Vector2(4, -9) * u, c + Vector2(4, 12) * u, color, 2.0 * u, true)
		"crane":
			draw_circle(c + Vector2(0, -2) * u, 11.0 * u, color, true, -1.0, true)
			draw_rect(Rect2(c + Vector2(-6, 5) * u, Vector2(12, 7) * u), color)
			draw_circle(c + Vector2(-4.5, -2) * u, 3.4 * u, Color.BLACK, true, -1.0, true)
			draw_circle(c + Vector2(4.5, -2) * u, 3.4 * u, Color.BLACK, true, -1.0, true)
			for x in [-3.0, 0.0, 3.0]:
				draw_line(c + Vector2(x, 7) * u, c + Vector2(x, 12) * u, Color.BLACK, 1.2 * u)
		"chrono":
			draw_arc(c + Vector2(0, 2) * u, 11.0 * u, 0.0, TAU, 32, color, 2.5 * u, true)
			draw_rect(Rect2(c + Vector2(-3, -14) * u, Vector2(6, 3) * u), color)
			draw_line(c + Vector2(0, 2) * u, c + Vector2(0, -5) * u, color, 2.5 * u, true)
			draw_line(c + Vector2(0, 2) * u, c + Vector2(5, 4) * u, color, 2.5 * u, true)
		"coeur":
			draw_circle(c + Vector2(-5, -3) * u, 6.5 * u, color, true, -1.0, true)
			draw_circle(c + Vector2(5, -3) * u, 6.5 * u, color, true, -1.0, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-11.3, -1) * u, c + Vector2(11.3, -1) * u, c + Vector2(0, 12) * u]), color)
		"eclat":
			var d := PackedVector2Array([c + Vector2(0, -13) * u, c + Vector2(9, 0) * u, c + Vector2(0, 13) * u, c + Vector2(-9, 0) * u])
			draw_colored_polygon(d, color)
			draw_colored_polygon(PackedVector2Array([d[0], d[1], c]), color.lightened(0.4))
		"ferraille":
			for i in 8:
				var a := TAU * i / 8.0
				draw_rect(Rect2(c + Vector2.RIGHT.rotated(a) * 11.0 * u - Vector2(3, 3) * u, Vector2(6, 6) * u), color)
			draw_arc(c, 8.0 * u, 0.0, TAU, 24, color, 5.0 * u, true)
		"cadenas":
			draw_arc(c + Vector2(0, -3) * u, 7.0 * u, PI, TAU, 16, color, 3.0 * u, true)
			draw_rect(Rect2(c + Vector2(-10, -3) * u, Vector2(20, 15) * u), color)
		"etoile":
			var star := PackedVector2Array()
			for i in 10:
				var r := 13.0 if i % 2 == 0 else 5.5
				star.append(c + Vector2.UP.rotated(TAU * i / 10.0) * r * u)
			draw_colored_polygon(star, color)
