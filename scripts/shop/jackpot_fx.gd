class_name JackpotFx
extends Node2D
## 대박 연출(4일차, 화면만). 진귀 이상에서 등급이 높을수록 길고 크다. 글자는 연출 중에 띄우지 않는다(끝나면 finished로 알린다).
## 1 기계가 떨리고 통이 등급 색으로 달아오름 → 2 가게가 어두워지고 기계·손님만 밝음 → 3 캡슐이 튀어나와 손님에게, 빛줄기·불꽃
## → 4 구경꾼이 몰려와 환호 → (보물이면) 5 느려지며 빛이 꺼지고 빈자리 → 끝.

signal finished(grade: int, treasure: bool)

var machine: Machine2D
var sfx: ShopSfx
var people: Node2D
var _dark: float = 0.0          ## 0~1 가게를 덮는 어둠
var _rays: float = 0.0          ## 빛줄기 세기
var _ray_angle: float = 0.0
var _color: Color = Color.WHITE
var _capsule: Vector2 = Vector2.INF
var _doll: PrizeData = null          ## 캡슐에서 나온 인형(손님 머리 위로 떠오른다)
var _doll_at: Vector2 = Vector2.ZERO
var _doll_t: float = -1.0
var _doll_layer: Node2D
var _sparks: Array = []         ## [위치, 속도, 남은 초, 색]
var _rng := RandomNumberGenerator.new()   # 꾸밈용
var _busy: bool = false
var _glow_mach: Glow
var _glow_winner: Glow


func _ready() -> void:
	_rng.seed = 3
	z_index = 10   # 방·사람 위(어둠과 빛줄기)


func busy() -> bool:
	return _busy


## grade: 3~5, winner: 당첨 손님 몸(없으면 기계 앞), treasure: 가게의 보물을 잃는가.
var _mach_at: Vector2 = ShopLayout.MACHINE


func play(grade: int, color: Color, winner: Node2D, treasure: bool, mach: Machine2D = null, prize: PrizeData = null) -> void:
	if mach:
		machine = mach
	_mach_at = machine.position
	_busy = true
	_color = color
	var big: float = float(grade - 2)   # 1, 2, 3
	var to: Vector2 = winner.global_position if winner else ShopLayout.QUEUE[0]
	if winner and "hold_t" in winner:
		winner.set("hold_t", 3.0 + 1.2 * big + (2.0 if treasure else 0.0))   # 연출 동안 그 자리에
	var mach_top: Vector2 = _mach_at + Vector2(0, -84)
	# 1. 떨림과 달아오름
	machine.rumble(0.5 + 0.25 * big, color)
	if sfx:
		sfx.play(&"rumble", -6.0)
	await get_tree().create_timer(0.5 + 0.2 * big).timeout
	# 2. 어둠과 빛 웅덩이
	_glow_mach = Glow.make(self, mach_top, 70.0 + 20.0 * big, Color(color, 0.0))
	_glow_winner = Glow.make(self, to + Vector2(0, -18), 46.0, Color(color, 0.0))
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_dark", 0.55 + 0.1 * big, 0.25)
	tw.tween_property(_glow_mach, "modulate:a", 0.55, 0.25)
	tw.tween_property(_glow_winner, "modulate:a", 0.4, 0.25)
	await tw.finished
	# 3. 캡슐이 튀어나와 손님에게(포물선), 빛줄기·불꽃
	_rays = 0.0
	create_tween().tween_property(self, "_rays", 1.0, 0.3)
	var from: Vector2 = _mach_at + Vector2(0, -10)
	var fly: float = 0.55
	var t: float = 0.0
	while t < fly:
		t += get_process_delta_time()
		var k: float = clampf(t / fly, 0.0, 1.0)
		_capsule = from.lerp(to + Vector2(0, -30), k) + Vector2(0, -sin(k * PI) * (40.0 + 10.0 * big))
		if _rng.randf() < 0.6:
			_spark(_capsule, Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-10, 30)), 0.5)
		await get_tree().process_frame
	_capsule = Vector2.INF
	_doll = prize
	_doll_at = to + Vector2(0, -56)
	_doll_t = 0.0
	# pixelfx 효과(2026-11-29): 닿는 순간 빛이 모이고, 기계 위로 불꽃놀이, 당첨 손님에게 등급 색 빛기둥
	FxSprite.play(self, "collect-burst", to + Vector2(0, -4))
	if sfx:
		sfx.play(&"pop", -6.0)
		sfx.play(&"cheer", -8.0 + big)
	for k in int(big):
		get_tree().create_timer(0.25 * k).timeout.connect(func() -> void:
			FxSprite.play(self, "firework-burst", _mach_at + Vector2((k - 1) * 70, -150 + (k % 2) * 30))
			if sfx:
				sfx.play(&"firework", -9.0))
	var beam: FxSprite = FxSprite.play(self, ["loot-beam-violet", "loot-beam-violet", "loot-beam-violet", "loot-beam-violet", "loot-beam-gold", "loot-beam-red"][grade], to + Vector2(0, 2))
	for i in int(18 + 14 * big):
		var a: float = _rng.randf() * TAU
		_spark(to + Vector2(0, -26), Vector2(cos(a), sin(a)) * _rng.randf_range(30, 90 + 30 * big), _rng.randf_range(0.5, 1.1))
	if grade >= 4:   # 종이 꽃가루(pixelfx confetti)
		FxSprite.play(self, "confetti", to + Vector2(0, -8))
		if grade >= 5:
			FxSprite.play(self, "confetti", _mach_at + Vector2(0, -40), true)
	# 4. 구경꾼
	var n: int = [0, 0, 0, 3, 5, 8][grade]
	for i in n:
		var a: float = PI * (0.15 + 0.7 * float(i) / maxf(1.0, float(n - 1)))
		var spot: Vector2 = to + Vector2(cos(a) * 34.0, sin(a) * 20.0 + 6.0)
		spot.x = clampf(spot.x, 20.0, 280.0)
		var o := Onlooker.new()
		people.add_child(o)
		o.setup(i * 31 + grade, spot.round(), 2.4 + 0.6 * big)
	await get_tree().create_timer(1.0 + 0.5 * big).timeout
	if is_instance_valid(beam):
		beam.stop_soon(0.6 if not treasure else 0.4)
	# 5. 보물을 잃는 순간: 느려지고, 빛이 꺼지고, 기계가 잠깐 잿빛
	if treasure:
		TplHitStop.hit(get_tree(), 0.3, 0.9, 0.5)
		if sfx:
			sfx.play(&"lost", -4.0)
		machine.drain(1.4)
		var tl := create_tween().set_parallel()
		tl.tween_property(_glow_mach, "modulate:a", 0.0, 0.8)
		tl.tween_property(_glow_winner, "modulate:a", 0.0, 0.8)
		tl.tween_property(self, "_rays", 0.0, 0.6)
		tl.tween_property(self, "_dark", 0.75, 0.8)
		await tl.finished
		await get_tree().create_timer(0.6).timeout
	# 끝: 밝아진다
	_doll_t = -1.0
	var te := create_tween().set_parallel()
	te.tween_property(self, "_dark", 0.0, 0.5)
	te.tween_property(self, "_rays", 0.0, 0.4)
	if is_instance_valid(_glow_mach):
		te.tween_property(_glow_mach, "modulate:a", 0.0, 0.5)
		te.tween_property(_glow_winner, "modulate:a", 0.0, 0.5)
	await te.finished
	if is_instance_valid(_glow_mach):
		_glow_mach.queue_free()
		_glow_winner.queue_free()
	_busy = false
	finished.emit(grade, treasure)


