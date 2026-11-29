class_name StreetWindow
extends Node2D
## 뒤 벽의 창문 너머 골목(소문 표시, 3일차): 평판과 손님이 오는 빠르기만큼 지나가는 사람 그림자가 늘고,
## 평판이 높으면 몇은 멈춰 가게 안을 들여다본다. 낮으면 거의 아무도 안 지나간다. 글자는 쓰지 않는다.

const RECT: Rect2 = Rect2(236, 122, 100, 44)

var rules: ShopRules
var _walkers: Array = []   # [x, 빠르기, 멈춤 남은 초, 키]
var _rng := RandomNumberGenerator.new()   # 꾸밈용
var _spawn: float = 0.0


func _ready() -> void:
	_rng.seed = 5


func _process(delta: float) -> void:
	if rules == null:
		return
	var rate: float = rules.arrive_rate() * 8.0   # 손님보다 지나가는 사람이 훨씬 많다
	_spawn += rate * delta
	if _spawn >= 1.0 and _walkers.size() < 7:
		_spawn = 0.0
		var dir: float = 1.0 if _rng.randf() < 0.5 else -1.0
		_walkers.append([RECT.position.x - 8.0 if dir > 0.0 else RECT.end.x + 8.0, dir * _rng.randf_range(14.0, 24.0), 0.0, _rng.randi_range(14, 18), false])
	var curious: float = clampf((rules.reputation - 40.0) / 50.0, 0.0, 0.8)
	for w in _walkers:
		if w[2] > 0.0:
			w[2] -= delta
			continue
		var before: float = w[0]
		w[0] += w[1] * delta
		var mid: float = RECT.get_center().x
		if not w[4] and (before - mid) * (w[0] - mid) <= 0.0:
			w[4] = true
			if _rng.randf() < curious:
				w[2] = _rng.randf_range(0.8, 2.0)   # 멈춰 들여다본다
	_walkers = _walkers.filter(func(w: Array) -> bool: return w[0] > RECT.position.x - 12.0 and w[0] < RECT.end.x + 12.0)
	queue_redraw()


func _draw() -> void:
	var r: Rect2 = RECT
	draw_rect(r.grow(3), Color8(86, 54, 34))
	draw_rect(r, Color8(28, 30, 44))                                     # 밤 골목
	draw_rect(Rect2(r.position.x, r.end.y - 10, r.size.x, 10), Color8(40, 38, 46))   # 맞은편 길
	draw_rect(Rect2(r.position.x + 70, r.position.y + 6, 8, 10), Color8(200, 170, 90, 120))   # 맞은편 창 불빛
	for w in _walkers:
		var x: float = roundf(w[0])
		if x < r.position.x - 4 or x > r.end.x + 4:
			continue
		var h: int = w[3]
		var col := Color8(12, 12, 18)
		var top: float = r.end.y - 4 - h
		var left: float = clampf(x - 3, r.position.x, r.end.x)
		var right: float = clampf(x + 3, r.position.x, r.end.x)
		if right > left:
			draw_rect(Rect2(left, top + 5, right - left, h - 5), col)
		var hl: float = clampf(x - 2, r.position.x, r.end.x)
		var hr: float = clampf(x + 2, r.position.x, r.end.x)
		if hr > hl:
			draw_rect(Rect2(hl, top, hr - hl, 5), col)
	# 창살과 유리 빛
	draw_rect(Rect2(r.position.x + r.size.x / 2.0 - 1, r.position.y, 2, r.size.y), Color8(86, 54, 34))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y / 2.0 - 1, r.size.x, 2), Color8(86, 54, 34))
	draw_rect(Rect2(r.position.x + 4, r.position.y + 3, 10, 2), Color(1, 1, 1, 0.12))
