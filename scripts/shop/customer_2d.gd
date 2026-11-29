class_name Customer2D
extends Node2D
## 손님 한 명(픽셀 도형). 규칙의 Customer 상태를 따라 문 → 줄 자리 → 문으로 걷는다. position = 발.
## 단골은 초록 목도리, 검사관은 검은 외투에 모자.

var c: Customer
var spot: Vector2 = ShopLayout.QUEUE[0]
var speed: float = 70.0
var _walk: float = 0.0
var _moving: bool = false
var _coat: Color = Color8(120, 110, 96)
var _hair: Color = Color8(50, 36, 28)
var _skin: Color = Color8(236, 196, 160)


func setup(customer: Customer) -> void:
	c = customer
	position = ShopLayout.DOOR
	var r := RandomNumberGenerator.new()   # 꾸밈용: 손님마다 옷·머리 색
	r.seed = c.id * 7919
	_coat = Color.from_hsv(r.randf(), 0.35, 0.6)
	_hair = [Color8(40, 30, 24), Color8(90, 60, 30), Color8(150, 140, 130), Color8(20, 18, 20)][r.randi() % 4]
	_skin = [Color8(236, 196, 160), Color8(210, 160, 120), Color8(170, 120, 90)][r.randi() % 3]
	if c.kind == Customer.Kind.INSPECTOR:
		_coat = Color8(24, 24, 28)


func _process(delta: float) -> void:
	if c == null:
		return
	var want: Vector2 = spot
	if c.state == Customer.State.LEAVING or c.state == Customer.State.GONE:
		want = ShopLayout.DOOR
	var d: Vector2 = want - position
	_moving = d.length() > 1.0
	if _moving:
		position += d.normalized() * minf(d.length(), speed * delta)
		_walk += delta * 10.0
		scale.x = -1.0 if d.x < -0.5 else (1.0 if d.x > 0.5 else scale.x)
	queue_redraw()


func _draw() -> void:
	var step: int = int(_walk) % 2 if _moving else 0
	draw_rect(Rect2(-7, -2, 14, 4), Color(0, 0, 0, 0.3))            # 그림자
	draw_rect(Rect2(-5, -8 - step, 4, 8 + step), Color8(40, 36, 40))  # 다리
	draw_rect(Rect2(1, -8 - (1 - step), 4, 8 + (1 - step)), Color8(40, 36, 40))
	draw_rect(Rect2(-7, -24, 14, 17), _coat)                        # 몸
	draw_rect(Rect2(-7, -24, 14, 2), _coat.darkened(0.25))
	if c.kind == Customer.Kind.REGULAR:
		draw_rect(Rect2(-7, -24, 14, 4), Color8(70, 150, 90))      # 단골 목도리
	draw_rect(Rect2(-5, -34, 10, 10), _skin)                        # 머리
	draw_rect(Rect2(-5, -35, 10, 4), _hair)
	draw_rect(Rect2(1, -30, 2, 2), Color8(30, 24, 24))              # 눈(앞쪽)
	if c.kind == Customer.Kind.INSPECTOR:
		draw_rect(Rect2(-7, -38, 14, 3), Color8(16, 16, 18))        # 모자 챙
		draw_rect(Rect2(-5, -44, 10, 7), Color8(16, 16, 18))
		draw_rect(Rect2(4, -20, 4, 6), Color8(220, 220, 210))      # 서류
