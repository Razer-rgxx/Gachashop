extends Node3D
## 가게 장면: 방(바닥·벽·문·카운터·표지판), 뽑기 기계, 손님들, 고정 카메라(위에서 비스듬히), HUD. 규칙은 30Hz로 돈다.

var data: GameData
var rules: ShopRules
var hud: ShopHud
var machine: MachineView
var cam: Camera3D
var _views: Dictionary = {}   # 손님 id → CustomerView
var _acc: float = 0.0
var _kick: TplCameraKick
var _light: TplHitLight


func _ready() -> void:
	TplButtonJuice.install(get_tree())
	data = GameData.load_default()
	rules = data.new_rules(int(Time.get_unix_time_from_system()))
	_room()
	machine = MachineView.new()
	machine.rules = rules
	machine.position = ShopLayout.MACHINE
	add_child(machine)
	cam = Camera3D.new()
	cam.fov = 52.0
	cam.position = Vector3(0, 11.0, 8.6)
	add_child(cam)
	cam.look_at(Vector3(0, 0.4, -0.6), Vector3.UP)
	_kick = TplCameraKick.new()
	cam.add_child(_kick)
	_light = TplHitLight.new()
	add_child(_light)
	hud = ShopHud.new()
	add_child(hud)
	hud.setup(rules)
	hud.next_day_pressed.connect(_start_day)
	rules.customer_arrived.connect(_on_arrived)
	rules.rolled.connect(_on_rolled)
	rules.jackpot.connect(_on_jackpot)
	rules.treasure_lost.connect(func(id: StringName) -> void: hud.band.show_for("가게의 보물을 잃었다 · " + (rules.prizes[id] as PrizeData).display_name, 3.5))
	rules.inspector_arrived.connect(func(_c: Customer) -> void: hud.band.show_for("검사관이 들어왔다. 기계까지 걸어오는 동안 확률을 되돌릴 수 있다", 4.0))
	rules.inspected.connect(func(caught: bool, fine: int) -> void:
		hud.band.show_for(("조작이 걸렸다 · 벌금 %d" % fine) if caught else "검사관이 고개를 끄덕이고 나갔다", 3.0))
	rules.day_ended.connect(func() -> void: hud.open_day_end())
	_start_day()
	TplWebQuality.apply(self)


func _start_day() -> void:
	for v in _views.values():
		(v as Node).queue_free()
	_views.clear()
	rules.start_day()
	hud.title.show_title("%d일째" % rules.day)


func _physics_process(delta: float) -> void:
	_acc += delta
	while _acc >= rules.dt:
		_acc -= rules.dt
		rules.step()
	_place_queue()


## 기계를 향한 줄: 걸어 들어오거나 돌리는 손님에게 도착 순서대로 자리를 준다.
func _place_queue() -> void:
	var i: int = 0
	for c in rules.customers:
		var v: CustomerView = _views.get(c.id)
		if v == null:
			continue
		if c.state == Customer.State.WALK_IN or c.state == Customer.State.ROLLING:
			v.queue_spot = ShopLayout.QUEUE[mini(i, ShopLayout.QUEUE.size() - 1)]
			i += 1
	for id in _views.keys():
		var v: CustomerView = _views[id]
		if v.c.state == Customer.State.GONE or (v.c.state == Customer.State.LEAVING and v.position.distance_to(ShopLayout.DOOR) < 0.1):
			v.queue_free()
			_views.erase(id)


func _on_arrived(c: Customer) -> void:
	var v := CustomerView.new()
	add_child(v)
	v.setup(c)
	_views[c.id] = v


func _on_rolled(_c: Customer, grade: int, _id: StringName) -> void:
	machine.spin()
	if grade >= 1:
		_light.flash(ShopLayout.MACHINE + Vector3(0, 1.6, 0.6), grade >= 3, 0.6 + 0.2 * grade, rules.data.grade_colors[grade])


func _on_jackpot(_c: Customer, grade: int, id: StringName) -> void:
	_kick.shake(0.2 + 0.1 * grade)
	_kick.pinch(3.0 + grade)
	TplHitStop.hit(get_tree(), 0.25, 0.25 + 0.1 * grade)
	hud.band.show_for("손님이 %s · %s을(를) 뽑았다" % [rules.data.grade_names[grade], (rules.prizes[id] as PrizeData).display_name], 3.0)


func _room() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.025, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.42, 0.38)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var lamp := OmniLight3D.new()   # 천장의 따뜻한 전구 하나
	lamp.light_color = Color(1.0, 0.78, 0.55)
	lamp.light_energy = 2.4
	lamp.omni_range = 12.0
	lamp.shadow_enabled = true
	lamp.position = Vector3(0, 4.2, -0.5)
	add_child(lamp)
	var W: float = ShopLayout.ROOM.x
	var D: float = ShopLayout.ROOM.y
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.2, 0.14)
	wood.roughness = 0.8
	_box(Vector3(W, 0.1, D), Vector3(0, -0.05, 0), wood)
	var wall := StandardMaterial3D.new()
	wall.albedo_color = Color(0.32, 0.28, 0.24)
	wall.roughness = 0.95
	_box(Vector3(W, 3.2, 0.2), Vector3(0, 1.6, -D / 2.0), wall)
	_box(Vector3(0.2, 3.2, D), Vector3(-W / 2.0, 1.6, 0), wall)
	_box(Vector3(0.2, 3.2, D), Vector3(W / 2.0, 1.6, 0), wall)
	var door := StandardMaterial3D.new()   # 문(아래쪽 벽의 열린 자리, 바깥 골목은 어둡다)
	door.albedo_color = Color(0.2, 0.16, 0.12)
	_box(Vector3(W / 2.0 - 0.8, 0.9, 0.2), Vector3(-(W / 4.0 + 0.4), 0.45, D / 2.0), door)
	_box(Vector3(W / 2.0 - 0.8, 0.9, 0.2), Vector3(W / 4.0 + 0.4, 0.45, D / 2.0), door)
	var counter := StandardMaterial3D.new()
	counter.albedo_color = Color(0.42, 0.27, 0.16)
	counter.roughness = 0.6
	_box(Vector3(1.0, 1.0, 3.0), ShopLayout.COUNTER + Vector3(0, 0.5, 0), counter)
	var sign_mat := StandardMaterial3D.new()   # 표지판(확률은 HUD 창에 보인다: 세계에 글자를 띄우지 않는다)
	sign_mat.albedo_color = Color(0.85, 0.8, 0.65)
	sign_mat.emission_enabled = true
	sign_mat.emission = Color(0.9, 0.75, 0.5)
	sign_mat.emission_energy_multiplier = 0.25
	_box(Vector3(1.4, 1.0, 0.05), ShopLayout.SIGN, sign_mat)


func _box(size: Vector3, at: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = at
	mi.material_override = m
	add_child(mi)
