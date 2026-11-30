extends SceneTree
## 규칙 테스트: godot --headless --path . -s tests/run_all.gd  (실패가 있으면 종료 코드 1)

var _pass: int = 0
var _fail: int = 0
var d: GameData


func check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		printerr("실패: ", what)


func _init() -> void:
	d = GameData.load_default()
	_data()
	_chances()
	_determinism()
	_fallback()
	_rig_lowers_jackpots()
	_treasure_lost()
	_inspector()
	_reputation_honest_vs_stingy()
	_lure()
	_shop_ops()
	_day_end_regulars()
	_regular_names()
	_rep_reasons()
	_save_roundtrip()
	_machines()
	_upgrades()
	_flyer_showcase()
	_auction()
	_day_lengths()
	_events()
	_collection()
	_store_rotation()
	_requests()
	_favs()
	_hands2()
	_heroes()
	_rig2()
	_hands()
	_decor()
	print("통과 %d, 실패 %d" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)


func _day(r: ShopRules) -> void:
	r.start_day()
	var n: int = 0
	while r.open and n < 100000:
		r.step()
		n += 1


func _data() -> void:
	check(d.prizes.size() == 55, "인형 55종(시리즈 7 × 6, 레시피 8, 보물 5)")
	var looks: Dictionary = {}
	var dup: int = 0
	for p in d.prizes:
		if p.grade >= 2:
			var k: String = "%s/%s/%s/%s" % [p.shape, p.ears, p.face, p.acc]
			dup += 1 if looks.has(k) else 0
			looks[k] = true
	check(dup == 0, "파랑(등급 2) 이상은 모양이 모두 다르다")
	var ids: Dictionary = {}
	for p in d.prizes:
		ids[p.id] = true
	var bad: int = 0
	for st in d.stories:
		for w in (st as StoryData).wants:
			bad += 0 if ids.has(StringName(w)) else 1
		bad += 0 if ids.has(st.gift) and ids.has(st.fav) else 1
	check(bad == 0, "이야기의 부탁·선물·좋아하는 인형은 모두 표에 있다")
	for p in d.prizes:
		check(p.treasure == (p.series == &""), "보물만 시리즈가 없다: " + p.display_name)
	for sd in d.series:
		check(d.new_rules().series_items((sd as SeriesData).id).size() in [5, 6, 8], "시리즈마다 다섯·여섯(던전 원정대는 여덟): " + (sd as SeriesData).display_name)
	for st in d.stories:
		var S: StoryData = st
		check(d.shop.regular_names.has(S.regular) and S.wants.size() == 3 and S.lines.size() == 3 and S.thanks.size() == 3 and S.rewards.size() == 3, "단골 이야기 세 장: " + S.regular)
		for w in S.wants:
			check(d.new_rules().prizes.has(StringName(w)), "부탁 경품이 표에 있다: " + w)
	var t: int = 0
	for p in d.prizes:
		t += 1 if p.treasure else 0
		check(p.treasure == (p.grade == 5), "가보만 보물: " + p.display_name)
	check(t == 5, "보물 다섯(경매 둘)")
	var r := d.new_rules()
	for id in r.stock + r.owned:
		check(r.prizes.has(id), "시작 경품 id가 표에 있다: " + id)


func _chances() -> void:
	var r := d.new_rules()
	var s := r.sign_chances()
	var sum: float = 0.0
	for v in s:
		sum += v
	check(absf(sum - 1.0) < 0.0001, "표지판 확률 합 1")
	check(absf(s[5] - 1.0 / 400.0) < 1e-6 and absf(s[1] - 1.0 / 3.0) < 1e-6, "표지판 1/N")
	r.set_rig(5, 0.0)
	check(r.real_chances()[5] == 0.0, "rig 0이면 그 등급은 안 나온다")
	r.set_rig(4, 9.0)
	check(r.rig[4] == d.shop.rig_max, "rig는 범위 안으로")


func _determinism() -> void:
	var a := d.new_rules(42)
	var b := d.new_rules(42)
	_day(a)
	_day(b)
	check(a.state_hash() == b.state_hash() and a.money == b.money, "같은 시드면 같은 하루")
	var c := d.new_rules(43)
	_day(c)
	check(c.state_hash() != a.state_hash(), "다른 시드면 다른 하루")


func _fallback() -> void:
	var r := d.new_rules(5)
	r.stock.clear()
	r.stock.append(&"bunny_mail")   # 귀함 하나뿐
	var got: StringName = r._take_prize(5)
	check(got == &"bunny_mail", "가보가 없으면 있는 아래 등급을 준다")
	check(r._take_prize(5) == &"", "기계가 비면 꽝")


func _count_jackpots(rig3: float, seed_value: int) -> int:
	var r := d.new_rules(seed_value)
	for g in range(3, 6):
		r.set_rig(g, rig3)
	var n: int = 0
	for i in 20000:
		if r.roll_grade() >= 3:
			n += 1
	return n


