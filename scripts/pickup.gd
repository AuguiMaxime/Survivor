class_name Pickup
extends Node2D
## Bonus posé au sol, ramassé en marchant dessus :
##   soin (30 % des PV), aimant (attire tous les éclats), bombe (dégâts à tout l'écran),
##   chrono (gèle les zombies 5 s), ferraille (+10 à 25), caisse (une carte de niveau en plus).
## Lâchés par les élites, rarement par les zombies, et par l'événement « Ravitaillement ».
## Peu nombreux : un simple test de distance par image suffit (pas de physique).

signal collected(pickup: Pickup)

const KINDS := {
	"soin": {"name": "Trousse de soin", "color": Color("ff4d5e")},
	"aimant": {"name": "Aimant", "color": Color("4cc9ff")},
	"bombe": {"name": "Bombe artisanale", "color": Color("ff9a3c")},
	"chrono": {"name": "Chrono", "color": Color("9be7ff")},
	"ferraille": {"name": "Ferraille", "color": Color("ffd23f")},
	"caisse": {"name": "Caisse de ravitaillement", "color": Color("39ff88")},
}
## Poids de tirage des bonus lâchés au hasard (la caisse ne vient que du ravitaillement).
const DROP_WEIGHTS := {"soin": 4, "aimant": 3, "bombe": 2, "chrono": 1, "ferraille": 4}
const LIFETIME := 45.0

var kind := "soin"
var player: Player
var _t := 0.0


static func random_kind() -> String:
	var total := 0
	for k in DROP_WEIGHTS:
		total += DROP_WEIGHTS[k]
	var r := randi() % total
	for k in DROP_WEIGHTS:
		r -= DROP_WEIGHTS[k]
		if r < 0:
			return k
	return "soin"


func _ready() -> void:
	z_index = -1


func _physics_process(delta: float) -> void:
	_t += delta
	if _t > LIFETIME and kind != "caisse":
		queue_free()
		return
	if player and not player.is_dead and global_position.distance_squared_to(player.global_position) < 40.0 * 40.0:
		collected.emit(self)
		Sfx.play("pickup")
		Fx.burst(global_position, KINDS[kind].color, 12, 260.0, 6.0, 0.4)
		Fx.text(global_position + Vector2(0, -30), str(KINDS[kind].name), KINDS[kind].color, 26)
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var c: Color = KINDS[kind].color
	var bob := sin(_t * 4.0) * 3.0
	# Clignote les 5 dernières secondes.
	if kind != "caisse" and _t > LIFETIME - 5.0 and fmod(_t, 0.3) < 0.12:
		return
	AtlasArt.disc(self, Vector2(0, 10), 16.0, Color(0, 0, 0, 0.3))
	AtlasArt.disc(self, Vector2(0, bob), 26.0 + sin(_t * 6.0) * 2.0, Color(c, 0.18))
	var p := Vector2(0, bob)
	if kind == "caisse":
		draw_rect(Rect2(p - Vector2(18, 16), Vector2(36, 32)), Color("5a4a2a"))
		AtlasArt.frame(self, Rect2(p - Vector2(18, 16), Vector2(36, 32)), c, 3.0)
		draw_line(p + Vector2(-18, -16), p + Vector2(18, 16), Color(c, 0.6), 3.0)
		draw_line(p + Vector2(18, -16), p + Vector2(-18, 16), Color(c, 0.6), 3.0)
		return
	AtlasArt.disc(self, p, 16.0, Color("101512"))
	draw_arc(p, 16.0, 0.0, TAU, 24, c, 3.0)
	match kind:
		"soin":
			draw_rect(Rect2(p - Vector2(3, 9), Vector2(6, 18)), c)
			draw_rect(Rect2(p - Vector2(9, 3), Vector2(18, 6)), c)
		"aimant":
			draw_arc(p + Vector2(0, -1), 7.0, PI, TAU, 12, c, 4.0)
			draw_line(p + Vector2(-7, -1), p + Vector2(-7, 8), c, 4.0)
			draw_line(p + Vector2(7, -1), p + Vector2(7, 8), c, 4.0)
		"bombe":
			AtlasArt.disc(self, p + Vector2(0, 2), 8.0, c)
			draw_line(p + Vector2(4, -5), p + Vector2(8, -11), Color.WHITE, 2.0)
		"chrono":
			draw_arc(p, 9.0, 0.0, TAU, 20, c, 2.5)
			draw_line(p, p + Vector2(0, -7), c, 2.5)
			draw_line(p, p + Vector2(5, 0), c, 2.5)
		"ferraille":
			for i in 6:
				AtlasArt.disc(self, p + Vector2.RIGHT.rotated(i * TAU / 6.0 + _t) * 8.0, 3.0, c)
			AtlasArt.disc(self, p, 4.0, c)
