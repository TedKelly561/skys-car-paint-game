extends Node
## Tiny sound effects made from code, so the game needs no audio files.

var sounds := {}
var players: Array[AudioStreamPlayer] = []
var next := 0


func _ready() -> void:
	sounds = {
		"star": _tone([988.0, 1319.0], 0.18, 0.35),
		"tap": _tone([520.0], 0.06, 0.3),
		"buy": _tone([523.0, 659.0, 784.0, 1047.0], 0.4, 0.35),
		"no": _tone([220.0, 180.0], 0.2, 0.3),
		"jump": _tone([300.0, 380.0, 480.0, 620.0], 0.22, 0.25),
		"flip": _tone([784.0, 988.0, 1175.0, 1568.0], 0.3, 0.3),
		"finish": _tone([523.0, 659.0, 784.0, 659.0, 784.0, 1047.0, 1047.0], 0.9, 0.35),
		"splat": _noise(0.25, 0.3),
		"wash": _noise(0.5, 0.15),
		"photo": _tone([1400.0, 900.0], 0.1, 0.3),
	}
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)


func play(sound: String) -> void:
	if not sounds.has(sound):
		return
	var p := players[next]
	next = (next + 1) % players.size()
	p.stream = sounds[sound]
	p.play()


func _wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


func _tone(freqs: Array, dur: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		var f: float = freqs[mini(int(u * freqs.size()), freqs.size() - 1)]
		phase += TAU * f / rate
		var env := minf(1.0, (1.0 - u) * 3.0) * minf(1.0, u * 40.0)
		data.encode_s16(i * 2, int(sin(phase) * env * vol * 32767.0))
	return _wav(data, rate)


func _noise(dur: float, vol: float) -> AudioStreamWAV:
	var rate := 11025
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var last := 0.0
	for i in n:
		var u := float(i) / n
		last = lerpf(last, randf_range(-1.0, 1.0), 0.35)
		data.encode_s16(i * 2, int(last * (1.0 - u) * vol * 32767.0))
	return _wav(data, rate)
