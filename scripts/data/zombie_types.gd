class_name ZombieTypes
extends RefCounted
## Types de zombies, zones (niveaux de difficulté) et boss. Valeurs du game design, à équilibrer.
## speed est en « points de vitesse » du GDD : multipliés par SPEED_SCALE pour obtenir des px/s.

const SPEED_SCALE := 2.0

const TYPES := {
	"rodeur": {"name": "Rôdeur", "hp": 10.0, "speed": 40.0, "damage": 6.0, "radius": 15.0, "xp": 1,
		"color": Color("6f8a4e"), "behavior": "walker"},
	"coureur": {"name": "Coureur", "hp": 6.0, "speed": 95.0, "damage": 5.0, "radius": 12.0, "xp": 1,
		"color": Color("a3a14a"), "behavior": "walker"},
	"gonfle": {"name": "Gonflé", "hp": 30.0, "speed": 35.0, "damage": 8.0, "radius": 22.0, "xp": 5,
		"color": Color("8e9c5a"), "behavior": "exploder"},
	"chien": {"name": "Chien zombie", "hp": 8.0, "speed": 120.0, "damage": 5.0, "radius": 12.0, "xp": 1,
		"color": Color("7a5a44"), "behavior": "walker", "pack": 6},
	"cracheur": {"name": "Cracheur", "hp": 15.0, "speed": 50.0, "damage": 6.0, "radius": 15.0, "xp": 5,
		"color": Color("5f8f7a"), "behavior": "spitter"},
}

## Chaque zone a sa carte (res://maps/, à modifier dans l'éditeur Godot),
## multiplie les PV et ajoute des zombies plus durs, à partir d'une minute donnée.
const ZONES := [
	{"name": "Banlieue", "map": "res://maps/banlieue.tscn", "hp_mult": 1.0, "elite_chance": 0.0,
		"types": {"rodeur": 0.0, "coureur": 120.0, "gonfle": 240.0},
		"mini_bosses": ["gros", "cracheuse"], "boss": "boucher"},
	{"name": "Autoroute", "map": "res://maps/autoroute.tscn", "hp_mult": 1.8, "elite_chance": 0.05,
		"types": {"rodeur": 0.0, "coureur": 60.0, "chien": 120.0, "gonfle": 180.0, "cracheur": 240.0},
		"mini_bosses": ["gros", "cracheuse"], "boss": "boucher"},
	{"name": "Hôpital", "map": "res://maps/hopital.tscn", "hp_mult": 3.0, "elite_chance": 0.08,
		"types": {"rodeur": 0.0, "coureur": 0.0, "chien": 60.0, "cracheur": 120.0, "gonfle": 120.0},
		"mini_bosses": ["gros", "cracheuse"], "boss": "boucher"},
]

## Boss : PV de base (multipliés par la zone), vitesse en px/s, rayon.
const BOSSES := {
	"gros": {"name": "Le Gros", "hp": 400.0, "speed": 55.0, "radius": 38.0, "damage": 12.0,
		"color": Color("7d8f55"), "mini": true},
	"cracheuse": {"name": "La Cracheuse", "hp": 300.0, "speed": 60.0, "radius": 30.0, "damage": 10.0,
		"color": Color("4f8f78"), "mini": true},
	"boucher": {"name": "Le Boucher", "hp": 3000.0, "speed": 75.0, "radius": 48.0, "damage": 15.0,
		"color": Color("8f5a4a"), "mini": false},
}
