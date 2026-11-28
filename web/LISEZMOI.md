# De Kanezaka jusqu'à Mars : version 3D réaliste (navigateur)

Fan game gratuit. Overwatch, Kiriko et Juno appartiennent à Blizzard Entertainment.

- three.js r187 + postprocessing : ciel physique, éclairage par l'environnement, ombres douces
  du soleil, occlusion ambiante (N8AO), bloom, tone mapping AgX, SMAA.
- Textures PBR (pierre, gravier, bois, laque, tuiles, enduit, écorce, granit) générées au chargement.
- Herbe animée par le vent, cerisiers en fleurs, cèdres, bambous, pétales qui tombent.
- Qualité réglable dans le menu (Ultra / Haute / Normale).

## Lancer en local (optionnel)
```bash
cd web
npm install
npm run dev
```
Puis ouvrir l'adresse affichée (http://localhost:5173).

## Tests automatiques
`?manuel` dans l'adresse : la boucle de jeu ne tourne plus toute seule,
`window.__game.step(n)` avance de n images (utile pour les captures d'écran).
