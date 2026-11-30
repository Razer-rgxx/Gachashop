class_name ShopHud
extends CanvasLayer
## 가게 화면 글자와 창(세로). 위: 며칠째·시계 줄·돈·평판. 아래: 확률 / 값 − + / 경품. 창은 TplModalDim 위에 띄운다.
## 규칙(ShopRules)의 조작 함수를 바로 부른다(틱 사이, 같은 스레드).

signal next_day_pressed()
signal restart_pressed()
signal music_toggled(on: bool)
signal replay_expedition()

const TEXT := Color(0.93, 0.88, 0.78)
const MUTED := Color(0.93, 0.88, 0.78, 0.6)
const GOLD := Color(0.95, 0.78, 0.42)
const PANEL := Color(0.05, 0.04, 0.035, 0.92)

var rules: ShopRules
var band: TplNoticeBand
var title: TplAreaTitle
var _day: Label
var event_label: Label
var _top_bar: Control
var _bottom_row: Control
var _money: Label
var rep: RepGauge
var _clock: ProgressBar
var _price_btn: Button
var _dim: TplModalDim
var _win: Control


func setup(r: ShopRules) -> void:
	rules = r
	_top()
	_bottom()
	band = TplNoticeBand.make(self, 98.0, 360.0, 26.0, 12)
	title = TplAreaTitle.new()
	title.font_size = 24
	title.height_ratio = 0.3
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title)
	title._build()
	_dim = TplModalDim.make(self)


static func label(t: String, size: int, col: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_offset_x", 1)
	return l


static func panel_style(a: float = 0.92) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(PANEL, a)
	st.border_color = Color(GOLD, 0.5)
	st.set_border_width_all(1)
	st.set_content_margin_all(8)
	return st


static func button(t: String, size: int = 12) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 40)
	b.focus_mode = Control.FOCUS_NONE
	var st := panel_style(0.85)
	st.set_content_margin_all(4)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_font_size_override("font_size", size)
	var hv := st.duplicate() as StyleBoxFlat
	hv.border_color = GOLD
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_color_override("font_color", TEXT)
	return b


func _top() -> void:
	var bar := PanelContainer.new()
	_top_bar = bar
	bar.add_theme_stylebox_override("panel", panel_style(0.75))
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 6
	bar.offset_right = -6
	bar.offset_top = 6
	add_child(bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	bar.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_day = label("", 12, GOLD)
	row.add_child(_day)
	event_label = label("", 12, Color8(150, 190, 235))
	row.add_child(event_label)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	_money = label("", 12)
	row.add_child(_money)
	_music_btn = button("음악 켬")
	_music_btn.custom_minimum_size = Vector2(58, 20)
	_music_btn.pressed.connect(func() -> void:
		music_on = not music_on
		_music_btn.text = "음악 켬" if music_on else "음악 끔"
		music_toggled.emit(music_on))
	row.add_child(_music_btn)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	v.add_child(row2)
	var rl := label("평판", 12, MUTED)
	rl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row2.add_child(rl)
	rep = RepGauge.new()
	row2.add_child(rep)
	_clock = ProgressBar.new()
	_clock.show_percentage = false
	_clock.custom_minimum_size = Vector2(0, 4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.1)
	_clock.add_theme_stylebox_override("fill", fill)
	_clock.add_theme_stylebox_override("background", back)
	v.add_child(_clock)
	# 하루 목표(2026-11-29): 오늘 수입이 목표를 넘으면 보너스
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 6)
	v.add_child(row3)
	_goal_lbl = label("", 12, MUTED)
	row3.add_child(_goal_lbl)
	_goal = ProgressBar.new()
	_goal.show_percentage = false
	_goal.custom_minimum_size = Vector2(0, 6)
	_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gf := StyleBoxFlat.new()
	gf.bg_color = Color8(110, 200, 120)
	_goal.add_theme_stylebox_override("fill", gf)
	_goal.add_theme_stylebox_override("background", back)
	row3.add_child(_goal)
	_stage_lbl = label("", 12, GOLD)
	row3.add_child(_stage_lbl)


func _bottom() -> void:
	var row := HBoxContainer.new()
	_bottom_row = row
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = 6
	row.offset_right = -6
	row.offset_top = -52
	row.offset_bottom = -8
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	var odds := button("확률")
	odds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	odds.pressed.connect(open_odds)
	row.add_child(odds)
	_price_btn = button("")
	_price_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_price_btn.pressed.connect(open_price)
	row.add_child(_price_btn)
	var stock := button("경품")
	stock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stock.pressed.connect(open_stock)
	row.add_child(stock)


var _goal: ProgressBar
var _goal_lbl: Label
var _stage_lbl: Label
var _shown: float = -1.0     ## 세어 올라가는 돈(화면만)
var _money_flash: float = 0.0


## 돈 글자 가운데(동전이 날아갈 곳).
func money_pos() -> Vector2:
	return _money.get_global_rect().get_center() if _money else Vector2(300, 20)


func _process(_delta: float) -> void:
	if rules == null:
		return
	var dl: float = get_process_delta_time()
	_day.text = "%d일째" % rules.day
	if _shown < 0.0 or window_open():
		_shown = float(rules.money)
	var diff: float = float(rules.money) - _shown
	if absf(diff) > 0.01:
		if diff > 0.0:
			_money_flash = 0.35
		_shown = move_toward(_shown, float(rules.money), maxf(4.0, absf(diff) * 5.0) * dl)
	_money_flash = maxf(0.0, _money_flash - dl)
	_money.text = "돈 %d원" % roundi(_shown)
	_money.add_theme_color_override("font_color", GOLD.lightened(0.4) if _money_flash > 0.0 else TEXT)
	var gt: int = rules.goal()
	var inc: int = int(rules.stats.get("income", 0))
	var hit: bool = bool(rules.stats.get("goal_hit", false))
	_goal_lbl.text = ("목표 달성 %d원" % inc) if hit else ("목표 %d/%d원" % [inc, gt])
	_goal_lbl.add_theme_color_override("font_color", Color8(120, 220, 130) if hit else MUTED)
	_goal.value = clampf(float(inc) / maxf(1.0, float(gt)) * 100.0, 0.0, 100.0)
	_stage_lbl.text = rules.stage_name()
	rep.value = rules.reputation
	_clock.value = rules.clock / rules.day_length() * 100.0
	_price_btn.text = "가격 %d원" % rules.price


