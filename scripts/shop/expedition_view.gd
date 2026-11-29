class_name ExpeditionView
extends Control
## 밤의 원정 화면(화면만, 2026-11-29 사용자): 규칙이 이미 정한 결과(ShopRules.dungeon_log)를 알바마다 한 줄로 보여 준다.
## 용사: 던전에서 펫과 함께 몬스터를 쓰러뜨리고, 쓰러뜨린 몬스터마다 그 재료가 떨어진다(가져온 재료 수 = 쓰러뜨린 수).
##        실패하면 큰 몬스터에게 막혀 튕겨 나간다.
## 광부: 갱도의 광맥을 곡괭이로 캐고, 캔 광석은 수레를 거쳐 위 줄에 쌓인다.
## 누르면 끝으로 건너뛰고, 끝난 뒤 누르면 닫힌다.

signal finished()

const FONT: Font = preload("res://assets/fonts/Galmuri11.ttf")
const K := Color8(18, 14, 22)
const ENTER: float = 1.0      ## 들어오는 시간
const CYC: float = 1.1        ## 몬스터 하나·광석 하나
const BOSS: float = 2.6       ## 실패: 큰 몬스터와 싸우는 시간
const END: float = 1.4        ## 돈 보이기

## 몬스터 모양(화면만): 떨어뜨리는 재료마다. [shape, ears, face, acc, main, sub]
const MON: Dictionary = {
	&"slime_goo": [&"slime", &"none", &"angry", &"none", Color8(112, 208, 96), Color8(216, 248, 192)],
	&"bat_wing": [&"blob", &"cat", &"angry", &"wings", Color8(90, 72, 112), Color8(140, 110, 170)],
	&"old_bone": [&"blob", &"none", &"x", &"none", Color8(232, 224, 200), Color8(176, 164, 136)],
	&"iron_ore": [&"robot", &"none", &"angry", &"none", Color8(124, 124, 132), Color8(192, 196, 204)],
	&"mana_crystal": [&"ghost", &"none", &"star", &"none", Color8(80, 200, 232), Color8(208, 244, 255)],
	&"golem_core": [&"robot", &"round", &"angry", &"spots", Color8(150, 110, 80), Color8(248, 180, 60)],
	&"phoenix_feather": [&"bird", &"horn", &"angry", &"wings", Color8(232, 72, 48), Color8(248, 192, 64)],
	&"dragon_scale": [&"dragon", &"horn", &"angry", &"wings", Color8(232, 184, 48), Color8(200, 64, 48)],
}
## 던전마다 실패할 때 막아서는 큰 몬스터.
const BOSS_OF: Dictionary = {&"slime_cave": &"slime_goo", &"old_mine": &"golem_core", &"dragon_nest": &"dragon_scale"}
## 배경 색 [벽, 벽 줄, 바닥].
const LOOK: Dictionary = {
	&"slime_cave": [Color8(30, 52, 40), Color8(22, 40, 30), Color8(40, 64, 44)],
	&"old_mine": [Color8(54, 42, 34), Color8(40, 30, 24), Color8(70, 54, 40)],
	&"dragon_nest": [Color8(60, 26, 26), Color8(44, 18, 18), Color8(84, 40, 30)],
	&"shallow_shaft": [Color8(58, 46, 38), Color8(42, 32, 26), Color8(78, 60, 44)],
	&"deep_shaft": [Color8(36, 30, 44), Color8(26, 22, 32), Color8(54, 44, 58)],
}

var sfx: ShopSfx
var _lanes: Array = []    # 줄마다 {e, d, miner, pet, mats, n, dur, ev}
var _t: float = 0.0
var _last: float = 0.0
var _total: float = 0.0
var _mons: Dictionary = {}   # 재료 id → 몬스터 PrizeData


func setup(rules: ShopRules, log: Array) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for i in log.size():
		var e: Dictionary = log[i]
		var miner: bool = e.get("job", &"hero") == &"miner"
		var mats: Array = []
		for m in e.mats:
			mats.append(rules.material_defs.get(m))
		var n: int = mats.size()
		var dur: float = ENTER + (n * CYC if e.ok else BOSS + 1.0) + END
		var ev: Array = []   # [시각, 소리]
		if e.ok:
			for k in n:
				var t0: float = ENTER + k * CYC
				ev.append([t0 + CYC * 0.42, &"crank" if miner else &"stomp"])
				ev.append([t0 + CYC * 0.8, &"pop"])
			ev.append([ENTER + n * CYC + 0.1, &"coin"])
		else:
			for k in 3:
				ev.append([ENTER + 0.5 + k * 0.6, &"stomp"])
			ev.append([ENTER + BOSS, &"lost"])
		var pid: StringName = e.get("pet", &"")
		_lanes.append({"e": e, "d": rules.dungeon_def(e.dungeon), "miner": miner, "pet": rules.prizes.get(pid) if pid != &"" else null, "mats": mats, "n": n, "dur": dur, "ev": ev})
		_total = maxf(_total, dur)


