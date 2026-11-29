class_name Customer2D
extends Node2D
## 손님 한 명(픽셀 도형). 규칙의 Customer 상태를 따라 문 → 줄 자리 → 문으로 걷는다. position = 발.
## 단골은 초록 목도리, 검사관은 검은 외투에 모자.
## 3일차: 글자 없이 몸으로 반응한다. 얼굴(입·눈썹)은 기대(hope)를 따라가고, 돌린 결과마다 몸짓이 하나 나온다:
## 꽝 = 어깨가 처지고 땀 한 방울, 괜찮음·귀함 = 작은 깡충, 진귀 이상 = 크게 뛰며 두 팔을 들고 반짝임.
## 떠날 때: 기분 좋으면 뽑은 것 중 가장 좋은 것을 머리 위로 들고 통통 걷고, 화나면 얼굴이 붉어져 발을 구르고 김이 난다.

const SKIN_ANGRY := Color8(220, 110, 90)

var c: Customer
var spot: Vector2 = ShopLayout.QUEUE[0]
var face_x: float = ShopLayout.MACHINE.x   ## 돌릴 때 바라보는 기계의 x
var speed: float = 70.0
var prize_color: Color = Color(0, 0, 0, 0)   ## 들고 가는 경품 색(없으면 투명)
var _walk: float = 0.0
var _moving: bool = false
var _coat: Color = Color8(120, 110, 96)
var _hair: Color = Color8(50, 36, 28)
var _skin: Color = Color8(236, 196, 160)
var _hope_max: float = 10.0
## 지금 몸짓: "", "slump", "hop", "jump". _act_t는 남은 초.
var _act: String = ""
var _act_t: float = 0.0
var _stomp_t: float = 0.0
var _t: float = 0.0
var _fx_rng := RandomNumberGenerator.new()   # 꾸밈용
## 대박 연출 동안 그 자리에 서 있는 남은 초(화면만, 규칙은 이미 떠난 것으로 셈).
var hold_t: float = 0.0


func setup(customer: Customer, hope_start: float) -> void:
	c = customer
	_hope_max = hope_start
	position = ShopLayout.DOOR
	var r := RandomNumberGenerator.new()
	r.seed = c.id * 7919
	_coat = Color.from_hsv(r.randf(), 0.35, 0.6)
	_hair = [Color8(40, 30, 24), Color8(90, 60, 30), Color8(150, 140, 130), Color8(20, 18, 20)][r.randi() % 4]
	_skin = [Color8(236, 196, 160), Color8(210, 160, 120), Color8(170, 120, 90)][r.randi() % 3]
	if c.kind == Customer.Kind.INSPECTOR:
		_coat = Color8(24, 24, 28)
	if c.vip:   # 유명인: 흰 정장
		_coat = Color8(230, 226, 214)
	if c.kind == Customer.Kind.THIEF:   # 좀도둑: 검은 후드
		_coat = Color8(36, 34, 44)
		_hair = Color8(36, 34, 44)
		speed = 0.0   # shop이 정한다
	_fx_rng.seed = c.id


## 한 번 돌린 결과에 반응한다.
func react(grade: int) -> void:
	if grade <= 0:
		_act = "slump"
		_act_t = 0.7
	elif grade < ShopRules.JACKPOT_GRADE:
		_act = "hop"
		_act_t = 0.35
	else:
		_act = "jump"
		_act_t = 1.2


## 떠난다. mood: 1 기분 좋음, -1 화남.
func leave(mood: int, best_color: Color) -> void:
	if mood > 0 and best_color.a > 0.0:
		prize_color = best_color
	if mood < 0:
		_stomp_t = 0.9


func _process(delta: float) -> void:
	if c == null:
		return
	_t += delta
	_act_t = maxf(0.0, _act_t - delta)
	if _act_t <= 0.0:
		_act = ""
	_stomp_t = maxf(0.0, _stomp_t - delta)
	hold_t = maxf(0.0, hold_t - delta)
	var want: Vector2 = spot
	var leaving: bool = c.state == Customer.State.LEAVING or c.state == Customer.State.GONE
	if leaving:
		want = ShopLayout.DOOR
	var d: Vector2 = want - position
	_moving = d.length() > 1.0 and _stomp_t <= 0.0 and hold_t <= 0.0
	if _moving:
		var sp: float = speed * (1.25 if leaving and c.mood < 0 else 1.0)
		position += d.normalized() * minf(d.length(), sp * delta)
		_walk += delta * 10.0
		if absf(d.x) > 0.5:
			scale.x = -1.0 if d.x < 0.0 else 1.0
	elif c.state == Customer.State.ROLLING:
		scale.x = -1.0 if face_x < position.x - 1.0 else 1.0   # 기계 쪽을 본다
	queue_redraw()