## 이 자리가 HUD(위 막대·아래 단추·검사관 띠) 위인가.
func blocks(at: Vector2) -> bool:
	for c in [_top_bar, _bottom_row, _ins]:
		if c != null and (c as Control).visible and (c as Control).get_global_rect().has_point(at):
			return true
	return false


func window_open() -> bool:
	return _win != null


## 창을 연다. content의 마지막 footer_count개(닫기·가게 열기 같은 단추)는 아래에 고정하고, 나머지는 화면보다 길면 스크롤된다
## (2026-11-29 사용자: "보유한 템이 많아지면 나가기 UI가 사라짐").
var _scroll: ScrollContainer = null
var _win_key: String = ""
var _tab_built: int = -1   ## 지금 짓는 창의 탭(_tabs가 적는다)


func _open(content: Control, head: String, footer_count: int = 1) -> VBoxContainer:
	# 같은 창(같은 탭)을 다시 열면(사기·넣기 등) 스크롤 자리를 그대로 둔다(2026-11-29 사용자)
	var key: String = "%s:%d" % [head, _tab_built]
	_tab_built = -1
	var keep: int = _scroll.scroll_vertical if is_instance_valid(_scroll) and _win != null and key == _win_key else 0
	_close()
	_win_key = key
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.add_child(center)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", panel_style())
	pc.custom_minimum_size = Vector2(336, 0)
	center.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	v.add_child(label(head, 24, GOLD))
	var footer := VBoxContainer.new()
	footer.add_theme_constant_override("separation", 4)
	var kids: Array = content.get_children()
	for i in range(maxi(0, kids.size() - footer_count), kids.size()):
		content.remove_child(kids[i])
		footer.add_child(kids[i])
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	v.add_child(scroll)
	v.add_child(footer)
	_win = center
	_scroll = scroll
	_fit_scroll.call_deferred(scroll, content, footer)
	if keep > 0:
		_restore_scroll.call_deferred(scroll, keep)
	_dim.open()
	return v


func _restore_scroll(scroll: ScrollContainer, v: int) -> void:
	if not is_instance_valid(scroll):
		return
	await get_tree().process_frame   # 높이가 정해진 뒤
	if is_instance_valid(scroll):
		scroll.scroll_vertical = v


## 스크롤 칸 높이: 내용 높이, 하지만 화면에서 위 막대·제목·아래 단추를 뺀 만큼까지.
func _fit_scroll(scroll: ScrollContainer, content: Control, footer: Control) -> void:
	if not is_instance_valid(scroll):
		return
	var h: float = get_viewport().get_visible_rect().size.y
	var room: float = h - 120.0 - footer.get_combined_minimum_size().y - 60.0
	scroll.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, maxf(120.0, room))


func _close() -> void:
	if _win:
		_win.queue_free()
		_win = null
	_dim.close()


## 확률 창: 등급(귀함~가보)마다 실제 배수 막대. 표지판 확률과 실제 확률을 나란히 보인다.
var _odds_refresh: Array = []


func open_odds() -> void:
	_odds_refresh.clear()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(label("표지판에는 왼쪽 확률이 적혀 있다. 실제는 오른쪽.", 12, MUTED))
	for g in range(5, 1, -1):
		var row := VBoxContainer.new()
		var top := HBoxContainer.new()
		var nm := label(rules.data.grade_names[g], 12, rules.data.grade_colors[g])
		nm.custom_minimum_size.x = 48
		top.add_child(nm)
		var sign_l := label("", 12, MUTED)
		top.add_child(sign_l)
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(sp)
		var real := label("", 12)
		top.add_child(real)
		row.add_child(top)
		var sl := HSlider.new()
		sl.min_value = rules.data.rig_min
		sl.max_value = rules.data.rig_max
		sl.step = 0.05
		sl.value = rules.rig[g]
		sl.custom_minimum_size = Vector2(0, 24)
		var grade: int = g
		var show := func() -> void:
			sign_l.text = "표지판 1/%d" % rules.shown_odds(grade)
			sign_l.add_theme_color_override("font_color", MUTED if rules.sign_boost <= rules.data.sign_tolerance else Color(0.95, 0.6, 0.35))
			var p: float = rules.real_chances()[grade]
			real.text = "실제 " + ("없음" if p <= 0.0 else "1/%d" % roundi(1.0 / p))
			real.add_theme_color_override("font_color", TEXT if rules.rig[grade] >= 0.95 else Color(0.95, 0.45, 0.35))
		sl.value_changed.connect(func(v: float) -> void:
			rules.set_rig(grade, v)
			show.call())
		show.call()
		_odds_refresh.append(show)
		row.add_child(sl)
		box.add_child(row)
	_odds_more(box)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	var honest := button("정직하게")
	honest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	honest.pressed.connect(func() -> void:
		for g in 6:
			rules.set_rig(g, 1.0)
		rules.set_sign_boost(0.0)
		for id in rules.decoys.duplicate():
			rules.remove_decoy(id)
		open_odds())
	btns.add_child(honest)
	var close := button("닫기")
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(_close)
	btns.add_child(close)
	box.add_child(btns)
	_open(box, "확률")


