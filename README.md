# Dernier Rempart (titre provisoire)

Survivor mobile post-apocalyptique en 2D vue du dessus, fait avec **Godot 4.7** et **GDScript**.
On se déplace, les armes tirent seules, on tue des zombies en masse pour gagner de l'XP et choisir des bonus.

## État : prototype jouable

- **Camp** (écran d'accueil) : niveau de compte, ferraille, 4 améliorations permanentes, choix du héros et de la zone. Sauvegarde dans `user://sauvegarde.json`.
- **6 héros**, chacun avec une attaque de départ, une capacité et un défaut : Léo (pistolet), Bruno (clé à molette), Kara (laser), Inès (lance-flammes), Nadia (pulsation), Sam (disque de scie).
- **7 attaques** du niveau 1 au niveau 8, puis une **arme ultime** au niveau 9 : pistolet, clé à molette (coup devant), disque de scie (rebondit sur les bords de l'écran), pulsation (zone autour), lance-flammes, laser, cocktail Molotov.
- **Montée de niveau** : 3 cartes pour améliorer une attaque ou un objet passif (PV max, vitesse, dégâts).
- **Boss** : un mini-boss toutes les 2 minutes (Le Gros, La Cracheuse), qui lâche un coffre avec une nouvelle attaque au choix. Le Boucher arrive à 14 minutes ; le tuer termine la zone. Attaques annoncées par une zone rouge au sol, et phase de rage sous 30 % de PV.
- **5 types de zombies** : rôdeur, coureur, gonflé (explose), chien zombie (en meute), cracheur (tire de l'acide). Élites à partir de la zone 2.
- **3 zones** de difficulté croissante : PV ×1, ×1,8 et ×3, avec des zombies plus durs plus tôt.
- **Compte** : XP de compte à chaque zombie tué (emplacements d'objets passifs, relances, 4e carte) et ferraille pour les améliorations permanentes.
- Joystick tactile flottant, portrait et paysage à la même échelle, pause automatique en arrière-plan.

Les graphismes sont dessinés en code (formes simples) en attendant les vrais assets.

### Raccourcis de développement (éditeur seulement)

| Touche | Effet |
|---|---|
| F1 | Monter d'un niveau |
| F2 | Faire apparaître un mini-boss |
| F3 | Faire apparaître le boss de la zone |
| F4 | Avancer le temps d'une minute |

## Lancer le jeu

1. Installer [Godot 4.7](https://godotengine.org/download) (version standard, pas .NET).
2. Ouvrir Godot, « Importer », choisir le fichier `project.godot` de ce dossier.
3. Appuyer sur F5.

Pour tester le paysage, redimensionner la fenêtre en format large.

## Tests automatiques

Partie en pilote automatique, avec un bilan toutes les 10 secondes. Options : héros, zone (0 à 2), `boss` (fait venir les 3 boss), `ultimes` (6 armes ultimes d'office).

```
godot --headless --fixed-fps 60 --script res://tests/smoke_test.gd -- 120 leo 0
godot --headless --fixed-fps 60 --script res://tests/smoke_test.gd -- 90 kara 1 boss ultimes
```

Capture d'écran après 60 secondes (ajouter `levelup` pour afficher l'écran de choix) :

```
godot --resolution 720x1280 --fixed-fps 60 --script res://tests/screenshot.gd -- 60 capture.png
```

## Organisation

| Dossier | Contenu |
|---|---|
| `scenes/` | Scènes : camp (`camp.tscn`), partie (`main.tscn`), joueur, zombie, boss, projectile, éclat |
| `scripts/` | Logique du jeu : partie, joueur, zombies, sol |
| `scripts/weapons/` | Armes (une classe par arme, base commune `weapon.gd`) |
| `scripts/data/` | Données à équilibrer : héros, zombies, zones, boss, attaques et bonus |
| `scripts/core/` | Sauvegarde et progression du compte (`Save`) |
| `scripts/ui/` | Interface : camp, HUD, joystick, écran de niveau et de coffre, menus |
| `tests/` | Test de fumée et captures d'écran |

Pour équilibrer, commencer par `scripts/data/zombie_types.gd`, `scripts/data/heroes.gd`, `scripts/data/upgrades.gd`, `scripts/core/save.gd` et les fonctions `_stats()` des armes.

## Règles du dépôt (public)

- Jamais de keystore, de mot de passe, d'identifiant de pub ou de fichier `export_presets.cfg` ici (voir `.gitignore`).
- Seulement des assets sous licence libre (CC0 de préférence), listés dans `LICENCES.md`. Les packs payants restent hors du dépôt, dans `assets_prives/`.
