class_name RepGauge
extends Control
## 평판 막대(2026-11-29 사용자: "평판 기준을 모르겠다 → 슬라이드형"): 왼쪽 찡그린 얼굴 ~ 오른쪽 웃는 얼굴, 붉음 → 노랑 → 초록.
## 지금 평판 자리에 작은 화살표. 가운데(50)가 보통이고, 높을수록 손님이 많이 온다.
## 평판이 바뀌면 막대 아래에 "+2 기분 좋은 손님" 같은 이유가 잠깐 뜬다(pop).

const W: int = 150
const H: int = 22

var value: float = 50.0
var _shown: float = 50.0
var _pops: Array = []   # [글, 색, 남은 초]


func _init() -> void:
	custom_minimum_size = Vector2(W + 28, H + 14)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func pop(delta: float, reason: StringName) -> void:
	var why: String = {&"happy": "기분 좋은 손님", &"angry": "화난 손님", &"jackpot": "대박 구경", &"inspector": "조작 적발", &"request": "부탁을 들어줌", &"thief": "좀도둑을 잡음", &"fav": "단골이 최애 인형을 뽑음"}.get(reason, "")
	var txt: String = "%+d %s" % [roundi(delta), why] if absf(delta) >= 0.5 else "%+.1f %s" % [delta, why]
	_pops.append([txt, Color8(120, 210, 120) if delta > 0.0 else Color8(235, 110, 95), 1.6])
	if _pops.size() > 2:
		_pops.pop_front()


func _process(delta: float) -> void:
	_shown = lerpf(_shown, value, 1.0 - exp(-6.0 * delta))
	for p in _pops:
		p[2] -= delta
	_pops = _pops.filter(func(p: Array) -> bool: return p[2] > 0.0)
	queue_redraw()


static func color_at(k: float) -> Color:
	if k < 0.5:
		return Color8(200, 70, 60).lerp(Color8(220, 190, 80), k * 2.0)
	return Color8(220, 190, 80).lerp(Color8(100, 200, 110), (k - 0.5) * 2.0)


func _face(at: Vector2, happy: bool) -> void:
	draw_rect(Rect2(at, Vector2(10, 10)), Color8(236, 196, 160))
	draw_rect(Rect2(at + Vector2(2, 3), Vector2(2, 2)), Color8(30, 24, 24))
	draw_rect(Rect2(at + Vector2(6, 3), Vector2(2, 2)), Color8(30, 24, 24))
	if happy:
		draw_rect(Rect2(at + Vector2(2, 6), Vector2(1, 1)), Color8(30, 24, 24))
		draw_rect(Rect2(at + Vector2(3, 7), Vector2(4, 1)), Color8(30, 24, 24))
		draw_rect(Rect2(at + Vector2(7, 6), Vector2(1, 1)), Color8(30, 24, 24))
	else:
		draw_rect(Rect2(at + Vector2(2, 8), Vector2(1, 1)), Color8(30, 24, 24))
		draw_rect(Rect2(at + Vector2(3, 7), Vector2(4, 1)), Color8(30, 24, 24))
		draw_rect(Rect2(at + Vector2(7, 8), Vector2(1, 1)), Color8(30, 24, 24))


func _draw() -> void:
	_face(Vector2(0, 2), false)
	_face(Vector2(W + 18, 2), true)
	var x0: float = 14.0
	# 칸 막대: 15칸을 색으로
	var n: int = 15
	for i in n:
		var k: float = (float(i) + 0.5) / float(n)
		draw_rect(Rect2(x0 + i * W / n, 4, W / n - 1, 6), Color(color_at(k), 0.35))
	var k2: float = clampf(_shown / 100.0, 0.0, 1.0)
	var filled: int = int(round(k2 * n))
	for i in filled:
		draw_rect(Rect2(x0 + i * W / n, 4, W / n - 1, 6), color_at((float(i) + 0.5) / float(n)))
	draw_rect(Rect2(x0 + W / 2 - 1, 1, 2, 12), Color(1, 1, 1, 0.35))   # 보통(50)
	var mx: float = roundf(x0 + k2 * W)
	draw_colored_polygon(PackedVector2Array([Vector2(mx, 12), Vector2(mx - 3, 16), Vector2(mx + 3, 16)]), Color(1, 1, 1, 0.9))
	var font: Font = get_theme_default_font()
	var y: float = 30.0
	for p in _pops:
		draw_string(font, Vector2(x0, y), p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(p[1], clampf(float(p[2]) * 1.5, 0.0, 1.0)))
		y += 13.0
