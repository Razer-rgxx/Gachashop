class_name TouchStick
extends Control
## 가상 조이스틱(왼쪽 아래 절반 어디든 누르면 그 자리에 생긴다). value(-1~1, 위가 -y)를 읽는다.
## 키보드 move_* 행동도 같이 읽어 PC에서 시험할 수 있다(vector()).

@export var radius: float = 110.0
@export var dead: float = 0.12

var value: Vector2 = Vector2.ZERO
var _finger: int = -1
var _origin: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 조이스틱 + 키보드를 합친 이동 값.
func vector() -> Vector2:
	var k := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return k if k.length() > value.length() else value


func _input(ev: InputEvent) -> void:
	var vp: Vector2 = get_viewport_rect().size
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		if t.pressed and _finger < 0 and t.position.x < vp.x * 0.5 and t.position.y > vp.y * 0.35:
			_finger = t.index
			_origin = t.position
			_knob = t.position
			queue_redraw()
		elif not t.pressed and t.index == _finger:
			_finger = -1
			value = Vector2.ZERO
			queue_redraw()
	elif ev is InputEventScreenDrag and (ev as InputEventScreenDrag).index == _finger:
		var d: Vector2 = (ev as InputEventScreenDrag).position - _origin
		if d.length() > radius:
			d = d.normalized() * radius
		_knob = _origin + d
		var v: Vector2 = d / radius
		value = Vector2.ZERO if v.length() < dead else v
		queue_redraw()


func _draw() -> void:
	if _finger < 0:
		return
	var o: Vector2 = _origin - global_position
	draw_circle(o, radius, Color(0, 0, 0, 0.25))
	draw_arc(o, radius, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0)
	draw_circle(_knob - global_position, radius * 0.38, Color(1, 1, 1, 0.55))