func _gui_input(ev: InputEvent) -> void:
	var press: bool = (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed) or (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed)
	if not press:
		return
	accept_event()
	if _t < _total:
		_t = _total   # 건너뛰기
		_last = _total
	else:
		finished.emit()
		queue_free()


func _process(delta: float) -> void:
	_t += delta
	if sfx:
		for l in _lanes:
			for e in l.ev:
				if e[0] > _last and e[0] <= _t:
					sfx.play(e[1], -12.0 if e[1] != &"lost" else -8.0)
	_last = _t
	if _t > _total + 2.5:   # 그대로 두어도 닫힌다
		finished.emit()
		queue_free()
		return
	queue_redraw()


func _mon(m: MaterialData) -> PrizeData:
	var id: StringName = m.id if m else &"slime_goo"
	if not _mons.has(id):
		var lk: Array = MON.get(id, MON[&"slime_goo"])
		var p := PrizeData.new()
		p.id = StringName("mon_" + String(id))
		p.shape = lk[0]
		p.ears = lk[1]
		p.face = lk[2]
		p.acc = lk[3]
		p.main = lk[4]
		p.sub = lk[5]
		_mons[id] = p
	return _mons[id]


func _draw() -> void:
	var sz: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, sz), Color8(10, 8, 12))
	draw_string(FONT, Vector2(16, 34), "밤의 원정", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.95, 0.78, 0.42))
	draw_string(FONT, Vector2(16, 54), "누르면 건너뛴다" if _t < _total else "누르면 닫는다", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.93, 0.88, 0.78, 0.6))
	var top: float = 66.0
	var h: float = minf(170.0, floorf((sz.y - top - 16.0) / maxf(1.0, float(_lanes.size()))))
	for i in _lanes.size():
		_draw_lane(_lanes[i], Rect2(0, top + i * h, sz.x, h - 6.0))


func _draw_lane(l: Dictionary, r: Rect2) -> void:
	var d: DungeonData = l.d
	var lk: Array = LOOK.get(d.id if d else &"slime_cave", LOOK[&"slime_cave"])
	var floor_y: float = r.end.y - 22.0
	# 배경: 벽돌 벽, 바닥, 횃불
	draw_rect(r, lk[0])
	for y in range(int(r.position.y), int(floor_y), 12):
		var off: int = 0 if (y / 12) % 2 == 0 else 10
		for x in range(-off, int(r.size.x), 20):
			draw_rect(Rect2(x, y, 1, 12), lk[1])
		draw_rect(Rect2(0, y, r.size.x, 1), lk[1])
	draw_rect(Rect2(r.position.x, floor_y, r.size.x, r.end.y - floor_y), lk[2])
	draw_rect(Rect2(r.position.x, floor_y, r.size.x, 2), lk[2].lightened(0.15))
	for tx in [120.0, 300.0]:
		var fl: float = 0.7 + 0.3 * sin(_t * 9.0 + tx)
		draw_circle(Vector2(tx, r.position.y + 30), 26.0, Color(1.0, 0.6, 0.25, 0.07 * fl))
		draw_rect(Rect2(tx - 1, r.position.y + 30, 2, 8), Color8(90, 60, 40))
		draw_rect(Rect2(tx - 2, r.position.y + 24 - fl * 2.0, 4, 6), Color(1.0, 0.7, 0.3, fl))
	var miner: bool = l.miner
	if miner:
		_draw_mine_bits(l, r, floor_y)
	# 머리 글: 이름과 곳
	var e: Dictionary = l.e
	draw_rect(Rect2(r.position + Vector2(6, 4), Vector2(170, 16)), Color(0, 0, 0, 0.45))
	draw_string(FONT, r.position + Vector2(10, 16), "%s · %s" % [e.name, d.display_name if d else ""], HORIZONTAL_ALIGNMENT_LEFT, 164, 12, Color(0.93, 0.88, 0.78))
	# 위 오른쪽: 모은 재료
	var lt: float = _t - ENTER
	var got: int = clampi(int(floorf(lt / CYC)), 0, l.n) if e.ok and lt >= 0.0 else 0
	for k in got:
		var m: MaterialData = l.mats[k]
		var p: Vector2 = Vector2(r.end.x - 20 - k * 22, r.position.y + 14)
		draw_texture_rect(MaterialArt.mtex(m), Rect2(p - Vector2(10, 10), Vector2(20, 20)), false)
	if miner:
		_draw_miner(l, r, floor_y)
	else:
		_draw_hero(l, r, floor_y)


