# De Kanezaka jusqu'à Mars : version Godot 4 (jeu PC)

Fan game gratuit, sans but commercial, fait pour un Secret Santa.
Overwatch, Kiriko et Juno appartiennent à Blizzard Entertainment.
Aucun asset Blizzard : le joueur est un robot original (ou le robot libre CC0 de Quaternius).

## Pourquoi Godot ?
- Gratuit, léger (~150 Mo), tourne nativement sur Mac Apple Silicon (rendu Metal).
- Rendu « Forward+ » : éclairage global (SDFGI), ombres douces, brouillard volumétrique,
  reflets (SSR), occlusion ambiante, lueur (glow).
- Exporte en un clic vers macOS **et** Windows depuis ton Mac.
- Client WebSocket intégré : il parle directement au serveur `server.js` déjà sur Render,
  donc les joueurs de la version web et du jeu PC se retrouveront dans le même salon.
- Tout le jeu est en fichiers texte (scripts `.gd`) : facile à faire évoluer étape par étape.

## Plan par étapes
| Étape | Contenu | État |
|---|---|---|
| 1 | Rendu réaliste, joueur 3e personne, caméra fluide, Kanezaka, 4 points + quiz Kiriko | fait |
| 2 | Mission solo complète : menu + accord féminin/masculin, briefing, ofuda, plateforme de lancement, **Mars** (gravité réduite, hyper-anneaux, éclats d'étoile, questions Juno + bonus), écran de fin, **diplôme PDF**, sons doux + bouton muet | **cette version** |
| 3 | Spécial Nozomi : auréole, talismans en orbite, aura, traînée d'étincelles, étiquette « STAR DU SECRET SANTA », fin secrète (cadeau géant, feu d'artifice, tout le monde danse, lettre) | à venir |
| 4 | Multijoueur en ligne via le serveur Render : autres joueurs + pseudos, classement en direct, emotes, annonce de l'arrivée de Nozomi | à venir |
| 5 | Arène PvP boules de neige : manches de 90 s, visée par-dessus l'épaule, fil des touches, podium, bots bonshommes de neige, boules dorées de Nozomi (x2) | à venir |
| 6 | Panneau admin « J4X » (curseurs + raccourcis de test), finitions du rendu, export Mac + Windows, page itch.io | à venir |

## Installer et lancer (Mac)
1. Va sur https://godotengine.org/download/macos et télécharge **Godot Engine 4.7** (pas la version « .NET »).
2. Ouvre le `.zip` téléchargé : tu obtiens `Godot.app`. Glisse-le dans **Applications**.
3. Premier lancement : clic droit sur `Godot.app` → **Ouvrir** → **Ouvrir** (macOS demande
   confirmation une seule fois pour les apps téléchargées).
4. Récupère le projet : télécharge le zip du dépôt GitHub (bouton vert **Code → Download ZIP**)
   et dézippe-le. Le projet Godot est dans le dossier `godot/`.
5. Dans Godot : **Importer** → choisis le fichier `godot/project.godot` → **Importer et éditer**.
6. Attends la fin de l'import (barre de progression), puis appuie sur **⌘ + B** (ou le bouton ▶ en haut à droite) pour jouer.

## Optionnel mais conseillé : le robot animé (gratuit, licence CC0)
Sans ce fichier, un petit robot est construit par code (il ne peut pas saluer ni danser).
1. Télécharge https://github.com/mrdoob/three.js/raw/r128/examples/models/gltf/RobotExpressive/RobotExpressive.glb
2. Renomme-le `robot.glb` et mets-le dans le dossier `godot/assets/`.
3. Reviens dans Godot (il importe le fichier tout seul), puis relance le jeu.
   Modèle : Tomás Laulhé (Quaternius), domaine public CC0.

## Commandes
ZQSD / WASD : bouger · Espace : sauter · Shift : dash (avec recharge) · Souris : caméra
(clic pour la capturer) · Molette : zoom · E : saluer · R : danser · M : couper le son ·
Échap : libérer la souris · F1 : FPS · F2 : qualité haute / normale

## Ce qu'il faut tester (étape 2)
1. Menu : entre un pseudo, choisis « au féminin » ou « au masculin », clique **JOUER**.
   Le briefing doit s'accorder (« Bienvenue, agente… / agent… »).
2. Kanezaka : la flèche orange au-dessus de la tête montre le point le plus proche.
   Reste sur chaque hexagone A/B/C/D → question Kiriko → explication → **CONTINUER**.
3. Ramasse des ofuda (talismans flottants, certains demandent un saut). Le compteur est en haut à droite.
4. Après les 4 points, la plateforme rose s'allume derrière les torii : monte dessus → décollage → Mars.
5. Mars : gros sauts, traverse les anneaux roses (boost de vitesse), ramasse des éclats d'étoile,
   capture les 4 points (3 questions Juno + 1 question bonus Overwatch).
6. Écran de fin : rang, score, temps, bonus et aperçu du diplôme. Clique
   **ENREGISTRER LE DIPLÔME (PDF)** : le PDF est rangé dans **Téléchargements** puis s'ouvre.
   (macOS peut demander l'autorisation d'accéder à Téléchargements : accepte.)
7. Rejoue avec le pseudo **Nozomi** : briefing spécial « Mission du jour : GAGNER » et diplôme
   « édition légendaire » avec la lettre.
8. Touche **M** ou bouton en bas à droite : le son se coupe (réglage retenu).

## En cas d'erreur
Si Godot affiche une erreur en rouge (onglet **Sortie** ou **Débogueur** en bas de l'éditeur),
fais une capture d'écran et envoie-la : je corrige.

## Fichiers
- `scripts/main.gd` : déroulé de la mission (menu, cartes, quiz, fin, diplôme)
- `scripts/kanezaka.gd`, `scripts/mars.gd` : les deux cartes, construites par code
- `scripts/player.gd` : joueur, caméra, saut, dash, boost
- `scripts/ui.gd` : interface ; `scripts/diploma.gd` + `scripts/pdf.gd` : diplôme et export PDF
- `scripts/questions.gd` : les questions du quiz ; `scripts/settings.gd` : tous les réglages
- `scripts/sfx.gd` : bruitages doux générés par code ; `scripts/fx.gd` : étincelles, feux d'artifice
