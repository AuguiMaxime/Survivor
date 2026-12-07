extends Node2D
## Sol infini dessiné autour de la caméra (bitume, terre, débris), en attendant les vraies cartes.

const TILE := 128.0
const COLORS := [Color("3b3a34"), Color("3e3d36"), Color("393832"), Color("403d34")]


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var center := cam.get_screen_center_position()
	var half := get_viewport_rect().size * 0.5 / cam.zoom + Vector2(TILE, TILE)
	var x0 := int(floor((center.x - half.x) / TILE))
	var x1 := int(ceil((center.x + half.x) / TILE))
	var y0 := int(floor((center.y - half.y) / TILE))
	var y1 := int(ceil((center.y + half.y) / TILE))
	for x in range(x0, x1):
		for y in range(y0, y1):
			var h := _hash(x, y)
			var pos := Vector2(x, y) * TILE
			draw_rect(Rect2(pos, Vector2(TILE, TILE)), COLORS[h % COLORS.size()])
			if h % 7 == 0:
				# Fissure
				var a := pos + Vector2(20 + h % 60, 20 + (h / 7) % 60)
				draw_polyline(PackedVector2Array([a, a + Vector2(18, 10), a + Vector2(30, 4), a + Vector2(46, 16)]), Color(0, 0, 0, 0.35), 2.0)
			elif h % 11 == 0:
				# Tache de rouille
				draw_circle(pos + Vector2(64, 64), 10.0 + h % 18, Color(0.55, 0.3, 0.15, 0.25))
			elif h % 13 == 0:
				# Débris
				draw_rect(Rect2(pos + Vector2(30 + h % 50, 40 + h % 40), Vector2(14, 8)), Color(0.25, 0.25, 0.22))


func _hash(x: int, y: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663)
	return absi(h) % 1000003