func _rig_lowers_jackpots() -> void:
	var honest: int = _count_jackpots(1.0, 9)
	var stingy: int = _count_jackpots(0.3, 9)
	var expect: float = 20000.0 * (1.0 / 20.0 + 1.0 / 80.0 + 1.0 / 400.0)
	check(absf(float(honest) - expect) < expect * 0.12, "정직하면 표지판대로(%d / %.0f)" % [honest, expect])
	check(stingy < honest * 0.45, "짜게 하면 진귀 이상이 줄어든다(%d < %d)" % [stingy, honest])


func _treasure_lost() -> void:
	var r := d.new_rules(3)
	r.stock.clear()
	r.stock.append(&"heirloom_pen")
	for g in 5:
		r.set_rig(g, 0.0)
	r.set_rig(5, 1.5)
	r.data = r.data.duplicate()
	r.data.sign_odds = PackedInt32Array([0, 3, 7, 20, 80, 1])   # 시험: 가보가 늘 나온다
	var lost: Array = []
	var jp: Array = []
	r.treasure_lost.connect(func(id: StringName) -> void: lost.append(id))
	r.jackpot.connect(func(_c: Customer, g: int, _id: StringName) -> void: jp.append(g))
	var rep0: float = r.reputation
	r.start_day()
	var c := r._new_customer(Customer.Kind.GUEST)
	c.budget = 100
	r._set_state(c, Customer.State.ROLLING)
	r._roll(c)
	check(c.pending == &"heirloom_pen" and lost.is_empty(), "대박 캡슐은 바꿔치기 시간 동안 기다린다")
	for i in int(r.data.swap_window * 30.0) + 2:
		r._step_customer(c)
	check(lost == [&"heirloom_pen"] and jp == [5], "가보 대박이면 보물을 잃는다")
	check(not r.stock.has(&"heirloom_pen") and r.reputation > rep0, "보물은 기계에서 빠지고 평판은 오른다")
	check(c.state == Customer.State.LEAVING, "대박 손님은 들고 떠난다")


func _inspector() -> void:
	for revert in [false, true]:
		var r := d.new_rules(11)
		r.day = 3
		r.money = 100
		r.start_day()
		r.inspector_at = 1.0
		r.set_rig(4, 0.2)
		var res: Array = []
		r.inspected.connect(func(caught: bool, fine: int) -> void: res.append([caught, fine]))
		var rep0: float = r.reputation
		var t: int = 0
		while res.is_empty() and t < 30 * 30:
			if revert and r.clock > 1.5:
				r.set_rig(4, 1.0)   # 변장한 검사관을 알아채고 돌리기 전에 되돌린다
			r.step()
			t += 1
		if revert:
			check(res.size() == 1 and res[0][0] == false, "돌리기 전에 되돌리면 넘어간다")
		else:
			check(res.size() == 1 and res[0][0] == true and r.money < 100 + r.stats.income and r.reputation < rep0, "조작이 걸리면 벌금과 평판 감소")


func _reputation_honest_vs_stingy() -> void:
	var honest: float = 0.0
	var stingy: float = 0.0
	var angry_h: float = 0.0
	var angry_s: float = 0.0
	for s in 6:
		var a := d.new_rules(100 + s)
		_day(a)
		honest += a.reputation
		angry_h += float(a.stats.angry) / maxf(1.0, float(a.stats.angry + a.stats.happy))
		var b := d.new_rules(100 + s)
		for g in range(1, 6):
			b.set_rig(g, 0.2)
		_day(b)
		stingy += b.reputation
		angry_s += float(b.stats.angry) / maxf(1.0, float(b.stats.angry + b.stats.happy))
	check(stingy < honest, "짜게 하면 하루 끝 평판이 낮다(%.1f < %.1f)" % [stingy / 6.0, honest / 6.0])
	check(angry_s > angry_h, "짜게 하면 화나서 떠나는 비율이 높다(%.0f%% > %.0f%%)" % [angry_s / 6.0 * 100.0, angry_h / 6.0 * 100.0])


func _lure() -> void:
	var r := d.new_rules()
	var with_treasure: float = r.arrive_rate()
	r.take(&"heirloom_pen")
	var without: float = r.arrive_rate()
	check(with_treasure > without, "보물을 넣으면 손님이 더 온다")
	r.set_price(1)
	check(r.arrive_rate() > without, "값이 싸면 손님이 더 온다")


func _shop_ops() -> void:
	var r := d.new_rules()
	r.money = 10
	check(not r.buy(&"heirloom_cat"), "보물은 살 수 없다")
	check(r.buy(&"dragon_choco") and r.money == 1 and r.owned.has(&"dragon_choco"), "사면 창고로")
	check(not r.buy(&"bunny_mail"), "돈이 모자라면 못 산다")
	check(r.put(&"dragon_choco") and r.stock.has(&"dragon_choco"), "창고 → 기계")
	check(r.take(&"dragon_choco") and r.owned.has(&"dragon_choco"), "기계 → 창고")
	check(not r.put(&"coin"), "없는 것은 못 넣는다")


