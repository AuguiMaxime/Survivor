class_name ZombieTypes
extends RefCounted
## Types de zombies du prototype. Valeurs du game design, à équilibrer.
## speed est en « points de vitesse » du GDD : multipliés par SPEED_SCALE pour obtenir des px/s.

const SPEED_SCALE := 2.0

const TYPES := {
	"rodeur": {
		"name": "Rôdeur",
		"hp": 10.0,
		"speed": 40.0,
		"damage": 6.0,
		"radius": 15.0,
		"xp": 1,
		"color": Color("6f8a4e"),
		"from_time": 0.0,
	},
	"coureur": {
		"name": "Coureur",
		"hp": 6.0,
		"speed": 95.0,
		"damage": 5.0,
		"radius": 12.0,
		"xp": 1,
		"color": Color("a3a14a"),
		"from_time": 120.0,
	},
}
