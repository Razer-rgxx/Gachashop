class_name DecorView
extends Node2D
## 꾸미기(돈으로 산 것)를 그린다: 화분, 어항, 붉은 카펫, 창문 네온(글자 없는 모양), 가게 고양이(카운터에서 졸다가 가끔 걸어 다닌다).
## 벽지와 기계 색은 RoomView·Machine2D가 rules를 읽어 바꾼다.

var rules: ShopRules
var _t: float = 0.0
var _cat: Vector2 = Vector2(312, 262)     ## 고양이 발 자리
var _cat_to: Vector2 = Vector2(312, 262)
var _cat_wait: float = 4.0
var _rng := RandomNumberGenerator.new()   # 꾸밈용


func _ready() -> void:
	_rng.seed = 5


func has(id: StringName) -> bool:
	return rules != null and rules.decor.has(id)


func _process(delta: float) -> void:
	_t += delta
	if has(&"cat"):
		var d: Vector2 = _cat_to - _cat
		if d.length() > 1.0:
			_cat += d.normalized() * minf(d.length(), 22.0 * delta)
		else:
			_cat_wait -= delta
			if _cat_wait <= 0.0:   # 가끔 카운터에서 내려와 바닥을 걷다가 돌아간다
				_cat_wait = _rng.randf_range(4.0, 9.0)
				_cat_to = Vector2(312, 262) if _cat.y > 270.0 else Vector2(_rng.randf_range(60, 300), _rng.randf_range(420, 520))
	queue_redraw()


func _draw() -> void:
	if rules == null:
		return
	if has(&"carpet"):   # 기계 앞 붉은 카펫(바닥 위, 사람 아래)
		draw_rect(Rect2(40, ShopLayout.MACHINE.y + 30, 280, 34), Color8(130, 34, 40))
		draw_rect(Rect2(44, ShopLayout.MACHINE.y + 33, 272, 28), Color8(160, 46, 52))
		for x in range(48, 312, 12):
			draw_rect(Rect2(x, ShopLayout.MACHINE.y + 46, 6, 2), Color8(222, 176, 82))
	if has(&"plant"):   # 창문 왼쪽 화분
		var b := Vector2(222, 170)
		draw_rect(Rect2(b + Vector2(-6, -8), Vector2(12, 10)), Color8(150, 80, 50))
		for i in 5:
			var a: float = -PI / 2.0 + (i - 2) * 0.45 + sin(_t * 1.3 + i) * 0.05
			draw_line(b + Vector2(0, -8), b + Vector2(0, -8) + Vector2(cos(a), sin(a)) * 14.0, Color8(80, 150, 70), 3.0)
	if has(&"fishtank"):   # 왼쪽 아래 어항
		var r := Rect2(14, ShopLayout.FLOOR_BOTTOM - 70, 50, 34)
		draw_rect(Rect2(r.position.x - 2, r.end.y, r.size.x + 4, 12), Color8(86, 54, 34))
		draw_rect(r, Color(0.3, 0.55, 0.85, 0.55))
		draw_rect(Rect2(r.position.x, r.end.y - 5, r.size.x, 5), Color8(190, 170, 120))
		for i in 2:
			var fx: float = r.position.x + 8 + fmod(_t * (12.0 + i * 5.0) + i * 20.0, r.size.x - 16)
			var fy: float = r.position.y + 10 + i * 10 + sin(_t * 2.0 + i) * 2.0
			draw_rect(Rect2(Vector2(fx, fy).round(), Vector2(6, 3)), [Color8(240, 130, 50), Color8(240, 210, 80)][i])
		for i in 3:
			var by: float = r.end.y - fmod(_t * 14.0 + i * 11.0, r.size.y)
			draw_rect(Rect2(Vector2(r.position.x + 38, by).round(), Vector2(2, 2)), Color(1, 1, 1, 0.6))
	if has(&"neon"):   # 창문 유리에 붙은 네온(캡슐 모양, 깜빡)
		var on: bool = fmod(_t, 3.0) > 0.12
		var c := Color8(255, 90, 154) if on else Color8(120, 50, 80)
		var o := Vector2(286, 132)
		draw_arc(o, 10.0, PI, TAU, 12, c, 2.0)
		draw_line(o + Vector2(-10, 0), o + Vector2(10, 0), c, 2.0)
		draw_arc(o + Vector2(0, 1), 10.0, 0, PI, 12, Color8(120, 210, 255) if on else Color8(50, 80, 110), 2.0)
	if has(&"cat"):   # 주황 고양이(앉음/걸음), 꼬리가 흔들린다
		var p: Vector2 = _cat.round()
		var walking: bool = _cat.distance_to(_cat_to) > 1.0
		var body := Color8(216, 144, 72)
		draw_rect(Rect2(p + Vector2(-7, -8), Vector2(14, 7)), body)
		draw_rect(Rect2(p + Vector2(4, -13), Vector2(7, 7)), body)            # 머리
		draw_rect(Rect2(p + Vector2(4, -15), Vector2(2, 2)), body)            # 귀
		draw_rect(Rect2(p + Vector2(9, -15), Vector2(2, 2)), body)
		draw_rect(Rect2(p + Vector2(8, -11), Vector2(1, 1)), Color8(30, 24, 24))
		var leg: int = int(_t * 8.0) % 2 if walking else 0
		draw_rect(Rect2(p + Vector2(-6 + leg, -1), Vector2(2, 2)), body.darkened(0.2))
		draw_rect(Rect2(p + Vector2(4 - leg, -1), Vector2(2, 2)), body.darkened(0.2))
		var tail: float = sin(_t * 3.0) * 3.0
		draw_line(p + Vector2(-7, -6), p + Vector2(-12, -12 + tail), body, 2.0)
