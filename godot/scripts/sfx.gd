extends Node
## Bruitages doux, fabriqués par code (aucun fichier son) : petites clochettes,
## souffles filtrés. Volume bas par défaut, touche M pour couper le son.
## Utilisation depuis n'importe quel script : Sfx.play("pickup")

const Settings = preload("res://scripts/settings.gd")
const RATE := 22050

static var inst = null

var _streams := {}
var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	inst = self
	for i in range(10):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	# notes : [fréquence, départ (s)]
	_streams["click"] = _bells([[880.0, 0.0]], 0.12, 0.25)
	_streams["tick"] = _bells([[1046.5, 0.0]], 0.08, 0.12)
	_streams["capture"] = _bells([[783.99, 0.0], [1174.66, 0.07]], 0.9, 0.35)
	_streams["right"] = _bells([[659.25, 0.0], [783.99, 0.09], [1046.5, 0.18]], 1.1, 0.35)
	_streams["wrong"] = _bells([[392.0, 0.0], [349.23, 0.14]], 0.8, 0.3)
	_streams["pickup"] = _bells([[1318.5, 0.0], [1975.5, 0.06]], 0.6, 0.25)
	_streams["ring"] = _sweep(500.0, 1400.0, 0.5, 0.22)
	_streams["banner"] = _bells([[523.25, 0.0], [659.25, 0.0], [783.99, 0.0]], 1.6, 0.18)
	_streams["dash"] = _whoosh(0.28, 0.25, 2500.0)
	_streams["launch"] = _whoosh(1.4, 0.35, 1400.0)
	_streams["firework"] = _whoosh(0.5, 0.2, 900.0)


static func play(sound: String, vol_db := 0.0) -> void:
	if inst:
		inst._play(sound, vol_db)


func _play(sound: String, vol_db: float) -> void:
	if Settings.v["muted"]:
		return
	var s: AudioStream = _streams.get(sound)
	if s == null:
		return
	var vol: float = max(0.001, float(Settings.v["volume"]))
	for p in _players:
		if not p.playing:
			p.stream = s
			p.volume_db = linear_to_db(vol) + vol_db
			p.pitch_scale = randf_range(0.98, 1.02)
			p.play()
			return


# ---------- fabrication des sons ----------
func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		data.encode_s16(i * 2, int(clamp(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


## Clochettes douces : sinus + harmonique légère, attaque courte, décroissance lente.
func _bells(notes: Array, dur: float, gain: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for note in notes:
		var f: float = note[0]
		var start := int(float(note[1]) * RATE)
		for i in range(start, n):
			var t := float(i - start) / RATE
			var env: float = min(1.0, t / 0.008) * exp(-t * 5.5 / dur)
			out[i] += (sin(TAU * f * t) + 0.18 * sin(TAU * f * 2.0 * t)) * env * gain / notes.size()
	return _wav(out)


## Glissando doux (hyper-anneau).
func _sweep(f0: float, f1: float, dur: float, gain: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var k := t / dur
		ph += TAU * lerp(f0, f1, k * k) / RATE
		out[i] = sin(ph) * sin(PI * k) * gain
	return _wav(out)


## Souffle : bruit filtré passe-bas, enveloppe en cloche (dash, décollage).
func _whoosh(dur: float, gain: float, cutoff: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(n):
		var k := float(i) / n
		var c := cutoff * (0.4 + 0.6 * sin(PI * k))
		var a: float = 1.0 - exp(-TAU * c / RATE)
		y += a * (rng.randf_range(-1.0, 1.0) - y)
		out[i] = y * sin(PI * k) * gain * 2.0
	return _wav(out)
