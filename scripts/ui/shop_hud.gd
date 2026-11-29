class_name ShopHud
extends CanvasLayer
## 가게 화면 글자와 창(세로). 위: 며칠째·시계 줄·돈·평판. 아래: 확률 / 값 − + / 경품. 창은 TplModalDim 위에 띄운다.
## 규칙(ShopRules)의 조작 함수를 바로 부른다(틱 사이, 같은 스레드).

signal next_day_pressed()

const TEXT := Color(0.93, 0.88, 0.78)
const MUTED := Color(0.93, 0.88, 0.78, 0.6)
const GOLD := Color(0.95, 0.78, 0.42)
const PANEL := Color(0.05, 0.04, 0.035, 0.92)

var rules: ShopRules
var band: TplNoticeBand
var title: TplAreaTitle
var _day: Label
var _money: Label
var _rep: Label
var _clock: ProgressBar
var _price: Label
var _dim: TplModalDim
var _win: Control


func setup(r: ShopRules) -> void:
	rules = r
	_top()
	_bottom()
	band = TplNoticeBand.make(self, 64.0, 360.0, 26.0, 12)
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
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	_money = label("", 12)
	row.add_child(_money)
	_rep = label("", 12)
	row.add_child(_rep)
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


func _bottom() -> void:
	var row := HBoxContainer.new()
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
	var minus := button("−", 12)
	minus.custom_minimum_size.x = 40
	minus.pressed.connect(func() -> void: rules.set_price(rules.price - 1))
	row.add_child(minus)
	_price = label("", 12)
	_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_price.custom_minimum_size.x = 64
	row.add_child(_price)
	var plus := button("+", 12)
	plus.custom_minimum_size.x = 40
	plus.pressed.connect(func() -> void: rules.set_price(rules.price + 1))
	row.add_child(plus)
	var stock := button("경품")
	stock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stock.pressed.connect(open_stock)
	row.add_child(stock)


func _process(_delta: float) -> void:
	if rules == null:
		return
	_day.text = "%d일째" % rules.day
	_money.text = "돈 %d" % rules.money
	_rep.text = "평판 %d" % roundi(rules.reputation)
	_rep.add_theme_color_override("font_color", TEXT.lerp(Color(0.95, 0.4, 0.35), clampf((50.0 - rules.reputation) / 40.0, 0.0, 1.0)))
	_clock.value = rules.clock / rules.data.day_length * 100.0
	_price.text = "한 번 %d" % rules.price


func window_open() -> bool:
	return _win != null


func _open(content: Control, head: String) -> VBoxContainer:
	_close()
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
	v.add_child(content)
	_win = center
	_dim.open()
	return v


func _close() -> void:
	if _win:
		_win.queue_free()
		_win = null
	_dim.close()


## 확률 창: 등급(귀함~가보)마다 실제 배수 막대. 표지판 확률과 실제 확률을 나란히 보인다.
func open_odds() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(label("표지판에는 왼쪽 확률이 적혀 있다. 실제는 오른쪽.", 12, MUTED))
	for g in range(5, 1, -1):
		var row := VBoxContainer.new()
		var top := HBoxContainer.new()
		var nm := label(rules.data.grade_names[g], 12, rules.data.grade_colors[g])
		nm.custom_minimum_size.x = 48
		top.add_child(nm)
		top.add_child(label("표지판 1/%d" % rules.data.sign_odds[g], 12, MUTED))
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
			var p: float = rules.real_chances()[grade]
			real.text = "실제 " + ("없음" if p <= 0.0 else "1/%d" % roundi(1.0 / p))
			real.add_theme_color_override("font_color", TEXT if rules.rig[grade] >= 0.95 else Color(0.95, 0.45, 0.35))
		sl.value_changed.connect(func(v: float) -> void:
			rules.set_rig(grade, v)
			show.call())
		show.call()
		row.add_child(sl)
		box.add_child(row)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	var honest := button("정직하게")
	honest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	honest.pressed.connect(func() -> void:
		for g in 6:
			rules.set_rig(g, 1.0)
		open_odds())
	btns.add_child(honest)
	var close := button("닫기")
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(_close)
	btns.add_child(close)
	box.add_child(btns)
	_open(box, "확률")


## 경품 창: 기계 안 / 창고. 누르면 옮긴다. 보물은 금빛.
func open_stock() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(label("누르면 옮긴다. 보물을 넣으면 손님이 몰린다.", 12, MUTED))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 6)
	box.add_child(cols)
	for side in [0, 1]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 3)
		col.add_child(label("기계 안" if side == 0 else "창고", 12, GOLD))
		var list: Array[StringName] = rules.stock if side == 0 else rules.owned
		var sorted: Array = list.duplicate()
		sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return (rules.prizes[a] as PrizeData).grade > (rules.prizes[b] as PrizeData).grade)
		for id in sorted:
			var p: PrizeData = rules.prizes[id]
			var b := button(("★ " if p.treasure else "") + p.display_name)
			b.custom_minimum_size.y = 30
			b.add_theme_color_override("font_color", rules.data.grade_colors[p.grade])
			var pid: StringName = id
			var s: int = side
			b.pressed.connect(func() -> void:
				if s == 0:
					rules.take(pid)
				else:
					rules.put(pid)
				open_stock())
			col.add_child(b)
		cols.add_child(col)
	var close := button("닫기")
	close.pressed.connect(_close)
	box.add_child(close)
	_open(box, "경품")


## 하루 결산.
func open_day_end() -> void:
	var s: Dictionary = rules.stats
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	for line in ["손님이 %d번 돌렸다" % s.rolls, "번 돈 %d" % s.income, "대박 %d" % s.jackpots, "기분 좋게 간 손님 %d · 화나서 간 손님 %d" % [s.happy, s.angry], "평판 %d" % roundi(rules.reputation)]:
		box.add_child(label(line, 12))
	for id in s.lost:
		box.add_child(label("잃은 보물: " + (rules.prizes[id] as PrizeData).display_name, 12, Color(0.95, 0.45, 0.35)))
	var next := button("다음 날")
	next.pressed.connect(func() -> void:
		_close()
		next_day_pressed.emit())
	box.add_child(next)
	_open(box, "%d일째 끝" % (rules.day - 1))
