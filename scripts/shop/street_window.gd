class_name StreetWindow
extends Node2D
## 뒤 벽의 창문 너머 골목(소문 표시, 3일차): 평판과 손님이 오는 빠르기만큼 지나가는 사람 그림자가 늘고,
## 평판이 높으면 몇은 멈춰 가게 안을 들여다본다. 낮으면 거의 아무도 안 지나간다. 글자는 쓰지 않는다.

const RECT: Rect2 = Rect2(226, 112, 112, 58)

var rules: ShopRules
var _walkers: Array = []   # [x, 빠르기, 멈춤 남은 초, 키]
var _rng := RandomNumberGenerator.new()   # 꾸밈용
var _spawn: float = 0.0
var _t: float = 0.0
var _fx_rng := RandomNumberGenerator.new()   # 꾸밈용(번쩍임 자리)


func _ready() -> void:
	_rng.seed = 5


func _process(delta: float) -> void:
	_t += delta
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
	_draw_spill(r)
	draw_rect(r.grow(3), Color8(86, 54, 34))
	draw_rect(r, Color8(28, 30, 44))                                     # 밤 골목
	draw_rect(Rect2(r.position.x, r.end.y - 10, r.size.x, 10), Color8(40, 38, 46))   # 맞은편 길
	draw_rect(Rect2(r.position.x + 78, r.position.y + 8, 10, 12), Color8(200, 170, 90, 120))   # 맞은편 창 불빛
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
	_draw_event(r)
	# 창살과 유리 빛
	draw_rect(Rect2(r.position.x + r.size.x / 2.0 - 1, r.position.y, 2, r.size.y), Color8(86, 54, 34))
	draw_rect(Rect2(r.position.x, r.position.y + r.size.y / 2.0 - 1, r.size.x, 2), Color8(86, 54, 34))
	draw_rect(Rect2(r.position.x + 4, r.position.y + 3, 10, 2), Color(1, 1, 1, 0.12))



## 오늘의 사건이 창밖에 보인다(2026-11-29 사용자). 글자 없이 모양으로만.
func _ev() -> StringName:
	return rules.event.id if rules and rules.event else &""


func _clip(r: Rect2, rr: Rect2) -> Rect2:
	return rr.intersection(r)


func _draw_event(r: Rect2) -> void:
	match _ev():
		&"rain":   # 어두운 하늘, 비스듬한 빗줄기, 길에 고인 물
			draw_rect(r, Color(0.22, 0.25, 0.32, 0.55))
			for i in 40:
				var x: float = r.position.x + fmod(i * 17.3 + _t * 40.0, r.size.x + 10.0) - 5.0
				var y: float = r.position.y + fmod(i * 11.7 + _t * 120.0, r.size.y)
				var a := Vector2(x, y).round()
				if r.has_point(a) and r.has_point(a + Vector2(-2, 5)):
					draw_line(a, a + Vector2(-2, 5), Color(0.8, 0.88, 1.0, 0.9), 1.0)
			draw_rect(Rect2(r.position.x + 10, r.end.y - 4, 40, 2), Color(0.5, 0.6, 0.8, 0.35))
		&"festival":   # 줄 등불(흔들림), 꽃가루
			var cols: Array = [Color8(240, 90, 70), Color8(250, 200, 80), Color8(110, 200, 120), Color8(120, 170, 250)]
			for i in 8:
				var x: float = r.position.x + 6 + i * 12
				var y: float = r.position.y + 6 + absf(sin(i * 0.9)) * 4.0 + sin(_t * 2.0 + i) * 1.0
				draw_rect(Rect2(Vector2(x, y).round(), Vector2(5, 6)), cols[i % 4])
				draw_rect(Rect2(Vector2(x + 1, y + 1).round(), Vector2(3, 4)), (cols[i % 4] as Color).lightened(0.4))
			draw_line(r.position + Vector2(0, 6), r.position + Vector2(r.size.x, 6), Color(0.2, 0.15, 0.1), 1.0)
			for i in 14:
				var p := Vector2(r.position.x + fmod(i * 23.0 + _t * 8.0, r.size.x), r.position.y + fmod(i * 7.0 + _t * 18.0, r.size.y)).round()
				draw_rect(Rect2(p, Vector2(1, 1)), cols[i % 4])
		&"rival":   # 맞은편 경쟁 가게: 붉고 푸른 간판이 번쩍, 그 앞에 몰린 그림자
			var shop := Rect2(r.position.x + 52, r.position.y + 4, 44, 26)
			draw_rect(shop, Color8(60, 40, 50))
			var on: bool = int(_t * 3.0) % 2 == 0
			draw_rect(Rect2(shop.position + Vector2(4, 3), Vector2(36, 6)), Color8(255, 70, 90) if on else Color8(80, 160, 255))
			draw_rect(Rect2(shop.position + Vector2(10, 13), Vector2(24, 13)), Color8(250, 220, 150, 140))
			for i in 3:
				draw_rect(Rect2(shop.position + Vector2(8 + i * 10, 16), Vector2(5, 14)), Color8(12, 12, 18))
		&"thief":   # 좀도둑이 들어오기 전: 창 모서리에 숨은 그림자와 반짝이는 눈
			if rules._thief_at >= 0.0:
				var x: float = r.position.x + 8 + sin(_t * 0.7) * 3.0
				draw_rect(Rect2(x, r.end.y - 22, 8, 18), Color8(8, 8, 12))
				draw_rect(Rect2(x - 1, r.end.y - 27, 10, 6), Color8(8, 8, 12))
				if fmod(_t, 2.5) > 0.2:
					draw_rect(Rect2(x + 2, r.end.y - 25, 1, 1), Color8(250, 240, 180))
					draw_rect(Rect2(x + 5, r.end.y - 25, 1, 1), Color8(250, 240, 180))
		&"celebrity":   # 검은 차, 사진기 번쩍임
			draw_rect(Rect2(r.position.x + 40, r.end.y - 14, 40, 10), Color8(14, 14, 18))
			draw_rect(Rect2(r.position.x + 48, r.end.y - 19, 22, 6), Color8(14, 14, 18))
			draw_rect(Rect2(r.position.x + 50, r.end.y - 18, 8, 4), Color8(90, 110, 140))
			_fx_rng.seed = int(_t * 6.0)
			for i in 2:
				if _fx_rng.randf() < 0.5:
					var p := Vector2(_fx_rng.randf_range(r.position.x + 4, r.end.x - 4), _fx_rng.randf_range(r.position.y + 10, r.end.y - 12)).round()
					draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(1, 1, 1, 0.9))
					draw_rect(Rect2(p - Vector2(3, 0), Vector2(7, 1)), Color(1, 1, 1, 0.5))
		&"wholesale":   # 짐을 내리는 도매 트럭
			var tx: float = r.position.x + 30
			draw_rect(Rect2(tx, r.end.y - 22, 46, 18), Color8(200, 200, 190))
			draw_rect(Rect2(tx + 46, r.end.y - 16, 14, 12), Color8(70, 110, 160))
			draw_rect(Rect2(tx + 6, r.end.y - 4, 6, 3), Color8(20, 20, 24))
			draw_rect(Rect2(tx + 46, r.end.y - 4, 6, 3), Color8(20, 20, 24))
			for i in 3:
				draw_rect(Rect2(tx - 12 + (i % 2) * 6, r.end.y - 9 - (i / 2) * 6, 6, 6), Color8(170, 130, 80))
		&"rumor":   # 지나가는 사람 머리 위 말줄임(소문)
			for w in _walkers:
				var x: float = roundf(w[0])
				if x > r.position.x + 4 and x < r.end.x - 8 and fmod(_t + x * 0.1, 1.2) < 0.8:
					var y: float = r.end.y - 4 - w[3] - 6
					for k in 3:
						draw_rect(Rect2(x - 3 + k * 3, y, 2, 2), Color(1, 1, 1, 0.8))


