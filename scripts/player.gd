class_name Player
extends CharacterBody3D
## 베이스플레이트 주인공(자리 채움): 캡슐 몸, 카메라 기준 이동, 점프, 공격(앞에 휘두름 신호).
## 손맛 수치는 여기 @export에 모아 둔다.

signal attacked(at: Vector3, reach: float)

@export var speed: float = 6.0
@export var accel: float = 40.0
@export var jump_speed: float = 6.5
@export var gravity: float = 20.0
@export var attack_reach: float = 2.2
@export var attack_cooldown: float = 0.35
@export var turn_speed: float = 14.0

var stick: TouchStick
var camera_yaw: float = 0.0
var _cd: float = 0.0
var _body: Node3D


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)
	_body = Node3D.new()
	add_child(_body)
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.4
	cm.height = 1.8
	mi.mesh = cm
	mi.position.y = 0.9
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.45, 0.85)
	mi.material_override = m
	_body.add_child(mi)
	var nose := MeshInstance3D.new()   # 앞을 알 수 있게
	var bm := BoxMesh.new()
	bm.size = Vector3(0.25, 0.15, 0.3)
	nose.mesh = bm
	nose.position = Vector3(0, 1.45, -0.42)
	_body.add_child(nose)


func _physics_process(delta: float) -> void:
	var v2: Vector2 = stick.vector() if stick else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir := Vector3(v2.x, 0, v2.y).rotated(Vector3.UP, camera_yaw)
	var want := dir * speed
	velocity.x = move_toward(velocity.x, want.x, accel * delta)
	velocity.z = move_toward(velocity.z, want.z, accel * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_speed
	move_and_slide()
	if dir.length() > 0.05:
		var target: float = atan2(-dir.x, -dir.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, target, 1.0 - exp(-turn_speed * delta))
	_cd -= delta
	if Input.is_action_pressed("attack") and _cd <= 0.0:
		_cd = attack_cooldown
		var fwd: Vector3 = -_body.global_transform.basis.z
		attacked.emit(global_position + fwd * attack_reach * 0.6 + Vector3(0, 0.8, 0), attack_reach)


func facing() -> Vector3:
	return -_body.global_transform.basis.z
