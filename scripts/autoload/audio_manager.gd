extends Node
## Procedural retro-3D synthesized music loops and crisp SFX via AudioStreamWAV.

var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var music_enabled: bool = true
var sfx_enabled: bool = true
var current_track: String = ""
var _music_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}

const MIX_RATE := 22050

# Note frequencies (Hz)
const NOTES := {
	"C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.00, "A4": 440.00, "B4": 493.88,
	"C5": 523.25, "D5": 587.33, "E5": 659.25, "F5": 698.46, "G5": 783.99, "A5": 880.00, "Bb4": 466.16,
	"C3": 130.81, "D3": 146.83, "E3": 164.81, "F3": 174.61, "G3": 196.00, "A3": 220.00, "Bb3": 233.08,
	"G#4": 415.30, "F#4": 369.99, "F#3": 185.00, "R": 0.0
}

const TRACKS := {
	"meadow": {"bpm": 124, "melody": ["C5","E5","G5","E5","A4","C5","E5","R","F4","A4","C5","A4","G4","B4","D5","R"], "bass": ["C3","G3","A3","E3","F3","C3","G3","D3"]},
	"hub": {"bpm": 108, "melody": ["D4","F4","A4","C5","B4","G4","D4","R","E4","G4","B4","A4","F4","D4","A3","R"], "bass": ["D3","A3","G3","D3","E3","A3","D3","A3"]},
	"cove": {"bpm": 132, "melody": ["G4","B4","D5","G5","E5","D5","B4","R","C5","E5","G5","E5","D5","A4","G4","R"], "bass": ["G3","D3","E3","B3","C3","G3","D3","G3"]},
	"marsh": {"bpm": 98, "melody": ["D4","F4","G#4","F4","E4","D4","A3","R","F4","A4","D5","C5","A4","G4","E4","R"], "bass": ["D3","A3","Bb3","F3","D3","G3","A3","D3"]},
	"snow": {"bpm": 116, "melody": ["E5","G5","B4","E5","F#4","A4","D5","R","G4","B4","E5","D5","C5","A4","B4","R"], "bass": ["E3","B3","D3","A3","C3","G3","D3","B3"]},
	"canopy": {"bpm": 128, "melody": ["A4","C5","E5","G5","F5","E5","D5","R","C5","E5","A5","G5","E5","D5","C5","R"], "bass": ["A3","E3","F3","C3","G3","D3","E3","A3"]},
	"quiz": {"bpm": 138, "melody": ["C4","G4","Bb4","G4","C5","Bb4","G4","E4","F4","C5","D5","C5","G4","F#4","G4","R"], "bass": ["C3","G3","C3","G3","F3","C3","G3","G3"]},
	"boss": {"bpm": 152, "melody": ["D4","D4","F4","G#4","A4","G#4","F4","E4","D4","A4","Bb4","A4","G#4","F4","E4","R"], "bass": ["D3","D3","A3","A3","Bb3","Bb3","A3","G3"]}
}


func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -14.0
	add_child(music_player)
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		sfx_players.append(p)
	_build_sfx_cache()


func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	if not music_enabled:
		music_player.stop()
	elif current_track != "":
		var t := current_track
		current_track = ""
		play_music(t)


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled


func play_music(track_id: String) -> void:
	if track_id == current_track and music_player.playing:
		return
	current_track = track_id
	if not music_enabled:
		return
	if not TRACKS.has(track_id):
		track_id = "meadow"
	if not _music_cache.has(track_id):
		_music_cache[track_id] = _synth_loop(TRACKS[track_id])
	music_player.stream = _music_cache[track_id]
	music_player.play()


func play_sfx(name: String, pitch_scale: float = 1.0) -> void:
	if not sfx_enabled or not _sfx_cache.has(name):
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = _sfx_cache[name]
			p.pitch_scale = pitch_scale
			p.play()
			return
	sfx_players[0].stream = _sfx_cache[name]
	sfx_players[0].pitch_scale = pitch_scale
	sfx_players[0].play()


