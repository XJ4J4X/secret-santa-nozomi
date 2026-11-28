// Questions du quiz (mêmes textes que la première version web).
// La bonne réponse est toujours la première ; l'ordre est mélangé à l'affichage.
export const QUESTIONS = [
  { tag: "kiriko", q: "De quelle ville japonaise vient Kiriko ?", a: ["Kanezaka", "Hanamura", "Busan", "Numbani"],
    e: "Kiriko protège Kanezaka, la ville où se trouve le sanctuaire de sa famille." },
  { tag: "kiriko", q: "Quel esprit Kiriko invoque-t-elle avec son ultime, la Ruée du kitsune ?", a: ["Un renard", "Un dragon", "Une grue", "Un loup"],
    e: "Le kitsune est un esprit-renard. Il trace un chemin qui accélère les déplacements, les tirs et les compétences de l'équipe." },
  { tag: "kiriko", q: "Avec quoi Kiriko soigne-t-elle ses alliés ?", a: ["Des ofuda (talismans en papier)", "Des fléchettes biotiques", "Un bâton caducée", "Des orbes d'harmonie"],
    e: "Ses ofuda de soins se dirigent tout seuls vers l'allié qu'elle vise. Comme ceux que tu ramasses ici !" },
  { tag: "kiriko", q: "Quelle compétence purifie les effets négatifs et rend brièvement invulnérable ?", a: ["Le Suzu protecteur", "La Sphère de discorde", "La Matrice de défense", "L'Ange gardien"],
    e: "Le Suzu, une clochette lancée sur les alliés, efface les effets négatifs et rend invulnérable un court instant." },
  { tag: "kiriko", q: "Comment s'appelle la téléportation de Kiriko vers un allié ?", a: ["Pas rapide", "Translocateur", "Clignement", "Saut de l'ange"],
    e: "Pas rapide (Swift Step) l'envoie direct sur un allié, même à travers les murs." },
  { tag: "kiriko", q: "Quel passif de mobilité Kiriko partage-t-elle avec Hanzo et Genji ?", a: ["L'escalade murale", "Le double saut", "Le vol plané", "Le grappin"],
    e: "Tous les trois peuvent grimper aux murs." },
  { tag: "juno", q: "De quelle planète vient Juno ?", a: ["Mars", "La Lune", "Vénus", "Jupiter"],
    e: "Juno est née et a grandi sur Mars. Bienvenue chez elle !" },
  { tag: "juno", q: "Quel est l'ultime de Juno ?", a: ["Rayon orbital", "Transcendance", "Flux gravitique", "Valkyrie"],
    e: "Le Rayon orbital (Orbital Ray) frappe depuis l'orbite : il soigne les alliés et augmente leurs dégâts. Les autres réponses sont les ultimes de Zenyatta, Sigma et Ange." },
  { tag: "juno", q: "Quel anneau Juno lance-t-elle pour accélérer les alliés qui passent dedans ?", a: ["L'Hyper-anneau", "L'Anneau de feu", "Le Portail", "L'Anneau gravitationnel"],
    e: "L'Hyper-anneau (Hyper Ring) donne un gros bonus de vitesse. Les anneaux roses de cette carte font pareil !" },
  { tag: "juno", q: "Quelle compétence de Juno verrouille plusieurs cibles pour soigner ou blesser ?", a: ["Les Torpilles Pulsar", "Le Tir hélix", "La Salve de roquettes", "Les Micro-missiles"],
    e: "Les Torpilles Pulsar soignent les alliés verrouillés et blessent les ennemis." },
  { tag: "juno", q: "En quelle année Juno est-elle arrivée dans Overwatch 2 ?", a: ["2024", "2022", "2023", "2025"],
    e: "Juno est sortie en août 2024, avec la saison 12. Kiriko, elle, est arrivée au lancement d'Overwatch 2 en octobre 2022." },
  { tag: "ow", q: "Question bonus : combien de joueurs par équipe en file par rôle sur Overwatch 2 ?", a: ["5", "6", "4", "7"],
    e: "Depuis Overwatch 2, c'est 5 contre 5 : 1 tank, 2 DPS et 2 supports (comme Kiriko et Juno)." },
];

export const TAG = {
  kiriko: { name: "KIRIKO", color: "#ff5468", hex: 0xff3a52 },
  juno: { name: "JUNO", color: "#ff7ac8", hex: 0xff5ab8 },
  ow: { name: "BONUS OVERWATCH", color: "#f99e1a", hex: 0xf99e1a },
};

const shuffle = (a) => { for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };

/** Kanezaka : 4 questions Kiriko. Mars : 3 Juno + la question bonus. */
export function pickQuestions(map) {
  if (map === "k") return shuffle(QUESTIONS.filter((q) => q.tag === "kiriko")).slice(0, 4);
  return shuffle([...shuffle(QUESTIONS.filter((q) => q.tag === "juno")).slice(0, 3), QUESTIONS.find((q) => q.tag === "ow")]);
}
export { shuffle };
