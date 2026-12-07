class_name Heroes
extends RefCounted
## Les 6 héros : chacun commence avec une attaque différente et a une capacité et un défaut.
## Toutes les valeurs sont des multiplicateurs appliqués aux statistiques de base (Léo).

const ORDER := ["leo", "bruno", "kara", "ines", "nadia", "sam"]

const HEROES := {
	"leo": {"name": "Léo", "title": "le réfugié de l'abri", "weapon": "pistol",
		"ability": "+10 % d'XP.", "defect": "Aucun.",
		"xp_mult": 1.1, "color": Color("3d6fa8")},
	"bruno": {"name": "Bruno", "title": "le mécanicien", "weapon": "wrench",
		"ability": "Un coup qui touche 5 zombies ou plus le soigne de 2 PV.", "defect": "−15 % de vitesse.",
		"speed_mult": 0.85, "color": Color("a8693d")},
	"kara": {"name": "Kara", "title": "l'ancienne militaire", "weapon": "laser",
		"ability": "Toutes les 30 s, cadence doublée pendant 3 s.", "defect": "−20 % de PV max.",
		"hp_mult": 0.8, "color": Color("56703f")},
	"ines": {"name": "Inès", "title": "la pompière", "weapon": "flamethrower",
		"ability": "Les zombies tués par le feu laissent une flaque de feu.", "defect": "Portée courte.",
		"color": Color("b8402e")},
	"nadia": {"name": "Nadia", "title": "l'infirmière", "weapon": "pulse",
		"ability": "Régénère 1 PV toutes les 2 s.", "defect": "−10 % de dégâts.",
		"damage_mult": 0.9, "regen": 0.5, "color": Color("e8e2d4")},
	"sam": {"name": "Sam", "title": "le bûcheron", "weapon": "saw",
		"ability": "+1 rebond pour les attaques qui rebondissent.", "defect": "−15 % de PV max.",
		"hp_mult": 0.85, "extra_bounces": 1, "color": Color("7a3f8f")},
}