## 확률 창 아래쪽(2026-11-30): 표지판 속이기·모형 경품·인형별 확률. 셋 다 확률처럼 몰래 손대는 조작이다.
func _odds_more(box: VBoxContainer) -> void:
	var warn := Color(0.95, 0.6, 0.35)
	# 1. 표지판 속이기
	box.add_child(_wrap(label("표지판 속이기 · 확률을 실제보다 좋게 적는다. 손님이 더 오지만 속은 느낌이 커지고, 검사관에게 걸린다", 12, GOLD), 300))
	var srow := HBoxContainer.new()
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = rules.data.sign_boost_max
	sl.step = 0.1
	sl.value = rules.sign_boost
	sl.custom_minimum_size = Vector2(0, 24)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(sl)
	var sv := label("", 12)
	sv.custom_minimum_size.x = 84
	srow.add_child(sv)
	var sshow := func() -> void:
		sv.text = "정직" if rules.sign_boost <= 0.0 else "×%.1f 좋게" % (1.0 + rules.sign_boost)
		sv.add_theme_color_override("font_color", TEXT if rules.sign_boost <= rules.data.sign_tolerance else warn)
	sl.value_changed.connect(func(v: float) -> void:
		rules.set_sign_boost(v)
		sshow.call()
		for f in _odds_refresh:
			(f as Callable).call())
	sshow.call()
	box.add_child(srow)
	# 2. 모형 경품
	box.add_child(_wrap(label("모형 경품 %d/%d · 가짜 인형을 기계에 넣는다. 손님을 끌지만 절대 안 나온다. 검사관에게 걸린다" % [rules.decoys.size(), rules.data.decoy_max], 12, GOLD), 300))
	if not rules.decoys.is_empty():
		var have := HBoxContainer.new()
		have.add_theme_constant_override("separation", 4)
		for id in rules.decoys.duplicate():
			var b := button("빼기")
			_icon_on(b, rules.prizes[id])
			b.custom_minimum_size = Vector2(0, 32)
			var did: StringName = id
			b.pressed.connect(func() -> void:
				rules.remove_decoy(did)
				open_odds())
			have.add_child(b)
		box.add_child(have)
	var cand: Array = rules.prizes.values().filter(func(p: PrizeData) -> bool: return p.grade >= 3 and rules.collected.has(p.id))
	cand.sort_custom(func(a: PrizeData, b: PrizeData) -> bool: return a.grade > b.grade or (a.grade == b.grade and String(a.id) < String(b.id)))
	if cand.is_empty():
		box.add_child(label("진귀 이상을 도감에 모으면 모형을 만들 수 있다", 12, MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	for p in cand.slice(0, 8):
		var pd: PrizeData = p
		var b := button("모형 %d원" % rules.decoy_cost(pd.id))
		_icon_on(b, pd)
		b.custom_minimum_size = Vector2(150, 32)
		b.add_theme_color_override("font_color", rules.data.grade_colors[pd.grade])
		b.disabled = rules.money < rules.decoy_cost(pd.id) or rules.decoys.size() >= rules.data.decoy_max
		b.pressed.connect(func() -> void:
			if rules.buy_decoy(pd.id):
				open_odds())
		grid.add_child(b)
	box.add_child(grid)
	# 3. 인형별 확률
	box.add_child(_wrap(label("인형별 확률 · 같은 등급 안에서 무엇이 더 잘 나올지 정한다. 등급 확률은 그대로라 검사관은 모른다", 12, GOLD), 300))
	var seen: Dictionary = {}
	var ids: Array = []
	for id in rules.stock:
		if not seen.has(id) and (rules.prizes[id] as PrizeData).grade >= 2:
			seen[id] = true
			ids.append(id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var ga: int = (rules.prizes[a] as PrizeData).grade
		var gb: int = (rules.prizes[b] as PrizeData).grade
		return ga > gb or (ga == gb and String(a) < String(b)))
	if ids.is_empty():
		box.add_child(label("기계에 귀함 이상 인형이 없다", 12, MUTED))
	for id in ids:
		var p: PrizeData = rules.prizes[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.add_child(PrizeArt.icon(p, 24))
		var nm := label(p.display_name, 12, rules.data.grade_colors[p.grade])
		nm.custom_minimum_size.x = 110
		nm.clip_text = true
		row.add_child(nm)
		var ws := HSlider.new()
		ws.min_value = 0.0
		ws.max_value = rules.data.weight_max
		ws.step = 0.25
		ws.value = rules.weight_of(id)
		ws.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ws.custom_minimum_size = Vector2(0, 24)
		row.add_child(ws)
		var wl := label("", 12)
		wl.custom_minimum_size.x = 44
		row.add_child(wl)
		var pid: StringName = id
		var wshow := func() -> void:
			var w: float = rules.weight_of(pid)
			wl.text = "안 나옴" if w <= 0.0 else "×%.2f" % w
			wl.add_theme_color_override("font_color", warn if w <= 0.0 else TEXT)
		ws.value_changed.connect(func(v: float) -> void:
			rules.set_weight(pid, v)
			wshow.call())
		wshow.call()
		box.add_child(row)


## 경품 창: 기계 안 / 창고. 누르면 옮긴다. 보물은 금빛.
func open_stock() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(label("누르면 하나씩 옮긴다. 보물을 넣으면 손님이 몰린다.", 12, MUTED))
	if rules.showcase_slots() > 0:
		var sc := HBoxContainer.new()
		sc.add_theme_constant_override("separation", 4)
		sc.add_child(label("진열장 %d/%d" % [rules.showcase.size(), rules.showcase_slots()], 12, GOLD))
		for id in rules.showcase:
			var b := button("★ " + (rules.prizes[id] as PrizeData).display_name)
			b.custom_minimum_size.y = 28
			_icon_on(b, rules.prizes[id])
			var sid: StringName = id
			b.pressed.connect(func() -> void:
				rules.from_showcase(sid)
				open_stock())
			sc.add_child(b)
		box.add_child(sc)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 6)
	box.add_child(cols)
	for side in [0, 1]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 3)
		col.add_child(label("기계 안" if side == 0 else "창고", 12, GOLD))
		var list: Array[StringName] = rules.stock if side == 0 else rules.owned
		var counts: Dictionary = {}
		for id in list:
			counts[id] = int(counts.get(id, 0)) + 1
		var sorted: Array = counts.keys()
		sorted.sort_custom(func(a: StringName, b: StringName) -> bool:
			var ga: int = (rules.prizes[a] as PrizeData).grade
			var gb: int = (rules.prizes[b] as PrizeData).grade
			return ga > gb or (ga == gb and String(a) < String(b)))
		if sorted.is_empty():
			col.add_child(label("비었다", 12, MUTED))
		for id in sorted:
			var p: PrizeData = rules.prizes[id]
			var n: int = counts[id]
			var b := button(("★ " if p.treasure else "") + p.display_name + (" ×%d" % n if n > 1 else ""))
			b.custom_minimum_size.y = 30
			b.add_theme_color_override("font_color", rules.data.grade_colors[p.grade])
			_icon_on(b, p)
			var pid: StringName = id
			var s: int = side
			b.pressed.connect(func() -> void:
				if s == 0:
					rules.take(pid)
				else:
					rules.put(pid)
				open_stock())
			if side == 1 and p.treasure and rules.showcase.size() < rules.showcase_slots():
				var row := HBoxContainer.new()
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(b)
				var sb := button("진열")
				sb.custom_minimum_size = Vector2(36, 30)
				sb.pressed.connect(func() -> void:
					rules.to_showcase(pid)
					open_stock())
				row.add_child(sb)
				col.add_child(row)
			else:
				col.add_child(b)
		cols.add_child(col)
	var close := button("닫기")
	close.pressed.connect(_close)
	box.add_child(close)
	_open(box, "경품")


## 하루 시작 때의 돈·평판(결산에서 변화를 보인다). shop이 하루를 열 때 넣는다.
var day_money0: int = 0
var day_rep0: float = 0.0
var _ins: PanelContainer
var _ins_label: Label
var _ins_btn: Button
var _ins_left: float = -1.0
var _restart_armed: bool = false
## 오늘 밤 경매(하루 결산 때 한 번 만든다).
var auction: Auction
var auction_day: int = -1
var _music_btn: Button
var music_on: bool = true


## 하루 결산 → 상점 → 가게 열기.
func open_day_end() -> void:
	var s: Dictionary = rules.stats
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var dm: int = rules.money - day_money0
	var dr: float = rules.reputation - day_rep0
	box.add_child(label("번 돈  %+d원  (지금 %d원)" % [dm, rules.money], 12, Color8(120, 210, 120) if dm >= 0 else Color8(235, 110, 95)))
	box.add_child(label("평판  %+d  (지금 %d)" % [roundi(dr), roundi(rules.reputation)], 12, Color8(120, 210, 120) if dr >= 0.0 else Color8(235, 110, 95)))
	box.add_child(label("손님이 %d번 돌렸고, 대박이 %d번 터졌다" % [s.rolls, s.jackpots], 12))
	if not rules.dungeon_log.is_empty():
		_log_seen = false
		box.add_child(label("알바 원정 (품삯 %d원)" % (rules.data.hero_wage * rules.heroes.size()), 12, GOLD))
		for e in rules.dungeon_log:
			var dd: DungeonData = rules.dungeon_def(e.dungeon)
			box.add_child(label(("%s · %s: +%d원, 재료 %d개" % [e.name, dd.display_name if dd else "", e.money, (e.mats as Array).size()]) if e.ok else ("%s · %s: 빈손으로 돌아왔다(힘이 모자라다)" % [e.name, dd.display_name if dd else ""]), 12, Color8(120, 210, 120) if e.ok else Color8(235, 110, 95)))
	box.add_child(label("기분 좋게 간 손님 %d · 화나서 간 손님 %d" % [s.happy, s.angry], 12))
	box.add_child(label("바꿔치기 %d번 · 목표 %s" % [int(s.get("swaps", 0)), "달성!" if s.get("goal_hit", false) else "못 채움"], 12, Color8(120, 210, 120) if s.get("goal_hit", false) else MUTED))
	for id in s.lost:
		box.add_child(label("잃은 보물: " + (rules.prizes[id] as PrizeData).display_name, 12, Color(0.95, 0.45, 0.35)))
	if not rules.regulars.is_empty():
		box.add_child(label("내일 올 단골: " + ", ".join(rules.regulars), 12, Color8(120, 200, 140)))
	auction = rules.new_auction()
	auction_day = rules.day
	var next := button("밤 장터로")
	next.pressed.connect(open_store)
	box.add_child(next)
	_open(box, "%d일째 끝" % (rules.day - 1))


## 밤 장터 위쪽 탭: 상점 / 경매 / 가게 키우기.
func _tabs(box: VBoxContainer, at: int) -> void:
	_tab_built = at
	var row := GridContainer.new()   # 탭이 일곱이라 두 줄(4 + 3)
	row.columns = 4
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 4)
	var names: Array[String] = ["상점", "경매", "키우기", "꾸미기", "부탁", "도감", "원정"]
	var fns: Array[Callable] = [open_store, open_auction, open_upgrades, open_decor, open_requests, open_collection, open_expedition]
	for i in names.size():
		var b := button(names[i] + ("!" if (i == 4 and _deliverable() > 0) or (i == 6 and not rules.dungeon_log.is_empty() and not _log_seen) else ""))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 30)
		if i == at:
			b.add_theme_color_override("font_color", GOLD)
			var st := panel_style(0.95)
			st.border_color = GOLD
			b.add_theme_stylebox_override("normal", st)
		b.pressed.connect(fns[i])
		row.add_child(b)
	box.add_child(row)


