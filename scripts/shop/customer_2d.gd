class_name Customer2D
extends Node2D
## 손님 한 명(픽셀 도형). 규칙의 Customer 상태를 따라 문 → 줄 자리 → 문으로 걷는다. position = 발.
## 하얀 몸에 검은 테두리(PersonArt). 단골은 장식(모자·리본 등)과 최애 인형 생각 풍선, 검사관은 검은 옷에 모자.
## 3일차: 글자 없이 몸으로 반응한다. 얼굴(입·눈썹)은 기대(hope)를 따라가고, 돌린 결과마다 몸짓이 하나 나온다:
## 꽝 = 어깨가 처지고 땀 한 방울, 괜찮음·귀함 = 작은 깡충, 진귀 이상 = 크게 뛰며 두 팔을 들고 반짝임.
## 떠날 때: 기분 좋으면 뽑은 것 중 가장 좋은 것을 머리 위로 들고 통통 걷고, 화나면 얼굴이 붉어져 발을 구르고 김이 난다.

const SKIN_ANGRY := Color8(220, 110, 90)

var c: Customer
var spot: Vector2 = ShopLayout.QUEUE[0]
var face_x: float = ShopLayout.MACHINE.x   ## 돌릴 때 바라보는 기계의 x
var speed: float = 70.0
var held: PrizeData = null   ## 들고 가는 인형(기분 좋게 떠날 때)
var look: StringName = &""   ## 단골 장식
var look_color: Color = Color.WHITE
var fav: PrizeData = null    ## 단골의 최애 인형(생각 풍선)
var _bubble_t: float = 0.0
const CAPSULE_AT := Vector2(0, -60)   ## 바꿔치기 캡슐 자리(발 기준)
var _pend: PrizeData = null
var _pend_col: Color = Color.WHITE
var _pend_secs: float = 1.0
var _heart: bool = false
var _walk: float = 0.0
var _moving: bool = false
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
	if c.kind == Customer.Kind.THIEF:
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


## 단골: 장식과 최애 인형(들어올 때 잠깐 생각 풍선).
func set_regular(look_id: StringName, col: Color, fav_prize: PrizeData) -> void:
	look = look_id
	look_color = col
	fav = fav_prize
	_bubble_t = 3.0


## 대박 캡슐이 머리 위에 뜬다(누르면 바꿔치기).
func show_pending(p: PrizeData, col: Color, secs: float) -> void:
	_pend = p
	_pend_col = col
	_pend_secs = secs


func hide_pending() -> void:
	_pend = null


## 최애 인형을 뽑았다: 하트 풍선과 큰 점프.
func fav_won() -> void:
	_heart = true
	_bubble_t = 3.0
	_act = "jump"
	_act_t = 1.2


