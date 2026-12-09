# Exporter l'AAB et le publier en test sur Google Play (Windows)

Ce guide part du projet cloné dans `D:\Survivor` avec **Godot 4.7.2** déjà installé (si vous changez de version de Godot, réinstallez les modèles d'export **et** le modèle de compilation Android de la même version).
Le dépôt contient déjà le préréglage d'export **« Android (Play Store AAB) »** (`export_presets.cfg`) :
nom de paquet `com.auguimaxime.dernierrempart`, version `0.1.0` (code 1), AAB via Gradle,
cible Android 16 (API 36, exigée par Google Play), ARM 32 et 64 bits, icônes adaptatives,
portrait **et** paysage (orientation « capteur » réglée dans le projet).

> ⚠️ Le nom de paquet est **définitif** dès le premier envoi sur la Play Console.
> Le changer maintenant si besoin : Projet > Exporter > Android > Package > Unique Name.

> 🔒 Dépôt public : la clé (`.jks` / `.keystore`), ses mots de passe et les fichiers `.aab`
> ne doivent jamais être commités. Le `.gitignore` les bloque déjà. Godot range le chemin et
> le mot de passe de la clé dans `.godot/export_credentials.cfg` (ignoré), pas dans `export_presets.cfg`.

## 1. Installer les outils (une seule fois, ~30 min)

1. **Modèles d'export Godot** : dans Godot, *Éditeur > Gérer les modèles d'export… > Télécharger et installer*
   (ils doivent correspondre exactement à la version de l'éditeur, ici 4.7.2).
2. **Android Studio** : l'installer depuis <https://developer.android.com/studio>, le lancer une fois et
   laisser l'assistant installer le SDK (dossier par défaut `C:\Users\<vous>\AppData\Local\Android\Sdk`).
   Android Studio contient déjà un JDK (dossier `jbr`) : pas besoin d'installer Java à part.
3. Dans Android Studio : *More Actions > SDK Manager*.
   - Onglet **SDK Platforms** : cocher **Android 16 (API 36)**.
   - Onglet **SDK Tools** (cocher *Show Package Details*) : **Android SDK Build-Tools 36.1.0**,
     **NDK (Side by side) 29.0.14206865**, **Android SDK Command-line Tools (latest)**, **Android SDK Platform-Tools**.
   - *Apply*, accepter les licences.
   (Si une version exacte manque, Gradle la télécharge tout seul au premier export.)
4. Dans Godot : *Éditeur > Paramètres de l'éditeur > Export > Android* :
   - **Java SDK Path** : `C:\Program Files\Android\Android Studio\jbr`
   - **Android SDK Path** : `C:\Users\<vous>\AppData\Local\Android\Sdk`
5. Dans Godot, projet ouvert : *Projet > Installer le modèle de compilation Android…* (crée le dossier `android/`,
   ignoré par Git). Sans ce dossier, l'export AAB échoue.

   Équivalent en PowerShell si le menu ne marche pas (adapter `4.7.2.stable` à votre version) :

   ```powershell
   $src = "$env:APPDATA\Godot\export_templates\4.7.2.stable\android_source.zip"
   New-Item -ItemType Directory -Force D:\Survivor\android\build | Out-Null
   Expand-Archive $src -DestinationPath D:\Survivor\android\build -Force
   Set-Content D:\Survivor\android\.build_version "4.7.2.stable" -NoNewline
   New-Item D:\Survivor\android\build\.gdignore -ItemType File -Force | Out-Null
   ```

## 2. Créer la clé d'upload (une seule fois)

Dans PowerShell, **hors du dossier du dépôt** :

```powershell
mkdir D:\Cles
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v `
  -keystore D:\Cles\dernier-rempart-upload.jks -alias upload `
  -keyalg RSA -keysize 2048 -validity 10000
```

- Mot de passe : lettres et chiffres seulement, et **le même** pour la clé et le magasin (exigence de Godot).
- Faire une copie de `D:\Cles\` (clé USB, gestionnaire de mots de passe). Avec la signature
  d'application Play (activée par défaut), une clé d'upload perdue peut être réinitialisée par Google,
  mais c'est long.

## 3. Exporter l'AAB

1. *Projet > Exporter…*, choisir **Android (Play Store AAB)**.
2. Section **Keystore** : *Release* = `D:\Cles\dernier-rempart-upload.jks`, *Release User* = `upload`,
   *Release Password* = le mot de passe.
3. *Exporter le projet…*, **décocher « Exporter avec débogage »**, garder le chemin proposé
   `export/DernierRempart.aab` (dans le projet, ignoré par Git).
4. Le premier export télécharge Gradle et ses dépendances : compter quelques minutes.

> ⚠️ Toujours exporter vers un **chemin relatif dans le projet** (`export/...`). Un chemin absolu
> comme `D:\dernierrempart.aab` fait échouer Gradle (« Failed to create directory 'D:\Survivor\android\build\D:' »).

En ligne de commande (PowerShell, depuis `D:\Survivor`). La clé est lue dans les réglages de l'éditeur
(étape 2 ci-dessus, faite une fois) ou dans ces variables d'environnement :

```powershell
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = "D:\Cles\dernier-rempart-upload.jks"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "upload"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = Read-Host "Mot de passe de la clé"
New-Item -ItemType Directory -Force export | Out-Null
& "D:\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . `
  --export-release "Android (Play Store AAB)" export/DernierRempart.aab
```

**À chaque nouvel envoi** sur la Play Console, augmenter *Version > Code* (2, 3, 4…) et si besoin *Version > Name*.

## 4. Publier en test sur la Play Console

1. <https://play.google.com/console> > **Créer une application** : nom « Dernier Rempart », langue Français,
   **Jeu**, **Gratuit**, accepter les déclarations.
2. **Configurer l'application** (tableau de bord) — à remplir avant toute publication :
   règles de confidentialité (une URL est demandée ; une page GitHub Pages ou un Google Doc public suffit),
   accès à l'application (tout est accessible), **annonces : Non** pour ce build (aucune pub dedans),
   classification du contenu (questionnaire : violence fantastique/zombies), public cible (13 ans et plus conseillé),
   sécurité des données (aucune donnée collectée ni partagée : la sauvegarde reste sur le téléphone).
3. **Fiche Play Store** : description courte et longue, icône 512×512 (`store/icone_512.png`),
   bannière 1024×500 (`store/banniere_1024x500.png`), au moins 2 captures de téléphone
   (les captures du prototype `capture-portrait-*.png` / `capture-paysage-*.png` conviennent).
4. **Tester > Tests internes** (le plus rapide pour jouer **aujourd'hui**) : *Créer une version*, envoyer l'AAB,
   ajouter une liste de testeurs (adresses Gmail, dont la vôtre), *Enregistrer > Vérifier > Déployer*.
   Ouvrir le lien d'inscription depuis le téléphone, accepter, puis installer depuis le Play Store.
   Disponible en quelques minutes, sans examen.
5. **Tester > Tests fermés** (piste « Alpha ») : même démarche. Le premier envoi passe par un **examen de Google**
   qui peut prendre de quelques heures à plusieurs jours.

### Règle des 12 testeurs (compte personnel)

Pour pouvoir demander l'accès à la **production**, un compte développeur personnel doit avoir eu
**au moins 12 testeurs inscrits au test fermé pendant au moins 14 jours d'affilée**.
Un testeur qui se désinscrit avant la fin ne compte pas ; les tests internes ne comptent pas.
Prévenir les testeurs qu'ils doivent rester inscrits 14 jours et ouvrir le jeu de temps en temps.

## Problèmes fréquents

| Message | Solution |
|---|---|
| « Invalid Java SDK path » | Le chemin doit être le dossier qui contient `bin` (`...\Android Studio\jbr`). |
| « Android build template not installed » | *Projet > Installer le modèle de compilation Android…* (ou la commande PowerShell de l'étape 1.5). |
| « Failed to create directory '...\\android\\build\\D:' » | Exporter vers un chemin relatif : `export/DernierRempart.aab`. |
| « Target SDK ... » à l'envoi sur Play | Laisser *Gradle Build > Target SDK* vide (36 par défaut en 4.7.x). |
| « Version code 1 has already been used » | Augmenter *Version > Code*. |
| L'AAB est signé en debug | Décocher « Exporter avec débogage » à l'export. |