## 얼굴: -1 화남, 0 실망, 1 보통, 2 기쁨.
func _face() -> int:
	if c.state == Customer.State.LEAVING:
		return 2 if c.mood > 0 else (-1 if c.mood < 0 else 1)
	if _act == "jump" or _act == "hop":
		return 2
	var k: float = c.hope / maxf(1.0, _hope_max)
	if k < 0.3:
		return 0
	return 1 if k < 1.1 else 2


func _draw() -> void:
	# 몸이 뜨는 높이(깡충·점프)와 처짐
	var lift: float = 0.0
	var sag: float = 0.0
	match _act:
		"hop":
			lift = roundf(sin((1.0 - _act_t / 0.35) * PI) * 4.0)
		"jump":
			lift = roundf(absf(sin((1.0 - _act_t / 1.2) * PI * 3.0)) * 9.0)
		"slump":
			sag = 2.0
	var shake: float = 0.0
	if _stomp_t > 0.0:
		shake = 1.0 if int(_t * 20.0) % 2 == 0 else -1.0
	var o := Vector2(shake, -lift)
	var face: int = _face()
	var happy_walk: bool = c.state == Customer.State.LEAVING and c.mood > 0 and _moving
	if happy_walk:
		o.y -= roundf(absf(sin(_t * 12.0)) * 2.0)
	var step: int = int(_walk) % 2 if _moving else 0
	if _stomp_t > 0.0:
		step = int(_t * 12.0) % 2
	draw_rect(Rect2(-7, -2, 14, 4), Color(0, 0, 0, 0.3 if lift < 3 else 0.18))   # 그림자는 땅에 남는다
	draw_rect(Rect2(Vector2(-5, -8 - step) + o, Vector2(4, 8 + step)), Color8(40, 36, 40))
	draw_rect(Rect2(Vector2(1, -8 - (1 - step)) + o, Vector2(4, 8 + (1 - step))), Color8(40, 36, 40))
	draw_rect(Rect2(Vector2(-7, -24 + sag) + o, Vector2(14, 17 - sag)), _coat)
	draw_rect(Rect2(Vector2(-7, -24 + sag) + o, Vector2(14, 2)), _coat.darkened(0.25))
	if c.kind == Customer.Kind.REGULAR:
		draw_rect(Rect2(Vector2(-7, -24 + sag) + o, Vector2(14, 4)), Color8(70, 150, 90))
	# 팔: 점프면 위로, 들고 가면 한 팔 위로
	var arm := _coat.darkened(0.15)
	if _act == "jump":
		draw_rect(Rect2(Vector2(-10, -32) + o, Vector2(3, 10)), arm)
		draw_rect(Rect2(Vector2(7, -32) + o, Vector2(3, 10)), arm)
	elif prize_color.a > 0.0 and c.state == Customer.State.LEAVING:
		draw_rect(Rect2(Vector2(7, -34) + o, Vector2(3, 12)), arm)
		draw_circle(Vector2(8, -38) + o, 4.0, prize_color)
		draw_rect(Rect2(Vector2(7, -40) + o, Vector2(1, 1)), Color(1, 1, 1, 0.8))
	else:
		draw_rect(Rect2(Vector2(-9, -22 + sag) + o, Vector2(2, 9)), arm)
		draw_rect(Rect2(Vector2(7, -22 + sag) + o, Vector2(2, 9)), arm)
	# 머리
	var hy: float = -34.0 + sag
	var skin: Color = SKIN_ANGRY if face == -1 else _skin
	draw_rect(Rect2(Vector2(-5, hy) + o, Vector2(10, 10)), skin)
	draw_rect(Rect2(Vector2(-5, hy - 1) + o, Vector2(10, 4)), _hair)
	var eye := Color8(30, 24, 24)
	match face:
		-1:   # 화남: 찌푸린 눈썹, 꾹 다문 입
			draw_rect(Rect2(Vector2(0, hy + 3) + o, Vector2(4, 1)), eye)
			draw_rect(Rect2(Vector2(1, hy + 4) + o, Vector2(2, 2)), eye)
			draw_rect(Rect2(Vector2(0, hy + 8) + o, Vector2(4, 1)), eye)
		0:    # 실망: 처진 눈, 내려간 입
			draw_rect(Rect2(Vector2(1, hy + 5) + o, Vector2(2, 1)), eye)
			draw_rect(Rect2(Vector2(0, hy + 8) + o, Vector2(1, 1)), eye)
			draw_rect(Rect2(Vector2(1, hy + 7) + o, Vector2(2, 1)), eye)
			draw_rect(Rect2(Vector2(3, hy + 8) + o, Vector2(1, 1)), eye)
		1:    # 보통
			draw_rect(Rect2(Vector2(1, hy + 4) + o, Vector2(2, 2)), eye)
			draw_rect(Rect2(Vector2(1, hy + 8) + o, Vector2(3, 1)), eye)
		_:    # 기쁨: 웃는 눈, 올라간 입
			draw_rect(Rect2(Vector2(1, hy + 4) + o, Vector2(2, 1)), eye)
			draw_rect(Rect2(Vector2(0, hy + 7) + o, Vector2(1, 1)), eye)
			draw_rect(Rect2(Vector2(1, hy + 8) + o, Vector2(2, 1)), eye)
			draw_rect(Rect2(Vector2(3, hy + 7) + o, Vector2(1, 1)), eye)
	if c.kind == Customer.Kind.THIEF:   # 눈만 보이는 복면, 살금살금
		draw_rect(Rect2(Vector2(-5, hy) + o, Vector2(10, 10)), Color8(36, 34, 44))
		draw_rect(Rect2(Vector2(0, hy + 4) + o, Vector2(4, 2)), Color8(236, 196, 160))
		draw_rect(Rect2(Vector2(1, hy + 4) + o, Vector2(1, 1)), Color8(20, 16, 16))
		draw_rect(Rect2(Vector2(-6, -22) + o, Vector2(6, 8)), Color8(110, 90, 60))   # 자루
	if c.vip:   # 검은 선글라스와 금빛 모자
		draw_rect(Rect2(Vector2(-1, hy + 3) + o, Vector2(6, 2)), Color8(16, 16, 18))
		draw_rect(Rect2(Vector2(-6, hy - 3) + o, Vector2(12, 3)), Color8(222, 176, 82))
		draw_rect(Rect2(Vector2(-4, hy - 8) + o, Vector2(8, 5)), Color8(222, 176, 82))
	if c.kind == Customer.Kind.INSPECTOR:
		draw_rect(Rect2(Vector2(-7, hy - 4) + o, Vector2(14, 3)), Color8(16, 16, 18))
		draw_rect(Rect2(Vector2(-5, hy - 10) + o, Vector2(10, 7)), Color8(16, 16, 18))
		draw_rect(Rect2(Vector2(4, -20) + o, Vector2(4, 6)), Color8(220, 220, 210))
	# 덧붙는 것: 땀(실망), 김(화남), 반짝임(대박)
	if _act == "slump":
		var k: float = 1.0 - _act_t / 0.7
		draw_rect(Rect2(Vector2(-7, hy + 1 + k * 6.0) + o, Vector2(2, 3)), Color(0.6, 0.8, 1.0, 1.0 - k))
	if face == -1:
		for i in 2:
			var ph: float = fmod(_t * 1.6 + i * 0.5, 1.0)
			draw_rect(Rect2(Vector2(-4 + i * 6, hy - 4 - ph * 8.0) + o, Vector2(2, 2)), Color(1, 1, 1, 0.6 * (1.0 - ph)))
	if _act == "jump":
		for i in 4:
			var a: float = _t * 4.0 + i * PI / 2.0
			var p := Vector2(cos(a), sin(a)) * 14.0 + Vector2(0, -26) + o
			draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(1.0, 0.9, 0.55, 0.9))