## 떠난다. mood: 1 기분 좋음, -1 화남.
func leave(mood: int, best: PrizeData) -> void:
	if mood > 0 and best != null:
		held = best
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
	_bubble_t = maxf(0.0, _bubble_t - delta)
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
	var leaving: bool = c.state == Customer.State.LEAVING
	if leaving and c.mood > 0 and _moving:
		o.y -= roundf(absf(sin(_t * 12.0)) * 2.0)
	var step: int = int(_walk) % 2 if _moving else 0
	if _stomp_t > 0.0:
		step = int(_t * 12.0) % 2
	var arms: StringName = &"down"
	if _act == "jump":
		arms = &"up"
	elif held != null and leaving:
		arms = &"hold"
	var body: Color = PersonArt.WHITE
	var head: Color = PersonArt.WHITE
	if c.kind == Customer.Kind.THIEF:
		body = Color8(44, 40, 54)
		head = body
	if face == -1 and c.kind != Customer.Kind.THIEF:
		head = SKIN_ANGRY.lightened(0.35)
	if c.kind == Customer.Kind.HERO:
		PersonArt.hero_back(self, o, sag)
	PersonArt.draw(self, o, {"step": step, "sag": sag, "arms": arms, "body": body, "head": head}, lift)
	var hy: float = PersonArt.HEAD_Y + sag
	if c.kind == Customer.Kind.THIEF:   # 복면 사이로 눈만, 등에 자루
		draw_rect(Rect2(o + Vector2(-4, hy - 2), Vector2(10, 4)), Color8(250, 246, 236))
		draw_rect(Rect2(o + Vector2(-2, hy - 1), Vector2(1, 2)), PersonArt.K)
		draw_rect(Rect2(o + Vector2(3, hy - 1), Vector2(1, 2)), PersonArt.K)
		draw_rect(Rect2(o + Vector2(-13, -22), Vector2(7, 9)), PersonArt.K)
		draw_rect(Rect2(o + Vector2(-12, -21), Vector2(5, 7)), Color8(150, 120, 80))
	else:
		PersonArt.face(self, o, face, sag)
	if c.kind == Customer.Kind.INSPECTOR and fmod(_t + float(c.id) * 0.7, 4.0) < 0.9:   # 변장한 검사관: 가끔 수첩을 꺼내 적는다(유일한 단서)
		draw_rect(Rect2(o + Vector2(5, -22), Vector2(8, 10)), PersonArt.K)
		draw_rect(Rect2(o + Vector2(6, -21), Vector2(6, 8)), Color8(236, 230, 200))
		draw_rect(Rect2(o + Vector2(7, -19), Vector2(4, 1)), Color8(120, 120, 140))
		draw_rect(Rect2(o + Vector2(7, -17), Vector2(3, 1)), Color8(120, 120, 140))
		draw_rect(Rect2(o + Vector2(12, -24 + (int(_t * 8.0) % 2)), Vector2(1, 5)), Color8(60, 60, 70))   # 연필
	if c.vip:   # 선글라스와 금빛 모자
		draw_rect(Rect2(o + Vector2(-4, hy - 1), Vector2(10, 3)), PersonArt.K)
		draw_rect(Rect2(o + Vector2(-9, hy - 7), Vector2(18, 3)), PersonArt.K)
		draw_rect(Rect2(o + Vector2(-8, hy - 6), Vector2(16, 1)), Color8(222, 176, 82))
		draw_rect(Rect2(o + Vector2(-6, hy - 13), Vector2(12, 7)), PersonArt.K)
		draw_rect(Rect2(o + Vector2(-5, hy - 12), Vector2(10, 5)), Color8(222, 176, 82))
	if look != &"":
		PersonArt.deco(self, o, look, look_color, sag)
	if c.kind == Customer.Kind.HERO:
		PersonArt.hero_front(self, o, sag)
	elif c.kind == Customer.Kind.MINER:
		PersonArt.miner_front(self, o, sag)
	if c.kind == Customer.Kind.HERO or c.kind == Customer.Kind.MINER:
		if c.hireable and not leaving:   # 일자리를 찾는다: 머리 위 구인 쪽지(누르면 채용)
			var py: float = hy - 30.0 + roundf(sin(_t * 4.0) * 2.0)
			draw_rect(Rect2(o + Vector2(-7, py - 1), Vector2(14, 16)), PersonArt.K)
			draw_rect(Rect2(o + Vector2(-6, py), Vector2(12, 14)), Color8(244, 232, 196))
			for i in 3:
				draw_rect(Rect2(o + Vector2(-4, py + 3 + i * 3), Vector2(8 - (i % 2) * 3, 1)), Color8(120, 100, 80))
			draw_circle(o + Vector2(0, py), 2.0, Color8(220, 60, 60))   # 압정
			draw_rect(Rect2(o + Vector2(9, py + 2), Vector2(2, 6)), Color8(250, 210, 90))   # 느낌표
			draw_rect(Rect2(o + Vector2(9, py + 10), Vector2(2, 2)), Color8(250, 210, 90))
	if held != null and leaving:   # 뽑은 인형을 머리 위로
		PrizeArt.draw(self, held, o + Vector2(8, -46 + sag), 1)
	# 덧붙는 것: 땀(실망), 김(화남), 반짝임(대박)
	if _act == "slump":
		var k: float = 1.0 - _act_t / 0.7
		draw_rect(Rect2(o + Vector2(-9, hy - 3 + k * 6.0), Vector2(2, 3)), Color(0.6, 0.8, 1.0, 1.0 - k))
	if face == -1:
		for i in 2:
			var ph: float = fmod(_t * 1.6 + i * 0.5, 1.0)
			draw_rect(Rect2(o + Vector2(-4 + i * 6, hy - 9 - ph * 8.0), Vector2(2, 2)), Color(1, 1, 1, 0.6 * (1.0 - ph)))
	if _act == "jump":
		for i in 4:
			var a: float = _t * 4.0 + i * PI / 2.0
			var p := Vector2(cos(a), sin(a)) * 16.0 + Vector2(0, -24) + o
			draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(1.0, 0.9, 0.55, 0.9))
	# 대박 캡슐(바꿔치기 시간): 빛나는 캡슐과 줄어드는 고리
	if _pend != null and c.pending != &"":
		var left: float = clampf(1.0 - c.pending_t / maxf(0.01, _pend_secs), 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(scale.x, 1.0))
		var cp: Vector2 = (Vector2(o.x * scale.x, o.y) + CAPSULE_AT + Vector2(0, sin(_t * 10.0) * 1.5)).round()
		draw_circle(cp, 15.0, Color(_pend_col, 0.22))
		draw_arc(cp, 15.0, -PI / 2.0, -PI / 2.0 + TAU * left, 24, Color(1, 1, 1, 0.9), 2.0)
		draw_circle(cp, 9.0, PersonArt.K)
		draw_circle(cp, 8.0, _pend_col)
		draw_rect(Rect2(cp + Vector2(-8, 0), Vector2(16, 8)), Color(1, 1, 1, 0.9))
		draw_rect(Rect2(cp + Vector2(-8, 0), Vector2(16, 1)), PersonArt.K)
		draw_rect(Rect2(cp + Vector2(-4, -6), Vector2(2, 2)), Color(1, 1, 1, 0.8))
		if int(_t * 6.0) % 2 == 0:   # 누르라는 손가락 반짝
			draw_rect(Rect2(cp + Vector2(12, -14), Vector2(2, 2)), Color(1, 1, 1, 0.9))
			draw_rect(Rect2(cp + Vector2(-14, 10), Vector2(2, 2)), Color(1, 1, 1, 0.9))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 생각 풍선(단골의 최애 인형). 화면이 뒤집혀도 풍선은 바로 보이게 되돌려 그린다.
	if fav != null and _bubble_t > 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(scale.x, 1.0))
		PersonArt.bubble(self, Vector2(o.x * scale.x, o.y), fav, clampf(_bubble_t / 0.4, 0.0, 1.0), _heart)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
