extends Node

const CROSSFADE := 0.54
const MUSIC_LEVEL := 0.19952623 # -14 dB, combined linear gain for both decks.
const PHRASES := ["mid_clear", "stage_clear", "continue_run", "perfect_stage"]

var bank := {}
var channels: Array[AudioStreamPlayer] = []
var active := true:
	set(value):
		active = value
		if not value:
			for ch in channels:
				ch.stop()
			_impact.stop()
			_plucked.stop()
var at := 0
var music_player := AudioStreamPlayer.new()
var music_enabled := true
var wanted_track := ""
var loaded_track := ""
var music_hold := false

var _reserve := AudioStreamPlayer.new()
var _reserve_track := ""
var _gain := 0.0
var _reserve_gain := 0.0
var _impact := AudioStreamPlayer.new()
var _plucked := AudioStreamPlayer.new()
var _next_fold := 0
var _next_phase := 0

func _ready() -> void:
	set_process(false)
	for deck in [music_player, _reserve]:
		deck.volume_db = -90.0
		add_child(deck)
	add_child(_impact)
	add_child(_plucked)
	_plucked.volume_db = -13.0
	for k in range(4):
		var p := AudioStreamPlayer.new()
		p.volume_db = -12
		add_child(p)
		channels.append(p)
	var recipes := {"skim":[1450.0],"burst":[622.25,932.33,1244.51,1864.66],"focus":[880.0,660.0],"clock_turn":[1046.5,698.46],"tap":[430.0,580.0],"pick":[720.0,1090.0],"graze_ready":[587.33,880.0],"hurt":[230.0,116.0],"phase":[390.0,540.0,760.0],"pulse":[155.0,330.0,550.0],"win":[392.0,494.0,589.0,783.0],"lose":[370.0,294.0,220.0]}
	for id in recipes:
		var seq: Array = recipes[id]
		var sr := 16000
		var step := int(sr*(0.048 if id in ["skim","tap","pick","graze_ready","focus"] else 0.09))
		var data := PackedByteArray()
		data.resize(2*seq.size()*step)
		for i in range(step*seq.size()):
			var s := float(i % step)/step
			var env := minf(1.0,s*11.0)*(1.0-s)*(1.0-s)
			var ph := TAU*float(seq[floori(float(i)/step)])*(i%step)/sr
			data.encode_s16(i*2,int((5200.0 if id=="skim" else 18000.0)*env*(sin(ph)+0.12*sin(2*ph))))
		var stream:=AudioStreamWAV.new()
		stream.format=AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate=sr
		stream.data=data
		bank[id]=stream

	# Dry paper crackle and pentatonic cadences. These are one-shot clips,
	# not a continuous layer; synthesis happens only once at startup.
	bank["fold"] = _pluck([659.25], 0, 76, true)
	bank["elite"] = _pluck([293.66, 587.33], 57, 194)
	bank["mid_clear"] = _pluck([392.0, 440.0, 587.33], 76, 295)
	bank["stage_clear"] = _pluck([293.66, 392.0, 440.0, 587.33], 89, 354)
	bank["continue_run"] = _pluck([293.66, 440.0], 98, 310)
	bank["perfect_stage"] = _pluck([392.0, 440.0, 493.88, 587.33, 783.99], 82, 440)

func _pluck(notes:Array, step_ms:int, decay_ms:int, dry:bool=false) -> AudioStreamWAV:
	const RATE := 16000
	var length := (step_ms * (notes.size() - 1) + decay_ms) * 16
	var data := PackedByteArray()
	data.resize(2 * length)
	for j in notes.size():
		var offset := j * step_ms * 16
		for k in decay_ms * 16:
			var t := float(k) / RATE
			var env := minf(t * 310.0, 1.0) * exp(-5200.0 * t / decay_ms)
			var phase := TAU * float(notes[j]) * t
			var voice:float
			if dry:
				var rustle := sin(t * 18670.0 + 5.2 * sin(t * 8099.0))
				voice = 0.67 * rustle + 0.33 * sin(phase * 0.68)
			else:
				# The short, slightly sharp upper partials decay before the string.
				var attack := 0.22 * sin(phase * 2.006) + 0.13 * sin(phase * 3.031)
				voice = 0.65 * sin(phase) + exp(-21.0 * t) * attack
			var pos := (offset + k) * 2
			var sample := data.decode_s16(pos) + roundi(16400.0 * env * voice)
			data.encode_s16(pos, clampi(sample, -30000, 30000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream

func play(id:String) -> void:
	if not active or not bank.has(id) or channels.is_empty():return
	var now := Time.get_ticks_msec()
	var ch:AudioStreamPlayer
	if id == "fold" or id == "elite":
		if id == "fold" and now < _next_fold:return
		_next_fold = now + (94 if id == "fold" else 265)
		ch = _impact
		ch.volume_db = -19.0 if id == "fold" else -14.0
	elif id in PHRASES:
		_next_phase = now + 120
		ch = _plucked
	else:
		if id == "phase" and now < _next_phase:return
		ch = channels[at % channels.size()]
		at += 1
	ch.stream = bank[id]
	ch.play()

func score(chapter:int, finale:bool, suspended:bool) -> void:
	wanted_track = "" if chapter <= 0 else "res://music/ch%d_%s.wav" % [clampi(chapter,1,4),"boss" if finale else "flight"]
	music_hold = suspended
	_sync_music()

func set_music_enabled(value:bool) -> void:
	music_enabled = value
	_sync_music()

# The quiet deck stays paused at the outgoing loop point. Swapping decks
# also reverses a crossfade in progress without replaying the first bar.
func _swap_decks() -> void:
	var deck := music_player
	music_player = _reserve
	_reserve = deck
	var name_before := loaded_track
	loaded_track = _reserve_track
	_reserve_track = name_before
	var gain_before := _gain
	_gain = _reserve_gain
	_reserve_gain = gain_before

func _sync_music() -> void:
	if wanted_track.is_empty():
		_stop_music()
		return
	if not music_enabled:
		set_process(false)
		music_player.stream_paused = true
		_reserve.stream_paused = true
		return
	if wanted_track != loaded_track:
		if _reserve_track == wanted_track:
			_swap_decks()
		else:
			var stream := load(wanted_track) as AudioStreamWAV
			if stream == null:
				_stop_music()
				return
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
			# A new chapter replaces the quieter deck, not the audible one.
			if _gain >= _reserve_gain:
				_swap_decks()
			music_player.stop()
			music_player.stream = stream
			music_player.volume_db = -90.0
			loaded_track = wanted_track
			_gain = 0.0
			music_player.play()
	music_player.stream_paused = music_hold
	_reserve.stream_paused = music_hold or _reserve_gain <= 0.0
	set_process(not music_hold and (_gain < 1.0 or _reserve_gain > 0.0))

func _process(delta:float) -> void:
	var step := delta / CROSSFADE
	_gain = minf(1.0, _gain + step)
	_reserve_gain = maxf(0.0, _reserve_gain - step)
	music_player.volume_linear = _gain * MUSIC_LEVEL
	_reserve.volume_linear = _reserve_gain * MUSIC_LEVEL
	if _reserve_gain <= 0.0:
		_reserve.stream_paused = true
		if _gain >= 1.0:set_process(false)

func _stop_music() -> void:
	set_process(false)
	_gain = 0.0
	_reserve_gain = 0.0
	loaded_track = ""
	_reserve_track = ""
	for deck in [music_player, _reserve]:
		deck.stop()
		deck.stream = null

func _exit_tree() -> void:
	_stop_music()
	for player in channels + [_impact, _plucked]:
		player.stop()
		player.stream = null