func _open_shop_button(box: VBoxContainer) -> void:
	if rules.open:   # 낮에 카운터 시계로 연 장터: 닫고 하던 날로
		var back := button("돌아가기")
		back.pressed.connect(_close)
		box.add_child(back)
		return
	var open := button("가게 열기")
	open.pressed.connect(func() -> void:
		_close()
		next_day_pressed.emit())
	box.add_child(open)


## 상점(하루 사이): 경품을 사서 창고에 넣는다. 보물은 팔지 않는다.
func open_store() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_tabs(box, 0)
	box.add_child(label("가진 돈 %d원 · 창고 %d개 · 기계 %d개" % [rules.money, rules.owned.size(), rules.stock.size()], 12, GOLD))
	box.add_child(label("오늘 밤 들어온 물건(밤마다 바뀐다). 산 경품은 창고로 간다.", 12, MUTED))
	if rules.event and rules.event.store_mult < 1.0:
		box.add_child(label("도매상 할인! 오늘 밤 %d%% 싸다" % roundi((1.0 - rules.event.store_mult) * 100.0), 12, Color8(120, 210, 120)))
	var seen: Dictionary = {}
	var list: Array = rules.prizes.values().filter(func(p: PrizeData) -> bool: return not p.treasure and not p.auction_only and not p.recipe_only and (rules.store_today.is_empty() or rules.store_today.has(p.id)))
	list.sort_custom(func(a: PrizeData, b: PrizeData) -> bool: return a.grade < b.grade or (a.grade == b.grade and String(a.id) < String(b.id)))
	for p in list:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(PrizeArt.icon(p, 48))
		var nm := label(p.display_name + ("" if rules.collected.has(p.id) else " (새것)"), 12, rules.data.grade_colors[p.grade])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		row.add_child(label("가진 것 %d" % (rules.owned.count(p.id) + rules.stock.count(p.id)), 12, MUTED))
		var b := button("%d원" % rules.price_of(p.id))
		b.custom_minimum_size = Vector2(64, 30)
		b.disabled = rules.money < rules.price_of(p.id)
		var pid: StringName = p.id
		b.pressed.connect(func() -> void:
			if rules.buy(pid):
				open_store())
		row.add_child(b)
		box.add_child(row)
	_open_shop_button(box)
	var again := button("처음부터 다시")
	again.custom_minimum_size.y = 30
	again.add_theme_color_override("font_color", Color(0.95, 0.5, 0.4))
	_restart_armed = false
	again.pressed.connect(func() -> void:
		if not _restart_armed:
			_restart_armed = true
			again.text = "정말? 한 번 더 누르면 처음부터"
			return
		_close()
		restart_pressed.emit())
	if rules.open:
		again.queue_free()
		_open(box, "장터", 1)
	else:
		box.add_child(again)
		_open(box, "밤 장터", 2)


