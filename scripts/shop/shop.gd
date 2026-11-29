extends Node2D
## 가게 장면(2D 픽셀, 360 × 640): 방, 뽑기 기계, 손님들, HUD. 규칙은 30Hz로 돈다.

var data: GameData
var rules: ShopRules
var hud: ShopHud
var machines: Array[Machine2D] = []
var _glows: Array[Glow] = []
var _low_warned: bool = false
var floor_items: FloorItems
var decor_view: DecorView
var room: RoomView
var cam: Camera2D
var _people: Node2D
var _views: Dictionary = {}   # 손님 id → Customer2D
var _acc: float = 0.0
var _fx: JackpotFx
var sfx: ShopSfx
var bgm: AudioStreamPlayer
const BGM_DB: float = -16.0      ## 효과음보다 작게
const BGM_DUCK_DB: float = -26.0 ## 대박 연출 동안
const SETTINGS: String = "user://settings.cfg"
var _shake: float = 0.0
var _shake_rng := RandomNumberGenerator.new()   # 꾸밈용
var _coin_fly: CoinFly
var _swap_hint_day: int = -1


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
	room = RoomView.new()
	room.rules = rules
	add_child(room)
	var street := StreetWindow.new()
	street.rules = rules
	add_child(street)
	Glow.make(self, ShopLayout.LAMP + Vector2(0, 120), 230.0, Color(1.0, 0.75, 0.45, 0.22))
	_people = Node2D.new()
	_people.y_sort_enabled = true
	add_child(_people)
	decor_view = DecorView.new()
	decor_view.rules = rules
	add_child(decor_view)
	floor_items = FloorItems.new()
	add_child(floor_items)
	var case := Showcase2D.new()
	case.rules = rules
	add_child(case)
	sfx = ShopSfx.new()
	add_child(sfx)
	bgm = AudioStreamPlayer.new()   # 배경음악(AI로 만든 곡: CLAUDE.md의 예외, CREDITS.md)
	bgm.stream = load("res://assets/music/hollow_sky.ogg")
	bgm.volume_db = BGM_DB
	add_child(bgm)
	_fx = JackpotFx.new()
	_fx.sfx = sfx
	_fx.people = _people
	add_child(_fx)
	_fx.finished.connect(_on_fx_done)
	hud = ShopHud.new()
	add_child(hud)
	hud.setup(rules)
	_coin_fly = CoinFly.new()
	add_child(_coin_fly)
	var _land_n: Array = [0]
	_coin_fly.landed = func() -> void:
		_land_n[0] += 1
		if _land_n[0] % 2 == 0:
			sfx.play(&"coin", -20.0)
	hud.next_day_pressed.connect(func() -> void:
		SaveGame.save(rules)
		_start_day())
	var cf := ConfigFile.new()
	cf.load(SETTINGS)
	hud.music_on = bool(cf.get_value("sound", "music", true))
	hud._music_btn.text = "음악 켬" if hud.music_on else "음악 끔"
	if hud.music_on:
		bgm.play()
	hud.music_toggled.connect(func(on: bool) -> void:
		if on:
			bgm.play()
		else:
			bgm.stop()
		var c2 := ConfigFile.new()
		c2.load(SETTINGS)
		c2.set_value("sound", "music", on)
		c2.save(SETTINGS))
	hud.restart_pressed.connect(func() -> void:
		SaveGame.wipe()
		get_tree().reload_current_scene())
	rules.reputation_changed.connect(func(dv: float, why: StringName) -> void: hud.rep.pop(dv, why))
	rules.regular_arrived.connect(_on_regular)
	rules.fav_won.connect(func(c: Customer, id: StringName) -> void:
		var v: Customer2D = _views.get(c.id)
		if v:
			v.fav_won()
		_say("%s: 최애 인형 %s! 평판이 오른다" % [c.regular_name, (rules.prizes[id] as PrizeData).display_name], 3.0))
	rules.customer_arrived.connect(_on_arrived)
	rules.event_started.connect(func(e: EventData) -> void:
		hud.event_label.text = ("· " + e.display_name) if e else ""
		if e:
			get_tree().create_timer(2.8).timeout.connect(func() -> void: _say("%s · %s" % [e.display_name, e.desc], 4.0)))
	rules.thief_struck.connect(func(id: StringName) -> void:
		for g in _glows:
			g.flash(Color(0.6, 0.6, 0.7), 0.5, 0.6)
		sfx.play(&"stomp", -12.0)
		_say("좀도둑이 %s을(를) 훔쳐 갔다!" % (rules.prizes[id] as PrizeData).display_name, 3.0))
	rules.trash_dropped.connect(func(id: int, by: Customer) -> void:
		var v: Customer2D = _views.get(by.id)
		var col: Color = rules.data.grade_colors[maxi(1, by.best)]
		floor_items.add_trash(id, v.position if v else ShopLayout.QUEUE[0], col))
	rules.coin_dropped.connect(func(id: int, amt: int, by: Customer) -> void:
		var v: Customer2D = _views.get(by.id)
		floor_items.add_coin(id, amt, v.position if v else ShopLayout.QUEUE[0]))
	rules.thief_entered.connect(func(c: Customer) -> void:
		_say("수상한 사람이 들어왔다! 기계에 닿기 전에 눌러서 잡자", 3.0))
	rules.thief_caught.connect(func(c: Customer, reward: int) -> void:
		var v: Customer2D = _views.get(c.id)
		if v:
			v.speed = 140.0   # 줄행랑
			floor_items.pop("+%d원" % reward, v.position, Color8(120, 210, 120))
		sfx.play(&"stomp", -8.0)
		_say("좀도둑을 잡았다! 사례금 %d원" % reward, 2.5))
	rules.soothed.connect(func(c: Customer) -> void:
		var v: Customer2D = _views.get(c.id)
		if v:
			v.react(1)
			floor_items.pop("사탕", v.position + Vector2(4, -20), Color8(250, 160, 200))
		sfx.play(&"pop", -12.0))
	rules.request_made.connect(func(nm: String, id: StringName, _line: String) -> void:
		_say("%s의 부탁 · %s (밤 장터 부탁)" % [nm, (rules.prizes[id] as PrizeData).display_name], 3.5))
	rules.series_completed.connect(func(sd: SeriesData) -> void:
		_say("시리즈 완성: %s · %s" % [sd.display_name, sd.bonus_text], 4.0))
	rules.rolled.connect(_on_rolled)
	rules.jackpot.connect(_on_jackpot)
	rules.customer_left.connect(_on_left)
	rules.inspected.connect(func(caught: bool, fine: int) -> void:   # 변장한 검사관(알림 없이 손님처럼 온다)
		_shake = maxf(_shake, 0.6 if caught else 0.0)
		_say(("그 손님은 검사관이었다! 조작이 걸렸다 · 벌금 %d원" % fine) if caught else "수첩을 든 손님이 고개를 끄덕이고 나갔다 · 검사관이었다", 3.5))
	rules.nudged.connect(_on_nudged)
	rules.jackpot_pending.connect(_on_pending)
	rules.swapped.connect(_on_swapped)
	rules.goal_reached.connect(func(target: int, bonus: int) -> void:
		_coin_fly.fly(ShopLayout.MACHINE + Vector2(0, -80), hud.money_pos(), 8)
		sfx.play(&"cheer", -12.0)
		_say("오늘 목표 %d원 달성! 보너스 +%d원" % [target, bonus], 3.0))
	rules.expanded.connect(func(st: int) -> void:
		room.queue_redraw()
		sfx.play(&"cheer", -8.0)
		_say("가게를 넓혔다: %s · 손님과 자리가 는다" % rules.stage_name(st), 3.5))
	rules.day_ended.connect(func() -> void:
		SaveGame.save(rules)
		hud.open_day_end())
	_start_day()


