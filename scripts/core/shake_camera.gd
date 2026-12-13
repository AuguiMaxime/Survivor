class_name ShakeCamera
extends Camera2D
## Caméra du joueur avec secousses « trauma » : la secousse vaut trauma², et le trauma retombe vite.
## Les petits chocs s'additionnent sans jamais dépasser 1 (pas de tremblement interminable).

const MAX_OFFSET := 18.0
const MAX_ROLL := 0.025
const DECAY := 2.2

var trauma := 0.0
var _t := 0.0


func add_trauma(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)


func _process(delta: float) -> void:
	if trauma <= 0.0:
		if offset != Vector2.ZERO:
			offset = Vector2.ZERO
			rotation = 0.0
		return
	_t += delta * 40.0
	trauma = maxf(trauma - DECAY * delta, 0.0)
	var s := trauma * trauma
	# Bruit doux (sinus à fréquences premières) plutôt que du hasard pur : moins « épileptique ».
	offset = Vector2(sin(_t * 1.13) + sin(_t * 2.71) * 0.5, sin(_t * 1.37 + 2.0) + sin(_t * 3.07) * 0.5) * MAX_OFFSET * s / 1.5
	rotation = sin(_t * 0.93) * MAX_ROLL * s
