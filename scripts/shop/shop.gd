extends Node2D
## 가게 장면(2D 픽셀, 360 × 640): 방, 뽑기 기계, 손님들, HUD. 규칙은 30Hz로 돈다.

var data: GameData
var rules: ShopRules
var hud: ShopHud
var machine: Machine2D
var cam: Camera2D
var _people: Node2D
var _views: Dictionary = {}   # 손님 id → Customer2D
var _acc: float = 0.0
var _machine_glow: Glow
var _shake: float = 0.0
var _shake_rng := RandomNumberGenerator.new()   # 꾸밈용


func _ready() -> void:
	TplButtonJuice.install(get_tree())
	data = GameData.load_default()
	rules = data.new_rules(int(Time.get_unix_time_from_system()))
	RenderingServer.set_default_clear_color(Color8(16, 12, 14))
	cam = Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(cam)
	add_child(RoomView.new())
	var street := StreetWindow.new()
	street.rules = rules
	add_child(street)
	Glow.make(self, ShopLayout.LAMP + Vector2(0, 120), 230.0, Color(1.0, 0.75, 0.45, 0.22))
	_machine_glow = Glow.make(self, ShopLayout.MACHINE + Vector2(0, -60), 90.0, Color(1.0, 0.7, 0.45, 0.18))
	_people = Node2D.new()
	_people.y_sort_enabled = true
	add_child(_people)
	machine = Machine2D.new()
	machine.rules = rules
	machine.position = ShopLayout.MACHINE
	_people.add_child(machine)
	hud = ShopHud.new()
	add_child(hud)
	hud.setup(rules)
	hud.next_day_pressed.connect(_start_day)
	rules.customer_arrived.connect(_on_arrived)
	rules.rolled.connect(_on_rolled)
	rules.jackpot.connect(_on_jackpot)
	rules.customer_left.connect(_on_left)
	rules.treasure_lost.connect(func(id: StringName) -> void: hud.band.show_for("가게의 보물을 잃었다 · " + (rules.prizes[id] as PrizeData).display_name, 3.5))
	rules.inspector_arrived.connect(func(_c: Customer) -> void: hud.band.show_for("검사관이 들어왔다! 확률을 되돌릴까?", 4.0))
	rules.inspected.connect(func(caught: bool, fine: int) -> void:
		hud.band.show_for(("조작이 걸렸다 · 벌금 %d" % fine) if caught else "검사관이 고개를 끄덕이고 나갔다", 3.0))
	rules.day_ended.connect(func() -> void: hud.open_day_end())
	_start_day()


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


func _process(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 3.0)
	var a: float = _shake * _shake * 6.0
	cam.offset = Vector2(roundf(_shake_rng.randf_range(-a, a)), roundf(_shake_rng.randf_range(-a, a)))


func _place_queue() -> void:
	var i: int = 0
	for c in rules.customers:
		var v: Customer2D = _views.get(c.id)
		if v == null:
			continue
		if c.state == Customer.State.WALK_IN or c.state == Customer.State.ROLLING:
			v.spot = ShopLayout.QUEUE[mini(i, ShopLayout.QUEUE.size() - 1)]
			i += 1
	for id in _views.keys():
		var v: Customer2D = _views[id]
		if v.c.state == Customer.State.GONE or (v.c.state == Customer.State.LEAVING and v.position.distance_to(ShopLayout.DOOR) < 1.0):
			v.queue_free()
			_views.erase(id)


func _on_arrived(c: Customer) -> void:
	var v := Customer2D.new()
	_people.add_child(v)
	v.setup(c, rules.data.hope_start)
	_views[c.id] = v


func _on_rolled(c: Customer, grade: int, _id: StringName) -> void:
	machine.spin()
	var v: Customer2D = _views.get(c.id)
	if v:
		v.react(grade)
	if grade >= 1:
		_machine_glow.flash(rules.data.grade_colors[grade], 0.25 + 0.12 * grade, 0.35 + 0.1 * grade)


func _on_jackpot(_c: Customer, grade: int, id: StringName) -> void:
	_shake = minf(1.2, 0.5 + 0.15 * grade)
	TplHitStop.hit(get_tree(), 0.25, 0.25 + 0.1 * grade)
	hud.band.show_for("%s · %s" % [rules.data.grade_names[grade], (rules.prizes[id] as PrizeData).display_name], 3.0)


func _on_left(c: Customer, mood: int) -> void:
	var v: Customer2D = _views.get(c.id)
	if v == null:
		return
	var best := Color(0, 0, 0, 0)
	if c.best > 0:
		best = rules.data.grade_colors[c.best]
	v.leave(mood, best)
