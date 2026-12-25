extends Node

var engine := player(wave(1.0, func(t): return (sin(TAU * 48.0 * t) * 0.3 + sin(TAU * 96.0 * t) * 0.07) * (1.0 + 0.12 * sin(TAU * 12.0 * t)), true), -26)
var rain := player(wave(1.0, func(_t): return soft(0.15, 0.5), true), -22)
var step := player(wave(0.12, func(t): return soft(0.12, 1.2) * minf(t * 200.0, 1.0) * exp(-t * 40.0), false), -16)
var win := player(wave(0.5, func(t): return sin(TAU * (660.0 if t < 0.2 else 990.0) * t) * 0.3 * exp(-fmod(t, 0.2) * 6.0), false), -10)
var low := 0.0

func soft(k: float, amp: float) -> float:
	low = lerpf(low, randf_range(-1.0, 1.0), k)
	return low * amp

func wave(seconds: float, f: Callable, loop: bool) -> AudioStreamWAV:
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	var n = int(seconds * w.mix_rate)
	var data = PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(f.call(float(i) / w.mix_rate) * 32000))
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w

func player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p = AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	return p

var siren := player(wave(2.0, func(t): return sin(TAU * (700.0 + 180.0 * sin(TAU * 0.5 * t)) * t) * 0.25, true), -24)
var tick := player(wave(0.04, func(t): return sin(TAU * 700.0 * t) * 0.3 * exp(-t * 80.0), false), -22)
var music := player(null, -12)
var music_cache := {}
var music_current := -1
var music_want := -1
var music_paused := true
var music_volume := 0.7
var music_thread: Thread

const BUILTIN := ["مقام حجاز", "هدوء الليل", "إيقاع بغدادي", "طرب أصيل"]
const USER_NAMES := {"hosat": "مهند منقذ - هوسات عراقية", "khamriya": "ياسر عبد الوهاب - خمرية"}

func _ready() -> void:
	set_music_volume(float(Settings.get_value("music_vol", 0.7)))

func set_music_volume(v: float) -> void:
	music_volume = v
	music.volume_db = linear_to_db(maxf(v, 0.001)) - 4.0
	Settings.set_value("music_vol", v)

func user_tracks() -> Array:
	var out := []
	for f in DirAccess.get_files_at("res://assets/music"):
		var n: String = f.trim_suffix(".import").trim_suffix(".remap")
		if n.get_extension().to_lower() in ["mp3", "ogg", "wav"] and not out.has(n):
			out.append(n)
	return out

func track_names() -> Array:
	var names := []
	for u in user_tracks():
		var b: String = u.get_basename()
		names.append(USER_NAMES.get(b, b.replace("_", " ")))
	names.append_array(BUILTIN)
	return names

func play_track(i: int) -> void:
	music.stop()
	music_current = i
	music_want = i
	if i < 0:
		return
	var users := user_tracks()
	var s = music_cache.get(i)
	if s == null:
		if i < users.size():
			s = load("res://assets/music/" + users[i])
			if s == null:
				return
			if "loop" in s:
				s.loop = true
			music_cache[i] = s
		else:
			if music_thread == null or not music_thread.is_alive():
				if music_thread:
					music_thread.wait_to_finish()
				music_thread = Thread.new()
				music_thread.start(build_track.bind(i, i - users.size()))
			return
	music.stream = s
	music.play()
	music.stream_paused = music_paused

func stop_music() -> void:
	music.stop()
	music_current = -1
	music_want = -1

func set_music_paused(p: bool) -> void:
	music_paused = p
	music.stream_paused = p

func pluck_notes(mix: PackedFloat32Array, rate: int, seed_: int, scale: Array, base: float, durs: Array, vol: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var step := 4
	var t := 0.0
	while t < 13.0:
		step = clampi(step + rng.randi_range(-2, 2), 0, scale.size() - 1)
		var f: float = base * pow(2.0, scale[step] / 12.0)
		var dur: float = durs[rng.randi() % durs.size()]
		var period := maxi(2, int(rate / f))
		var buf := PackedFloat32Array()
		buf.resize(period)
		for k in period:
			buf[k] = rng.randf_range(-1, 1)
		var start := int(t * rate)
		for k in int(1.4 * rate):
			if start + k >= mix.size():
				break
			var j := k % period
			var v := buf[j]
			buf[j] = 0.5 * (v + buf[(j + 1) % period]) * 0.997
			mix[start + k] += v * vol
		t += dur

func drums(mix: PackedFloat32Array, rate: int, bpm: float) -> void:
	var eighth := 60.0 / bpm / 2.0
	var pattern := "D.T.DDT."
	var n := 0
	var t := 0.0
	while t < 13.5:
		var c := pattern[n % pattern.length()]
		var start := int(t * rate)
		if c == "D":
			for k in int(0.14 * rate):
				if start + k < mix.size():
					mix[start + k] += sin(TAU * 80.0 * k / rate) * exp(-k * 28.0 / rate) * 0.5
		elif c == "T":
			for k in int(0.08 * rate):
				if start + k < mix.size():
					mix[start + k] += randf_range(-1, 1) * exp(-k * 70.0 / rate) * 0.22
		t += eighth
		n += 1

func build_track(slot: int, i: int) -> void:
	var rate := 16000
	var n := rate * 14
	var mix := PackedFloat32Array()
	mix.resize(n)
	var hijaz := [0, 1, 4, 5, 7, 8, 10, 12]
	if i == 0:
		pluck_notes(mix, rate, 77, hijaz, 146.8, [0.25, 0.5, 0.5, 0.75], 0.35)
	elif i == 1:
		var chords := [[0, 7, 12], [-2, 5, 10], [-4, 3, 8], [-2, 5, 10]]
		for c in 4:
			for k in rate * 3 + rate / 2:
				var idx := c * rate * 3 + k
				if idx >= n:
					break
				var tt := float(k) / rate
				var env := minf(tt * 2.0, 1.0) * clampf((3.4 - tt) * 2.0, 0.0, 1.0)
				var sum := 0.0
				for semi in chords[c]:
					sum += sin(TAU * 130.8 * pow(2.0, semi / 12.0) * tt)
				mix[idx] += sum * 0.08 * env * (1.0 + 0.15 * sin(TAU * 4.0 * tt))
	elif i == 2:
		pluck_notes(mix, rate, 5, hijaz, 130.8, [0.3125, 0.3125, 0.625], 0.3)
		drums(mix, rate, 96.0)
	else:
		pluck_notes(mix, rate, 31, [0, 2, 3, 5, 7, 8, 11, 12], 164.8, [0.5, 0.75, 1.0, 0.5], 0.35)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	var data := PackedByteArray()
	data.resize(n * 2)
	for k in n:
		data.encode_s16(k * 2, int(clampf(mix[k], -1.0, 1.0) * 30000))
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	call_deferred("track_ready", slot, w)

func track_ready(slot: int, w: AudioStreamWAV) -> void:
	music_cache[slot] = w
	if music_want == slot:
		play_track(slot)
	elif music_want >= 0 and not music_cache.has(music_want):
		play_track(music_want)
