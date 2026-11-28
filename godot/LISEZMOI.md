# De Kanezaka jusqu'à Mars : version Godot 4

Fan game gratuit, sans but commercial, fait pour un Secret Santa.
Overwatch, Kiriko et Juno appartiennent à Blizzard Entertainment.

## Étape 1 (cette version)
- Rendu réaliste : ciel physique, soleil et ombres douces, éclairage global (SDFGI),
  brouillard volumétrique, reflets (SSR), occlusion ambiante, lueur.
- Village du sanctuaire construit par code, matériaux réalistes générés par le moteur.
- Robot jouable en 3e personne : caméra sur bras à ressort (ne traverse pas les murs), saut, élan.
- 4 points de capture A/B/C/D avec quiz.

## Lancer le projet
1. Télécharge **Godot 4** (version « Godot Engine », pas « .NET ») sur https://godotengine.org/download
2. Dézippe ce dossier où tu veux.
3. Ouvre Godot → **Importer** → choisis le fichier `project.godot` de ce dossier → **Importer et éditer**.
4. Attends la fin de l'import (quelques secondes), puis appuie sur **F5** pour jouer.

## Commandes
ZQSD / WASD : bouger · Espace : sauter · Shift : élan · Souris : caméra (clic pour la capturer) ·
Molette : zoom · E : saluer · Échap : libérer la souris · F1 : FPS · F2 : qualité haute/normale

## Optionnel : le robot animé (gratuit, licence CC0)
Sans fichier, un petit robot est construit par code. Pour avoir le robot animé :
1. Télécharge https://github.com/mrdoob/three.js/raw/r128/examples/models/gltf/RobotExpressive/RobotExpressive.glb
2. Renomme-le `robot.glb` et mets-le dans le dossier `assets/` du projet.
3. Relance (F5). Modèle : Tomás Laulhé (Quaternius), CC0.

## Fabriquer le .exe (plus tard)
Projet → Exporter → Ajouter… → Windows Desktop → (si demandé) « Gérer les modèles d'export » → Télécharger →
Exporter le projet → choisis un dossier → tu obtiens un `.exe` (+ un `.pck`).
Zippe-les et envoie-les sur itch.io en « Downloadable ».

## En cas d'erreur
Si Godot affiche une erreur en rouge (panneau « Sortie » ou « Débogueur » en bas),
fais une capture d'écran et envoie-la : je corrige.