func _day_end_regulars() -> void:
	var r := d.new_rules(77)
	var ended: Array = []
	r.day_ended.connect(func() -> void: ended.append(1))
	_day(r)
	check(ended.size() == 1 and not r.open and r.day == 2 and r.customers.is_empty(), "하루가 끝나면 닫고 다음 날")
	check(r.stats.rolls > 10, "하루에 손님이 돌린다(%d번)" % r.stats.rolls)
	print("  하루 결과(시드 77): 돌림 %d, 수입 %d, 대박 %d, 좋음 %d, 화남 %d, 평판 %.1f" % [r.stats.rolls, r.stats.income, r.stats.jackpots, r.stats.happy, r.stats.angry, r.reputation])
	var reg: int = r.regulars.size()
	r.start_day()
	check(r._regulars_today.size() == reg, "단골은 다음 날 다시 온다(%d명)" % reg)


func _regular_names() -> void:
	var r := d.new_rules(8)
	var names: Array = []
	for i in 5:
		var n: String = r._new_regular_name()
		r.regulars.append(n)
		names.append(n)
	var uniq: Dictionary = {}
	for n in names:
		uniq[n] = true
	check(uniq.size() == 5 and d.shop.regular_names.has(names[0]), "단골 이름은 표에서, 겹치지 않게")


func _rep_reasons() -> void:
	var r := d.new_rules(12)
	var got: Array = []
	r.reputation_changed.connect(func(dv: float, why: StringName) -> void: got.append([dv, why]))
	_day(r)
	var whys: Dictionary = {}
	var sum: float = 0.0
	for g in got:
		whys[g[1]] = true
		sum += float(g[0])
	check(not got.is_empty() and whys.has(&"happy"), "평판이 바뀌면 이유와 함께 알린다")
	check(absf(d.shop.start_reputation + sum - r.reputation) < 0.01, "알린 변화의 합 = 실제 평판 변화")


func _save_roundtrip() -> void:
	var a := d.new_rules(31)
	_day(a)
	a.set_rig(4, 0.5)
	a.set_price(6)
	a.lost_treasures.append(&"heirloom_pen")
	var dd: Dictionary = JSON.parse_string(JSON.stringify(a.to_dict()))
	var b := d.new_rules(99)
	b.from_dict(dd)
	check(b.day == a.day and b.money == a.money and absf(b.reputation - a.reputation) < 0.001, "저장: 날·돈·평판")
	check(b.stock == a.stock and b.owned == a.owned and b.price == 6 and absf(b.rig[4] - 0.5) < 0.001, "저장: 경품·값·확률")
	check(b.regulars == a.regulars and b.lost_treasures == a.lost_treasures, "저장: 단골·잃은 보물")
	check(b.rng.state == a.rng.state, "저장: 랜덤 상태(64비트)")
	a.start_day()
	b.start_day()
	for i in 600:
		a.step()
		b.step()
	check(a.state_hash() == b.state_hash(), "이어 한 날도 같게 돈다")
	var c := d.new_rules(1)
	c.from_dict({"stock": ["marble", "없는것"], "owned": []})
	check(c.stock == [&"bear_scruffy"], "옛 저장: 옛 경품은 새 인형으로, 없는 것은 버린다")


func _rolling(r: ShopRules) -> int:
	var n: int = 0
	for c in r.customers:
		n += 1 if c.state == Customer.State.ROLLING and c.kind != Customer.Kind.INSPECTOR else 0
	return n


func _machines() -> void:
	var r := d.new_rules(21)
	r.data = r.data.duplicate()
	r.data.arrive_base = 1.0
	r.start_day()
	var most: int = 0
	var waited: bool = false
	for i in 30 * 40:
		r.step()
		most = maxi(most, _rolling(r))
		for c in r.customers:
			waited = waited or c.state == Customer.State.WAITING
	check(most == 1 and waited, "기계 하나면 한 명씩 돌리고 나머지는 줄을 선다")
	var a := d.new_rules(22)
	var b := d.new_rules(22)
	b.upgrades[&"machine"] = 2
	_day(a)
	_day(b)
	check(b.machine_count() == 3 and b.stats.rolls > a.stats.rolls, "기계가 늘면 더 많이 돌린다(%d > %d)" % [b.stats.rolls, a.stats.rolls])


func _upgrades() -> void:
	var r := d.new_rules(1)
	r.money = 1000
	check(d.upgrades.size() == 5, "가게 키우기 다섯")
	check(r.buy_upgrade(&"lamp") and r.level(&"lamp") == 1 and r.money == 950, "조명 1단계 50원")
	var before: float = r.arrive_rate()
	r.buy_upgrade(&"lamp")
	check(r.arrive_rate() > before, "조명을 올리면 손님이 더 온다")
	r.buy_upgrade(&"lamp")
	check(not r.buy_upgrade(&"lamp") and r.upgrade_cost(&"lamp") == -1, "끝 단계면 더 못 산다")
	r.money = 10
	check(not r.buy_upgrade(&"machine"), "돈이 모자라면 못 산다")
	var dd: Dictionary = JSON.parse_string(JSON.stringify(r.to_dict()))
	var c := d.new_rules(2)
	c.from_dict(dd)
	check(c.level(&"lamp") == 3, "가게 키우기는 저장된다")