## 갱도: 나무 버팀목, 오른쪽 광맥 벽, 왼쪽 수레.
func _draw_mine_bits(l: Dictionary, r: Rect2, floor_y: float) -> void:
	for x in [70.0, 180.0]:
		draw_rect(Rect2(x - 3, r.position.y + 22, 6, floor_y - r.position.y - 22), Color8(110, 76, 44))
		draw_rect(Rect2(x - 3, r.position.y + 22, 6, floor_y - r.position.y - 22).grow(-2), Color8(140, 98, 58))
	draw_rect(Rect2(60, r.position.y + 20, 130, 6), Color8(110, 76, 44))
	var wall := Rect2(290, r.position.y + 22, r.end.x - 290, floor_y - r.position.y - 22)
	draw_rect(wall, Color8(70, 62, 66))
	var vr := RandomNumberGenerator.new()
	vr.seed = 7
	var left: int = l.n - _done_count(l)
	for k in 9:
		var p := Vector2(vr.randf_range(wall.position.x + 6, wall.end.x - 8), vr.randf_range(wall.position.y + 6, wall.end.y - 8))
		var c: Color = (l.mats[k % maxi(1, l.n)] as MaterialData).main if l.n > 0 and k < left + 3 else Color8(90, 84, 88)
		draw_rect(Rect2(p.round(), Vector2(4, 3)), c)
		if fmod(_t * 2.0 + k, 3.0) < 0.15:
			draw_rect(Rect2(p.round() + Vector2(1, -1), Vector2(1, 1)), Color(1, 1, 1, 0.9))
	# 수레(캔 만큼 쌓인다)
	var cart := Rect2(20, floor_y - 18, 40, 14)
	draw_rect(cart.grow(1), K)
	draw_rect(cart, Color8(96, 80, 70))
	draw_circle(Vector2(28, floor_y - 2), 4.0, K)
	draw_circle(Vector2(52, floor_y - 2), 4.0, K)
	for k in _done_count(l):
		var m: MaterialData = l.mats[k]
		draw_rect(Rect2(24 + (k % 4) * 8, floor_y - 22 - (k / 4) * 5, 7, 5), m.main if m else Color.GRAY)


func _done_count(l: Dictionary) -> int:
	if not l.e.ok:
		return 0
	var lt: float = _t - ENTER
	if lt < 0.0:
		return 0
	return mini(l.n, int(floorf(lt / CYC + 0.25)))