## 경매: 오늘 밤 물건 하나. 입찰자들과 값을 올린다. 망설이는 입찰자가 단서.
func open_auction() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_tabs(box, 1)
	if auction == null or auction_day != rules.day:   # 날마다 하나(낮에 열어도 같은 물건)
		auction = rules.new_auction()
		auction_day = rules.day
	var a: Auction = auction
	var p: PrizeData = a.prize_data()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(PrizeArt.icon(p, 72))
	var hn := label(("★ " if p.treasure else "") + p.display_name, 24, rules.data.grade_colors[p.grade])
	hn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hn)
	box.add_child(head)
	box.add_child(label("%s · 어림값 %d원%s" % [rules.data.grade_names[p.grade], a.value, " · 경매에서만 나오는 가게의 보물" if p.auction_only else ""], 12, MUTED))
	box.add_child(label("지금 %d원 · 가진 돈 %d원" % [a.current, rules.money], 12, GOLD))
	for i in a.bidders.size():
		var b: Dictionary = a.bidders[i]
		var state: String = "손을 내렸다" if b.out else ("앞서고 있다" if a.leader == i else ("망설인다…" if a.hesitant(i) else "지켜본다"))
		box.add_child(label("%s · %s" % [b.name, state], 12, MUTED if b.out else (Color8(235, 160, 95) if a.hesitant(i) else TEXT)))
	for line in a.log.slice(maxi(0, a.log.size() - 3)):
		box.add_child(label("  " + line, 12, MUTED))
	if a.done:
		box.add_child(label("낙찰받았다! 창고에 넣었다." if a.won else "이번 물건은 놓쳤다.", 12, Color8(120, 210, 120) if a.won else Color8(235, 110, 95)))
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var bid := button("%d원 부르기" % a.next_bid())
		bid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bid.disabled = not a.can_bid()
		bid.pressed.connect(func() -> void:
			a.bid()
			open_auction())
		row.add_child(bid)
		var quit := button("포기")
		quit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quit.pressed.connect(func() -> void:
			a.give_up()
			open_auction())
		row.add_child(quit)
		box.add_child(row)
	_open_shop_button(box)
	_open(box, "장터" if rules.open else "밤 장터")


func _deliverable() -> int:
	var n: int = 0
	for nm in rules.requests:
		n += 1 if rules.can_deliver(nm) else 0
	return n


## 부탁: 단골마다 지금 부탁한 경품. 창고에 있으면 건넨다. 이야기는 세 장.
var _last_thanks: String = ""


func open_requests() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_tabs(box, 4)
	if _last_thanks != "":
		var t := label(_last_thanks, 12, Color8(120, 210, 120))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 300
		box.add_child(t)
	var any: bool = false
	for nm in rules.story_defs:
		var st: StoryData = rules.story_defs[nm]
		var ch: int = int(rules.story.get(nm, 0))
		if not rules.requests.has(nm):
			if ch > 0:
				box.add_child(label("%s · 이야기 %d/3%s" % [nm, ch, " · 끝" if ch >= 3 else ""], 12, MUTED))
			continue
		any = true
		var want: StringName = rules.requests[nm]
		var p: PrizeData = rules.prizes[want]
		box.add_child(label("%s · 이야기 %d/3" % [nm, ch + 1], 12, GOLD))
		var line := label("\"" + st.lines[ch] + "\"", 12, TEXT)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = 300
		box.add_child(line)
		var row := HBoxContainer.new()
		row.add_child(PrizeArt.icon(p, 48))
		var w := label("원하는 것: %s (창고 %d)" % [p.display_name, rules.owned.count(want)], 12, rules.data.grade_colors[p.grade])
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(w)
		var b := button("건네기 +%d원" % st.rewards[ch])
		b.custom_minimum_size = Vector2(96, 30)
		b.disabled = not rules.can_deliver(nm)
		var who: String = nm
		b.pressed.connect(func() -> void:
			var th: String = st.thanks[ch]
			if rules.deliver(who):
				_last_thanks = "%s: \"%s\"" % [who, th]
				open_requests())
		row.add_child(b)
		box.add_child(row)
	if not any:
		box.add_child(label("지금 부탁한 단골이 없다. 단골은 가게에 올 때 부탁한다.", 12, MUTED))
	_open_shop_button(box)
	_open(box, "장터" if rules.open else "밤 장터")
	_last_thanks = ""


