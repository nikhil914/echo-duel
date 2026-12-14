extends Node
## Short synthesised tones and haptic pulses. Both respect the saved settings.

const MIX_RATE: int = 22050
const VOLUME_DB: float = -10.0
const PLAYERS: int = 6
## name: [start Hz, end Hz, seconds]
const TONES: Dictionary = {
	"tap": [720.0, 640.0, 0.05],
	"good": [520.0, 880.0, 0.12],
	"bad": [220.0, 140.0, 0.18],
	"win": [440.0, 1320.0, 0.45],
	"lose": [330.0, 110.0, 0.5],
	"coin": [990.0, 1480.0, 0.08],
	"guard": [1240.0, 1180.0, 0.07],
	"break": [460.0, 300.0, 0.1],
	"charge": [600.0, 1000.0, 0.09],
	"hush": [640.0, 320.0, 0.16],
	"heal": [520.0, 780.0, 0.16],
	"echo": [880.0, 860.0, 0.06],
	"star": [1100.0, 1650.0, 0.14],
}
## Vibration patterns in ms, alternating buzz and pause.
const PATTERNS: Dictionary = {
	"invalid": [15, 70, 15],
	"win": [30, 80, 30, 80, 60],
	"lose": [80],
}
const HAPTIC_MS: int = 25

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	for key: String in TONES:
		var t: Array = TONES[key]
		_streams[key] = _make_tone(float(t[0]), float(t[1]), float(t[2]))
	for i: int in PLAYERS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		add_child(p)
		_players.append(p)


func play(name: String) -> void:
	if not Save.sound_on() or not _streams.has(name):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.play()


func buzz(ms: int = HAPTIC_MS) -> void:
	if Save.haptics_on():
		Input.vibrate_handheld(ms)


## Plays a named vibration pattern from PATTERNS.
func pattern(name: String) -> void:
	if not Save.haptics_on() or not PATTERNS.has(name):
		return
	var steps: Array = PATTERNS[name]
	var delay: float = 0.0
	for i: int in steps.size():
		var ms: int = int(steps[i])
		if i % 2 == 0:
			if delay == 0.0:
				Input.vibrate_handheld(ms)
			else:
				get_tree().create_timer(delay).timeout.connect(Input.vibrate_handheld.bind(ms))
		delay += ms / 1000.0


func _make_tone(from_hz: float, to_hz: float, seconds: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * seconds)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i: int in count:
		var k: float = float(i) / float(count)
		var hz: float = lerpf(from_hz, to_hz, k)
		phase += TAU * hz / MIX_RATE
		var env: float = minf(1.0, k * 40.0) * (1.0 - k)
		var s: float = (sin(phase) * 0.7 + signf(sin(phase)) * 0.15) * env
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = bytes
	return wav
