class_name Machine2D
extends Node2D
## 뽑기 기계(픽셀 도형). position = 받침 아래 가운데. 붉은 받침, 동전 구멍, 손잡이(돌리면 돈다), 유리 통 속 경품 공(등급 색, 보물은 반짝).

const BODY := Color8(170, 46, 40)
const BODY_DARK := Color8(118, 30, 28)
const GOLD := Color8(222, 176, 82)

var rules: ShopRules
var _spin: float = 0.0
var _angle: float = 0.0
var _t: float = 0.0
var _balls: Array = []   # [위치, 색, 반지름, 보물]
var _sig: String = ""
var _rumble_t: float = 0.0
var _rumble_len: float = 1.0
var _heat: Color = Color(0, 0, 0, 0)   ## 통이 달아오르는 색(대박)
var _drain_t: float = 0.0              ## 보물을 잃은 뒤 잿빛으로 식는 시간
var _fx_rng := RandomNumberGenerator.new()   # 꾸밈용
var gauge: float = -1.0       ## 손잡이 게이지 바늘(0~1, 없으면 -1). shop이 정한다
var _judge: int = -1
var _judge_t: float = 0.0


## 손잡이 판정 결과를 잠깐 보인다(2 완벽, 1 좋음, 0 헛누름).
func judge(res: int) -> void:
	_judge = res
	_judge_t = 0.45


## 대박: secs 동안 떨리고 통이 color로 달아오른다.
func rumble(secs: float, color: Color) -> void:
	_rumble_t = secs
	_rumble_len = secs
	_heat = color


## 보물을 잃은 뒤: secs 동안 통이 잿빛으로 식는다.
func drain(secs: float) -> void:
	_drain_t = secs


func spin() -> void:
	_spin = 1.0


func _process(delta: float) -> void:
	_t += delta
	if _spin > 0.0:
		_spin = maxf(0.0, _spin - delta * 1.8)
		_angle += delta * 10.0 * _spin
	_rumble_t = maxf(0.0, _rumble_t - delta)
	_drain_t = maxf(0.0, _drain_t - delta)
	_judge_t = maxf(0.0, _judge_t - delta)
	if _rumble_t <= 0.0:
		_heat.a = maxf(0.0, _heat.a - delta * 1.5)
	if rules and str(rules.stock) != _sig:
		_sig = str(rules.stock)
		_layout()
	queue_redraw()


## 공 자리: 좋은 등급이 위로. 꾸밈 랜덤(시드 고정)으로 통 안에 흩는다.
func _layout() -> void:
	_balls.clear()
	var items: Array = rules.stock.duplicate()
	items.sort_custom(func(a: StringName, b: StringName) -> bool: return (rules.prizes[a] as PrizeData).grade < (rules.prizes[b] as PrizeData).grade)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in items.size():
		var p: PrizeData = rules.prizes[items[i]]
		var k: float = float(i) / maxf(1.0, float(items.size() - 1))
		var y: float = lerpf(-62.0, -96.0, k) + r.randf_range(-3, 3)
		var half: float = sqrt(maxf(0.0, 30.0 * 30.0 - pow(y + 86.0, 2.0))) - 6.0
		var x: float = r.randf_range(-half, half)
		_balls.append([Vector2(roundf(x), roundf(y)), rules.data.grade_colors[p.grade], 4.0 + p.grade * 0.6, p.treasure])