func _flyer_showcase() -> void:
	var r := d.new_rules(3)
	r.money = 500
	var base: float = r.arrive_rate()
	check(r.buy_flyer() and not r.buy_flyer(), "전단지는 하루 하나")
	r.start_day()
	check(r.flyer_today and absf(r.arrive_rate() / base - d.shop.flyer_boost) < 0.01, "전단지 돌린 날 손님 배수")
	r.start_day()
	check(not r.flyer_today, "전단지는 그날만")
	check(not r.to_showcase(&"heirloom_ring"), "진열장이 없으면 못 둔다")
	r.buy_upgrade(&"showcase")
	r.take(&"heirloom_pen")
	var no_tr: float = r.arrive_rate()
	check(r.to_showcase(&"heirloom_ring") and not r.owned.has(&"heirloom_ring"), "보물을 진열장에")
	check(r.arrive_rate() > no_tr, "진열장의 보물도 손님을 끈다")
	check(not r.to_showcase(&"heirloom_cat"), "진열장 자리는 단계만큼")
	check(not r.buy(&"lost_crown"), "경매 보물은 상점에서 안 판다")


func _auction() -> void:
	var a := d.new_rules(40)
	var b := d.new_rules(40)
	var x := a.new_auction()
	var y := b.new_auction()
	check(x.prize == y.prize and x.bidders == y.bidders, "같은 시드면 같은 경매")
	# 돈이 충분하면 끝까지 올려 산다
	a.money = 10000
	var n: int = 0
	while not x.done and n < 200:
		x.bid()
		n += 1
	var top: int = 0
	for bd in x.bidders:
		top = maxi(top, int(bd.max))
	check(x.won and a.owned.has(x.prize) and a.money == 10000 - x.current, "끝까지 올리면 낙찰, 돈을 낸다")
	check(x.current <= top + 2 * x.step, "낙찰값은 입찰자 최대값 근처(%d ≤ %d)" % [x.current, top + 2 * x.step])
	var z := d.new_rules(41).new_auction()
	z.bid()
	if not z.done:
		var r0: int = z.rules.money
		z.give_up()
		check(z.done and not z.won and z.rules.money == r0, "포기하면 돈을 안 낸다")
	var found: bool = false
	for s in 200:
		var r := d.new_rules(500 + s)
		var au := r.new_auction()
		if (r.prizes[au.prize] as PrizeData).auction_only:
			found = true
			check(au.value == d.shop.auction_treasure_value, "경매 보물의 값")
			break
	check(found, "가끔 경매에서만 나오는 보물이 나온다")


func _day_lengths() -> void:
	var r := d.new_rules(5)
	var n: int = 0
	r.start_day()
	while r.open:
		r.step()
		n += 1
	check(absf(float(n) * r.dt - d.shop.first_day_length) < 0.1, "첫날은 %.0f초" % d.shop.first_day_length)
	r.start_day()
	n = 0
	while r.open:
		r.step()
		n += 1
	check(absf(float(n) * r.dt - d.shop.day_length) < 0.1, "둘째 날부터 %.0f초" % d.shop.day_length)


func _events() -> void:
	var r := d.new_rules(3)
	r.start_day()
	check(r.event == null, "첫날은 사건이 없다")
	var seen: Dictionary = {}
	for s2 in 60:
		var x := d.new_rules(900 + s2)
		x.day = 2
		x.start_day()
		if x.event:
			seen[x.event.id] = true
	check(seen.size() >= 6, "여러 사건이 나온다(%d종)" % seen.size())
	var a := d.new_rules(7)
	a.day = 2
	var base: float = a.arrive_rate()
	a.event = _event(&"festival")
	check(a.arrive_rate() > base * 1.5, "축제엔 손님이 많다")
	a.event = _event(&"wholesale")
	check(a.price_of(&"dragon_choco") == 6, "도매상 할인 날 9원 → 6원")
	var t := d.new_rules(8)
	t.day = 2
	t.start_day()
	t.event = _event(&"thief")
	t._thief_at = 1.0
	var stolen: Array = []
	t.thief_struck.connect(func(id: StringName) -> void: stolen.append(id))
	var n0: int = t.stock.size()
	for i in 30 * 9:
		t.step()
	check(stolen.size() == 1 and t.stock.size() <= n0 - 1, "좀도둑이 기계에 닿으면 하나 훔친다")
	var v := d.new_rules(9)
	v.day = 2
	v.start_day()
	v.event = _event(&"celebrity")
	v._vip_at = 0.5
	for i in 30:
		v.step()
	var vip: bool = false
	for c in v.customers:
		vip = vip or c.vip
	check(vip, "유명인이 온다")


func _event(id: StringName) -> EventData:
	for e in d.events:
		if (e as EventData).id == id:
			return e
	return null