## 용사: 걸어 들어와 몬스터를 하나씩 베고, 펫이 빛을 쏜다. 실패하면 큰 몬스터에게 튕겨 나간다.
func _draw_hero(l: Dictionary, r: Rect2, floor_y: float) -> void:
	var e: Dictionary = l.e
	var hx: float = lerpf(-30.0, 120.0, clampf(_t / ENTER, 0.0, 1.0))
	var swing: float = -1.0   # 0~1 휘두르는 중
	var lt: float = _t - ENTER
	var mon_x: float = INF
	var mon_p: PrizeData = null
	var mon_a: float = 1.0
	var mon_s: int = 1
	var flash: bool = false
	var drop_k: float = -1.0
	var drop_m: MaterialData = null
	var drop_from: Vector2 = Vector2.ZERO
	if e.ok and lt >= 0.0 and lt < l.n * CYC:
		var k: int = int(lt / CYC)
		var c: float = fmod(lt, CYC) / CYC
		var m: MaterialData = l.mats[k]
		mon_p = _mon(m)
		mon_x = lerpf(400.0, 200.0, clampf(c / 0.32, 0.0, 1.0))
		if c >= 0.3 and c < 0.5:
			swing = (c - 0.3) / 0.2
		flash = c >= 0.42 and c < 0.52
		if c >= 0.55:
			mon_a = clampf(1.0 - (c - 0.55) / 0.15, 0.0, 1.0)
		if c >= 0.68:
			drop_k = (c - 0.68) / 0.32
			drop_m = m
			drop_from = Vector2(200, floor_y - 24)
	elif not e.ok and lt >= 0.0:
		var bid: StringName = BOSS_OF.get(l.d.id if l.d else &"", &"slime_goo")
		mon_p = _mon_by(bid)
		mon_s = 2
		mon_x = lerpf(440.0, 250.0, clampf(lt / 0.5, 0.0, 1.0))
		if lt < BOSS:
			var sw: float = fmod(maxf(0.0, lt - 0.3), 0.6) / 0.6
			if lt > 0.3 and sw < 0.4:
				swing = sw / 0.4
		else:   # 튕겨 나간다
			var kb: float = clampf((lt - BOSS) / 0.6, 0.0, 1.0)
			hx = lerpf(120.0, -60.0, kb)
	# 몬스터
	if mon_p != null and mon_a > 0.0:
		var mp := Vector2(mon_x, floor_y - 24.0 * mon_s - 2.0 + roundf(sin(_t * 6.0) * 1.5))
		if flash:
			mp.x += 4.0
		draw_rect(Rect2(Vector2(mp.x - 18 * mon_s, floor_y - 3), Vector2(36 * mon_s, 4)), Color(0, 0, 0, 0.3))
		PrizeArt.draw(self, mon_p, mp, mon_s * 2, Color(1, 1, 1, mon_a) if not flash else Color(3, 3, 3, 1))
		if flash:
			draw_string(FONT, mp + Vector2(-6, -20), "-%d" % (8 + l.n), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.9, 0.5))
		if not e.ok and lt > 0.3 and lt < BOSS and swing > 0.6:   # 막힌다: 불꽃만
			for k2 in 4:
				var a: float = _t * 20.0 + k2 * 1.6
				draw_rect(Rect2((mp + Vector2(-44, -6) + Vector2(cos(a), sin(a)) * 10.0).round(), Vector2(3, 3)), Color(1, 0.9, 0.5))
	# 떨어진 재료가 위 줄로
	if drop_m != null and drop_k >= 0.0:
		var k3: int = int(lt / CYC)
		var to := Vector2(r.end.x - 20 - k3 * 22, r.position.y + 14)
		var p: Vector2 = drop_from.lerp(to, drop_k * drop_k) + Vector2(0, -sin(drop_k * PI) * 30.0)
		draw_texture_rect(MaterialArt.mtex(drop_m), Rect2(p.round() - Vector2(10, 10), Vector2(20, 20)), false)
	# 용사와 펫
	var o := Vector2(roundf(hx), floor_y)
	var step: int = int(_t * 8.0) % 2 if _t < ENTER else 0
	draw_set_transform(o, 0.0, Vector2(2, 2))   # 사람·펫은 2배
	PersonArt.hero(self, Vector2.ZERO, null, _t, step, false, false)
	_sword(Vector2.ZERO, swing)
	var pp := Vector2(-20, -30 + roundf(sin(_t * 4.0) * 2.0))
	if l.pet:
		if swing > 0.0 and e.ok:
			pp += Vector2(6, -4)
		PrizeArt.draw(self, l.pet, pp, 1)
	draw_set_transform(Vector2.ZERO)
	if l.pet and swing > 0.0 and e.ok:   # 펫이 쏘는 빛
		var bolt: Vector2 = (o + pp * 2.0).lerp(Vector2(mon_x, floor_y - 24), swing)
		draw_rect(Rect2(bolt.round() - Vector2(3, 3), Vector2(6, 6)), Color(1, 1, 0.8, 0.9))
	# 끝: 돈 또는 빈손
	if lt >= (l.n * CYC if e.ok else BOSS + 0.6):
		_end_text(l, r, o)


func _mon_by(id: StringName) -> PrizeData:
	var m := MaterialData.new()
	m.id = id
	return _mon(m)


