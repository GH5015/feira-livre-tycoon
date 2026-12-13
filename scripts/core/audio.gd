extends Node
## Áudio procedural (sem arquivos externos): efeitos sonoros sintetizados e ambiente de feira.
## Também guarda as preferências do jogador (volumes, tela cheia) em user://settings.cfg.
## Autoload "Sfx". Ouve o EventBus; o domínio não sabe que o áudio existe.

const RATE := 22050
const SETTINGS_PATH := "user://settings.cfg"
const BUS_SFX := "SFX"
const BUS_AMB := "Ambiente"

## UX-01/UX-04: ui_scale (interface), haggle_time (segundos para responder; 0 = sem limite),
## lessons (dicas da Cida), pause_unfocused (pausa ao sair da janela), vsync.
var prefs := {"master": 0.8, "sfx": 0.8, "ambient": 0.5, "fullscreen": false,
	"ui_scale": 1.0, "haggle_time": 9.0, "lessons": true, "pause_unfocused": true, "vsync": true, "playtest_log": false}
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _last_played: Dictionary = {}
var _ambient: AudioStreamPlayer
var _ambient_target := 0.0
var _silent := false  # modo headless (testes): não reproduz nada


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_silent = DisplayServer.get_name() == "headless"
	_ensure_bus(BUS_SFX)
	_ensure_bus(BUS_AMB)
	_build_sounds()
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = BUS_SFX
		add_child(p)
		_players.append(p)
	_ambient = AudioStreamPlayer.new()
	_ambient.bus = BUS_AMB
	_ambient.stream = _crowd_loop()
	_ambient.volume_db = -60.0
	add_child(_ambient)
	load_prefs()
	EventBus.game_event.connect(_on_game_event)
	EventBus.notification.connect(_on_notification)
	EventBus.haggle_requested.connect(func(_r: Dictionary) -> void: play("haggle"))


func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null
	_ambient.stop()
	_ambient.stream = null
	_streams.clear()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


# ---------------------------------------------------------------- preferências

func load_prefs() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k in prefs:
			prefs[k] = cfg.get_value("prefs", k, prefs[k])
	prefs["ui_scale"] = clampf(float(prefs["ui_scale"]), 0.8, 1.5)
	prefs["haggle_time"] = clampf(float(prefs["haggle_time"]), 0.0, 60.0)
	apply_prefs()


func save_prefs() -> void:
	var cfg := ConfigFile.new()
	for k in prefs:
		cfg.set_value("prefs", k, prefs[k])
	cfg.save(SETTINGS_PATH)


func set_pref(key: String, value: Variant) -> void:
	prefs[key] = value
	apply_prefs()
	save_prefs()


func apply_prefs() -> void:
	_set_bus_volume("Master", float(prefs["master"]))
	_set_bus_volume(BUS_SFX, float(prefs["sfx"]))
	_set_bus_volume(BUS_AMB, float(prefs["ambient"]))
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(prefs["vsync"]) else DisplayServer.VSYNC_DISABLED)
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(prefs["fullscreen"]) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))


# ---------------------------------------------------------------- reprodução

func play(id: String, pitch_jitter: float = 0.0) -> void:
	if _silent or not _streams.has(id):
		return
	var t := Time.get_ticks_msec()
	if t - int(_last_played.get(id, -1000)) < 70:
		return
	_last_played[id] = t
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[id]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


## Intensidade do burburinho da feira (0 = silêncio, 1 = feira lotada).
func set_crowd(level: float) -> void:
	_ambient_target = clampf(level, 0.0, 1.0)


func _process(delta: float) -> void:
	if _silent:
		return
	var target_db := -60.0 if _ambient_target <= 0.01 else lerpf(-26.0, -8.0, _ambient_target)
	_ambient.volume_db = move_toward(_ambient.volume_db, target_db, delta * 12.0)
	if _ambient.volume_db > -59.0 and not _ambient.playing:
		_ambient.play()
	elif _ambient.volume_db <= -59.5 and _ambient.playing:
		_ambient.stop()


func _on_game_event(type: String, data: Dictionary) -> void:
	var g := get_node_or_null("/root/Game")
	if g == null or g.campaign == null:
		return
	var mine: bool = str(data.get("business_id", "")) == g.campaign.player_business_id
	match type:
		"SALE_COMPLETED":
			if mine:
				play("coin", 0.06)
		"PURCHASE_COMPLETED":
			if mine:
				play("buy")
		"QUEST_UPDATED":
			play("ok")
		"DAY_STARTED":
			play("day")
		"FEIRA_OPENED":
			play("bell")
		"PRODUCT_EXPIRED":
			if mine:
				play("warn")
		"STORY":
			if str(data.get("id", "")) in ["victory", "epilogue"]:
				play("victory")
		"GAME_OVER":
			play("defeat")


