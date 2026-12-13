class_name Sfx
extends Node
## Sons du jeu, synthétisés en code au premier lancement (aucun fichier audio sous licence) :
## tirs, impacts, morts, éclats, montée de niveau, explosion, boss... et une boucle de musique.
## Les sons sont mis en cache dans user:// (fichiers .wav) pour ne pas être recalculés.
## Usage : Sfx.play("kill"), Sfx.play("gem", 1.3) (hauteur), Sfx.music(true).
## Chaque son a un intervalle minimal : 80 zombies tués dans la même image = un seul son, pas 80.

const RATE := 22050
const VOICES := 12
const VERSION := 2

## nom -> [intervalle minimal (s), volume (dB), variation de hauteur]
const SOUNDS := {
	"shot": [0.06, -15.0, 0.12],
	"hit": [0.035, -14.0, 0.2],
	"kill": [0.045, -11.0, 0.25],
	"gem": [0.03, -16.0, 0.0],
	"levelup": [0.3, -6.0, 0.0],
	"hurt": [0.2, -5.0, 0.1],
	"explosion": [0.12, -6.0, 0.15],
	"boss": [1.0, -3.0, 0.0],
	"pickup": [0.15, -8.0, 0.0],
	"laser": [0.08, -15.0, 0.1],
	"swing": [0.08, -13.0, 0.15],
	"zap": [0.07, -12.0, 0.2],
	"click": [0.05, -10.0, 0.0],
	"crit": [0.05, -12.0, 0.1],
}

static var _node: Sfx
static var _streams := {}
static var _last := {} # son -> dernier instant joué (ms)
static var _music_stream: AudioStreamWAV
static var _music_task := -1

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer


static func _instance() -> Sfx:
	if _node != null and is_instance_valid(_node) and _node.is_inside_tree():
		return _node
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	_node = Sfx.new()
	_node.name = "Sfx"
	tree.root.add_child.call_deferred(_node)
	return null # disponible à l'image suivante


## Joue un son (ignoré si les sons sont coupés ou si le même son vient d'être joué).
static func play(sound: String, pitch := 1.0) -> void:
	# Chemin le plus court d'abord : appelé à chaque coup, il doit coûter presque rien.
	var now := Time.get_ticks_msec()
	var cfg: Array = SOUNDS.get(sound, [0.05, -10.0, 0.0])
	if now - int(_last.get(sound, -100000)) < int(cfg[0] * 1000.0):
		return
	_last[sound] = now
	if not Save.setting("sfx"):
		return
	var n := _instance()
	if n:
		n._play(sound, pitch, cfg)


static func music(on: bool) -> void:
	var n := _instance()
	if n:
		n._set_music(on and bool(Save.setting("music")))
	elif on:
		# Premier appel : on réessaie dès que le nœud est dans l'arbre.
		(Engine.get_main_loop() as SceneTree).process_frame.connect(func() -> void: music(on), CONNECT_ONE_SHOT)


## Prépare les sons (au camp) pour éviter un à-coup au premier tir.
static func warm_up() -> void:
	for s in SOUNDS:
		_stream(s)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -13.0
	add_child(_music)


func _exit_tree() -> void:
	# Fin du programme : on lâche les sons gardés en mémoire (sortie propre).
	_streams.clear()
	_music_stream = null


func _play(sound: String, pitch: float, cfg: Array) -> void:
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = _stream(sound)
	p.volume_db = cfg[1]
	p.pitch_scale = pitch * (1.0 + randf_range(-cfg[2], cfg[2]) * 0.5)
	p.play()


func _set_music(on: bool) -> void:
	_music_wanted = on
	if not on:
		_music.stop()
		return
	if _music.playing:
		return
	if _music_stream != null:
		_music.stream = _music_stream
		_music.play()
		return
	# Première fois : la boucle est calculée dans un fil d'exécution à part (pas d'à-coup à l'écran).
	if _music_task < 0:
		_music_task = WorkerThreadPool.add_task(_build_music)


