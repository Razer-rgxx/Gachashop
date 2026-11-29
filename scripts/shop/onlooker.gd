class_name Onlooker
extends Node2D
## 대박 구경꾼(화면만, 규칙 밖): 문에서 뛰어 들어와 당첨 손님 둘레에 서서 깡충거리며 환호하고, 시간이 되면 나간다.

var target: Vector2 = Vector2.ZERO
var stay: float = 3.0
var _t: float = 0.0
var _leaving: bool = false
var _walk: float = 0.0


func setup(seed_value: int, to: Vector2, secs: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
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
	PersonArt.draw(self, o, {"step": int(_walk) % 2, "arms": &"up" if arrived else &"down", "glow": 0.6}, lift)
	PersonArt.face(self, o, 2 if arrived else 1)