func _on_notification(_text: String, kind: String) -> void:
	match kind:
		"error":
			play("error")
		"warn":
			play("warn")


# ---------------------------------------------------------------- síntese

func _build_sounds() -> void:
	_streams["click"] = _tones([[1400.0, 0.025]], "sine", 0.35)
	_streams["coin"] = _tones([[1568.0, 0.05], [2093.0, 0.16]], "square", 0.22)
	_streams["buy"] = _tones([[180.0, 0.07], [523.0, 0.10]], "triangle", 0.5)
	_streams["ok"] = _tones([[523.0, 0.08], [659.0, 0.08], [784.0, 0.18]], "triangle", 0.5)
	_streams["warn"] = _tones([[660.0, 0.1], [440.0, 0.18]], "triangle", 0.45)
	_streams["error"] = _tones([[170.0, 0.22]], "square", 0.25)
	_streams["haggle"] = _tones([[988.0, 0.06], [0.0, 0.04], [988.0, 0.08]], "sine", 0.4)
	_streams["day"] = _tones([[784.0, 0.12], [988.0, 0.12], [1175.0, 0.3]], "sine", 0.45)
	_streams["bell"] = _tones([[1046.0, 0.5]], "bell", 0.5)
	_streams["pregao"] = _horn()
	_streams["victory"] = _tones([[523.0, 0.14], [659.0, 0.14], [784.0, 0.14], [1046.0, 0.2], [784.0, 0.1], [1046.0, 0.5]], "triangle", 0.5)
	_streams["defeat"] = _tones([[392.0, 0.25], [370.0, 0.25], [349.0, 0.25], [262.0, 0.6]], "triangle", 0.5)


func _osc(kind: String, phase: float) -> float:
	var x := fposmod(phase, 1.0)
	match kind:
		"square":
			return 1.0 if x < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(x - 0.5) - 1.0
		"bell":
			return sin(TAU * x) * 0.7 + sin(TAU * x * 2.76) * 0.3
	return sin(TAU * x)


## Sequência de notas [freq, duração]; freq 0 = pausa. Envelope curto de ataque/decaimento.
func _tones(notes: Array, kind: String, gain: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	for n in notes:
		var f: float = n[0]
		var count := int(float(n[1]) * RATE)
		var phase := 0.0
		for i in range(count):
			var t := float(i) / float(count)
			var env := minf(1.0, float(i) / (RATE * 0.004)) * pow(1.0 - t, 1.6 if kind != "bell" else 2.5)
			phase += f / RATE
			samples.append(_osc(kind, phase) * env * gain if f > 0.0 else 0.0)
	return _to_wav(samples, false)


func _horn() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var count := int(0.55 * RATE)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var f := 330.0 + sin(TAU * 6.0 * float(i) / RATE) * 9.0 + (40.0 if t > 0.45 else 0.0)
		phase += f / RATE
		var x := fposmod(phase, 1.0)
		var saw := 2.0 * x - 1.0
		var env := minf(1.0, t * 20.0) * minf(1.0, (1.0 - t) * 8.0)
		samples.append(saw * env * 0.22)
	return _to_wav(samples, false)


## Burburinho de feira: ruído marrom modulado como vozes, em laço sem emenda.
func _crowd_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var length := RATE * 4
	var fade := RATE / 4
	var raw := PackedFloat32Array()
	raw.resize(length + fade)
	var brown := 0.0
	var lp := 0.0
	for i in range(length + fade):
		brown = brown * 0.985 + rng.randf_range(-1.0, 1.0) * 0.12
		lp += (brown - lp) * 0.25
		var s := float(i) / RATE
		var voices := 0.55 + 0.25 * sin(TAU * 2.3 * s) * sin(TAU * 0.7 * s + 1.0) + 0.2 * sin(TAU * 5.1 * s + 2.0)
		raw[i] = lp * voices * 0.9
	var out := PackedFloat32Array()
	out.resize(length)
	for i in range(length):
		out[i] = raw[i]
	for i in range(fade):
		var a := float(i) / float(fade)
		out[i] = raw[length + i] * (1.0 - a) + raw[i] * a
	return _to_wav(out, true)


func _to_wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w