func _start_day() -> void:
	for v in _views.values():
		(v as Node).queue_free()
	_views.clear()
	rules.start_day()
	floor_items.clear_all()
	_build_machines()
	_low_warned = false
	hud.day_money0 = rules.money
	hud.day_rep0 = rules.reputation
	hud.title.show_title("%d일째" % rules.day)
	if rules.inspector_at >= 0.0:
		get_tree().create_timer(2.4).timeout.connect(func() -> void: _say("소문: 오늘 검사관이 손님으로 변장해 온다 · 수첩을 꺼내는 손님을 조심", 4.0))
	if rules.day == 1:   # 첫날 길잡이(띠에 하나씩)
		var tips: Array[String] = ["손님이 기계를 돌리면 돈이 들어온다", "확률: 표지판 몰래 실제 확률을 바꾼다", "가격: 싸면 손님이 많이 온다", "경품: 보물을 넣으면 손님이 몰리지만 잃을 수 있다", "평판 막대가 오른쪽일수록 손님이 많이 온다", "기계를 누르면 창고에서 경품을 채운다", "바닥의 캡슐 껍데기·동전을 눌러 치우고 줍자", "실망한 손님을 누르면 사탕(1원)", "카운터의 시계를 누르면 언제든 장터"]
		for i in tips.size():
			get_tree().create_timer(3.5 + i * 3.6).timeout.connect(func() -> void: _say(tips[i], 3.3))