func _draw() -> void:
	draw_rect(Rect2(-34, -4, 72, 8), Color(0, 0, 0, 0.35))   # 그림자
	if _rumble_t > 0.0:   # 떨림: 점점 세게
		var k: float = 1.0 - _rumble_t / _rumble_len
		var a: float = roundf(1.0 + k * 2.0)
		draw_set_transform(Vector2(roundf(_fx_rng.randf_range(-a, a)), roundf(_fx_rng.randf_range(-a * 0.5, 0))))
	# 받침(꾸미기의 기계 색이 있으면 그 색)
	var body: Color = BODY
	if rules and rules.skin != &"" and rules.decor_defs.has(rules.skin):
		body = (rules.decor_defs[rules.skin] as DecorData).color
	draw_rect(Rect2(-30, -48, 60, 48), body.darkened(0.3))
	draw_rect(Rect2(-28, -48, 56, 44), body)
	draw_rect(Rect2(-30, -52, 60, 6), GOLD)
	draw_rect(Rect2(-12, -16, 24, 12), Color8(40, 18, 18))   # 경품 나오는 구멍
	draw_rect(Rect2(16, -40, 6, 3), Color8(40, 18, 18))      # 동전 구멍
	# 손잡이
	var hc := Vector2(-12, -32)
	draw_circle(hc, 7.0, GOLD)
	draw_set_transform(hc, _angle)
	draw_rect(Rect2(-9, -1.5, 18, 3), Color8(150, 110, 50))
	draw_set_transform(Vector2.ZERO)
	# 유리 통
	var c := Vector2(0, -84)
	draw_circle(c, 32.0, Color(0.75, 0.85, 1.0, 0.12))
	if _heat.a > 0.0:
		var k2: float = 1.0 - _rumble_t / maxf(0.01, _rumble_len) if _rumble_t > 0.0 else 1.0
		draw_circle(c, 31.0, Color(_heat, 0.45 * k2 * _heat.a))
	for b in _balls:
		var col: Color = b[1]
		if b[3]:   # 보물은 천천히 반짝인다
			col = col.lightened(0.25 + 0.25 * sin(_t * 3.0))
		draw_circle(c + Vector2(0, 86) + (b[0] as Vector2), b[2], col)
		draw_rect(Rect2(c + Vector2(0, 86) + (b[0] as Vector2) + Vector2(-2, -3), Vector2(2, 2)), Color(1, 1, 1, 0.6))
	draw_arc(c, 32.0, 0, TAU, 40, Color(0.85, 0.92, 1.0, 0.55), 2.0)
	draw_arc(c + Vector2(-10, -10), 16.0, PI * 1.05, PI * 1.45, 8, Color(1, 1, 1, 0.7), 2.0)   # 유리 빛
	draw_rect(Rect2(-8, -120, 16, 6), GOLD)   # 꼭지
	_draw_gauge()
	if _drain_t > 0.0:   # 잿빛
		draw_circle(c, 32.0, Color(0.15, 0.15, 0.17, 0.55 * minf(1.0, _drain_t)))
	draw_set_transform(Vector2.ZERO)


## 받침 아래 손잡이 게이지: 초록 = 좋음, 금 = 완벽, 흰 바늘이 왼쪽에서 오른쪽으로.
func _draw_gauge() -> void:
	if rules == null or (gauge < 0.0 and _judge_t <= 0.0):
		return
	var d: ShopData = rules.data
	var r := Rect2(-30, 4, 60, 7)
	var frame: Color = Color8(22, 18, 28)
	if _judge_t > 0.0:
		frame = [Color8(220, 90, 90), Color8(140, 220, 140), Color8(250, 210, 90)][clampi(_judge, 0, 2)]
	draw_rect(r.grow(1), frame)
	draw_rect(r, Color8(50, 44, 56))
	draw_rect(Rect2(r.position.x + r.size.x * d.nudge_lo, r.position.y, r.size.x * (d.nudge_hi - d.nudge_lo), r.size.y), Color8(80, 170, 100))
	draw_rect(Rect2(r.position.x + r.size.x * (d.nudge_center - d.nudge_perfect), r.position.y, maxf(2.0, r.size.x * d.nudge_perfect * 2.0), r.size.y), Color8(250, 210, 90))
	if gauge >= 0.0:
		var x: float = roundf(r.position.x + r.size.x * clampf(gauge, 0.0, 1.0))
		draw_rect(Rect2(x - 1, r.position.y - 2, 2, r.size.y + 4), Color.WHITE)
