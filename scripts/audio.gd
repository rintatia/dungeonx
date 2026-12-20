extends Node
## Autoload Audio: background music with crossfades and a small pool of sound
## effect players. Volumes come from Game.settings (0..1).

const SFX_GAIN := {
	"coin": 0.5, "pickup": 0.55, "ui_click": 0.45, "mob_hurt": 0.55, "denied": 0.5, "level_up": 0.6,
	"swing": 0.8, "boss_roar": 1.0, "death": 0.9, "portal": 0.8,
}
const POOL := 10

var _music: Array[AudioStreamPlayer] = []
var _cur := 0
var _track := ""
var _pool: Array[AudioStreamPlayer] = []
var _cache := {}
var _last := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_music.append(p)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)


func _stream(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


## Plays a sound effect by name (audio/sfx/<name>.wav). pitch_jitter varies repeats.
func play(name: String, pitch_jitter := 0.06, gain := 1.0) -> void:
	var vol: float = Game.settings.get("sfx", 0.8)
	if vol <= 0.01:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(name, 0)) < 40:     # the same sound twice in one frame is just louder noise
		return
	_last[name] = now
	var s := _stream("res://audio/sfx/%s.wav" % name)
	if s == null:
		return
	var p: AudioStreamPlayer = null
	for q in _pool:
		if not q.playing:
			p = q
			break
	if p == null:
		p = _pool[0]
	p.stream = s
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = linear_to_db(maxf(0.0001, vol * float(SFX_GAIN.get(name, 0.75)) * gain))
	p.play()


## Switches the background music, crossfading over fade seconds.
func music(track: String, fade := 1.2) -> void:
	if track == _track:
		return
	_track = track
	var old := _music[_cur]
	_cur = 1 - _cur
	var nxt := _music[_cur]
	var s := _stream("res://audio/bgm/%s.ogg" % track)
	if s is AudioStreamOggVorbis:
		s.loop = true
	nxt.stream = s
	nxt.volume_db = -60.0
	if s:
		nxt.play()
	var t := create_tween().set_parallel()
	t.tween_property(old, "volume_db", -60.0, fade)
	t.tween_property(nxt, "volume_db", _music_db(), fade)
	t.chain().tween_callback(old.stop)


func current() -> String:
	return _track


func _music_db() -> float:
	return linear_to_db(maxf(0.0001, float(Game.settings.get("music", 0.6)) * 0.8))


## Called when the settings change.
func apply_volume() -> void:
	_music[_cur].volume_db = _music_db()


func vibrate(ms := 40) -> void:
	if Game.settings.get("vibrate", true) and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