## 도감: 시리즈마다 모은 것과 보너스. 모르는 것은 ???.
func open_collection() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_tabs(box, 5)
	var done: Array = rules.completed_series()
	for sd in rules.series_defs:
		var S: SeriesData = sd
		var items := rules.series_items(S.id)
		var n: int = 0
		for id in items:
			n += 1 if rules.collected.has(id) else 0
		var complete: bool = done.has(S)
		box.add_child(label("%s  %d/%d%s" % [S.display_name, n, items.size(), "  완성!" if complete else ""], 12, GOLD if complete else TEXT))
		box.add_child(label(("✓ " if complete else "모으면: ") + S.bonus_text, 12, Color8(120, 210, 120) if complete else MUTED))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 2)
		for id in items:
			var p: PrizeData = rules.prizes[id]
			var known: bool = rules.collected.has(id)
			grid.add_child(_card(p, known, false))
		box.add_child(grid)
	var tre: Array = []
	for id in rules.prizes:
		if (rules.prizes[id] as PrizeData).treasure:
			tre.append(id)
	tre.sort()
	box.add_child(label("가게의 보물", 12, GOLD))
	for id in tre:
		var p: PrizeData = rules.prizes[id]
		var lost: bool = rules.lost_treasures.has(id)
		var known: bool = rules.collected.has(id) or lost
		var tr := HBoxContainer.new()
		var ic := PrizeArt.icon(p, 48)
		if not known or lost:
			ic.modulate = Color(0, 0, 0, 0.55) if not known else Color(0.6, 0.35, 0.35, 0.7)
		tr.add_child(ic)
		var tl := label(("★ " + p.display_name if known else "???") + (" (잃음)" if lost else ""), 12, Color(0.95, 0.45, 0.35) if lost else (rules.data.grade_colors[5] if known else MUTED))
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.add_child(tl)
		box.add_child(tr)
	_open_shop_button(box)
	_open(box, "장터" if rules.open else "밤 장터")


## 버튼 앞에 인형 그림(24px 그대로라 픽셀이 안 뭉개진다).
func _icon_on(b: Button, p: PrizeData) -> void:
	b.icon = PrizeArt.tex(p)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT


