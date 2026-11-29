class_name ShopSfx
extends Node
## 가게 소리(7일차): 에셋 없이 코드로 짓는 짧은 소리. 종소리·올라가는 삐 소리는 쓰지 않는다.
## 동전(돌릴 때), 손잡이 딸깍, 캡슐 퐁, 대박 웅웅, 불꽃 탁탁, 구경꾼 환호(잡음), 화난 발 구름, 문, 보물을 잃는 낮은 울림.

const RATE: int = 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()   # 소리 짓기용(꾸밈)


func _ready() -> void:
	_rng.seed = 77
	_streams = {
		&"coin": _coin(),
		&"crank": _crank(),
		&"pop": _pop(),
		&"rumble": _rumble(),
		&"firework": _crackle(),
		&"cheer": _cheer(),
		&"stomp": _stomp(),
		&"door": _door(),
		&"lost": _lost(),
	}
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func play(name: StringName, volume_db: float = -8.0, pitch: float = 1.0) -> void:
	var st: AudioStream = _streams.get(name)
	if st == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = st
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func _buf(secs: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(secs * RATE))
	return b


## 동전 두 개가 부딪는 쨍(두 높이가 동시에, 빨리 사라짐).
func _coin() -> AudioStreamWAV:
	var b := _buf(0.18)
	for i in b.size():
		var t: float = float(i) / RATE
		b[i] = (sin(TAU * 2350.0 * t) * 0.5 + sin(TAU * 3170.0 * t) * 0.35) * exp(-t * 28.0) * 0.6
	return _wav(b)


## 손잡이 톱니 딸깍 네 번.
func _crank() -> AudioStreamWAV:
	var b := _buf(0.42)
	for k in 4:
		var s0: int = int((0.03 + k * 0.1) * RATE)
		for i in int(0.018 * RATE):
			if s0 + i < b.size():
				var t: float = float(i) / RATE
				b[s0 + i] += (_rng.randf_range(-1, 1) * 0.6 + sin(TAU * 900.0 * t) * 0.4) * exp(-t * 260.0) * 0.5
	return _wav(b)


## 캡슐이 떨어지는 퐁(낮은 쿵 + 딸각).
func _pop() -> AudioStreamWAV:
	var b := _buf(0.2)
	for i in b.size():
		var t: float = float(i) / RATE
		b[i] = sin(TAU * (150.0 - t * 200.0) * t) * exp(-t * 22.0) * 0.6 + _rng.randf_range(-1, 1) * exp(-t * 300.0) * 0.3
	return _wav(b)


## 대박 직전 기계가 떠는 낮은 웅웅.
func _rumble() -> AudioStreamWAV:
	var b := _buf(1.0)
	var lp: float = 0.0
	for i in b.size():
		var t: float = float(i) / RATE
		lp = lerpf(lp, _rng.randf_range(-1, 1), 0.04)
		var env: float = minf(1.0, t * 3.0) * (1.0 - t)
		b[i] = (lp * 2.5 + sin(TAU * 55.0 * t) * 0.4) * env * 0.5
	return _wav(b)


## 불꽃이 탁탁 터지는 소리(드문드문한 잡음 알갱이).
func _crackle() -> AudioStreamWAV:
	var b := _buf(1.0)
	for k in 40:
		var s0: int = int(_rng.randf_range(0.0, 0.9) * RATE)
		var amp: float = _rng.randf_range(0.2, 0.7) * (1.0 - float(s0) / b.size())
		for i in int(0.006 * RATE):
			if s0 + i < b.size():
				b[s0 + i] += _rng.randf_range(-1, 1) * amp
	var boom: int = int(0.25 * RATE)   # 처음의 퍽
	for i in boom:
		var t: float = float(i) / RATE
		b[i] += sin(TAU * 70.0 * t) * exp(-t * 14.0) * 0.6
	return _wav(b)


## 구경꾼 환호: 걸러진 잡음이 부풀었다 잦아든다(사람 소리 흉내, 높이가 오르지 않는다).
func _cheer() -> AudioStreamWAV:
	var b := _buf(1.4)
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i in b.size():
		var t: float = float(i) / RATE
		var n: float = _rng.randf_range(-1, 1)
		lp1 = lerpf(lp1, n, 0.25)
		lp2 = lerpf(lp2, lp1, 0.25)
		var band: float = lp1 - lp2   # 가운데 소리만
		var env: float = minf(1.0, t * 4.0) * clampf((1.4 - t) / 0.9, 0.0, 1.0)
		var wob: float = 0.75 + 0.25 * sin(TAU * 7.0 * t + sin(TAU * 1.3 * t) * 3.0)
		b[i] = band * env * wob * 2.2
	return _wav(b)


## 화난 손님 발 구름(쿵 쿵).
func _stomp() -> AudioStreamWAV:
	var b := _buf(0.45)
	for k in 2:
		var s0: int = int(k * 0.2 * RATE)
		for i in int(0.12 * RATE):
			var t: float = float(i) / RATE
			b[s0 + i] += sin(TAU * 90.0 * t) * exp(-t * 30.0) * 0.7
	return _wav(b)


## 나무 문 똑.
func _door() -> AudioStreamWAV:
	var b := _buf(0.12)
	for i in b.size():
		var t: float = float(i) / RATE
		b[i] = (sin(TAU * 420.0 * t) * 0.6 + sin(TAU * 690.0 * t) * 0.3) * exp(-t * 45.0) * 0.5
	return _wav(b)


## 보물을 잃는 낮은 울림(내려앉는 소리).
func _lost() -> AudioStreamWAV:
	var b := _buf(1.6)
	for i in b.size():
		var t: float = float(i) / RATE
		var f: float = 82.0 - t * 18.0
		b[i] = (sin(TAU * f * t) * 0.7 + sin(TAU * f * 1.5 * t) * 0.2) * exp(-t * 1.8) * minf(1.0, t * 20.0) * 0.7
	return _wav(b)
