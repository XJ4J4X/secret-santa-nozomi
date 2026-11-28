extends RefCounted
## Tous les réglages du jeu au même endroit. Le panneau admin (pseudo « J4X »)
## les modifiera en direct. Ils sont enregistrés dans user://reglages.cfg.

const PATH := "user://reglages.cfg"

const DEFAULTS := {
	# déplacements
	"speed": 8.0,          # vitesse de marche
	"sprint": 10.5,        # vitesse en poussant le stick à fond
	"boost_mul": 1.8,      # multiplicateur des hyper-anneaux (Mars)
	"boost_time": 3.0,
	"jump_k": 9.0,         # saut à Kanezaka
	"grav_k": 24.0,        # gravité à Kanezaka
	"jump_m": 9.5,         # saut sur Mars
	"grav_m": 9.0,         # gravité sur Mars (réduite)
	"dash_power": 24.0,
	"dash_cd": 2.2,        # recharge du dash (secondes)
	# mission
	"cap_time": 0.8,       # durée de capture d'un point
	# caméra
	"cam_dist": 6.0,
	"cam_smooth": 9.0,
	"cam_sens": 1.0,
	"cam_fov": 65.0,
	# son
	"volume": 0.5,
	"muted": false,
	# rendu
	"high_quality": true,
}

static var v: Dictionary = DEFAULTS.duplicate()


static func load_all() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	for k in DEFAULTS.keys():
		if cf.has_section_key("reglages", k):
			v[k] = cf.get_value("reglages", k)


static func save_all() -> void:
	var cf := ConfigFile.new()
	for k in v.keys():
		cf.set_value("reglages", k, v[k])
	cf.save(PATH)


static func reset() -> void:
	v = DEFAULTS.duplicate()
	save_all()