## 도감 칸: 그림과 이름. 모르는 것은 검은 그림자와 ???.
func _card(p: PrizeData, known: bool, _lost: bool) -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 100
	v.add_theme_constant_override("separation", 0)
	var ic := PrizeArt.icon(p, 48)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not known:
		ic.modulate = Color(0, 0, 0, 0.55)
	v.add_child(ic)
	var l := label(p.display_name if known else "???", 12, rules.data.grade_colors[p.grade] if known else MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 100
	v.add_child(l)
	return v


## 꾸미기: 돈으로 가게 모습을 바꾼다(작은 보너스). 기계 색·벽지는 산 것 중 하나를 골라 쓴다.
func open_decor() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_tabs(box, 3)
	box.add_child(label("가진 돈 %d원" % rules.money, 12, GOLD))
	var defs: Array = rules.decor_defs.values()
	defs.sort_custom(func(x: DecorData, y: DecorData) -> bool: return x.order < y.order)
	for dc in defs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var sw := ColorRect.new()
		sw.color = dc.color
		sw.custom_minimum_size = Vector2(10, 24)
		row.add_child(sw)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var owned_it: bool = rules.decor.has(dc.id)
		var using: bool = rules.skin == dc.id or rules.wall == dc.id
		col.add_child(label(dc.display_name + ("  (쓰는 중)" if using else ""), 12, GOLD if owned_it else TEXT))
		var dd := label(dc.desc, 12, MUTED)
		dd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dd.custom_minimum_size.x = 200
		col.add_child(dd)
		row.add_child(col)
		var did: StringName = dc.id
		var b: Button
		if not owned_it:
			b = button("%d원" % dc.cost)
			b.disabled = rules.money < dc.cost
			b.pressed.connect(func() -> void:
				if rules.buy_decor(did):
					open_decor())
		elif dc.slot == &"skin" or dc.slot == &"wall":
			b = button("빼기" if using else "쓰기")
			b.pressed.connect(func() -> void:
				rules.equip_decor(did)
				open_decor())
		else:
			b = button("있음")
			b.disabled = true
		b.custom_minimum_size = Vector2(56, 30)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		box.add_child(row)
	_open_shop_button(box)
	_open(box, "장터" if rules.open else "밤 장터")


## 가게 키우기: 돈으로 단계를 올린다. 전단지는 내일 하루.
func open_upgrades() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_tabs(box, 2)
	box.add_child(label("가진 돈 %d원" % rules.money, 12, GOLD))
	# 가게 넓히기(큰 목표): 단계마다 손님·지갑·자리 +, 가게 모습이 바뀐다
	var ex := PanelContainer.new()
	var exs := panel_style(0.5)
	exs.border_color = GOLD
	ex.add_theme_stylebox_override("panel", exs)
	var exv := VBoxContainer.new()
	ex.add_child(exv)
	exv.add_child(label("가게 넓히기 · 지금: %s (%d단계)" % [rules.stage_name(), rules.stage + 1], 12, GOLD))
	var ec: int = rules.expand_cost()
	if ec < 0:
		exv.add_child(label("더 넓힐 곳이 없다. 뽑기 제국의 주인!", 12, TEXT))
	else:
		var ed := label("다음: %s · 손님 +%d%% · 지갑 +%d%% · 손님 자리 +%d · 가게 모습이 바뀐다" % [rules.stage_name(rules.stage + 1), roundi(rules.data.expand_arrive * 100), roundi(rules.data.expand_budget * 100), rules.data.expand_queue], 12, MUTED)
		ed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ed.custom_minimum_size.x = 290
		exv.add_child(ed)
		var eb := button("넓히기 %d원 (%d%%)" % [ec, mini(100, roundi(float(rules.money) / float(ec) * 100.0))])
		eb.custom_minimum_size.y = 32
		eb.disabled = rules.money < ec
		eb.pressed.connect(func() -> void:
			if rules.expand():
				open_upgrades())
		exv.add_child(eb)
	box.add_child(ex)
	var defs: Array = rules.upgrade_defs.values()
	defs.sort_custom(func(x: UpgradeData, y: UpgradeData) -> bool: return x.order < y.order)
	for u in defs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lv: int = rules.level(u.id)
		col.add_child(label("%s  %s" % [u.display_name, "●".repeat(lv) + "○".repeat(u.max_level() - lv)], 12, GOLD if lv > 0 else TEXT))
		var d := label(u.desc, 12, MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 220
		col.add_child(d)
		row.add_child(col)
		var cost: int = rules.upgrade_cost(u.id)
		var b := button("끝" if cost < 0 else "%d원" % cost)
		b.custom_minimum_size = Vector2(64, 30)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = cost < 0 or rules.money < cost
		var uid: StringName = u.id
		b.pressed.connect(func() -> void:
			if rules.buy_upgrade(uid):
				open_upgrades())
		row.add_child(b)
		box.add_child(row)
	var fl := HBoxContainer.new()
	var fc := VBoxContainer.new()
	fc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fc.add_child(label("전단지", 12, GOLD if rules.flyer_next else TEXT))
	fc.add_child(label("내일 하루 손님 ×%.1f" % rules.data.flyer_boost, 12, MUTED))
	fl.add_child(fc)
	var fb := button("준비됨" if rules.flyer_next else "%d원" % rules.data.flyer_cost)
	fb.custom_minimum_size = Vector2(64, 30)
	fb.disabled = rules.flyer_next or rules.money < rules.data.flyer_cost
	fb.pressed.connect(func() -> void:
		if rules.buy_flyer():
			open_upgrades())
	fl.add_child(fb)
	box.add_child(fl)
	_open_shop_button(box)
	_open(box, "장터" if rules.open else "밤 장터")


## 가격 창(2026-11-29 사용자: "+-가 뭔지 모르겠다"): 막대와 설명, 손님이 오는 빠르기가 지금 값과 견줘 어떻게 되는지.
func open_price() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(label("손님이 한 번 돌릴 때 내는 돈.", 12))
	box.add_child(label("싸게 하면 손님이 더 많이 온다.", 12, Color8(120, 210, 120)))
	box.add_child(label("비싸게 하면 한 번에 더 벌지만 손님이 빨리 실망한다.", 12, Color8(235, 160, 95)))
	var now := label("", 24, GOLD)
	now.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(now)
	var effect := label("", 12)
	effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(effect)
	var sl := HSlider.new()
	sl.min_value = rules.data.price_min
	sl.max_value = rules.data.price_max
	sl.step = 1
	sl.value = rules.price
	sl.custom_minimum_size = Vector2(0, 28)
	var base_price: int = rules.data.start_price
	var show := func() -> void:
		now.text = "한 번 %d원" % rules.price
		var keep: int = rules.price
		rules.price = base_price
		var base: float = rules.arrive_rate()
		rules.price = keep
		var k: float = rules.arrive_rate() / maxf(0.0001, base)
		effect.text = "손님 오는 빠르기 ×%.1f (%d원일 때와 견줘)" % [k, base_price]
	sl.value_changed.connect(func(v: float) -> void:
		rules.set_price(int(v))
		show.call())
	show.call()
	box.add_child(sl)
	var close := button("닫기")
	close.pressed.connect(_close)
	box.add_child(close)
	_open(box, "가격")


## 검사관 알림(5일차): 위 막대 아래 붉은 띠에 "검사관이 기계까지 N초"와 "정직하게 되돌리기" 단추.
func show_inspector(secs: float) -> void:
	if _ins == null:
		_ins = PanelContainer.new()
		var st := panel_style(0.9)
		st.border_color = Color(0.9, 0.35, 0.3)
		_ins.add_theme_stylebox_override("panel", st)
		_ins.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_ins.offset_left = 6
		_ins.offset_right = -6
		_ins.offset_top = 128
		add_child(_ins)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_ins.add_child(row)
		_ins_label = label("", 12, Color(0.95, 0.55, 0.45))
		_ins_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_ins_label)
		_ins_btn = button("되돌리기")
		_ins_btn.custom_minimum_size = Vector2(72, 30)
		_ins_btn.pressed.connect(func() -> void:
			for g in 6:
				rules.set_rig(g, 1.0))
		row.add_child(_ins_btn)
	_ins_left = secs
	_ins.visible = true


func hide_inspector() -> void:
	_ins_left = -1.0
	if _ins:
		_ins.visible = false


func _tick_inspector(delta: float) -> void:
	if _ins == null or _ins_left < 0.0:
		return
	_ins_left = maxf(0.0, _ins_left - delta)
	var honest: bool = true
	for g in range(2, 6):
		honest = honest and rules.rig[g] >= rules.data.rig_tolerance
	_ins_label.text = ("검사관 도착까지 %d초" % ceili(_ins_left)) + ("" if honest else " · 조작 들킴!")
	_ins_btn.disabled = honest
	_ins_btn.text = "정직함" if honest else "되돌리기"


# ---------------------------------------------------------------- 원정(용사 알바, 2026-11-29)

var _log_seen: bool = true
var _hero_msg: String = ""


## 원정: 알바(용사 + 펫), 알바 뽑기, 던전 고르기, 어젯밤 결과, 재료, 인형 레시피.
func open_expedition() -> void:
	_log_seen = true
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_tabs(box, 6)
	box.add_child(_wrap(label("가진 돈 %d원 · 알바 %d/%d · 품삯 하루 %d원씩" % [rules.money, rules.heroes.size(), rules.data.hero_max, rules.data.hero_wage], 12, GOLD), 300))
	if _hero_msg != "":
		box.add_child(_wrap(label(_hero_msg, 12, Color8(120, 210, 120)), 300))
	if rules.heroes.is_empty():
		var t := label("용사·광부 차림의 손님이 가끔 온다. 머리 위에 구인 쪽지가 있으면(25%) 눌러서 알바로 채용하자. 용사는 던전에서 싸우고 광부는 갱도에서 광물을 캔다. 밤마다 돈과 재료를 가져온다.", 12, MUTED)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 300
		box.add_child(t)
	for i in rules.heroes.size():
		box.add_child(_hero_row(i))
	if not rules.dungeon_log.is_empty():
		var rp := button("어젯밤 원정 다시 보기")
		rp.custom_minimum_size.y = 30
		rp.pressed.connect(func() -> void:
			_close()
			replay_expedition.emit())
		box.add_child(rp)
	# 재료
	box.add_child(label("재료", 12, GOLD))
	var mg := GridContainer.new()
	mg.columns = 4
	mg.add_theme_constant_override("h_separation", 6)
	var any: bool = false
	for id in rules.material_defs:
		var n: int = int(rules.mats.get(id, 0))
		var m: MaterialData = rules.material_defs[id]
		var cell := HBoxContainer.new()
		var ic := MaterialArt.micon(m, 24)
		if n == 0:
			ic.modulate = Color(0, 0, 0, 0.45)
		cell.add_child(ic)
		cell.add_child(label("×%d" % n, 12, TEXT if n > 0 else MUTED))
		cell.tooltip_text = m.display_name
		mg.add_child(cell)
		any = any or n > 0
	box.add_child(mg)
	if not any:
		box.add_child(label("아직 없다 · 알바를 던전에 보내자", 12, MUTED))
	# 레시피
	box.add_child(label("인형 레시피 (던전 원정대)", 12, GOLD))
	for r in rules.recipe_defs:
		box.add_child(_recipe_row(r))
	_open_shop_button(box)
	_open(box, "장터" if rules.open else "밤 장터")


func _hero_row(i: int) -> Control:
	var h: Dictionary = rules.heroes[i]
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", panel_style(0.4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	pan.add_child(row)
	var hv := HeroView.new()
	hv.pet = rules.prizes.get(h.pet) if h.pet != &"" else null
	hv.miner = rules.is_miner(i)
	row.add_child(hv)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	row.add_child(col)
	var pet: PrizeData = hv.pet
	col.add_child(_wrap(label("%s %s · 힘 %d" % ["[광부]" if rules.is_miner(i) else "[용사]", h.name, rules.hero_power(i)], 12, GOLD)))
	col.add_child(_wrap(label("펫: " + (pet.display_name if pet else "없음 (캡슐을 뽑게 하자)"), 12, rules.data.grade_colors[pet.grade] if pet else MUTED)))
	var left: int = rules.data.hero_rolls_per_day - int(h.rolls)
	var rb := button("캡슐 뽑기 %d원 (남은 %d)" % [rules.data.hero_roll_cost, left])
	rb.custom_minimum_size.y = 28
	rb.disabled = left <= 0 or rules.money < rules.data.hero_roll_cost or rules.stock.is_empty()
	var hi: int = i
	rb.pressed.connect(func() -> void:
		var got: StringName = rules.hero_roll(hi)
		if got == &"":
			_hero_msg = "%s: 꽝!" % h.name
		else:
			var gp: PrizeData = rules.prizes[got]
			_hero_msg = ("%s: %s · 새 펫이 됐다! 힘 %d" % [h.name, gp.display_name, rules.hero_power(hi)]) if rules.heroes[hi].pet == got else ("%s: %s (창고로)" % [h.name, gp.display_name])
		open_expedition())
	col.add_child(rb)
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 3)
	for dd in rules.places_for(rules.is_miner(i)):
		var d: DungeonData = dd
		var b := button("%s %s" % [d.display_name.split(" ")[-1] if not d.mine else d.display_name.split(" ")[0], "★".repeat(d.need / 2 + 1)])
		b.custom_minimum_size = Vector2(0, 26)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "%s · 힘 %d 필요 · %s" % [d.display_name, d.need, d.desc]
		if h.dungeon == d.id:
			b.add_theme_color_override("font_color", GOLD)
			var st := panel_style(0.95)
			st.border_color = GOLD
			b.add_theme_stylebox_override("normal", st)
		var did: StringName = d.id
		b.pressed.connect(func() -> void:
			rules.set_dungeon(hi, did)
			open_expedition())
		dr.add_child(b)
	col.add_child(dr)
	var cur: DungeonData = rules.dungeon_def(h.dungeon)
	if cur:
		var pw: int = rules.hero_power(i)
		var chance: int = 100 if pw >= cur.need else roundi(float(pw) / float(cur.need) * 100.0)
		col.add_child(_wrap(label("%s · 힘 %d 필요 · 성공 %d%% · %d~%d원" % [cur.display_name, cur.need, chance, cur.money_min, cur.money_max], 12, Color8(120, 210, 120) if chance >= 100 else Color8(235, 180, 95))))
	return pan