func _collection() -> void:
	var r := d.new_rules(4)
	check(r.collected.has(&"bear_scruffy") and not r.collected.has(&"crab_shell"), "도감: 처음 가진 것만")
	check(r.series_bonus(&"hope") == 0.0, "다 모으기 전엔 보너스 없음")
	var done: Array = []
	r.series_completed.connect(func(sd: SeriesData) -> void: done.append(sd.id))
	r.money = 1000
	r.store_today.append_array([&"owl_boss", &"raccoon_boss"])   # 말랑 골목단: 곰돌이·개굴이·고양이·토끼는 처음부터 있다
	r.buy(&"owl_boss")
	check(done.is_empty(), "하나라도 빠지면 아직")
	r.buy(&"raccoon_boss")
	check(done == [&"toys"] and r.series_bonus(&"hope") > 0.0, "시리즈를 다 모으면 알리고 보너스")
	var c := r._new_customer(Customer.Kind.GUEST)
	check(c.hope >= d.shop.hope_start + 1.4, "골목 장난감 보너스: 손님 기대")
	var dd: Dictionary = JSON.parse_string(JSON.stringify(r.to_dict()))
	var b := d.new_rules(5)
	b.from_dict(dd)
	check(b.collected.size() == r.collected.size(), "도감은 저장된다")


func _store_rotation() -> void:
	var r := d.new_rules(6)
	r._roll_store()
	var cheap: int = 0
	for id in r.store_today:
		cheap += 1 if (r.prizes[id] as PrizeData).grade == 1 else 0
	check(r.store_today.size() == 6 and cheap >= 2, "밤 상점은 6종, 싼 것 둘은 꼭")
	r.money = 1000
	var out: StringName = &""
	for id in r.prizes:
		var p: PrizeData = r.prizes[id]
		if not p.treasure and not p.auction_only and not r.store_today.has(id):
			out = id
			break
	check(not r.buy(out), "오늘 상점에 없는 것은 못 산다")
	check(r.buy(r.store_today[0]), "오늘 상점에 있는 것은 산다")


func _requests() -> void:
	var r := d.new_rules(10)
	var made: Array = []
	var done: Array = []
	r.request_made.connect(func(n: String, id: StringName, _l: String) -> void: made.append([n, id]))
	r.request_done.connect(func(n: String, _l: String, g: StringName) -> void: done.append([n, g]))
	var nm: String = "꼬마 민지"
	r._maybe_request(nm)
	check(made.size() == 1 and r.requests[nm] == &"hamster_star", "단골이 오면 부탁한다")
	r._maybe_request(nm)
	check(made.size() == 1, "부탁 중이면 또 안 한다")
	var m0: int = r.money
	check(r.deliver(nm) and r.money == m0 + 5 and int(r.story[nm]) == 1, "건네면 돈을 받고 다음 장")
	check(not r.deliver(nm), "부탁이 없으면 못 건넨다")
	for w in [&"slime_macaron", &"bunny_moon"]:
		r.owned.append(w)
		r._maybe_request(nm)
		r.deliver(nm)
	check(int(r.story[nm]) == 3 and done[-1][1] == &"unicorn_jelly" and r.owned.has(&"unicorn_jelly"), "마지막 장은 선물")
	r._maybe_request(nm)
	check(not r.requests.has(nm), "이야기가 끝나면 부탁이 없다")
	var dd: Dictionary = JSON.parse_string(JSON.stringify(r.to_dict()))
	var b := d.new_rules(11)
	b.from_dict(dd)
	check(int(b.story.get(nm, 0)) == 3, "이야기 진행은 저장된다")


func _hands() -> void:
	# 캡슐 껍데기·동전
	var r := d.new_rules(13)
	_day_partial(r, 60.0)
	check(not r.trash.is_empty(), "경품이 나오면 껍데기가 떨어진다(%d)" % r.trash.size())
	var dirty: float = r.arrive_rate()
	var tid: int = r.trash[0]
	check(r.clean(tid) and not r.trash.has(tid) and r.arrive_rate() > dirty, "치우면 손님이 다시 는다")
	check(not r.clean(tid), "치운 것은 또 못 치운다")
	var r2 := d.new_rules(14)
	for sd in range(14, 30):
		r2 = d.new_rules(sd)
		_day_partial(r2, 60.0)
		if not r2.coins.is_empty():
			break
	if not r2.coins.is_empty():
		var cid: int = r2.coins.keys()[0]
		var amt: int = r2.coins[cid]
		var m0: int = r2.money
		check(r2.pick_coin(cid) == amt and r2.money == m0 + amt and r2.pick_coin(cid) == 0, "동전을 주우면 돈")
	else:
		check(false, "기분 좋은 손님이 동전을 흘린다")
	# 좀도둑 잡기
	var t := d.new_rules(16)
	t.day = 2
	t.start_day()
	t._thief_at = 0.1
	var th: Array = []
	t.thief_entered.connect(func(x: Customer) -> void: th.append(x))
	var stolen: Array = []
	t.thief_struck.connect(func(id: StringName) -> void: stolen.append(id))
	for i in 30:
		t.step()
	var m1: int = t.money
	check(th.size() == 1 and t.catch_thief(th[0].id) and t.money >= m1 + d.shop.thief_reward, "기계에 닿기 전에 누르면 잡는다")
	for i in 30 * 8:
		t.step()
	check(stolen.is_empty(), "잡은 좀도둑은 훔치지 못한다")
	# 채우기
	var f := d.new_rules(17)
	f.stock.clear()
	var n: int = f.refill()
	check(n > 0 and f.stock.size() == mini(d.shop.refill_to, n) and not f.stock.any(func(x: StringName) -> bool: return (f.prizes[x] as PrizeData).treasure), "기계를 누르면 창고에서 채운다(보물 빼고)")