## 손에 든 검(swing 0~1이면 위에서 앞으로 벤다, 음수면 들고 서 있다).
func _sword(o: Vector2, swing: float) -> void:
	var hand: Vector2 = o + Vector2(8, -17)
	var a: float = -1.2 if swing < 0.0 else lerpf(-2.4, 0.5, swing)
	var dir := Vector2(cos(a), sin(a))
	draw_line(hand, hand + dir * 18.0, K, 4.0)
	draw_line(hand, hand + dir * 17.0, Color8(214, 220, 230), 2.0)
	draw_rect(Rect2(hand - Vector2(2, 2), Vector2(4, 4)), Color8(222, 176, 82))
	if swing >= 0.0 and swing <= 1.0:   # 벤 자리의 호
		draw_arc(hand, 20.0, -2.2, lerpf(-2.2, 0.5, swing), 12, Color(1, 1, 1, 0.5 * (1.0 - swing)), 2.0)


## 광부: 광맥 앞에서 곡괭이를 내리치고, 튄 광석이 수레로 간다.
func _draw_miner(l: Dictionary, r: Rect2, floor_y: float) -> void:
	var e: Dictionary = l.e
	var mx: float = lerpf(-20.0, 236.0, clampf(_t / ENTER, 0.0, 1.0))
	var lt: float = _t - ENTER
	var o := Vector2(roundf(mx), floor_y)
	var a: float = -0.9
	var hit: bool = false
	var chunk_k: float = -1.0
	var chunk_m: MaterialData = null
	if e.ok and lt >= 0.0 and lt < l.n * CYC:
		var c: float = fmod(lt, CYC) / CYC
		a = lerpf(-2.3, 0.3, clampf((c - 0.15) / 0.27, 0.0, 1.0)) if c < 0.42 else lerpf(0.3, -0.9, clampf((c - 0.42) / 0.3, 0.0, 1.0))
		hit = c >= 0.42 and c < 0.5
		if c >= 0.45:
			chunk_k = (c - 0.45) / 0.55
			chunk_m = l.mats[int(lt / CYC)]
	elif not e.ok and lt >= 0.0:   # 캐도 돌만 나온다
		var c2: float = fmod(lt, 0.8) / 0.8
		a = lerpf(-2.3, 0.3, c2) if lt < BOSS else -0.9
		hit = c2 > 0.9 and lt < BOSS
	var step: int = int(_t * 8.0) % 2 if _t < ENTER else 0
	draw_set_transform(o, 0.0, Vector2(2, 2))
	PersonArt.hero(self, Vector2.ZERO, null, _t, step, true, false)
	PersonArt.pickaxe(self, Vector2(6, -17), a)
	if l.pet:
		PrizeArt.draw(self, l.pet, Vector2(-20, -30 + roundf(sin(_t * 4.0) * 2.0)), 1)
	draw_set_transform(Vector2.ZERO)
	if hit:
		for k in 6:
			var d := Vector2(cos(k * 1.1 + _t * 5.0), sin(k * 1.1 + _t * 5.0))
			draw_rect(Rect2((Vector2(286, floor_y - 26) + d * 7.0).round(), Vector2(2, 2)), Color(1, 0.85, 0.4))
	if chunk_m != null:
		var p: Vector2 = Vector2(286, floor_y - 26).lerp(Vector2(40, floor_y - 24), chunk_k) + Vector2(0, -sin(chunk_k * PI) * 40.0)
		draw_texture_rect(MaterialArt.mtex(chunk_m), Rect2(p.round() - Vector2(8, 8), Vector2(16, 16)), false)
	if lt >= (l.n * CYC if e.ok else BOSS + 0.6):
		_end_text(l, r, o)


func _end_text(l: Dictionary, r: Rect2, o: Vector2) -> void:
	var e: Dictionary = l.e
	var c := r.position + (Vector2(190, 46) if e.ok else Vector2(16, 46))
	draw_rect(Rect2(c - Vector2(8, 16), Vector2(116, 24)), Color(0, 0, 0, 0.55))
	if e.ok:
		draw_string(FONT, c, "+%d원 · 재료 %d" % [e.money, l.n], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color8(250, 210, 90))
		for k in 3:   # 동전이 튄다
			var ph: float = fmod(_t * 1.5 + k * 0.33, 1.0)
			draw_rect(Rect2((o + Vector2(-6 + k * 6, -44 - ph * 20.0)).round(), Vector2(3, 3)), Color(0.96, 0.77, 0.25, 1.0 - ph))
	else:
		draw_string(FONT, c, "빈손 · 힘이 모자라다", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color8(235, 110, 95))
		draw_rect(r, Color(0.3, 0.0, 0.0, 0.18))