var _music_wanted := false


func _build_music() -> void:
	var s := _stream("music")
	_on_music_ready.call_deferred(s)


func _on_music_ready(s: AudioStreamWAV) -> void:
	WorkerThreadPool.wait_for_task_completion(_music_task)
	_music_stream = s
	if _music_wanted:
		_set_music(true)


# --- Synthèse -------------------------------------------------------------------

## Appelée aussi depuis le fil de la musique : « music » n'est jamais rangé dans _streams.
static func _stream(sound: String) -> AudioStreamWAV:
	if sound != "music" and _streams.has(sound):
		return _streams[sound]
	var path := "user://son_%s_v%d.wav" % [sound, VERSION]
	var s: AudioStreamWAV = null
	if FileAccess.file_exists(path):
		s = AudioStreamWAV.load_from_file(path)
	if s == null:
		var samples := _music_samples() if sound == "music" else _synth(sound)
		s = _make(samples, sound == "music")
		s.save_to_wav(path)
	if sound == "music":
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = s.data.size() / 2
		return s
	_streams[sound] = s
	return s


static func _make(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	if looped:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = samples.size()
	return s


## Bruit blanc déterministe (même son à chaque génération).
static var _seed := 1


static func _noise() -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_seed) / float(0x3fffffff) - 1.0


static func _synth(sound: String) -> PackedFloat32Array:
	_seed = sound.hash() & 0xffff
	var dur: float = {"shot": 0.07, "hit": 0.06, "kill": 0.14, "gem": 0.07, "levelup": 0.5, "hurt": 0.22,
		"explosion": 0.55, "boss": 0.9, "pickup": 0.32, "laser": 0.18, "swing": 0.13, "zap": 0.14,
		"click": 0.04, "crit": 0.09}.get(sound, 0.1)
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / dur # 0 -> 1
		var v := 0.0
		match sound:
			"shot":
				var f := lerpf(900.0, 250.0, k)
				phase += f / RATE
				v = (1.0 if fmod(phase, 1.0) < 0.5 else -1.0) * 0.35 + _noise() * 0.4 * (1.0 - k)
				v *= pow(1.0 - k, 2.0)
			"hit":
				phase += lerpf(220.0, 90.0, k) / RATE
				v = sin(phase * TAU) * 0.8 + _noise() * 0.3 * (1.0 - k)
				v *= pow(1.0 - k, 1.5)
			"kill":
				lp = lerpf(lp, _noise(), 0.25)
				phase += lerpf(160.0, 60.0, k) / RATE
				v = lp * 1.6 * (1.0 - k) + sin(phase * TAU) * 0.6 * pow(1.0 - k, 2.0)
			"gem":
				phase += 1320.0 / RATE
				v = sin(phase * TAU) * pow(1.0 - k, 1.2) * 0.7
			"levelup":
				var notes := [523.25, 659.25, 783.99, 1046.5]
				var idx := mini(int(k * 4.0), 3)
				phase += notes[idx] / RATE
				var local := fmod(k * 4.0, 1.0)
				v = (sin(phase * TAU) * 0.6 + (1.0 if fmod(phase, 1.0) < 0.5 else -1.0) * 0.12) * (1.0 - local * 0.6) * (1.0 - k * 0.5)
			"hurt":
				phase += lerpf(180.0, 70.0, k) / RATE
				v = (fmod(phase, 1.0) * 2.0 - 1.0) * 0.6 + _noise() * 0.35
				v *= pow(1.0 - k, 1.3)
			"explosion":
				lp = lerpf(lp, _noise(), lerpf(0.5, 0.05, k))
				phase += lerpf(90.0, 35.0, k) / RATE
				v = (lp * 2.2 + sin(phase * TAU) * 0.7) * pow(1.0 - k, 1.6)
			"boss":
				phase += (70.0 + sin(t * 30.0) * 12.0) / RATE
				lp = lerpf(lp, _noise(), 0.1)
				v = ((fmod(phase, 1.0) * 2.0 - 1.0) * 0.55 + lp * 0.9) * minf(k * 8.0, 1.0) * pow(1.0 - k, 0.8)
			"pickup":
				var notes2 := [392.0, 587.33, 880.0]
				var idx2 := mini(int(k * 3.0), 2)
				phase += notes2[idx2] / RATE
				v = sin(phase * TAU) * 0.7 * (1.0 - k * 0.7)
			"laser":
				phase += lerpf(1800.0, 300.0, pow(k, 0.5)) / RATE
				v = sin(phase * TAU) * 0.5 * (1.0 - k)
			"swing":
				lp = lerpf(lp, _noise(), lerpf(0.05, 0.4, sin(k * PI)))
				v = lp * 1.4 * sin(k * PI)
			"zap":
				v = (_noise() * 0.6 + (1.0 if fmod(t * 1400.0, 1.0) < 0.5 else -1.0) * 0.25) * (1.0 - k) * (0.6 + 0.4 * sin(t * 300.0))
			"click":
				phase += 1500.0 / RATE
				v = sin(phase * TAU) * (1.0 - k) * 0.6
			"crit":
				phase += lerpf(1400.0, 2200.0, k) / RATE
				v = ((1.0 if fmod(phase, 1.0) < 0.5 else -1.0) * 0.3 + _noise() * 0.2) * pow(1.0 - k, 1.5)
		# Fondu d'entrée de 2 ms : pas de « clic ».
		out[i] = v * minf(float(i) / 40.0, 1.0)
	return out