func _spark(p: Vector2, v: Vector2, life: float, col: Color = Color(0, 0, 0, 0)) -> void:
	_sparks.append([p, v, life, _color.lightened(0.3) if col.a == 0.0 else col])


func _process(delta: float) -> void:
	_ray_angle += delta * 0.6
	for s in _sparks:
		s[2] -= delta
		s[1] = (s[1] as Vector2) + Vector2(0, 60.0 * delta)
		s[0] = (s[0] as Vector2) + (s[1] as Vector2) * delta
	_sparks = _sparks.filter(func(s: Array) -> bool: return s[2] > 0.0)
	if _doll_t >= 0.0:
		_doll_t += delta
	if _doll_layer == null:
		_doll_layer = Node2D.new()
		_doll_layer.z_index = 20
		add_child(_doll_layer)
		_doll_layer.draw.connect(_draw_doll)
	else:
		move_child(_doll_layer, -1)
	_doll_layer.queue_redraw()
	queue_redraw()


## 인형은 빛기둥·꽃가루(자식 스프라이트) 위에 보이게 맨 위 층에 그린다.
func _draw_doll() -> void:
	if _doll == null or _doll_t < 0.0:
		return
	var up: float = minf(_doll_t / 0.25, 1.0)
	var bob: float = sin(_doll_t * 4.0) * 2.0
	var c: Vector2 = (_doll_at + Vector2(0, (1.0 - up) * 30.0 + bob)).round()
	_doll_layer.draw_rect(Rect2(c - Vector2(27, 27), Vector2(54, 54)), Color(PersonArt.K, 0.55 * up))
	_doll_layer.draw_rect(Rect2(c - Vector2(26, 26), Vector2(52, 52)), Color(_color.darkened(0.5), 0.8 * up))
	_doll_layer.draw_rect(Rect2(c - Vector2(26, 26), Vector2(52, 2)), Color(_color, up))
	PrizeArt.draw(_doll_layer, _doll, c, 2, Color(1, 1, 1, up))


func _draw() -> void:
	if _dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, ShopLayout.SCREEN), Color(0.02, 0.01, 0.02, _dark))
	if _rays > 0.0:   # 기계 뒤에서 도는 빛줄기 8개(가늘게)
		var c: Vector2 = _mach_at + Vector2(0, -84)
		for i in 8:
			var a: float = _ray_angle + i * TAU / 8.0
			var tip1: Vector2 = c + Vector2(cos(a - 0.06), sin(a - 0.06)) * 220.0
			var tip2: Vector2 = c + Vector2(cos(a + 0.06), sin(a + 0.06)) * 220.0
			draw_colored_polygon(PackedVector2Array([c, tip1, tip2]), Color(_color, 0.08 * _rays))
	if _capsule != Vector2.INF:
		var p: Vector2 = _capsule.round()
		draw_circle(p, 6.0, _color)
		draw_rect(Rect2(p + Vector2(-6, 0), Vector2(12, 6)), Color(1, 1, 1, 0.85))   # 캡슐 아래 반쪽
		draw_rect(Rect2(p + Vector2(-2, -4), Vector2(2, 2)), Color(1, 1, 1, 0.8))
	for s in _sparks:
		var a: float = clampf(float(s[2]) * 2.0, 0.0, 1.0)
		draw_rect(Rect2((s[0] as Vector2).round(), Vector2(2, 2)), Color(s[3], a))