## 기계를 지금 대수만큼 다시 세운다(하루 사이에 늘 수 있다).
func _build_machines() -> void:
	for m in machines:
		m.queue_free()
	for g in _glows:
		g.queue_free()
	machines.clear()
	_glows.clear()
	var n: int = rules.machine_count()
	for i in n:
		var m := Machine2D.new()
		m.rules = rules
		m.position = ShopLayout.machine_pos(i, n)
		_people.add_child(m)
		machines.append(m)
		_glows.append(Glow.make(self, m.position + Vector2(0, -60), 90.0, Color(1.0, 0.7, 0.45, 0.18)))


func _physics_process(delta: float) -> void:
	if hud.window_open():   # 창이 열린 동안은 시간이 멈춘다(장터·확률·경품 …)
		_acc = 0.0
		return
	_acc += delta
	while _acc >= rules.dt:
		_acc -= rules.dt
		rules.step()
	_place_queue()
	if rules.open:   # 기계가 비어 가면 한 번 알린다
		if rules.stock.size() <= 2 and not _low_warned:
			_low_warned = true
			_say("기계가 비어 간다 · 경품 창에서 채우자", 3.0)
		elif rules.stock.size() > 4:
			_low_warned = false


func _process(delta: float) -> void:
	_update_gauges()
	_shake = maxf(0.0, _shake - delta * 3.0)
	var a: float = _shake * _shake * 6.0
	cam.offset = Vector2(roundf(_shake_rng.randf_range(-a, a)), roundf(_shake_rng.randf_range(-a, a)))


## 돌리는 손님은 제 기계 앞, 기다리거나 들어오는 손님은 줄에 도착 순서대로.
func _place_queue() -> void:
	var i: int = 0
	var n: int = rules.machine_count()
	for c in rules.customers:
		var v: Customer2D = _views.get(c.id)
		if v == null:
			continue
		if c.kind == Customer.Kind.THIEF:
			v.spot = ShopLayout.front_of(0, n) + Vector2(18, 0)
			v.face_x = ShopLayout.machine_pos(0, n).x
		elif c.state == Customer.State.ROLLING and c.machine >= 0:
			v.spot = ShopLayout.front_of(c.machine, n)
			v.face_x = ShopLayout.machine_pos(c.machine, n).x
		elif c.state == Customer.State.WALK_IN or c.state == Customer.State.WAITING:
			v.spot = ShopLayout.wait_spot(i)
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
	if c.vip:
		_say("유명인이 들어왔다! 대박이 나면 평판이 크게 오른다", 3.0)
	if c.kind == Customer.Kind.THIEF:   # 규칙의 걸어오는 시간에 맞춰 살금살금
		v.speed = ShopLayout.DOOR.distance_to(ShopLayout.front_of(0, rules.machine_count()) + Vector2(18, 0)) / rules.data.thief_walk
	_views[c.id] = v
	sfx.play(&"door", -16.0)


## 단골: 장식과 최애 인형 생각 풍선(이름은 customer_arrived 뒤에 붙는다).
func _on_regular(c: Customer) -> void:
	var v: Customer2D = _views.get(c.id)
	if v:
		var st: StoryData = rules.story_defs.get(c.regular_name)
		var lk: Array = [st.look, st.look_color] if st and st.look != &"" else PersonArt.look_of(c.regular_name)
		v.set_regular(lk[0], lk[1], rules.prizes.get(rules.fav_of(c.regular_name)))
	var fp: PrizeData = rules.prizes.get(rules.fav_of(c.regular_name))
	_say("단골 %s이(가) 왔다%s" % [c.regular_name, " · 최애: " + fp.display_name if fp else ""], 2.5)


func _machine_of(c: Customer) -> Machine2D:
	return machines[clampi(c.machine, 0, machines.size() - 1)] if not machines.is_empty() else null


