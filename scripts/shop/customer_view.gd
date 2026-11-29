class_name CustomerView
extends Node3D
## 손님 한 명의 몸(기본 도형). 규칙의 Customer 상태를 따라 문 → 줄 자리 → 문으로 걷는다. 검사관은 검은 외투에 모자.

var c: Customer
var queue_spot: Vector3 = ShopLayout.QUEUE[0]
var speed: float = 2.6
var _body: MeshInstance3D
var _bob: float = 0.0


func setup(customer: Customer) -> void:
	c = customer
	position = ShopLayout.DOOR
	var col: Color = Color(0.55, 0.5, 0.42)
	match c.kind:
		Customer.Kind.REGULAR:
			col = Color(0.35, 0.55, 0.4)
		Customer.Kind.INSPECTOR:
			col = Color(0.08, 0.08, 0.1)
	var tint := RandomNumberGenerator.new()   # 꾸밈용(손님마다 옷 색 조금씩)
	tint.seed = c.id
	if c.kind == Customer.Kind.GUEST:
		col = Color.from_hsv(tint.randf(), 0.35, 0.55)
	_body = MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.28
	cm.height = 1.5
	_body.mesh = cm
	_body.position.y = 0.75
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	_body.material_override = m
	add_child(_body)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.2
	hm.height = 0.4
	head.mesh = hm
	head.position.y = 1.62
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.85, 0.7, 0.58)
	head.material_override = skin
	add_child(head)
	if c.kind == Customer.Kind.INSPECTOR:
		var hat := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.17
		cy.bottom_radius = 0.26
		cy.height = 0.22
		hat.mesh = cy
		hat.position.y = 1.86
		var hm2 := StandardMaterial3D.new()
		hm2.albedo_color = Color(0.05, 0.05, 0.06)
		hat.material_override = hm2
		add_child(hat)


func _process(delta: float) -> void:
	if c == null:
		return
	var want: Vector3 = queue_spot
	if c.state == Customer.State.LEAVING or c.state == Customer.State.GONE:
		want = ShopLayout.DOOR
	var d: Vector3 = want - position
	d.y = 0.0
	if d.length() > 0.05:
		var step: float = minf(d.length(), speed * delta)
		position += d.normalized() * step
		look_at(position + d.normalized(), Vector3.UP)   # 앞(-z)이 가는 쪽
		_bob += delta * 10.0
		_body.position.y = 0.75 + absf(sin(_bob)) * 0.05
	else:
		_body.position.y = lerpf(_body.position.y, 0.75, 1.0 - exp(-10.0 * delta))
		var face: Vector3 = ShopLayout.MACHINE - position
		face.y = 0.0
		if face.length() > 0.1 and c.state == Customer.State.ROLLING:
			look_at(position + face.normalized(), Vector3.UP)