func _day_partial(r: ShopRules, secs: float) -> void:
	r.start_day()
	for i in int(secs * 30.0):
		r.step()
		r.refill() if r.stock.size() < 3 else null


func _decor() -> void:
	var r := d.new_rules(18)
	r.money = 1000
	check(d.decor.size() == 10, "꾸미기 열 가지")
	var base: float = r.arrive_rate()
	check(r.buy_decor(&"neon") and not r.buy_decor(&"neon") and r.arrive_rate() > base, "네온 간판: 손님이 는다, 한 번만 산다")
	check(r.buy_decor(&"skin_gold") and r.skin == &"skin_gold", "기계 색은 사면 바로 쓴다")
	r.buy_decor(&"skin_blue")
	check(r.skin == &"skin_blue", "새 색을 사면 바뀐다")
	r.equip_decor(&"skin_gold")
	check(r.skin == &"skin_gold", "산 색으로 다시 바꾼다")
	r.buy_decor(&"cat")
	var c := r._new_customer(Customer.Kind.GUEST)
	check(c.hope >= d.shop.hope_start + 0.99, "고양이: 손님 기대 +1")
	var dd: Dictionary = JSON.parse_string(JSON.stringify(r.to_dict()))
	var b := d.new_rules(19)
	b.from_dict(dd)
	check(b.decor.size() == r.decor.size() and b.skin == &"skin_gold", "꾸미기는 저장된다")


func _favs() -> void:
	var r := d.new_rules(12)
	check(r.fav_of("꼬마 민지") == &"bunny_moon", "이야기 단골의 최애 인형은 표대로")
	var other: StringName = r.fav_of("단골 77")
	check(r.prizes.has(other) and r.fav_of("단골 77") == other, "이름만 있는 단골도 최애가 늘 같다")
	var won: Array = []
	r.fav_won.connect(func(c: Customer, id: StringName) -> void: won.append(id))
	r.start_day()
	r.stock.clear()
	for i in 30:
		r.stock.append(&"bunny_moon")
	for g in 6:
		r.rig[g] = r.data.rig_max
	var c := r._new_customer(Customer.Kind.REGULAR)
	c.regular_name = "꼬마 민지"
	var rep0: float = r.reputation
	for i in 40:
		c.budget = 99
		r._roll(c)
		if not won.is_empty():
			break
	check(won == [&"bunny_moon"] and r.reputation > rep0, "최애를 뽑으면 알리고 평판이 오른다")


func _hands2() -> void:
	# 바꿔치기
	var s := d.new_rules(32)
	s.start_day()
	s.stock.clear()
	s.stock.append_array([&"heirloom_pen", &"bear_scruffy"])
	s.data = s.data.duplicate()
	s.data.sign_odds = PackedInt32Array([0, 0, 0, 0, 0, 1])
	s.data.swap_notice = 0.0
	var lost: Array = []
	s.treasure_lost.connect(func(id: StringName) -> void: lost.append(id))
	var g := s._new_customer(Customer.Kind.GUEST)
	g.budget = 100
	g.machine = 0
	s._set_state(g, Customer.State.ROLLING)
	s._roll(g)
	check(g.pending == &"heirloom_pen", "보물 캡슐이 나왔다")
	check(s.swap(g.id) and s.stock.has(&"heirloom_pen") and g.got == [&"bear_scruffy"] and lost.is_empty(), "바꿔치기: 보물은 기계로, 손님은 곰돌이")
	check(g.state == Customer.State.ROLLING and not s.swap(g.id), "바꾼 뒤 손님은 계속 돌린다")
	# 검사관이 보고 있으면 걸린다
	var ins := s._new_customer(Customer.Kind.INSPECTOR)
	var cau: Array = []
	s.inspected.connect(func(cg: bool, _f: int) -> void: cau.append(cg))
	s.money = 200
	g.got.clear()
	s.stock.erase(&"bear_scruffy")
	s._roll(g)
	check(g.pending == &"heirloom_pen" and s.swap(g.id) and cau == [true] and s.money < 200, "검사관 앞에서 바꾸면 벌금")
	check(ins.state == Customer.State.LEAVING, "들킨 뒤 검사관은 나간다")
	# 변장한 검사관: 조작 중이면 첫 돌림에서 걸린다
	var t := d.new_rules(33)
	t.start_day()
	t.set_rig(3, 0.3)
	var v: Array = []
	t.inspected.connect(func(cg: bool, _f: int) -> void: v.append(cg))
	var i2 := t._new_customer(Customer.Kind.INSPECTOR)
	i2.budget = 99
	t._set_state(i2, Customer.State.ROLLING)
	t._roll(i2)
	check(v == [true], "변장한 검사관은 돌리기 전에 확률을 본다")
	# 하루 목표와 넓히기
	var u := d.new_rules(34)
	u.start_day()
	var gl: Array = []
	u.goal_reached.connect(func(tg: int, b: int) -> void: gl.append(b))
	var target: int = u.goal()
	u.stats.income = target - 1
	u.money = 0
	var w := u._new_customer(Customer.Kind.GUEST)
	w.budget = 99
	u._set_state(w, Customer.State.ROLLING)
	u._roll(w)
	u._check_goal()
	check(gl.size() == 1 and u.money == u.price + gl[0], "목표 수입을 넘으면 보너스 한 번")
	check(not u.expand(), "돈이 모자라면 못 넓힌다")
	u.money = u.expand_cost()
	var a0: float = u.arrive_rate()
	check(u.expand() and u.stage == 1 and u.money == 0 and u.arrive_rate() > a0 and u.max_guests() > u.data.max_customers, "넓히면 손님·자리가 는다")
	check(u.goal() > target, "넓히면 목표도 오른다")
	var dd: Dictionary = JSON.parse_string(JSON.stringify(u.to_dict()))
	var b := d.new_rules(35)
	b.from_dict(dd)
	check(b.stage == 1, "넓힌 단계는 저장된다")


