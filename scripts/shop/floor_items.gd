class_name FloorItems
extends Node2D
## 바닥의 캡슐 껍데기(누르면 치운다)와 흘린 동전(누르면 줍는다). 자리는 꾸밈 랜덤으로 떨군 손님 곁에.
## 주우면 "+3원"이 떠오른다. 규칙은 id만 안다.

var _trash: Dictionary = {}   # id → [자리, 색]
var _coins: Dictionary = {}   # id → [자리, 액수, 나온 시각]
var _pops: Array = []         # [글, 자리, 남은 초, 색]
const FONT: Font = preload("res://assets/fonts/Galmuri11.ttf")
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()   # 꾸밈용


func _ready() -> void:
	_rng.seed = 99
	z_index = 1


func _spot(near: Vector2) -> Vector2:
	var p := near + Vector2(_rng.randf_range(-22, 22), _rng.randf_range(-4, 14))
	return Vector2(clampf(p.x, 16, 344), clampf(p.y, ShopLayout.FLOOR_TOP + 70, ShopLayout.FLOOR_BOTTOM - 8)).round()


func add_trash(id: int, near: Vector2, col: Color) -> void:
	_trash[id] = [_spot(near), col]


func add_coin(id: int, amount: int, near: Vector2) -> void:
	_coins[id] = [_spot(near), amount, _t]


func clear_all() -> void:
	_trash.clear()
	_coins.clear()


func pop(text: String, at: Vector2, col: Color) -> void:
	_pops.append([text, at, 1.0, col])


## 누른 자리의 것: {kind: trash|coin, id} 또는 빈 사전. 동전이 먼저(작으니 너그럽게 12px).
func hit(at: Vector2) -> Dictionary:
	for id in _coins:
		if (_coins[id][0] as Vector2).distance_to(at) <= 12.0:
			return {"kind": &"coin", "id": id}
	for id in _trash:
		if (_trash[id][0] as Vector2).distance_to(at) <= 12.0:
			return {"kind": &"trash", "id": id}
	return {}


func take(kind: StringName, id: int) -> Vector2:
	var d: Dictionary = _coins if kind == &"coin" else _trash
	var p: Vector2 = d[id][0] if d.has(id) else Vector2.ZERO
	d.erase(id)
	return p


func _process(delta: float) -> void:
	_t += delta
	for p in _pops:
		p[2] -= delta
	_pops = _pops.filter(func(p: Array) -> bool: return p[2] > 0.0)
	queue_redraw()


func _draw() -> void:
	for id in _trash:   # 반으로 갈라진 캡슐: 색 반쪽과 흰 반쪽
		var p: Vector2 = _trash[id][0]
		draw_rect(Rect2(p + Vector2(-5, -2), Vector2(5, 4)), _trash[id][1])
		draw_rect(Rect2(p + Vector2(1, -1), Vector2(5, 4)), Color(0.92, 0.92, 0.9))
		draw_rect(Rect2(p + Vector2(-4, -2), Vector2(2, 1)), Color(1, 1, 1, 0.6))
	for id in _coins:   # 반짝이며 통통
		var p: Vector2 = _coins[id][0]
		var age: float = _t - float(_coins[id][2])
		var hop: float = roundf(absf(sin(minf(age, 0.6) * 10.0)) * 6.0 * maxf(0.0, 1.0 - age * 1.6))
		var w: float = 4.0 if int(_t * 4.0) % 4 != 0 else 2.0
		draw_rect(Rect2(p + Vector2(-w, -4 - hop), Vector2(w * 2.0, 7)), Color8(230, 186, 70))
		draw_rect(Rect2(p + Vector2(-1, -3 - hop), Vector2(2, 5)), Color8(170, 120, 40))
	var font: Font = FONT
	for p in _pops:
		var k: float = 1.0 - float(p[2])
		draw_string(font, (p[1] as Vector2) + Vector2(-10, -14 - k * 16.0), p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(p[3], clampf(float(p[2]) * 2.0, 0.0, 1.0)))