## Boucle de musique sombre (8 s, 120 BPM) : basse, nappe, grosse caisse, charleston.
static func _music_samples() -> PackedFloat32Array:
	_seed = 4242
	var bpm := 120.0
	var beat := 60.0 / bpm
	var bars := 4
	var n := int(beat * 4.0 * bars * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	# La mineur : A, F, C, G (basses), une note par mesure
	var roots := [55.0, 43.65, 65.41, 49.0]
	var arp := [1.0, 1.5, 2.0, 2.4, 2.0, 1.5, 3.0, 2.0]
	var ph_b := 0.0
	var ph_p := 0.0
	var ph_a := 0.0
	var lp_b := 0.0
	var lp_h := 0.0
	for i in n:
		var t := float(i) / RATE
		var bar := int(t / (beat * 4.0)) % bars
		var root: float = roots[bar]
		var in_beat := fmod(t, beat) / beat
		var eighth := int(t / (beat / 2.0))
		var in_eighth := fmod(t, beat / 2.0) / (beat / 2.0)
		# Basse en croches, filtrée
		ph_b += root * 2.0 / RATE
		var saw := fmod(ph_b, 1.0) * 2.0 - 1.0
		lp_b = lerpf(lp_b, saw, 0.06)
		var bass := lp_b * 0.55 * (1.0 - in_eighth * 0.5)
		# Nappe (quinte), très douce
		ph_p += root * 4.0 / RATE
		var pad := (sin(ph_p * TAU) + sin(ph_p * TAU * 1.5) * 0.6) * 0.07
		# Arpège discret en croches
		ph_a += root * 8.0 * arp[eighth % arp.size()] / RATE
		var lead := sin(ph_a * TAU) * 0.08 * pow(1.0 - in_eighth, 3.0)
		# Grosse caisse sur chaque temps
		var kt := in_beat * beat
		var kick := sin(TAU * (50.0 * kt + 400.0 * (1.0 - exp(-kt * 30.0)) / 30.0)) * exp(-kt * 9.0) * 0.7
		# Charleston sur les contretemps
		lp_h = lerpf(lp_h, _noise(), 0.9)
		var hat := (_noise() - lp_h) * 0.12 * pow(1.0 - in_eighth, 8.0) * (1.0 if eighth % 2 == 1 else 0.4)
		out[i] = (bass + pad + lead + kick + hat) * 0.8
	return out
