class_name CoinFly
extends Node2D
## 번 돈이 위 돈 글자로 날아간다(화면만, 2026-11-29 "버는 맛"). 동전은 포물선으로 날아 닿으면 반짝.

const GOLD := Color8(244, 196, 64)
const DARK := Color8(170, 120, 30)

var _coins: Array = []   # [from, to, t(음수면 기다림), 길이]
var _sparks: Array = []  # [위치, 남은 초]
var landed: Callable = Callable()   ## 동전이 닿을 때마다(소리)


func _ready() -> void:
	z_index = 30


## n개를 조금씩 늦게 날린다.
func fly(from: Vector2, to: Vector2, n: int) -> void:
	for i in mini(n, 8):
		_coins.append([from + Vector2((i % 3 - 1) * 4, 0), to, -0.06 * i, 0.55 + 0.03 * i])


func _process(delta: float) -> void:
	for c in _coins:
		c[2] += delta
		if c[2] >= c[3]:
			_sparks.append([c[1], 0.25])
			if landed.is_valid():
				landed.call()
	_coins = _coins.filter(func(c: Array) -> bool: return c[2] < c[3])
	for s in _sparks:
		s[1] -= delta
	_sparks = _sparks.filter(func(s: Array) -> bool: return s[1] > 0.0)
	if not _coins.is_empty() or not _sparks.is_empty():
		queue_redraw()
	elif visible:
		queue_redraw()


func _draw() -> void:
	for c in _coins:
		if c[2] < 0.0:
			continue
		var k: float = c[2] / c[3]
		var e: float = k * k * (3.0 - 2.0 * k)
		var p: Vector2 = (c[0] as Vector2).lerp(c[1], e) + Vector2(0, -sin(k * PI) * 40.0)
		p = p.round()
		var w: float = 4.0 if int(c[2] * 16.0) % 2 == 0 else 2.0   # 돌며 반짝
		draw_rect(Rect2(p + Vector2(-w / 2.0 - 1, -3), Vector2(w + 2, 6)), DARK)
		draw_rect(Rect2(p + Vector2(-w / 2.0, -2), Vector2(w, 4)), GOLD)
	for s in _sparks:
		var a: float = s[1] / 0.25
		var p: Vector2 = s[0]
		for d in [Vector2(-5, 0), Vector2(4, 0), Vector2(0, -5), Vector2(0, 4)]:
			draw_rect(Rect2((p + d * (1.4 - a)).round(), Vector2(2, 2)), Color(1, 0.9, 0.5, a))