## 긴 글은 줄바꿈(창이 화면 밖으로 넓어지지 않게).
func _wrap(l: Label, w: float = 190.0) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	return l


func _recipe_row(r: RecipeData) -> Control:
	var p: PrizeData = rules.prizes.get(r.result)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var known: bool = rules.collected.has(r.result)
	var ic := PrizeArt.icon(p, 48)
	if not known:
		ic.modulate = Color(0, 0, 0, 0.55)
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)
	col.add_child(label(p.display_name if known else "??? (%s)" % rules.data.grade_names[p.grade], 12, rules.data.grade_colors[p.grade]))
	var need := HBoxContainer.new()
	need.add_theme_constant_override("separation", 2)
	var n: Dictionary = ShopRules.needs_of(r)
	for m in n:
		var md: MaterialData = rules.material_defs.get(m)
		need.add_child(MaterialArt.micon(md, 24))
		var have: int = int(rules.mats.get(m, 0))
		need.add_child(label("%d/%d" % [have, n[m]], 12, Color8(120, 210, 120) if have >= int(n[m]) else MUTED))
	col.add_child(need)
	var b := button("만들기 %d원" % r.cost)
	b.custom_minimum_size = Vector2(76, 30)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not rules.can_craft(r)
	b.pressed.connect(func() -> void:
		if rules.craft(r):
			_hero_msg = "%s을(를) 만들었다! 창고에 들어갔다" % p.display_name
			open_expedition())
	row.add_child(b)
	return row