func _on_rolled(c: Customer, grade: int, _id: StringName) -> void:
	var m: Machine2D = _machine_of(c)
	if m:
		m.spin()
	sfx.play(&"coin", -14.0)
	sfx.play(&"crank", -12.0)
	if m:
		_coin_fly.fly(m.position + Vector2(18, -40), hud.money_pos(), mini(3, maxi(1, rules.price / 2)))
	if grade >= 1:
		get_tree().create_timer(0.35).timeout.connect(func() -> void: sfx.play(&"pop", -10.0))
	var v: Customer2D = _views.get(c.id)
	if v:
		v.react(grade)
	if grade >= 1:
		var gi: int = clampi(c.machine, 0, _glows.size() - 1)
		if not _glows.is_empty():
			_glows[gi].flash(rules.data.grade_colors[grade], 0.25 + 0.12 * grade, 0.35 + 0.1 * grade)


var _last_win: Array = []   # [등급, 경품 id] 연출이 끝나면 글로 알린다
var _queued: Array[String] = []   # 연출 중에 생긴 알림(끝나면 차례로)


func _on_jackpot(c: Customer, grade: int, id: StringName) -> void:
	var p: PrizeData = rules.prizes[id]
	var pv: Customer2D = _views.get(c.id)
	if pv:
		pv.hide_pending()
	_shake = minf(1.2, 0.4 + 0.15 * grade)
	TplHitStop.hit(get_tree(), 0.2, 0.12 + 0.04 * grade)
	if _fx.busy():   # 연출이 겹치면 끝난 뒤 글로만(연출 중에는 글자를 띄우지 않는다)
		_queued.append(("가게의 보물을 잃었다 · " if p.treasure else rules.data.grade_names[grade] + " · ") + p.display_name)
		return
	_last_win = [grade, id]   # 이 연출의 경품(연출 중 다른 대박이 덮어쓰지 않게 여기서만)
	hud.band.hide_band()
	hud.band.modulate.a = 0.0
	create_tween().tween_property(bgm, "volume_db", BGM_DUCK_DB, 0.3)
	_fx.play(grade, rules.data.grade_colors[grade], _views.get(c.id), p.treasure, _machine_of(c), p)


func _on_fx_done(grade: int, treasure: bool) -> void:
	create_tween().tween_property(bgm, "volume_db", BGM_DB, 1.2)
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
	var best: PrizeData = null
	for id in c.got:   # 뽑은 것 중 가장 좋은 인형
		var p: PrizeData = rules.prizes.get(id)
		if p and (best == null or p.grade > best.grade):
			best = p
	v.leave(mood, best)
	if mood < 0:
		sfx.play(&"stomp", -10.0)


## 기계 m을 지금 돌리는 손님(대박 캡슐을 기다리는 중이면 없음).
func _roller(m: int) -> Customer:
	for c in rules.customers:
		if c.state == Customer.State.ROLLING and c.machine == m and c.pending == &"" and c.kind != Customer.Kind.THIEF:
			return c
	return null


## 손잡이 게이지: 돌리는 손님이 있는 기계마다 바늘(한 번 돌리는 시간 중 지금 자리).
func _update_gauges() -> void:
	for i in machines.size():
		var c: Customer = _roller(i)
		machines[i].gauge = c.t / rules.data.roll_time if c and not c.nudged else -1.0


func _on_nudged(c: Customer, res: int, tip: int) -> void:
	var m: Machine2D = _machine_of(c)
	var at: Vector2 = (m.position if m else ShopLayout.MACHINE) + Vector2(0, -2)
	if m:
		m.judge(res)
	match res:
		2:
			floor_items.pop("완벽! +%d원" % tip, at + Vector2(0, -8), Color8(250, 210, 90))
			sfx.play(&"pop", -6.0)
			_shake = maxf(_shake, 0.25)
		1:
			floor_items.pop("좋아 +%d원" % tip, at + Vector2(0, -8), Color8(140, 220, 140))
			sfx.play(&"pop", -10.0)
		_:
			floor_items.pop("삐끗", at + Vector2(0, -8), Color8(200, 160, 160))
	if tip > 0 and m:
		_coin_fly.fly(m.position + Vector2(0, -20), hud.money_pos(), tip)


## 대박 캡슐: swap_window 동안 손님 머리 위에 떠 있고, 누르면 바꿔치기.
func _on_pending(c: Customer, grade: int, id: StringName) -> void:
	var v: Customer2D = _views.get(c.id)
	var p: PrizeData = rules.prizes[id]
	if v:
		v.show_pending(p, rules.data.grade_colors[grade], rules.data.swap_window)
	sfx.play(&"rumble", -14.0)
	if p.treasure:
		_say("가게의 보물이 나왔다! 캡슐을 눌러 바꿔치기", 1.6)
	elif _swap_hint_day != rules.day:
		_swap_hint_day = rules.day
		_say("대박 캡슐! 1초 안에 누르면 싼 것으로 바꿔치기(들킬 수 있다)", 2.0)


