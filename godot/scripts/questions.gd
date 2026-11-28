extends RefCounted
## Questions du quiz (mêmes textes que la version web).
## La bonne réponse est toujours la première de la liste "a" : l'ordre est
## mélangé à l'affichage. Kanezaka : 4 questions Kiriko tirées au hasard.
## Mars : 3 questions Juno + la question bonus Overwatch.

const KIRIKO := [
	{"q": "De quelle ville japonaise vient Kiriko ?", "a": ["Kanezaka", "Hanamura", "Busan", "Numbani"],
		"e": "Kiriko protège Kanezaka, la ville où se trouve le sanctuaire de sa famille."},
	{"q": "Quel esprit Kiriko invoque-t-elle avec son ultime, la Ruée du kitsune ?", "a": ["Un renard", "Un dragon", "Une grue", "Un loup"],
		"e": "Le kitsune est un esprit-renard. Il trace un chemin qui accélère les déplacements, les tirs et les compétences de l'équipe."},
	{"q": "Avec quoi Kiriko soigne-t-elle ses alliés ?", "a": ["Des ofuda (talismans en papier)", "Des fléchettes biotiques", "Un bâton caducée", "Des orbes d'harmonie"],
		"e": "Ses ofuda de soins se dirigent tout seuls vers l'allié qu'elle vise. Comme ceux que tu ramasses ici !"},
	{"q": "Quelle compétence purifie les effets négatifs et rend brièvement invulnérable ?", "a": ["Le Suzu protecteur", "La Sphère de discorde", "La Matrice de défense", "L'Ange gardien"],
		"e": "Le Suzu, une clochette lancée sur les alliés, efface les effets négatifs et rend invulnérable un court instant."},
	{"q": "Comment s'appelle la téléportation de Kiriko vers un allié ?", "a": ["Pas rapide", "Translocateur", "Clignement", "Saut de l'ange"],
		"e": "Pas rapide (Swift Step) l'envoie direct sur un allié, même à travers les murs."},
	{"q": "Quel passif de mobilité Kiriko partage-t-elle avec Hanzo et Genji ?", "a": ["L'escalade murale", "Le double saut", "Le vol plané", "Le grappin"],
		"e": "Tous les trois peuvent grimper aux murs."},
]

const JUNO := [
	{"q": "De quelle planète vient Juno ?", "a": ["Mars", "La Lune", "Vénus", "Jupiter"],
		"e": "Juno est née et a grandi sur Mars. Bienvenue chez elle !"},
	{"q": "Quel est l'ultime de Juno ?", "a": ["Rayon orbital", "Transcendance", "Flux gravitique", "Valkyrie"],
		"e": "Le Rayon orbital (Orbital Ray) frappe depuis l'orbite : il soigne les alliés et augmente leurs dégâts. Les autres réponses sont les ultimes de Zenyatta, Sigma et Ange."},
	{"q": "Quel anneau Juno lance-t-elle pour accélérer les alliés qui passent dedans ?", "a": ["L'Hyper-anneau", "L'Anneau de feu", "Le Portail", "L'Anneau gravitationnel"],
		"e": "L'Hyper-anneau (Hyper Ring) donne un gros bonus de vitesse. Les anneaux roses de cette carte font pareil !"},
	{"q": "Quelle compétence de Juno verrouille plusieurs cibles pour soigner ou blesser ?", "a": ["Les Torpilles Pulsar", "Le Tir hélix", "La Salve de roquettes", "Les Micro-missiles"],
		"e": "Les Torpilles Pulsar soignent les alliés verrouillés et blessent les ennemis."},
	{"q": "En quelle année Juno est-elle arrivée dans Overwatch 2 ?", "a": ["2024", "2022", "2023", "2025"],
		"e": "Juno est sortie en août 2024, avec la saison 12. Kiriko, elle, est arrivée au lancement d'Overwatch 2 en octobre 2022."},
]

const BONUS := [
	{"q": "Question bonus : combien de joueurs par équipe en file par rôle sur Overwatch 2 ?", "a": ["5", "6", "4", "7"],
		"e": "Depuis Overwatch 2, c'est 5 contre 5 : 1 tank, 2 DPS et 2 supports (comme Kiriko et Juno)."},
]

const TAG_COLOR := {
	"kiriko": Color(1.0, 0.32, 0.38),
	"juno": Color(1.0, 0.45, 0.78),
	"ow": Color(0.98, 0.62, 0.1),
}
const TAG_NAME := {"kiriko": "KIRIKO", "juno": "JUNO", "ow": "BONUS OVERWATCH"}


## Tire les questions d'une carte, chacune avec son étiquette (tag).
static func pick(map: String) -> Array:
	var out := []
	if map == "k":
		var k: Array = KIRIKO.duplicate()
		k.shuffle()
		for i in range(4):
			out.append(_tagged(k[i], "kiriko"))
	else:
		var j: Array = JUNO.duplicate()
		j.shuffle()
		for i in range(3):
			out.append(_tagged(j[i], "juno"))
		out.append(_tagged(BONUS[0], "ow"))
		out.shuffle()
	return out


static func _tagged(q: Dictionary, tag: String) -> Dictionary:
	var d := q.duplicate()
	d["tag"] = tag
	return d