func _build_sfx_cache() -> void:
	_sfx_cache["jump"] = _synth_sweep(260.0, 560.0, 0.14, "tri", 0.35)
	_sfx_cache["flutter"] = _synth_sweep(420.0, 720.0, 0.11, "sin", 0.28)
	_sfx_cache["slam"] = _synth_sweep(190.0, 55.0, 0.24, "sqr", 0.36)
	_sfx_cache["roll"] = _synth_sweep(220.0, 340.0, 0.16, "tri", 0.28)
	_sfx_cache["shoot"] = _synth_sweep(640.0, 260.0, 0.11, "sqr", 0.24)
	_sfx_cache["shield"] = _synth_sweep(340.0, 880.0, 0.22, "sin", 0.32)
	_sfx_cache["chime"] = _synth_bell(880.0, 0.26, 0.30)
	_sfx_cache["shard"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.50], 0.10, 0.36)
	_sfx_cache["glimp"] = _synth_arpeggio([659.25, 880.0, 1174.66], 0.08, 0.32)
	_sfx_cache["bonk"] = _synth_sweep(280.0, 110.0, 0.16, "saw", 0.32)
	_sfx_cache["hurt"] = _synth_sweep(240.0, 90.0, 0.25, "saw", 0.38)
	_sfx_cache["splash"] = _synth_noise(0.18, 0.22)
	_sfx_cache["portal"] = _synth_arpeggio([392.0, 523.25, 659.25, 783.99, 987.77], 0.07, 0.30)
	_sfx_cache["ui"] = _synth_bell(660.0, 0.09, 0.22)
	_sfx_cache["quiz_ok"] = _synth_arpeggio([587.33, 739.99, 880.0], 0.09, 0.34)
	_sfx_cache["quiz_bad"] = _synth_sweep(220.0, 130.0, 0.30, "saw", 0.34)
	_sfx_cache["boss_hit"] = _synth_arpeggio([440.0, 622.25, 311.13], 0.08, 0.38)
	_sfx_cache["victory"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.12, 0.40)


func _synth_loop(cfg: Dictionary) -> AudioStreamWAV:
	var bpm: float = float(cfg["bpm"])
	var step_sec: float = 60.0 / bpm / 2.0
	var melody: Array = cfg["melody"]
	var bass: Array = cfg["bass"]
	var total_samples := int(melody.size() * step_sec * MIX_RATE)
	var data := PackedByteArray()
	data.resize(total_samples * 2)

	for i in range(total_samples):
		var t := float(i) / MIX_RATE
		var step := int(t / step_sec) % melody.size()
		var local_t := fmod(t, step_sec)
		var env := exp(-local_t * 6.0) * minf(1.0, local_t * 90.0)
		var m_note := String(melody[step])
		var m_freq := float(NOTES.get(m_note, 0.0))
		var b_note := String(bass[int(step / 2) % bass.size()])
		var b_freq := float(NOTES.get(b_note, 0.0))

		var sample := 0.0
		if m_freq > 0.0:
			var p := fmod(t * m_freq, 1.0)
			var tri := 4.0 * absf(p - 0.5) - 1.0
			sample += tri * 0.24 * env
			sample += sin(TAU * t * m_freq * 2.0) * 0.06 * env
		if b_freq > 0.0:
			var bp := fmod(t * b_freq, 1.0)
			var bwave := sin(TAU * bp) * 0.18 + (0.05 if bp < 0.5 else -0.05)
			sample += bwave * (0.65 + 0.35 * exp(-fmod(t, step_sec * 2.0) * 4.5))

		var iv := clampi(int(sample * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, iv)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	wav.data = data
	return wav


func _synth_sweep(f0: float, f1: float, dur: float, wave: String, amp: float) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in range(n):
		var u := float(i) / float(maxi(1, n - 1))
		var freq := lerpf(f0, f1, u)
		phase = fmod(phase + freq / MIX_RATE, 1.0)
		var s := 0.0
		match wave:
			"sqr": s = 1.0 if phase < 0.5 else -1.0
			"saw": s = 2.0 * phase - 1.0
			"tri": s = 4.0 * absf(phase - 0.5) - 1.0
			_: s = sin(TAU * phase)
		var env := (1.0 - u) * minf(1.0, u * 25.0)
		data.encode_s16(i * 2, clampi(int(s * amp * env * 32767.0), -32768, 32767))
	return _make_wav(data)


func _synth_bell(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t := float(i) / MIX_RATE
		var env := exp(-t * 10.0) * minf(1.0, t * 140.0)
		var s := sin(TAU * t * freq) * 0.72 + sin(TAU * t * freq * 2.0) * 0.28
		data.encode_s16(i * 2, clampi(int(s * amp * env * 32767.0), -32768, 32767))
	return _make_wav(data)


func _synth_arpeggio(freqs: Array, note_dur: float, amp: float) -> AudioStreamWAV:
	var per := int(note_dur * MIX_RATE)
	var n := per * freqs.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for idx in range(freqs.size()):
		var f := float(freqs[idx])
		for j in range(per):
			var t := float(j) / MIX_RATE
			var env := exp(-t * 8.0) * minf(1.0, t * 120.0)
			var s := sin(TAU * t * f) * 0.65 + sin(TAU * t * f * 2.0) * 0.25
			var sample_idx := (idx * per + j) * 2
			data.encode_s16(sample_idx, clampi(int(s * amp * env * 32767.0), -32768, 32767))
	return _make_wav(data)


func _synth_noise(dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(n):
		var u := float(i) / float(maxi(1, n - 1))
		var env := (1.0 - u) * minf(1.0, u * 18.0)
		var s := rng.randf_range(-1.0, 1.0)
		data.encode_s16(i * 2, clampi(int(s * amp * env * 32767.0), -32768, 32767))
	return _make_wav(data)


func _make_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = data
	return wav