func _heroes() -> void:
	var r := d.new_rules(41)
	r.day = 3
	r.start_day()
	var h := r._new_customer(Customer.Kind.HERO)
	check(not r.hire(h.id), "일자리를 안 찾는 용사는 채용 못 한다")
	h.hireable = true
	var names: Array = []
	r.hired.connect(func(n: String) -> void: names.append(n))
	check(r.hire(h.id) and r.heroes.size() == 1 and h.state == Customer.State.LEAVING and names.size() == 1, "구직 중인 용사를 누르면 알바가 된다")
	check(r.hero_power(0) == 1, "펫이 없으면 힘 1")
	# 알바 뽑기: 펫
	r.money = 100
	r.stock.clear()
	r.stock.append_array([&"cat_night", &"owl_boss"])
	r.data = r.data.duplicate()
	r.data.sign_odds = PackedInt32Array([0, 1, 1, 100000, 100000, 100000])
	var got: StringName = r.hero_roll(0)
	check(got == &"cat_night" and r.heroes[0].pet == &"cat_night" and r.money == 100 - r.data.hero_roll_cost, "알바가 뽑은 첫 캡슐은 펫이 된다")
	check(r.hero_power(0) == 1 + r.data.pet_power[2], "펫 등급만큼 힘이 오른다")
	r.data.sign_odds = PackedInt32Array([0, 1, 1, 1, 100000, 100000])
	r.hero_roll(0)
	check(r.heroes[0].pet == &"owl_boss" and r.owned.has(&"cat_night"), "더 좋은 캡슐이 나오면 펫이 바뀌고 옛 펫은 창고로")
	r.hero_roll(0)
	check(r.hero_roll(0) == &"" and int(r.heroes[0].rolls) == r.data.hero_rolls_per_day, "하루에 뽑는 수는 정해져 있다")
	# 던전
	var logs: Array = []
	r.dungeons_done.connect(func(l: Array) -> void: logs.append(l.duplicate(true)))
	var m0: int = r.money
	r._end_day()
	var l0: Dictionary = logs[0][0]
	check(logs.size() == 1 and l0.ok and l0.money > 0 and not (l0.mats as Array).is_empty(), "하루가 끝나면 던전에서 돈과 재료를 가져온다")
	check(r.money == m0 - r.data.hero_wage + int(l0.money) and int(r.heroes[0].rolls) == 0, "품삯을 내고 뽑기 수는 새로")
	var hard := d.new_rules(42)
	hard.heroes.append({"name": "시험", "pet": &"", "dungeon": &"dragon_nest", "rolls": 0})
	var fails: int = 0
	for i in 20:
		hard._run_dungeons()
		fails += 0 if hard.dungeon_log[0].ok else 1
	check(fails >= 12, "힘이 모자라면 대개 빈손(%d/20)" % fails)
	# 광부: 갱도만 간다
	var mr := d.new_rules(45)
	mr.day = 3
	mr.start_day()
	var mc := mr._new_customer(Customer.Kind.MINER)
	mc.hireable = true
	check(mr.hire(mc.id) and mr.is_miner(0) and (mr.dungeon_def(mr.heroes[0].dungeon) as DungeonData).mine, "광부 차림 손님을 채용하면 갱도로 간다")
	mr.set_dungeon(0, &"slime_cave")
	check((mr.dungeon_def(mr.heroes[0].dungeon) as DungeonData).mine, "광부는 던전에 못 보낸다")
	mr._run_dungeons()
	var ores: bool = true
	for m in mr.dungeon_log[0].mats:
		ores = ores and [&"copper_ore", &"iron_ore", &"mana_crystal"].has(m)
	check(mr.dungeon_log[0].ok and ores and mr.dungeon_log[0].job == &"miner", "갱도에서 광물을 캐 온다")
	var hj := d.new_rules(46)
	hj.heroes.append({"name": "용사", "job": &"hero", "pet": &"", "dungeon": &"slime_cave", "rolls": 0})
	hj.set_dungeon(0, &"deep_shaft")
	check(hj.heroes[0].dungeon == &"slime_cave", "용사는 갱도에 못 보낸다")
	# 레시피
	var c := d.new_rules(43)
	var rec: RecipeData = c.recipe_defs[0]
	c.money = 100
	check(not c.can_craft(rec), "재료가 없으면 못 만든다")
	for m in rec.needs:
		c.mats[StringName(m)] = int(c.mats.get(StringName(m), 0)) + 1
	check(c.craft(rec) and c.owned.has(rec.result) and c.mats.is_empty() and c.collected.has(rec.result), "재료를 모으면 레시피 인형")
	c._roll_store()
	var leak: bool = false
	for id in c.store_today:
		leak = leak or (c.prizes[id] as PrizeData).recipe_only
	check(not leak, "레시피 인형은 상점에 안 나온다")
	# 저장
	var dd: Dictionary = JSON.parse_string(JSON.stringify(r.to_dict()))
	var b := d.new_rules(44)
	b.from_dict(dd)
	check(b.heroes.size() == 1 and b.heroes[0].pet == &"owl_boss" and b.mats.size() == r.mats.size(), "알바·펫·재료는 저장된다")


