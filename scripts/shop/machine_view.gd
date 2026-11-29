class_name MachineView
extends Node3D
## 뽑기 기계(기본 도형): 받침, 유리 통, 그 안의 경품 공(등급 색, 보물은 빛남), 손잡이. 돌릴 때 손잡이가 돈다.

var rules: ShopRules
var _balls: Node3D
var _handle: Node3D
var _sig: String = ""
var _spin: float = 0.0


func _ready() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.45, 0.12, 0.1)
	dark.roughness = 0.5
	dark.metallic = 0.3
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.4, 1.1, 1.2)
	base.mesh = bm
	base.position.y = 0.55
	base.material_override = dark
	add_child(base)
	var glass := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.75
	gm.height = 1.5
	glass.mesh = gm
	glass.position.y = 1.85
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.8, 0.9, 1.0, 0.18)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.05
	gmat.metallic_specular = 1.0
	glass.material_override = gmat
	add_child(glass)
	_balls = Node3D.new()
	_balls.position.y = 1.55
	add_child(_balls)
	_handle = Node3D.new()
	_handle.position = Vector3(0, 0.65, 0.62)
	add_child(_handle)
	var knob := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 0.22
	km.bottom_radius = 0.22
	km.height = 0.1
	knob.mesh = km
	knob.rotation_degrees.x = 90
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.85, 0.68, 0.3)
	gold.metallic = 0.8
	gold.roughness = 0.3
	knob.material_override = gold
	_handle.add_child(knob)
	var bar := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.36, 0.06, 0.06)
	bar.mesh = bb
	bar.position.z = 0.07
	bar.material_override = gold
	_handle.add_child(bar)
	var glow := OmniLight3D.new()   # 기계 둘레 따뜻한 빛
	glow.light_color = Color(1.0, 0.7, 0.45)
	glow.light_energy = 1.2
	glow.omni_range = 4.0
	glow.position = Vector3(0, 2.4, 0.6)
	add_child(glow)


func spin() -> void:
	_spin = 1.0


func _process(delta: float) -> void:
	if _spin > 0.0:
		_spin = maxf(0.0, _spin - delta * 1.6)
		_handle.rotation.z -= delta * 9.0 * _spin
	if rules == null:
		return
	var sig: String = str(rules.stock)
	if sig != _sig:
		_sig = sig
		_rebuild()
	_balls.rotation.y += delta * 0.15


## 경품마다 공 하나. 좋은 등급일수록 위에, 보물은 스스로 빛난다.
func _rebuild() -> void:
	for c in _balls.get_children():
		c.queue_free()
	var items: Array = rules.stock.duplicate()
	items.sort_custom(func(a: StringName, b: StringName) -> bool: return (rules.prizes[a] as PrizeData).grade < (rules.prizes[b] as PrizeData).grade)
	var r := RandomNumberGenerator.new()   # 꾸밈용
	r.seed = 7
	for i in items.size():
		var p: PrizeData = rules.prizes[items[i]]
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.13 + 0.02 * p.grade
		sm.height = sm.radius * 2.0
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = rules.data.grade_colors[p.grade]
		m.roughness = 0.35
		if p.treasure:
			m.emission_enabled = true
			m.emission = rules.data.grade_colors[p.grade]
			m.emission_energy_multiplier = 1.6
		mi.material_override = m
		var a: float = r.randf() * TAU
		var rad: float = r.randf_range(0.0, 0.45)
		mi.position = Vector3(cos(a) * rad, -0.45 + float(i) / maxf(1.0, items.size()) * 0.7, sin(a) * rad)
		_balls.add_child(mi)