func _on_swapped(c: Customer, _old: StringName, new: StringName, noticed: bool, caught: bool, _fine: int) -> void:
	var v: Customer2D = _views.get(c.id)
	if v:
		v.hide_pending()
		v.react(0)
		floor_items.pop("슬쩍", v.position + Vector2(0, -60), Color8(200, 180, 255))
	sfx.play(&"crank", -8.0)
	if caught:
		return   # inspected 알림이 따로 뜬다
	if noticed:
		_say("손님이 바꿔치기를 눈치챘다… 평판이 떨어진다", 3.0)
	elif new == &"":
		_say("빈 캡슐로 바꿨다 · 창고에 싼 인형을 채워 두자", 2.5)


## 알림 띠: 대박 연출 중이면 끝난 뒤로 미룬다.
func _say(text: String, secs: float) -> void:
	if _fx.busy():
		_queued.append(text)
	else:
		hud.band.show_for(text, secs)


# ---------------------------------------------------------------- 손으로 누르기(2026-11-29 사용자: "조작 비중을 늘려")

## 터치는 UI보다 먼저 받는다(전체 화면 UI가 터치를 삼키는 일이 있어). 단, 위 막대·아래 단추·검사관 띠 위는 UI 몫.
func _input(ev: InputEvent) -> void:
	if not (ev is InputEventScreenTouch) or not (ev as InputEventScreenTouch).pressed or hud.window_open():
		return
	var at: Vector2 = (ev as InputEventScreenTouch).position
	if hud.blocks(at):
		return
	if _tap(at):
		get_viewport().set_input_as_handled()


## 누른 자리의 것을 한다. 순서: 대박 캡슐(바꿔치기) → 좀도둑 → 동전 → 껍데기 → 손님(사탕) → 기계(손잡이 타이밍, 아무도 안 돌리면 채우기) → 카운터 시계(장터).
func _tap(at: Vector2) -> bool:
	for c in rules.customers:
		if c.pending == &"":
			continue
		var pv: Customer2D = _views.get(c.id)
		if pv and at.distance_to(pv.position + Customer2D.CAPSULE_AT) <= 22.0 and rules.swap(c.id):
			return true
	for c in rules.customers:
		var v: Customer2D = _views.get(c.id)
		if v == null:
			continue
		var d: Vector2 = at - v.position
		var on: bool = absf(d.x) <= 11.0 and d.y >= -42.0 and d.y <= 6.0
		if on and c.kind == Customer.Kind.THIEF and rules.catch_thief(c.id):
			return true
	var hit: Dictionary = floor_items.hit(at)
	if not hit.is_empty():
		var p: Vector2 = floor_items.take(hit.kind, hit.id)
		if hit.kind == &"coin":
			var amt: int = rules.pick_coin(hit.id)
			floor_items.pop("+%d원" % amt, p, Color8(240, 200, 80))
			sfx.play(&"coin", -10.0)
		else:
			rules.clean(hit.id)
			floor_items.pop("깨끗", p, Color8(160, 220, 255))
			sfx.play(&"crank", -16.0)
		return true
	for c in rules.customers:
		var v: Customer2D = _views.get(c.id)
		if v == null:
			continue
		var d: Vector2 = at - v.position
		if absf(d.x) <= 11.0 and d.y >= -42.0 and d.y <= 6.0:
			if rules.soothe(c.id):
				return true
			if c.soothed:
				floor_items.pop("이미 줬다", v.position + Vector2(0, -20), Color8(200, 200, 200))
				return true
	for m in machines:
		if Rect2(m.position + Vector2(-34, -120), Vector2(68, 136)).has_point(at):
			var mi: int = machines.find(m)
			if _roller(mi) != null:   # 돌리는 손님이 있으면 손잡이 타이밍
				if rules.nudge(mi) == -1:
					floor_items.pop("한 번만", m.position + Vector2(0, -126), Color8(200, 200, 200))
				return true
			var n: int = rules.refill()
			floor_items.pop("+%d개" % n if n > 0 else "창고가 비었다", m.position + Vector2(0, -126), Color8(240, 200, 80) if n > 0 else Color8(235, 110, 95))
			if n > 0:
				sfx.play(&"pop", -10.0)
			return true
	if at.distance_to(RoomView.CLOCK) <= 16.0:
		sfx.play(&"door", -12.0)
		hud.open_store()
		return true
	return false
