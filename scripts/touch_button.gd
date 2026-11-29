class_name TouchButton
extends Control
## 화면 둥근 버튼: 누르는 동안 그 행동(action)을 누른 것으로 한다(Input.action_press). 여러 손가락 동시에 된다.

@export var action: StringName = &"attack"
@export var label: String = "공격"
@export var radius: float = 70.0
@export var color: Color = Color(0.85, 0.7, 0.42)

var _finger: int = -1


static func make(parent: Node, p_action: StringName, p_label: String, r: float) -> TouchButton:
	var b := TouchButton.new()
	b.action = p_action
	b.label = p_label
	b.radius = r
	b.custom_minimum_size = Vector2(r, r) * 2.0
	b.size = b.custom_minimum_size
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	return b


func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		var inside: bool = (t.position - (global_position + size * 0.5)).length() <= radius
		if t.pressed and inside and _finger < 0:
			_finger = t.index
			Input.action_press(action)
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif not t.pressed and t.index == _finger:
			_finger = -1
			Input.action_release(action)
			queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var on: bool = _finger >= 0
	draw_circle(c, radius, Color(0, 0, 0, 0.45 if on else 0.3))
	draw_arc(c, radius, 0, TAU, 48, Color(color, 0.95 if on else 0.6), 3.0)
	var f: Font = get_theme_default_font()
	var fs: int = int(radius * 0.38)
	var w: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, c + Vector2(-w * 0.5, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.9))
