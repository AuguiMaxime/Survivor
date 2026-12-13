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
- **Cartes et objectifs secrets** : chaque zone a sa carte (limites, obstacles) avec 3 objectifs secrets : ramasser des objets cachés, rester dans une zone, ou y tuer des zombies. Les indices s'affichent au camp, en entrant dans la zone et sur l'écran **Carte** (bouton en haut à droite, ou touche M), qui montre les zones à trouver. Récompenses : Inès, Sam et Kara, le Molotov et le laser sont verrouillés jusqu'à leur secret ; les autres secrets donnent de la ferraille.
- **Artéfacts** (bouton « Artéfacts » du camp) : 8 bonus passifs, 3 équipés au maximum, débloqués uniquement par des missions (jamais vendus) : tuer X zombies au total (jusqu'à 2 millions pour le Crâne du Roi Rouillé), vaincre des boss, survivre 10 minutes, niveau de compte, secrets réussis, ou ramasser l'objet sur une carte (Bouclier anti-émeute, dans le fourgon de l'Autoroute). Effets : aimant à XP toutes les 2 min, adrénaline (cadence doublée 6 s toutes les 30 s), régénération, onde de choc, bouclier, +XP/attraction, +1 relance, +25 % dégâts. Données dans `scripts/data/artifacts.gd`, effets dans `scripts/artifact_effects.gd`. En version debug, un bouton de l'écran Artéfacts les débloque tous pour tester.
- **Fusion des éclats d'XP** : au-delà de 60 éclats au sol, ceux qui sont au moins 6 dans un carré de 140 px fusionnent en un seul éclat qui vaut leur somme (vert, rouge puis violet selon la valeur). Jamais plus de 250 éclats au sol : au-delà, la fusion s'élargit. Réglages en tête de `scripts/main.gd`.
- Joystick tactile flottant, portrait et paysage à la même échelle, pause automatique en arrière-plan.

### Nouveautés 0.3.0 (game feel, profondeur, optimisation)

- **Game feel** : secousses de caméra (`ShakeCamera`), micro-arrêts sur les morts de boss, vibrations Android
  (permission VIBRATE), chiffres de dégâts et **coups critiques** (×2, jaunes), éclaboussures au sol, gerbes de
  particules, onde de recul à chaque montée de niveau, courte invulnérabilité après un coup (clignotement).
  Tout passe par `scripts/core/fx.gd` (un seul nœud dessine tous les effets) et `scripts/core/juice.gd`.
- **Sons et musique synthétisés en code** (`scripts/core/sfx.gd`) : aucun fichier sous licence, mis en cache
  dans `user://`. La musique est calculée dans un fil à part au premier lancement.
- **Réglages** (pause et camp) : sons, musique, vibrations, secousses, chiffres de dégâts.
- **7 nouveaux objets passifs** : Gâchette facile (cadence), Gros calibre (taille des zones), Œil de lynx
  (critiques), Gilet en kevlar (armure), Aimant de frigo, Bandages (régénération), Instinct (XP).
- **7 synergies** : deux attaques au niveau 4 font apparaître une carte rose « Synergie » (Balles incendiaires,
  Atelier ambulant, Arc électrique, Feu grégeois, Tir de précision, Scie à plasma, Cocktail explosif).
  Données dans `Upgrades.SYNERGIES`. Les zombies peuvent maintenant **brûler**.
- **2 nouveaux zombies** : Blindé (encaisse 40 % de moins, ne recule pas) et Hurleur (son cri fait accélérer la horde).
- **Événements tournants** chaque minute : encerclement, ruée (une ligne de coureurs traverse l'écran),
  ravitaillement largué, groupe d'élites (`ZombieTypes.EVENTS`).
- **Bonus au sol** (`scripts/pickup.gd`) : trousse, aimant, bombe, chrono (gèle la horde 5 s), ferraille,
  caisse (une carte de niveau en plus). Lâchés par les élites (35 %), rarement par les autres, et par le ravitaillement.
- **Méta-progression** : 7 nouvelles améliorations au camp (armure, récupération, cadence, précision,
  croissance, récupérateur, seconde chance) et **niveaux de Menace** 1 à 5 par zone, débloqués en battant
  le boss (+25 % PV, +15 % d'apparitions, +20 % de ferraille et d'XP de compte par niveau).
- **Écran de fin** : dégâts infligés par attaque. La pause rappelle les attaques et synergies en cours.
- Test : `godot --headless --fixed-fps 60 --script res://tests/systemes_test.gd`.

Les graphismes sont dessinés en code (formes simples) en attendant les vrais assets.

### Style visuel (noir et vert)

Charte « gaming » : fond noir, accent vert néon, cadres à coins coupés, police **Chakra Petch** (OFL).
Palette et composants dans `scripts/ui/ui_style.gd`, icônes vectorielles dans `scripts/ui/hud_icon.gd`.
Le thème global `ui/theme.tres` est généré depuis `UiStyle.build_theme()` :
`godot --headless --script res://tests/generer_theme.gd` (à relancer après avoir changé la palette).

### Performances mobiles

- Les zombies, leurs ombres, les éclats d'XP et les disques des effets sont des sprites rangés dans **un seul atlas**
  (`scripts/core/atlas_art.gd`), généré au premier lancement puis mis en cache dans `user://` : toute la horde
  s'affiche en quelques appels de dessin. Éviter `draw_circle()` / traits épais dans ce qui est affiché en grand
  nombre : utiliser `AtlasArt.disc()` et `AtlasArt.frame()`.
- Les zombies ne se bousculent plus par le moteur physique : `Main.update_separation()` les écarte (grille, O(n)).
- Les armes trouvent leurs cibles par des requêtes physiques natives (`scripts/core/horde.gd`).
- Le sol est dessiné une fois, en blocs ; 60 images/s maximum (écrans 120 Hz) ; 3 pas de physique max par image.
- **Réserve d'objets** (`scripts/core/pool.gd`) : les zombies, éclats d'XP et balles morts sont réutilisés au
  lieu d'être recréés (plus d'à-coups pendant les vagues).
- Les zombies loin de tout obstacle avancent **sans le moteur physique** (grille « près d'un obstacle » calculée
  une fois par `GameMap`), et ceux hors de l'écran ne sont mis à jour qu'**une image sur deux**.
- Les teintes et éclats blancs des zombies sont posés sur le zombie entier (ombre comprise) : changer la couleur
  du seul sprite cassait le regroupement des appels de dessin (×5 quand un Hurleur crie).
- Les chiffres de dégâts utilisent une seule taille de police et une ombre plutôt qu'un contour (une seule texture).
- Banc d'essai : `godot --headless --fixed-fps 60 --script res://tests/perf_test.gd -- 30 400`
  (options : `sansarmes`, `sansfx`, `sanssons`, `sanschiffres`)
  (400 zombies, 6 armes ultimes). Sur PC : 10,7 → 4 ms de CPU par image ; rendu logiciel 79 → 36 ms.

### Raccourcis de développement (éditeur seulement)

| Touche | Effet |
|---|---|
| F1 | Monter d'un niveau |
| F2 | Faire apparaître un mini-boss |
| F3 | Faire apparaître le boss de la zone |
| F4 | Avancer le temps d'une minute |
| F5 | Réussir l'objectif secret le plus proche |

## Éditeur de cartes (dans Godot)

Les cartes sont les scènes de `maps/` (`banlieue.tscn`, `autoroute.tscn`, `hopital.tscn`), liées aux zones par la clé `map` dans `scripts/data/zombie_types.gd`. On les ouvre et on les modifie comme n'importe quelle scène : tout est dessiné dans la vue 2D (limites, départ du joueur, obstacles, zones des secrets avec leur titre, type et récompense, objets à ramasser reliés à leur zone).

Le panneau **Cartes** (à droite, extension `addons/editeur_cartes`, activée dans le projet) sert de raccourci :

- **Ouvrir** une carte, ou **Nouvelle carte…** (crée la scène avec ses dossiers `Obstacles` et `Objectifs`).
- **+ Objectif secret**, **+ Objet à ramasser** (dans l'objectif sélectionné), **+ Obstacle** : l'élément apparaît au centre de la vue, on le déplace à la souris.
- **Vérifier la carte** : identifiants en double, indice manquant, objet hors de la carte, récompense inconnue…

Réglages dans l'inspecteur :

| Élément | Réglages |
|---|---|
| `GameMap` (racine) | nom, taille, départ du joueur, couleurs du sol |
| `MapObstacle` | taille, style (bâtiment, voiture, mur, caisses), couleur ; se tourne avec l'outil rotation |
| `SecretObjective` | identifiant (ne plus le changer une fois publié : il sert à la sauvegarde), titre révélé, indice, type (ramasser / rester / tuer), rayon, cible (secondes ou zombies), récompense (héros, attaque, ferraille ou artéfact), zone visible ou non sur la carte |
| `SecretItem` | nom de l'objet, couleur ; peut être n'importe où sur la carte |

Un héros ou une attaque donné en récompense est automatiquement verrouillé tant que son secret n'est pas réussi : pour verrouiller Bruno, il suffit de créer un secret qui le donne. Les objets ramassés et les secrets réussis sont gardés dans la sauvegarde.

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

Cartes et secrets (vérifie les 3 cartes et réussit les 3 secrets de la Banlieue) :

```
godot --headless --fixed-fps 60 --script res://tests/secrets_test.gd
```

Artéfacts (missions, 3 au maximum, effets en partie) et fusion de 2 000 éclats sans perte d'XP :

```
godot --headless --fixed-fps 60 --script res://tests/artifacts_test.gd
```

Capture d'écran après 60 secondes (ajouter `levelup` pour afficher l'écran de choix, `carte` pour l'écran Carte, `secret` pour se placer dans une zone secrète) :

```
godot --resolution 720x1280 --fixed-fps 60 --script res://tests/screenshot.gd -- 60 capture.png
```

## Organisation

| Dossier | Contenu |
|---|---|
| `scenes/` | Scènes : camp (`camp.tscn`), partie (`main.tscn`), joueur, zombie, boss, projectile, éclat |
| `maps/` | Cartes des zones (à modifier dans l'éditeur Godot) |
| `addons/editeur_cartes/` | Panneau « Cartes » de l'éditeur |
| `scripts/` | Logique du jeu : partie, joueur, zombies |
| `scripts/maps/` | Carte, obstacles, objectifs secrets et objets à ramasser (scripts `@tool`) |
| `scripts/weapons/` | Armes (une classe par arme, base commune `weapon.gd`) |
| `scripts/data/` | Données à équilibrer : héros, zombies, zones, boss, attaques et bonus |
| `scripts/core/` | Sauvegarde et progression du compte (`Save`), secrets réussis et déblocages (`Secrets`) |
| `scripts/ui/` | Interface : camp, HUD, joystick, écran de niveau et de coffre, écran Carte, menus |
| `tests/` | Test de fumée et captures d'écran |

Pour équilibrer, commencer par `scripts/data/zombie_types.gd`, `scripts/data/heroes.gd`, `scripts/data/upgrades.gd`, `scripts/core/save.gd` et les fonctions `_stats()` des armes.

## Règles du dépôt (public)

- Jamais de keystore, de mot de passe, d'identifiant de pub ou de fichier `export_presets.cfg` ici (voir `.gitignore`).
- Seulement des assets sous licence libre (CC0 de préférence), listés dans `LICENCES.md`. Les packs payants restent hors du dépôt, dans `assets_prives/`.
