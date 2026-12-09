class_name MapCanvas
extends Control
## Dessin de la carte vue de haut : limites, obstacles, zones des objectifs secrets (numérotées),
## zombies et position du joueur.

var map: GameMap
var player: Node2D
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if map == null:
		return
	var b := map.bounds()
	var scale := minf(size.x / b.size.x, size.y / b.size.y)
	var offset := size * 0.5 - b.get_center() * scale
	var to_screen := func(p: Vector2) -> Vector2: return offset + p * scale
	draw_rect(Rect2(to_screen.call(b.position), b.size * scale), map.ground_colors[0].lightened(0.05))
	draw_rect(Rect2(to_screen.call(b.position), b.size * scale), Color(UiStyle.NEON, 0.7), false, 3.0)
	# Obstacles
	for o in map.obstacles():
		var rel := map.to_local(o.global_position)
		draw_set_transform(to_screen.call(rel), o.global_rotation - map.global_rotation, Vector2(scale, scale))
		draw_rect(o.rect(), o.color.lightened(0.15))
	draw_set_transform(Vector2.ZERO)
	# Zombies (points rouges)
	for z in get_tree().get_nodes_in_group("zombies"):
		var zp: Vector2 = to_screen.call(map.to_local((z as Node2D).global_position))
		draw_circle(zp, 4.0 if (z as Zombie).is_boss else 1.6, Color("e04b4b", 0.8))
	# Zones des objectifs
	var font := get_theme_default_font()
	var n := 0
	for o in map.objectives():
		n += 1
		if not o.show_on_map:
			continue
		var c: Color = Color("5cc26b") if o.done else SecretObjective.KIND_COLORS[o.kind]
		var center: Vector2 = to_screen.call(map.to_local(o.global_position))
		var r := maxf(o.radius * scale, 16.0)
		draw_circle(center, r, Color(c, 0.22))
		draw_arc(center, r, 0.0, TAU, 48, c, 3.0)
		var label := str(n)
		draw_string_outline(font, center + Vector2(-30, 11), label, HORIZONTAL_ALIGNMENT_CENTER, 60, 32, 6, Color.BLACK)
		draw_string(font, center + Vector2(-30, 11), label, HORIZONTAL_ALIGNMENT_CENTER, 60, 32, c.lightened(0.3))
		if o.done:
			draw_polyline(PackedVector2Array([center + Vector2(r * 0.5, -r * 0.9), center + Vector2(r * 0.75, -r * 0.65), center + Vector2(r * 1.15, -r * 1.2)]), c, 4.0)
	# Joueur
	if player:
		var pp: Vector2 = to_screen.call(map.to_local(player.global_position))
		var pulse := 0.5 + 0.5 * sin(_t * 6.0)
		draw_circle(pp, 9.0 + pulse * 5.0, Color(UiStyle.NEON, 0.3))
		draw_circle(pp, 8.0, UiStyle.NEON)
		draw_circle(pp, 8.0, Color.WHITE, false, 2.5)
