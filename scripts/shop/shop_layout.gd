class_name ShopLayout
extends RefCounted
## 가게 화면 자리(픽셀, 360 × 640 화면). 위 0~56은 HUD, 아래 572~640은 단추.

const SCREEN: Vector2 = Vector2(360, 640)
const WALL_TOP: float = 56.0
const FLOOR_TOP: float = 176.0
## 바닥 끝과 문: 화면이 긴 폰(20:9 등)에서는 아래로 늘어난다(fit).
static var FLOOR_BOTTOM: float = 566.0
static var DOOR: Vector2 = Vector2(180, 590)   ## 문 밖(여기서 나타나고 사라진다)
const MACHINE: Vector2 = Vector2(180, 232)     ## 기계 받침 아래 가운데
const COUNTER: Rect2 = Rect2(296, 270, 44, 120)
const SIGN: Rect2 = Rect2(30, 92, 70, 52)
const LAMP: Vector2 = Vector2(180, 70)
## 기계 앞 줄 자리(앞에서부터, 발 위치).
const QUEUE: Array[Vector2] = [Vector2(180, 288), Vector2(146, 318), Vector2(214, 330), Vector2(160, 362), Vector2(202, 388), Vector2(176, 420)]


## 화면 높이에 맞춘다(아래 단추 띠 74px 위까지 바닥).
static func fit(screen_h: float) -> void:
	FLOOR_BOTTOM = maxf(566.0, screen_h - 74.0)
	DOOR = Vector2(180, FLOOR_BOTTOM + 24.0)


## 기계 i(0부터)의 자리, 기계가 n대일 때.
static func machine_pos(i: int, n: int) -> Vector2:
	var xs: Array = [[180.0], [128.0, 232.0], [92.0, 180.0, 268.0]][clampi(n, 1, 3) - 1]
	return Vector2(xs[clampi(i, 0, xs.size() - 1)], MACHINE.y)


## 기계 i 앞(돌리는 손님이 서는 곳).
static func front_of(i: int, n: int) -> Vector2:
	return machine_pos(i, n) + Vector2(0, 56)


## 빈 기계를 기다리는 줄(앞에서부터).
const WAIT: Array[Vector2] = [Vector2(180, 346), Vector2(156, 366), Vector2(204, 378), Vector2(168, 398), Vector2(196, 416), Vector2(176, 436), Vector2(150, 452)]
const SHOWCASE: Rect2 = Rect2(16, 190, 54, 34)


## 기다리는 줄: 기계 앞에서 문 쪽으로 곧게 한 줄(2026-11-29 사용자). 바닥 끝을 넘으면 마지막 자리에 겹친다.
static func wait_spot(i: int) -> Vector2:
	var y: float = 338.0 + 19.0 * i
	return Vector2(180, minf(y, FLOOR_BOTTOM - 8.0))
