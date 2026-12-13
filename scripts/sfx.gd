extends Node
## Tiny sound effects made from code, so the game needs no audio files.

var sounds := {}
var players: Array[AudioStreamPlayer] = []
var next := 0
var engine: AudioStreamWAV  # a short looping hum; racers change its pitch with their speed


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
		"boost": _voice([[0.0, 260.0], [1.0, 1300.0]], 0.45, 0.25, 0.0, 0.15),
		"boing": _voice([[0.0, 520.0], [0.25, 180.0], [1.0, 760.0]], 0.4, 0.3, 0.0, 0.0),
		# every driver has its own horn: cat meow, frog ribbit, dino roar, alien bloop, dog woof
		"horn0": _voice([[0.0, 620.0], [0.3, 1050.0], [1.0, 560.0]], 0.5, 0.3, 0.0, 0.0),
		"horn1": _voice([[0.0, 190.0], [0.45, 260.0], [0.5, 180.0], [1.0, 270.0]], 0.5, 0.35, 34.0, 0.1),
		"horn2": _voice([[0.0, 150.0], [0.3, 110.0], [1.0, 70.0]], 0.8, 0.45, 22.0, 0.45),
		"horn3": _voice([[0.0, 300.0], [0.5, 1500.0], [0.75, 700.0], [1.0, 1700.0]], 0.5, 0.25, 16.0, 0.0),
		"horn4": _voice([[0.0, 420.0], [0.4, 250.0], [0.45, 440.0], [1.0, 240.0]], 0.42, 0.4, 0.0, 0.3, 2),
		"thump": _voice([[0.0, 150.0], [1.0, 55.0]], 0.22, 0.6, 0.0, 0.35),
		"skid": _voice([[0.0, 1500.0], [0.5, 1250.0], [1.0, 1400.0]], 0.38, 0.22, 60.0, 0.45),
		"vroom": _voice([[0.0, 90.0], [0.35, 330.0], [0.5, 150.0], [0.85, 420.0], [1.0, 200.0]], 1.0, 0.45, 38.0, 0.12),
		"honk": _voice([[0.0, 440.0], [1.0, 440.0]], 0.4, 0.3, 0.0, 0.0, 2),
	}
	engine = _engine_loop()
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


## A sliding tone for horns and effects. `points` are [time 0..1, frequency] pairs, `trem` is a
## wobble in Hz (0 for none), `noise` mixes in some hiss, `bursts` chops it into that many beeps.
func _voice(points: Array, dur: float, vol: float, trem: float, noise: float, bursts := 1) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var hiss := 0.0
	for i in n:
		var u := float(i) / n
		var f: float = points[points.size() - 1][1]
		for k in range(1, points.size()):
			if u <= points[k][0]:
				f = lerpf(points[k - 1][1], points[k][1], (u - points[k - 1][0]) / maxf(0.001, points[k][0] - points[k - 1][0]))
				break
		phase += TAU * f / rate
		var b := fposmod(u * bursts, 1.0)
		var env := minf(1.0, (1.0 - b) * 5.0) * minf(1.0, b * 30.0)
		if trem > 0.0:
			env *= 0.55 + 0.45 * sin(TAU * trem * i / rate)
		hiss = lerpf(hiss, randf_range(-1.0, 1.0), 0.3)
		var wave := sin(phase) * 0.7 + sin(phase * 2.0) * 0.2 + sin(phase * 3.0) * 0.1
		data.encode_s16(i * 2, int(lerpf(wave, hiss, noise) * env * vol * 32767.0))
	return _wav(data, rate)


func _engine_loop() -> AudioStreamWAV:
	var rate := 22050
	var n := 2205  # a tenth of a second: exactly 11 turns of a 110 Hz growl and 3 putt-putts
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var ph := TAU * 110.0 * i / rate
		var v := 0.0
		for k in range(1, 8):
			v += sin(ph * k + k * 0.7) / k  # a buzzy, saw-like tone that small speakers can play
		var putt := 0.7 + 0.3 * sin(TAU * 30.0 * i / rate)
		data.encode_s16(i * 2, int(v * putt * 0.22 * 32767.0))
	var w := _wav(data, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w
