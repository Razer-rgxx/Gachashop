class_name Onlooker
extends Node2D
## 대박 구경꾼(화면만, 규칙 밖): 문에서 뛰어 들어와 당첨 손님 둘레에 서서 깡충거리며 환호하고, 시간이 되면 나간다.

var target: Vector2 = Vector2.ZERO
var stay: float = 3.0
var _t: float = 0.0
var _coat: Color
var _skin: Color
var _hair: Color
var _leaving: bool = false
var _walk: float = 0.0


func setup(seed_value: int, to: Vector2, secs: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	_coat = Color.from_hsv(r.randf(), 0.3, 0.5)
	_skin = [Color8(236, 196, 160), Color8(210, 160, 120), Color8(170, 120, 90)][r.randi() % 3]
	_hair = [Color8(40, 30, 24), Color8(90, 60, 30), Color8(150, 140, 130)][r.randi() % 3]
	position = ShopLayout.DOOR + Vector2(r.randf_range(-20, 20), 0)
	target = to
	stay = secs
	_t = -r.randf_range(0.0, 0.4)   # 한꺼번에 뛰어들지 않게


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.0:
		return
	var want: Vector2 = ShopLayout.DOOR if _leaving else target
	var d: Vector2 = want - position
	if d.length() > 1.0:
		position += d.normalized() * minf(d.length(), (110.0 if not _leaving else 80.0) * delta)
		_walk += delta * 14.0
		scale.x = -1.0 if d.x < 0.0 else 1.0
	elif _leaving:
		queue_free()
	if _t > stay:
		_leaving = true
	queue_redraw()


func _draw() -> void:
	if _t < 0.0:
		return
	var arrived: bool = position.distance_to(target) <= 1.0 and not _leaving
	var lift: float = roundf(absf(sin(_t * 9.0)) * 4.0) if arrived else 0.0
	var o := Vector2(0, -lift)
	var step: int = int(_walk) % 2
	draw_rect(Rect2(-6, -2, 12, 3), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(Vector2(-4, -7 - step) + o, Vector2(3, 7 + step)), Color8(36, 32, 36))
	draw_rect(Rect2(Vector2(1, -8 + step) + o, Vector2(3, 8 - step)), Color8(36, 32, 36))
	draw_rect(Rect2(Vector2(-6, -21) + o, Vector2(12, 15)), _coat)
	if arrived:   # 두 팔 들고 환호
		draw_rect(Rect2(Vector2(-9, -28) + o, Vector2(2, 8)), _coat.darkened(0.2))
		draw_rect(Rect2(Vector2(7, -28) + o, Vector2(2, 8)), _coat.darkened(0.2))
	draw_rect(Rect2(Vector2(-4, -30) + o, Vector2(9, 9)), _skin)
	draw_rect(Rect2(Vector2(-4, -31) + o, Vector2(9, 3)), _hair)
	draw_rect(Rect2(Vector2(1, -27) + o, Vector2(2, 1)), Color8(30, 24, 24))
	draw_rect(Rect2(Vector2(1, -24) + o, Vector2(3, 2)), Color8(120, 40, 40))   # 벌린 입
