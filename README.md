# Dernier Rempart (titre provisoire)

Survivor mobile post-apocalyptique en 2D vue du dessus, fait avec **Godot 4.7** et **GDScript**.
On se déplace, les armes tirent seules, on tue des zombies en masse pour gagner de l'XP et choisir des bonus.

## État : prototype de la boucle de base

- Joystick tactile flottant (moitié basse en portrait, moitié gauche en paysage). Sur ordinateur : souris, ZQSD/WASD ou flèches.
- Héros : Léo (100 PV, +10 % d'XP), qui commence avec le pistolet.
- 3 armes qui montent jusqu'au niveau 8 : pistolet, clé à molette, cocktail Molotov.
- 3 objets passifs jusqu'au niveau 5 : PV max, vitesse, dégâts.
- 2 zombies : rôdeur, puis coureur à partir de 2 minutes. Les PV montent de 8 % par minute, et un cercle de zombies se referme chaque minute.
- Éclats d'XP attirés par le joueur, montée de niveau avec 3 cartes au choix et 1 relance par partie.
- Pause (bouton ou Échap, et automatique quand l'appli passe en arrière-plan), fin de partie, victoire à 15 minutes.
- Portrait et paysage à la même échelle : on voit plus loin sur les côtés en paysage, plus loin en haut et en bas en portrait.

Les graphismes sont dessinés en code (formes simples) en attendant les vrais assets.

## Lancer le jeu

1. Installer [Godot 4.7](https://godotengine.org/download) (version standard, pas .NET).
2. Ouvrir Godot, « Importer », choisir le fichier `project.godot` de ce dossier.
3. Appuyer sur F5.

Pour tester le paysage, redimensionner la fenêtre en format large.

## Tests automatiques

Partie en pilote automatique pendant 120 secondes, avec un bilan toutes les 10 secondes :

```
godot --headless --fixed-fps 60 --script res://tests/smoke_test.gd -- 120
```

Capture d'écran après 60 secondes (ajouter `levelup` pour afficher l'écran de choix) :

```
godot --resolution 720x1280 --fixed-fps 60 --script res://tests/screenshot.gd -- 60 capture.png
```

## Organisation

| Dossier | Contenu |
|---|---|
| `scenes/` | Scènes : partie (`main.tscn`), joueur, zombie, projectile, éclat |
| `scripts/` | Logique du jeu : partie, joueur, zombies, sol |
| `scripts/weapons/` | Armes (une classe par arme, base commune `weapon.gd`) |
| `scripts/data/` | Données à équilibrer : types de zombies, catalogue des bonus |
| `scripts/ui/` | Interface : HUD, joystick, écran de niveau, menus |
| `tests/` | Test de fumée et captures d'écran |

Pour équilibrer, commencer par `scripts/data/zombie_types.gd`, `scripts/data/upgrades.gd` et les fonctions `_stats()` des armes.

## Règles du dépôt (public)

- Jamais de keystore, de mot de passe, d'identifiant de pub ou de fichier `export_presets.cfg` ici (voir `.gitignore`).
- Seulement des assets sous licence libre (CC0 de préférence), listés dans `LICENCES.md`. Les packs payants restent hors du dépôt, dans `assets_prives/`.
