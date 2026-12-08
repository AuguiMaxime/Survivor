@tool
class_name MapObstacle
extends StaticBody2D
## Obstacle d'une carte : bloque le joueur et les zombies (couche « obstacles »).
## Taille et apparence dans l'inspecteur ; on peut aussi le tourner dans l'éditeur.

enum Style { BUILDING, CAR, WALL, CRATES }

@export var obstacle_size := Vector2(240, 180):
	set(v):
		obstacle_size = v.max(Vector2(16, 16))
		queue_redraw()
@export_enum("Bâtiment", "Voiture", "Mur", "Caisses") var style := 0:
	set(v):
		style = v
		queue_redraw()
@export var color := Color("4f4a42"):
	set(v):
		color = v
		queue_redraw()


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	if Engine.is_editor_hint():
		return
	var shape := RectangleShape2D.new()
	shape.size = obstacle_size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)


func rect() -> Rect2:
	return Rect2(-obstacle_size * 0.5, obstacle_size)


func _draw() -> void:
	var r := rect()
	draw_rect(Rect2(r.position + Vector2(8, 12), r.size), Color(0, 0, 0, 0.3)) # ombre
	match style:
		Style.BUILDING:
			draw_rect(r, color)
			draw_rect(r.grow(-14), color.lightened(0.08))
			AtlasArt.frame(self, r, color.darkened(0.4), 4.0)
			# Toit : bouches d'aération
			var n := maxi(1, int(r.size.x / 120.0))
			for i in n:
				var p := r.position + Vector2((i + 0.5) * r.size.x / n, r.size.y * 0.35)
				draw_rect(Rect2(p - Vector2(14, 10), Vector2(28, 20)), color.darkened(0.25))
		Style.CAR:
			draw_rect(r, color, true)
			var cabin := Rect2(r.position + r.size * Vector2(0.28, 0.12), r.size * Vector2(0.44, 0.76))
			draw_rect(cabin, color.darkened(0.3))
			draw_rect(Rect2(cabin.position + Vector2(4, 4), Vector2(cabin.size.x * 0.25, cabin.size.y - 8)), Color(0.55, 0.65, 0.7, 0.6))
			AtlasArt.frame(self, r, Color(0, 0, 0, 0.5), 3.0)
		Style.WALL:
			draw_rect(r, color)
			var brick := 40.0
			var x := r.position.x + brick
			while x < r.end.x:
				draw_rect(Rect2(x - 1.0, r.position.y, 2.0, r.size.y), color.darkened(0.3))
				x += brick
			AtlasArt.frame(self, r, color.darkened(0.4), 3.0)
		Style.CRATES:
			var s := minf(r.size.x, r.size.y)
			var x := r.position.x
			while x < r.end.x - 1.0:
				var y := r.position.y
				while y < r.end.y - 1.0:
					var c := Rect2(Vector2(x, y), Vector2(minf(s, r.end.x - x), minf(s, r.end.y - y))).grow(-3)
					draw_rect(c, color)
					draw_line(c.position, c.end, color.darkened(0.35), 3.0)
					AtlasArt.frame(self, c, color.darkened(0.4), 3.0)
					y += s
				x += s
