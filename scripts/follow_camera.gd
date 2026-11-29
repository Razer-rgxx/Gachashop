class_name FollowCamera
extends Camera3D
## 3인칭 따라오는 카메라. 오른쪽 절반을 끌면 둘러본다(PC는 마우스 오른쪽 끌기). 손맛: TplCameraKick를 자식으로 붙인다.

@export var distance: float = 7.0
@export var height: float = 1.4
@export var pitch_deg: float = -24.0
@export var follow: float = 10.0
@export var drag_speed: float = 0.006

var target: Node3D
var yaw: float = 0.0
var _pitch: float = 0.0
var _finger: int = -1
var _focus: Vector3 = Vector3.ZERO


func _ready() -> void:
	_pitch = deg_to_rad(pitch_deg)
	if target:
		_focus = target.global_position


func _input(ev: InputEvent) -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		if t.pressed and _finger < 0 and t.position.x >= vp.x * 0.5 and t.position.y < vp.y * 0.72:
			_finger = t.index
		elif not t.pressed and t.index == _finger:
			_finger = -1
	elif ev is InputEventScreenDrag and (ev as InputEventScreenDrag).index == _finger:
		var r: Vector2 = (ev as InputEventScreenDrag).relative
		yaw -= r.x * drag_speed
		_pitch = clampf(_pitch - r.y * drag_speed, deg_to_rad(-70), deg_to_rad(-5))


func _process(delta: float) -> void:
	if target == null:
		return
	_focus = _focus.lerp(target.global_position, 1.0 - exp(-follow * delta))
	var pivot: Vector3 = _focus + Vector3(0, height, 0)
	var back := Vector3(sin(yaw) * cos(_pitch), -sin(_pitch), cos(yaw) * cos(_pitch))
	global_position = pivot + back * distance
	look_at(pivot, Vector3.UP)
