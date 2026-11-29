extends Node3D
## 베이스플레이트: 512m 회색 격자 바닥, 해·하늘, 시작 자리, 주인공, 따라오는 카메라, 가상 조이스틱·버튼, 시험용 상자·통.
## 템플릿(templates/)을 이어 둔 견본: 공격하면 물건 튀기·타격 빛·카메라 조임·멈춤 프레임·연쇄 숫자, 처음에 곳 이름과 안내 띠.
## 새 게임은 이 장면을 복사해 시작한다.

const SIZE: float = 512.0

var player: Player
var cam: FollowCamera
var stick: TouchStick
var _band: TplNoticeBand
var _combo: TplComboMeter
var _kick: TplPropKick
var _light: TplHitLight
var _ck: TplCameraKick
var _hits: int = 0


func _ready() -> void:
	TplButtonJuice.install(get_tree())
	_world()
	_props()
	player = Player.new()
	player.position = Vector3(0, 0.1, 0)
	add_child(player)
	cam = FollowCamera.new()
	cam.target = player
	add_child(cam)
	_ck = TplCameraKick.new()
	cam.add_child(_ck)
	_light = TplHitLight.new()
	add_child(_light)
	_kick = TplPropKick.new()
	add_child(_kick)
	_kick.setup(false)
	_hud()
	player.stick = stick
	player.attacked.connect(_on_attack)
	TplWebQuality.apply(self)


func _process(_delta: float) -> void:
	player.camera_yaw = cam.yaw


func _world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.32, 0.52, 0.82)
	sm.sky_horizon_color = Color(0.72, 0.8, 0.9)
	sm.ground_horizon_color = Color(0.72, 0.8, 0.9)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR   # 하늘빛이면 회색 바닥이 파랗게 보인다
	e.ambient_light_color = Color(0.62, 0.62, 0.64)
	e.ambient_light_energy = 0.55
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	var floor_body := StaticBody3D.new()
	floor_body.name = "Baseplate"
	add_child(floor_body)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SIZE, 1.0, SIZE)
	col.shape = box
	col.position.y = -0.5
	floor_body.add_child(col)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(SIZE, SIZE)
	mi.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/grid_floor.gdshader") as Shader
	mi.material_override = mat
	floor_body.add_child(mi)
	var spawn := MeshInstance3D.new()   # 시작 자리 판
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.1
	cyl.bottom_radius = 1.1
	cyl.height = 0.06
	spawn.mesh = cyl
	spawn.position.y = 0.03
	var sp := StandardMaterial3D.new()
	sp.albedo_color = Color(0.5, 0.43, 0.3)
	spawn.material_override = sp
	add_child(spawn)


func _props() -> void:
	var kinds: Array[StringName] = [&"barrel", &"crate", &"jar"]
	for i in 9:
		var a: float = i * TAU / 9.0
		TplPropKick.make(self, kinds[i % 3], Vector3(cos(a), 0, sin(a)) * 4.0 + Vector3(0, 0, -6), a)
	for i in 4:   # 올라가 볼 상자
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(3, 0.6 + i * 0.6, 3)
		c.shape = s
		b.add_child(c)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = s.size
		m.mesh = bm
		b.add_child(m)
		b.position = Vector3(8 + i * 3.0, s.size.y * 0.5, 4)
		add_child(b)


func _hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	stick = TouchStick.new()
	stick.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(stick)
	var pad := Control.new()
	pad.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pad.offset_left = -300
	pad.offset_top = -330
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(pad)
	var atk := TouchButton.make(pad, &"attack", "공격", 78.0)
	atk.position = Vector2(120, 120)
	var jmp := TouchButton.make(pad, &"jump", "점프", 52.0)
	jmp.position = Vector2(20, 30)
	_band = TplNoticeBand.make(hud, -400.0, 600.0, 44.0, 20)
	_combo = TplComboMeter.make(hud)
	TplAreaTitle.make(hud).show_title("베이스플레이트")
	_band.show_for("왼쪽 아래를 끌어 걷고, 오른쪽 위를 끌어 둘러본다", 4.0)


func _on_attack(at: Vector3, reach: float) -> void:
	_kick.kick(at, reach, 0.08)
	_light.flash(at, false)
	_ck.shake(0.15)
	_hits += 1
	if _hits % 3 == 0:
		_ck.pinch(4.0)
		TplHitStop.hit(get_tree(), 0.08, 0.05)
	_combo.bump(_hits, "", 1.6, 10)