func _rig2() -> void:
	# 표지판 속이기
	var r := d.new_rules(51)
	r.start_day()
	var a0: float = r.arrive_rate()
	var s0: float = r._stinginess()
	var odds0: int = r.shown_odds(4)
	r.set_sign_boost(1.0)
	check(r.shown_odds(4) < odds0 and r.arrive_rate() > a0, "표지판을 부풀리면 좋게 적히고 손님이 는다")
	check(r._stinginess() > s0 and r.rigged(), "부풀린 표지판은 속은 느낌이 커지고 검사관에게 걸린다")
	r.set_sign_boost(0.0)
	check(not r.rigged(), "정직하게 돌리면 안 걸린다")
	# 모형 경품
	r.money = 100
	r.stock.clear()
	r.stock.append(&"bear_scruffy")
	var tg0: int = r.top_grade()
	check(not r.buy_decoy(&"unicorn_jelly") or r.collected.has(&"unicorn_jelly"), "도감에 없는 것은 모형을 못 만든다")
	r.collected[&"heirloom_cat"] = true
	var m0: int = r.money
	check(r.buy_decoy(&"heirloom_cat") and r.money == m0 - r.data.decoy_treasure_cost, "보물 모형을 산다")
	check(r.top_grade() == 5 and tg0 < 5 and r.rigged(), "모형도 손님을 끈다(그리고 검사관에게 걸린다)")
	for g in 6:
		r.rig[g] = r.data.rig_max
	r.data = r.data.duplicate()
	r.data.sign_odds = PackedInt32Array([0, 100000, 100000, 100000, 100000, 1])
	var got: StringName = r._take_prize(r.roll_grade())
	check(got != &"heirloom_cat" and r.decoys == [&"heirloom_cat"], "모형은 절대 안 나온다")
	check(r.remove_decoy(&"heirloom_cat") and r.decoys.is_empty(), "모형을 뺀다")
	# 인형별 확률
	var w := d.new_rules(52)
	w.stock.clear()
	w.stock.append_array([&"cat_night", &"bunny_mail"])
	w.set_weight(&"cat_night", 0.0)
	var picks: Dictionary = {}
	for i in 30:
		var id: StringName = w._weighted([&"cat_night", &"bunny_mail"])
		picks[id] = true
	check(picks.keys() == [&"bunny_mail"], "무게 0인 인형은 안 나온다")
	w.set_weight(&"bunny_mail", 0.0)
	w.stock.append(&"bear_scruffy")
	check(w._take_prize(2) == &"bear_scruffy", "그 등급이 모두 무게 0이면 한 등급 아래")
	w.set_weight(&"cat_night", 3.0)
	w.set_weight(&"bunny_mail", 1.0)
	var n: int = 0
	for i in 200:
		n += 1 if w._weighted([&"cat_night", &"bunny_mail"]) == &"cat_night" else 0
	check(n > 120, "무게가 크면 더 잘 나온다(%d/200)" % n)
	var dd: Dictionary = JSON.parse_string(JSON.stringify(r.to_dict()))
	r.set_sign_boost(0.7)
	r.collected[&"heirloom_cat"] = true
	r.buy_decoy(&"heirloom_cat")
	r.set_weight(&"cat_night", 2.0)
	dd = JSON.parse_string(JSON.stringify(r.to_dict()))
	var b := d.new_rules(53)
	b.from_dict(dd)
	check(is_equal_approx(b.sign_boost, 0.7) and b.decoys == [&"heirloom_cat"] and is_equal_approx(b.weight_of(&"cat_night"), 2.0), "표지판·모형·무게는 저장된다")
