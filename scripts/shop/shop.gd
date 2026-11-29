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
var _fx: JackpotFx
var sfx: ShopSfx
var _shake: float = 0.0
var _shake_rng := RandomNumberGenerator.new()   # 꾸밈용


func _ready() -> void:
	TplButtonJuice.install(get_tree())
	data = GameData.load_default()
	rules = data.new_rules(int(Time.get_unix_time_from_system()))
	SaveGame.load_into(rules)   # 저장이 있으면 이어 한다
	ShopLayout.fit(get_viewport_rect().size.y)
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
	sfx = ShopSfx.new()
	add_child(sfx)
	_fx = JackpotFx.new()
	_fx.sfx = sfx
	_fx.machine = machine
	_fx.people = _people
	add_child(_fx)
	_fx.finished.connect(_on_fx_done)
	hud = ShopHud.new()
	add_child(hud)
	hud.setup(rules)
	hud.next_day_pressed.connect(func() -> void:
		SaveGame.save(rules)
		_start_day())
	hud.restart_pressed.connect(func() -> void:
		SaveGame.wipe()
		get_tree().reload_current_scene())
	rules.reputation_changed.connect(func(dv: float, why: StringName) -> void: hud.rep.pop(dv, why))
	rules.regular_arrived.connect(func(c: Customer) -> void: _say("단골 %s이(가) 왔다" % c.regular_name, 2.5))
	rules.customer_arrived.connect(_on_arrived)
	rules.rolled.connect(_on_rolled)
	rules.jackpot.connect(_on_jackpot)
	rules.customer_left.connect(_on_left)
	rules.inspector_arrived.connect(func(_c: Customer) -> void:
		hud.show_inspector(rules.data.inspector_walk)
		_say("검사관이 들어왔다!", 2.5))
	rules.inspected.connect(func(caught: bool, fine: int) -> void:
		hud.hide_inspector()
		_say(("조작이 걸렸다 · 벌금 %d" % fine) if caught else "검사관이 고개를 끄덕이고 나갔다", 3.0))
	rules.day_ended.connect(func() -> void:
		hud.hide_inspector()
		SaveGame.save(rules)
		hud.open_day_end())
	_start_day()


func _start_day() -> void:
	for v in _views.values():
		(v as Node).queue_free()
	_views.clear()
	rules.start_day()
	hud.day_money0 = rules.money
	hud.day_rep0 = rules.reputation
	hud.title.show_title("%d일째" % rules.day)
	if rules.day == 1:   # 첫날 길잡이(띠에 하나씩)
		var tips: Array[String] = ["손님이 기계를 돌리면 돈이 들어온다", "확률: 표지판 몰래 실제 확률을 바꾼다", "가격: 싸면 손님이 많이 온다", "경품: 보물을 넣으면 손님이 몰리지만 잃을 수 있다", "평판 막대가 오른쪽일수록 손님이 많이 온다"]
		for i in tips.size():
			get_tree().create_timer(3.5 + i * 3.6).timeout.connect(func() -> void: _say(tips[i], 3.3))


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
	if c.kind == Customer.Kind.INSPECTOR:   # 규칙의 걸어오는 시간에 맞춰 천천히
		v.speed = ShopLayout.DOOR.distance_to(ShopLayout.QUEUE[0]) / rules.data.inspector_walk
	_views[c.id] = v
	sfx.play(&"door", -16.0)


func _on_rolled(c: Customer, grade: int, _id: StringName) -> void:
	machine.spin()
	sfx.play(&"coin", -14.0)
	sfx.play(&"crank", -12.0)
	if grade >= 1:
		get_tree().create_timer(0.35).timeout.connect(func() -> void: sfx.play(&"pop", -10.0))
	var v: Customer2D = _views.get(c.id)
	if v:
		v.react(grade)
	if grade >= 1:
		_machine_glow.flash(rules.data.grade_colors[grade], 0.25 + 0.12 * grade, 0.35 + 0.1 * grade)


var _last_win: Array = []   # [등급, 경품 id] 연출이 끝나면 글로 알린다
var _queued: Array[String] = []   # 연출 중에 생긴 알림(끝나면 차례로)


func _on_jackpot(c: Customer, grade: int, id: StringName) -> void:
	var p: PrizeData = rules.prizes[id]
	_shake = minf(1.2, 0.4 + 0.15 * grade)
	TplHitStop.hit(get_tree(), 0.2, 0.12 + 0.04 * grade)
	if _fx.busy():   # 연출이 겹치면 끝난 뒤 글로만(연출 중에는 글자를 띄우지 않는다)
		_queued.append(("가게의 보물을 잃었다 · " if p.treasure else rules.data.grade_names[grade] + " · ") + p.display_name)
		return
	_last_win = [grade, id]   # 이 연출의 경품(연출 중 다른 대박이 덮어쓰지 않게 여기서만)
	hud.band.hide_band()
	hud.band.modulate.a = 0.0
	_fx.play(grade, rules.data.grade_colors[grade], _views.get(c.id), p.treasure)


func _on_fx_done(grade: int, treasure: bool) -> void:
	if _last_win.is_empty():
		return
	var p: PrizeData = rules.prizes[_last_win[1]]
	var lines: Array[String] = ["가게의 보물을 잃었다 · " + p.display_name if treasure else "%s · %s" % [rules.data.grade_names[grade], p.display_name]]
	lines.append_array(_queued)
	_queued.clear()
	for i in lines.size():
		get_tree().create_timer(i * 2.6).timeout.connect(func() -> void: hud.band.show_for(lines[i], 2.5))


func _on_left(c: Customer, mood: int) -> void:
	var v: Customer2D = _views.get(c.id)
	if v == null:
		return
	var best := Color(0, 0, 0, 0)
	if c.best > 0:
		best = rules.data.grade_colors[c.best]
	v.leave(mood, best)
	if mood < 0:
		sfx.play(&"stomp", -10.0)


## 알림 띠: 대박 연출 중이면 끝난 뒤로 미룬다.
func _say(text: String, secs: float) -> void:
	if _fx.busy():
		_queued.append(text)
	else:
		hud.band.show_for(text, secs)