## 창으로 들어온 빛이 바닥에 떨어진다(사건마다 색과 움직임이 다르다). 사람보다 아래에 그린다.
func _draw_spill(r: Rect2) -> void:
	var top: float = ShopLayout.FLOOR_TOP
	var pts := PackedVector2Array([Vector2(r.position.x + 4, top), Vector2(r.end.x - 4, top), Vector2(r.end.x - 26, top + 84), Vector2(r.position.x - 46, top + 84)])
	var col := Color(0.55, 0.6, 0.85, 0.05)
	match _ev():
		&"rain":
			col = Color(0.45, 0.55, 0.85, 0.12)
		&"festival":
			var cs: Array = [Color(1.0, 0.4, 0.3), Color(1.0, 0.8, 0.3), Color(0.4, 0.9, 0.5), Color(0.5, 0.7, 1.0)]
			col = cs[int(_t * 1.5) % 4]
			col.a = 0.13
		&"rival":
			col = Color(1.0, 0.3, 0.4, 0.13) if int(_t * 3.0) % 2 == 0 else Color(0.3, 0.6, 1.0, 0.13)
		&"celebrity":
			col = Color(0.9, 0.9, 1.0, 0.07)
		&"wholesale":
			col = Color(1.0, 0.85, 0.55, 0.1)
		&"thief":
			col = Color(0.4, 0.45, 0.6, 0.07)
	draw_colored_polygon(pts, col)
	# 창살 그림자
	var mid: float = r.position.x + r.size.x / 2.0
	draw_line(Vector2(mid, top), Vector2(mid - 36, top + 84), Color(0, 0, 0, 0.12), 2.0)
	match _ev():
		&"rain":   # 유리를 타고 흐르는 물 그림자
			for i in 7:
				var f: float = fmod(i * 0.37 + _t * 0.5, 1.0)
				var x: float = lerpf(r.position.x + 6 + i * 14, r.position.x - 30 + i * 12, f)
				draw_rect(Rect2(Vector2(x, top + 6 + f * 74).round(), Vector2(1, 4)), Color(0.1, 0.12, 0.2, 0.25))
		&"thief":   # 창 앞을 서성이는 그림자가 바닥에 길게
			if rules._thief_at >= 0.0:
				var x: float = r.position.x + 8 + sin(_t * 0.7) * 3.0
				draw_colored_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + 8, top), Vector2(x - 20, top + 60), Vector2(x - 30, top + 60)]), Color(0, 0, 0, 0.28))
		&"celebrity":   # 사진기 번쩍임이 가게 안까지 들어온다
			_fx_rng.seed = int(_t * 6.0)
			if _fx_rng.randf() < 0.35:
				draw_colored_polygon(pts, Color(1, 1, 1, 0.22))
