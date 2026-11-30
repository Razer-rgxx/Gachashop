class_name ShopRules
extends RefCounted
## 뽑기방 규칙(노드 없음). 고정 틱(30Hz)으로 돌고, 랜덤은 rng 하나. 사장의 조작(rig·값·경품 넣기/빼기)은 틱 사이에 부르는 함수다.
## 화면은 신호와 상태(customers, stock, money, reputation …)를 읽어 그린다.

signal customer_arrived(c: Customer)
signal customer_reached(c: Customer)            ## 기계 앞에 섰다
signal rolled(c: Customer, grade: int, prize: StringName)   ## 한 번 돌렸다(prize가 비면 흔함 꽝)
signal jackpot(c: Customer, grade: int, prize: StringName)  ## 진귀 이상
signal treasure_lost(prize: StringName)
signal customer_left(c: Customer, mood: int)
signal inspector_arrived(c: Customer)
signal inspected(caught: bool, fine: int)
signal day_ended()
## 평판이 바뀌었다(화면이 이유를 막대 옆에 띄운다). reason: happy, angry, jackpot, inspector
signal reputation_changed(delta: float, reason: StringName)
## 단골이 들어왔다(이름이 있다).
signal regular_arrived(c: Customer)
## 오늘의 사건(아침, 없으면 null)
signal event_started(e: EventData)
## 좀도둑이 기계에서 경품을 훔쳤다
signal thief_struck(prize: StringName)
## 단골이 부탁했다 / 부탁을 들어줬다
signal request_made(name: String, prize: StringName, line: String)
signal request_done(name: String, line: String, gift: StringName)
signal fav_won(c: Customer, prize: StringName)   ## 단골이 좋아하는 인형을 뽑았다
## 손으로 하는 일 2(2026-11-29): 대박 캡슐 바꿔치기, 하루 목표, 가게 넓히기(손잡이 타이밍은 사용자가 재미없다고 해 뺐다)
signal jackpot_pending(c: Customer, grade: int, prize: StringName)   ## swap_window 초 안에 바꿔치기할 수 있다
signal swapped(c: Customer, old: StringName, new: StringName, noticed: bool, caught: bool, fine: int)
signal goal_reached(target: int, bonus: int)
signal expanded(stage: int)
## 용사 알바와 던전(2026-11-29)
signal hero_entered(c: Customer)
signal hired(name: String)
signal hero_rolled(index: int, prize: StringName, became_pet: bool)
signal dungeons_done(log: Array)
signal crafted(prize: StringName)
## 시리즈를 다 모았다
signal series_completed(s: SeriesData)
## 손으로 하는 일: 캡슐 껍데기·동전이 떨어졌다, 좀도둑이 들어왔다·잡혔다, 채우기
signal trash_dropped(id: int, by: Customer)
signal coin_dropped(id: int, amount: int, by: Customer)
signal thief_entered(c: Customer)
signal thief_caught(c: Customer, reward: int)

const TICK: float = 1.0 / 30.0
const JACKPOT_GRADE: int = 3

var data: ShopData
var prizes: Dictionary = {}          ## id → PrizeData
var rng := RandomNumberGenerator.new()
var dt: float = TICK

## 사장이 정하는 것
var rig: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
var price: int = 3

## 가게 상태
var day: int = 1
var clock: float = 0.0
var open: bool = true
var money: int = 0
var reputation: float = 50.0
var stock: Array[StringName] = []    ## 기계 안 경품(같은 id가 여러 개일 수 있다)
var owned: Array[StringName] = []    ## 창고(기계 밖)
var customers: Array[Customer] = []
var regulars: Array[String] = []     ## 다음 날 다시 올 단골 이름
var lost_treasures: Array[StringName] = []   ## 지금까지 잃은 가게의 보물(다시 못 산다)
var upgrade_defs: Dictionary = {}    ## id → UpgradeData
var upgrades: Dictionary = {}        ## id → 단계(가게 키우기)
var showcase: Array[StringName] = [] ## 보물 진열장(기계 밖, 잃지 않는다)
var flyer_today: bool = false        ## 오늘 전단지를 돌렸다(하루 사이에 사고, 그날 끝나면 사라진다)
var flyer_next: bool = false
var series_defs: Array = []          ## SeriesData
var event_defs: Array = []           ## EventData
var story_defs: Dictionary = {}      ## 단골 이름 → StoryData
var event: EventData = null          ## 오늘의 사건(첫날은 없다)
var collected: Dictionary = {}       ## 한 번이라도 가져 본 경품 id → true(도감)
var store_today: Array[StringName] = []   ## 오늘 밤 상점에 나온 경품(비면 다 판다)
var story: Dictionary = {}           ## 단골 이름 → 끝낸 장 수(0~3)
var requests: Dictionary = {}        ## 단골 이름 → 지금 부탁한 경품 id
var _thief_at: float = -1.0
var trash: Array[int] = []           ## 바닥의 캡슐 껍데기(누르면 치운다)
var coins: Dictionary = {}           ## 바닥의 동전 id → 액수(누르면 줍는다, 하루가 끝나면 사라진다)
var _drop_id: int = 1
var decor_defs: Dictionary = {}      ## id → DecorData
var decor: Dictionary = {}           ## 산 꾸미기 id → true
var skin: StringName = &""           ## 기계 색(꾸미기 skin, 비면 기본 빨강)
var _vip_at: float = -1.0
var inspector_at: float = -1.0       ## 오늘 검사관이 들어올 시각(없으면 -1)
var stats: Dictionary = {}           ## 오늘: rolls, income, jackpots, angry, happy, lost

var stage: int = 0
var sign_boost: float = 0.0          ## 표지판 부풀리기(0 = 정직)
var decoys: Array[StringName] = []   ## 기계에 넣은 모형 경품(끌기만 하고 절대 안 나온다)
var weights: Dictionary = {}         ## 경품 id → 같은 등급 안에서 나올 무게(없으면 1)                   ## 가게 넓히기 단계(0 = 골목 뽑기방)
var material_defs: Dictionary = {}  ## id → MaterialData
var dungeon_defs: Array = []         ## DungeonData(order 순)
var recipe_defs: Array = []          ## RecipeData(order 순)
var heroes: Array = []               ## 알바: {name, pet(경품 id, 펫), dungeon(id), rolls(오늘 뽑은 수)}
var mats: Dictionary = {}            ## 재료 id → 개수
var dungeon_log: Array = []          ## 어젯밤 원정 결과: {name, dungeon, ok, money, mats}
var _hero_at: float = -1.0
var _miner_at: float = -1.0
var _next_id: int = 1
var _arrive_acc: float = 0.0
var _regulars_today: Array[String] = []


func _init(d: ShopData, prize_list: Array, seed_value: int = 1, upgrade_list: Array = [], extras: Dictionary = {}) -> void:
	data = d
	series_defs = extras.get("series", [])
	event_defs = extras.get("events", [])
	for dc in extras.get("decor", []):
		decor_defs[(dc as DecorData).id] = dc
	for st in extras.get("stories", []):
		story_defs[(st as StoryData).regular] = st
	for m in extras.get("materials", []):
		material_defs[(m as MaterialData).id] = m
	dungeon_defs = extras.get("dungeons", [])
	recipe_defs = extras.get("recipes", [])
	for u in upgrade_list:
		upgrade_defs[(u as UpgradeData).id] = u
	for p in prize_list:
		prizes[(p as PrizeData).id] = p
	rng.seed = seed_value
	money = d.start_money
	reputation = d.start_reputation
	price = d.start_price
	for id in d.start_stock:
		stock.append(StringName(id))
	for id in d.start_owned:
		owned.append(StringName(id))
	note_collected()


## 아침의 사건: 첫날은 없고, 그다음은 무게대로 하나.
func _roll_event() -> void:
	event = null
	_thief_at = -1.0
	_vip_at = -1.0
	if day < 2 or event_defs.is_empty():
		event_started.emit(null)
		return
	var total: float = 0.0
	for e in event_defs:
		total += (e as EventData).weight
	var r: float = rng.randf() * total
	for e in event_defs:
		r -= (e as EventData).weight
		if r <= 0.0:
			event = e
			break
	if event == null:
		event = event_defs[-1]
	if event.special == &"thief":
		_thief_at = rng.randf_range(day_length() * 0.3, day_length() * 0.7)
	elif event.special == &"celebrity":
		_vip_at = rng.randf_range(day_length() * 0.15, day_length() * 0.5)
	event_started.emit(event)


func _ev(field: StringName, base: float) -> float:
	return float(event.get(field)) if event else base


# ---------------------------------------------------------------- 도감·시리즈

## 지금 가진 것(창고·기계·진열장)을 도감에 적는다. 새로 다 모은 시리즈를 알린다.
func note_collected() -> void:
	var before: Array = completed_series()
	for id in owned + stock + showcase:
		collected[id] = true
	for h in heroes:   # 알바의 펫도 가진 것
		if h.pet != &"":
			collected[h.pet] = true
	for sd in completed_series():
		if not before.has(sd):
			series_completed.emit(sd)


func series_items(sid: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in prizes:
		if (prizes[id] as PrizeData).series == sid:
			out.append(id)
	out.sort()
	return out


func completed_series() -> Array:
	var out: Array = []
	for sd in series_defs:
		var items := series_items((sd as SeriesData).id)
		var all: bool = not items.is_empty()
		for id in items:
			all = all and collected.has(id)
		if all:
			out.append(sd)
	return out


## 다 모은 시리즈의 보너스 합(kind: hope, jackpot_rep, arrive, budget).
func series_bonus(kind: StringName) -> float:
	var v: float = 0.0
	for sd in completed_series():
		if (sd as SeriesData).bonus == kind:
			v += (sd as SeriesData).value
	return v


# ---------------------------------------------------------------- 단골 부탁

## 단골이 들어왔을 때: 이야기가 남았고 부탁 중이 아니면 다음 장의 부탁을 한다.
func _maybe_request(name: String) -> void:
	var st: StoryData = story_defs.get(name)
	if st == null or requests.has(name):
		return
	var ch: int = int(story.get(name, 0))
	if ch >= st.wants.size():
		return
	requests[name] = StringName(st.wants[ch])
	request_made.emit(name, requests[name], st.lines[ch])


func can_deliver(name: String) -> bool:
	return requests.has(name) and owned.has(requests[name])


## 부탁한 경품을 창고에서 건넨다(하루 사이). 보상, 다음 장, 마지막이면 선물.
func deliver(name: String) -> bool:
	if not can_deliver(name):
		return false
	var st: StoryData = story_defs[name]
	var ch: int = int(story.get(name, 0))
	owned.erase(requests[name])
	requests.erase(name)
	money += st.rewards[ch]
	_rep(3.0, &"request")
	story[name] = ch + 1
	var gift: StringName = &""
	if ch + 1 >= st.wants.size() and st.gift != &"" and prizes.has(st.gift):
		gift = st.gift
		owned.append(gift)
		note_collected()
	request_done.emit(name, st.thanks[ch], gift)
	return true


# ---------------------------------------------------------------- 손으로 하는 일(낮 동안, 틱 사이)

## 바닥의 캡슐 껍데기를 치운다.
func clean(id: int) -> bool:
	if not trash.has(id):
		return false
	trash.erase(id)
	return true


## 바닥의 동전을 줍는다.
func pick_coin(id: int) -> int:
	var amt: int = int(coins.get(id, 0))
	if amt > 0:
		coins.erase(id)
		money += amt
	return amt


## 기계에 닿기 전의 좀도둑을 잡는다.
func catch_thief(cid: int) -> bool:
	for c in customers:
		if c.id == cid and c.kind == Customer.Kind.THIEF and c.state == Customer.State.WALK_IN:
			money += data.thief_reward
			_rep(2.0, &"thief")
			_set_state(c, Customer.State.LEAVING)
			thief_caught.emit(c, data.thief_reward)
			return true
	return false


## 기계를 누르면 창고의 경품(보물 빼고, 싼 등급부터)으로 refill_to개까지 채운다. 넣은 수.
func refill() -> int:
	var pool: Array = []
	for id in owned:
		if not (prizes[id] as PrizeData).treasure:
			pool.append(id)
	pool.sort_custom(func(a: StringName, b: StringName) -> bool:
		var ga: int = (prizes[a] as PrizeData).grade
		var gb: int = (prizes[b] as PrizeData).grade
		return ga < gb or (ga == gb and String(a) < String(b)))
	var n: int = 0
	for id in pool:
		if stock.size() >= data.refill_to:
			break
		put(id)
		n += 1
	return n


# ---------------------------------------------------------------- 꾸미기

func buy_decor(id: StringName) -> bool:
	var dc: DecorData = decor_defs.get(id)
	if dc == null or decor.has(id) or money < dc.cost:
		return false
	money -= dc.cost
	decor[id] = true
	if dc.slot == &"skin":
		skin = id
	elif dc.slot == &"wall":
		wall = id
	return true


var wall: StringName = &""   ## 벽지(꾸미기 wall, 비면 기본)


## 산 꾸미기를 쓴다(기계 색·벽지는 하나만).
func equip_decor(id: StringName) -> void:
	var dc: DecorData = decor_defs.get(id)
	if dc == null or not decor.has(id):
		return
	if dc.slot == &"skin":
		skin = &"" if skin == id else id
	elif dc.slot == &"wall":
		wall = &"" if wall == id else id


func decor_bonus(kind: StringName) -> float:
	var v: float = 0.0
	for id in decor:
		var dc: DecorData = decor_defs.get(id)
		if dc and dc.kind == kind:
			v += dc.value
	return v


## 오늘 밤 상점에 나올 경품 6종(싼 것 둘은 꼭).
func _roll_store() -> void:
	store_today.clear()
	var cheap: Array = []
	var rest: Array = []
	for id in prizes:
		var p: PrizeData = prizes[id]
		if p.treasure or p.auction_only or p.recipe_only:
			continue
		(cheap if p.grade == 1 else rest).append(id)
	cheap.sort()
	rest.sort()
	for i in 2:
		if not cheap.is_empty():
			store_today.append(cheap.pop_at(rng.randi() % cheap.size()))
	var pool: Array = cheap + rest
	while store_today.size() < 6 and not pool.is_empty():
		store_today.append(pool.pop_at(rng.randi() % pool.size()))


## 오늘 밤 상점 값(사건으로 싸질 수 있다).
func price_of(id: StringName) -> int:
	return maxi(1, roundi(float((prizes[id] as PrizeData).cost) * _ev(&"store_mult", 1.0)))


## 오늘 하루의 길이(초). 첫날은 짧다.
func day_length() -> float:
	return data.first_day_length if day == 1 else data.day_length


## 하루를 연다(시계 0, 검사관 시각 굴림, 어제 단골이 다시 온다).
func start_day() -> void:
	clock = 0.0
	open = true
	customers.clear()
	stats = {"rolls": 0, "income": 0, "jackpots": 0, "angry": 0, "happy": 0, "lost": [], "swaps": 0, "goal_hit": false}
	_arrive_acc = 0.0
	inspector_at = -1.0
	if day >= data.inspector_from_day and rng.randf() < data.inspector_chance:
		inspector_at = rng.randf_range(day_length() * 0.15, day_length() * 0.75)
	_regulars_today = regulars.duplicate()
	regulars.clear()
	_hero_at = -1.0
	if day >= data.hero_from_day and rng.randf() < data.hero_chance:
		_hero_at = rng.randf_range(day_length() * 0.1, day_length() * 0.7)
	_miner_at = -1.0
	if day >= data.hero_from_day and rng.randf() < data.miner_chance:
		_miner_at = rng.randf_range(day_length() * 0.15, day_length() * 0.75)
	flyer_today = flyer_next
	flyer_next = false
	trash.clear()   # 밤사이 쓸었다
	coins.clear()
	_roll_event()
	note_collected()


# ---------------------------------------------------------------- 사장의 조작(틱 사이)

func set_rig(grade: int, v: float) -> void:
	rig[grade] = clampf(v, data.rig_min, data.rig_max)


func set_price(v: int) -> void:
	price = clampi(v, data.price_min, data.price_max)


## 창고의 경품을 기계에 넣는다.
func put(id: StringName) -> bool:
	var i: int = owned.find(id)
	if i < 0:
		return false
	owned.remove_at(i)
	stock.append(id)
	return true


## 기계의 경품을 창고로 뺀다.
func take(id: StringName) -> bool:
	var i: int = stock.find(id)
	if i < 0:
		return false
	stock.remove_at(i)
	owned.append(id)
	return true


## 상점에서 산다(하루 사이). 보물은 살 수 없다.
func buy(id: StringName) -> bool:
	var p: PrizeData = prizes.get(id)
	if p == null or p.treasure or p.auction_only or p.recipe_only:
		return false
	if not store_today.is_empty() and not store_today.has(id):
		return false
	var c: int = price_of(id)
	if money < c:
		return false
	money -= c
	owned.append(id)
	note_collected()
	return true


# ---------------------------------------------------------------- 가게 키우기와 돈 쓸 곳(하루 사이)

func level(id: StringName) -> int:
	return int(upgrades.get(id, 0))


## 한 단계의 효과 × 지금 단계.
func upgrade_value(id: StringName) -> float:
	var u: UpgradeData = upgrade_defs.get(id)
	return u.value * float(level(id)) if u else 0.0


## 다음 단계 값(다 올렸으면 -1).
func upgrade_cost(id: StringName) -> int:
	var u: UpgradeData = upgrade_defs.get(id)
	if u == null or level(id) >= u.max_level():
		return -1
	return u.costs[level(id)]


func buy_upgrade(id: StringName) -> bool:
	var c: int = upgrade_cost(id)
	if c < 0 or money < c:
		return false
	money -= c
	upgrades[id] = level(id) + 1
	return true


func machine_count() -> int:
	return 1 + int(upgrade_value(&"machine"))


## 다음 날 전단지(그날 손님이 늘어난다).
func buy_flyer() -> bool:
	if flyer_next or money < data.flyer_cost:
		return false
	money -= data.flyer_cost
	flyer_next = true
	return true


func showcase_slots() -> int:
	return level(&"showcase")


## 창고의 보물을 진열장으로(자리가 있을 때).
func to_showcase(id: StringName) -> bool:
	var p: PrizeData = prizes.get(id)
	if p == null or not p.treasure or showcase.size() >= showcase_slots() or not owned.has(id):
		return false
	owned.erase(id)
	showcase.append(id)
	return true


func from_showcase(id: StringName) -> bool:
	if not showcase.has(id):
		return false
	showcase.erase(id)
	owned.append(id)
	return true


## 경매 하나를 연다(하루 사이). 규칙 랜덤을 쓴다.
func new_auction() -> Auction:
	return Auction.new(self)


# ---------------------------------------------------------------- 확률

## 표지판에 적힌 "1/N"(부풀리면 N이 작아진다).
func shown_odds(g: int) -> int:
	return maxi(1, roundi(float(data.sign_odds[g]) / (1.0 + sign_boost)))


func set_sign_boost(v: float) -> void:
	sign_boost = clampf(v, 0.0, data.sign_boost_max)


## 모형 값.
func decoy_cost(id: StringName) -> int:
	var p: PrizeData = prizes.get(id)
	if p == null:
		return -1
	return data.decoy_treasure_cost if p.treasure else maxi(1, roundi(float(p.cost) * data.decoy_cost_mult))


## 모형 경품을 만들어 기계에 넣는다(도감에 있는 것만).
func buy_decoy(id: StringName) -> bool:
	var c: int = decoy_cost(id)
	if c < 0 or not collected.has(id) or decoys.size() >= data.decoy_max or money < c:
		return false
	money -= c
	decoys.append(id)
	return true


func remove_decoy(id: StringName) -> bool:
	if not decoys.has(id):
		return false
	decoys.erase(id)
	return true


## 같은 등급 안에서 이 인형이 나올 무게(0이면 안 나온다).
func set_weight(id: StringName, w: float) -> void:
	w = clampf(w, 0.0, data.weight_max)
	if is_equal_approx(w, 1.0):
		weights.erase(id)
	else:
		weights[id] = w


func weight_of(id: StringName) -> float:
	return float(weights.get(id, 1.0))


## 표지판에 적힌 등급 확률(0~5, 합 1).
func sign_chances() -> PackedFloat32Array:
	return _chances(PackedFloat32Array([1, 1, 1, 1, 1, 1]))


## 실제 확률(rig 반영, 기계에 없는 등급은 한 등급 아래로 떨어진다는 것은 뽑을 때 처리한다).
func real_chances() -> PackedFloat32Array:
	return _chances(rig)


func _chances(mult: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0, 0, 0, 0, 0, 0])
	var rest: float = 1.0
	for g in range(5, 0, -1):
		var p: float = (1.0 / float(data.sign_odds[g])) * mult[g]
		out[g] = clampf(p, 0.0, rest)
		rest -= out[g]
	out[0] = rest
	return out


## 기계에 든 가장 좋은 등급(없으면 -1).
func top_grade() -> int:
	var best: int = -1
	for id in stock + decoys:   # 모형도 손님 눈에는 똑같이 보인다
		best = maxi(best, (prizes[id] as PrizeData).grade)
	return best


## 한 번 굴린다: 등급을 정하고, 그 등급 경품이 기계에 없으면 한 등급씩 내려가 있는 것을 준다(흔함은 경품이 없어도 꽝으로 끝난다).
func roll_grade() -> int:
	var ch := real_chances()
	var r: float = rng.randf()
	var g: int = 0
	var acc: float = 0.0
	for k in range(5, -1, -1):
		acc += ch[k]
		if r < acc:
			g = k
			break
	return g


func _take_prize(g: int) -> StringName:
	for k in range(g, 0, -1):
		var pick: Array[StringName] = []
		for id in stock:
			if (prizes[id] as PrizeData).grade == k:
				pick.append(id)
		if not pick.is_empty():
			var id: StringName = _weighted(pick)
			if id == &"":
				continue   # 이 등급은 모두 무게 0: 한 등급 아래로
			stock.erase(id)
			return id
	return &""


## 같은 등급 안에서 고르기. 무게를 건드리지 않았으면 예전처럼 고르게(같은 rng 부름).
func _weighted(pick: Array[StringName]) -> StringName:
	var touched: bool = false
	for id in pick:
		touched = touched or weights.has(id)
	if not touched:
		return pick[rng.randi() % pick.size()]
	var sum: float = 0.0
	for id in pick:
		sum += weight_of(id)
	if sum <= 0.0:
		return &""
	var r: float = rng.randf() * sum
	for id in pick:
		r -= weight_of(id)
		if r < 0.0:
			return id
	return pick[-1]


# ---------------------------------------------------------------- 틱

func step() -> void:
	if not open:
		return
	clock += dt
	_arrive()
	if _thief_at >= 0.0 and clock >= _thief_at:
		_thief_at = -1.0
		thief_entered.emit(_new_customer(Customer.Kind.THIEF))
	if _vip_at >= 0.0 and clock >= _vip_at:
		_vip_at = -1.0
		var v := _new_customer(Customer.Kind.GUEST)
		v.vip = true
		v.budget = data.budget_max * 3
		v.hope += 10.0
	if _hero_at >= 0.0 and clock >= _hero_at:
		_hero_at = -1.0
		var h := _new_customer(Customer.Kind.HERO)
		h.hireable = heroes.size() < data.hero_max and rng.randf() < data.hero_hire_chance
		hero_entered.emit(h)
	if _miner_at >= 0.0 and clock >= _miner_at:
		_miner_at = -1.0
		var mn := _new_customer(Customer.Kind.MINER)
		mn.hireable = heroes.size() < data.hero_max and rng.randf() < data.hero_hire_chance
		hero_entered.emit(mn)
	if inspector_at >= 0.0 and clock >= inspector_at:
		inspector_at = -1.0
		var ins := _new_customer(Customer.Kind.INSPECTOR)   # 손님으로 변장: 줄에 서서 돌리고, 돌릴 때마다 확률을 본다
		ins.budget = price * data.inspector_rolls
		ins.hope = 99.0
		inspector_arrived.emit(ins)
	for c in customers.duplicate():
		_step_customer(c)
	customers = customers.filter(func(c: Customer) -> bool: return c.state != Customer.State.GONE)
	if clock >= day_length():
		_end_day()


## 손님이 오는 빠르기(초당).
func arrive_rate() -> float:
	var rep_k: float = clampf(reputation / 50.0, 0.1, 2.0)
	var tg: int = top_grade()
	var lure: float = data.lure_per_grade[tg] if tg >= 0 else 0.4
	if not showcase.is_empty():   # 진열장의 보물: 기계에 넣을 때의 끌림 중 일부
		lure = maxf(lure, 1.0 + (data.lure_per_grade[5] - 1.0) * upgrade_value(&"showcase") / maxf(1.0, float(level(&"showcase"))))
	var cheap: float = maxf(0.3, 1.0 + data.cheap_lure * _ev(&"cheap_mult", 1.0) * float(data.start_price - price))
	var lamp: float = 1.0 + upgrade_value(&"lamp")
	var flyer: float = (data.flyer_boost if flyer_today else 1.0) * (1.0 + data.sign_lure * sign_boost)
	var dirty: float = maxf(0.5, 1.0 - data.trash_penalty * float(trash.size()))
	return data.arrive_base * rep_k * lure * cheap * lamp * flyer * _ev(&"arrive_mult", 1.0) * (1.0 + series_bonus(&"arrive") + decor_bonus(&"arrive")) * dirty * (1.0 + data.expand_arrive * stage)


func _arrive() -> void:
	var guests: int = 0
	for c in customers:
		if c.kind != Customer.Kind.INSPECTOR and c.kind != Customer.Kind.THIEF:
			guests += 1
	if clock > day_length() - data.walk_in_time - data.roll_time:
		return   # 문 닫기 직전에는 새 손님이 없다
	if not _regulars_today.is_empty() and guests < max_guests() and rng.randf() < dt * 0.1:
		var c := _new_customer(Customer.Kind.REGULAR)
		c.regular_name = _regulars_today.pop_back()
		c.hope += 4.0
		if stock.has(fav_of(c.regular_name)):
			c.hope += data.fav_hope
		regular_arrived.emit(c)
		_maybe_request(c.regular_name)
		return
	_arrive_acc += arrive_rate() * dt
	if _arrive_acc >= 1.0:
		_arrive_acc -= 1.0
		if guests < max_guests():
			_new_customer(Customer.Kind.GUEST)


func _new_customer(kind: int) -> Customer:
	var c := Customer.new()
	c.id = _next_id
	_next_id += 1
	c.kind = kind
	c.budget = roundi(float(rng.randi_range(data.budget_min, data.budget_max)) * _ev(&"budget_mult", 1.0) * (1.0 + series_bonus(&"budget") + decor_bonus(&"budget") + data.expand_budget * stage))
	c.hope = data.hope_start + _ev(&"hope_bonus", 0.0) + series_bonus(&"hope") + decor_bonus(&"hope")
	customers.append(c)
	customer_arrived.emit(c)
	return c


func _step_customer(c: Customer) -> void:
	c.t += dt
	match c.state:
		Customer.State.WALK_IN:
			var walk: float = data.inspector_walk if c.kind == Customer.Kind.INSPECTOR else (data.thief_walk if c.kind == Customer.Kind.THIEF else data.walk_in_time)
			if c.t >= walk:
				if c.kind == Customer.Kind.THIEF:   # 기계에 닿았다: 하나 훔쳐 달아난다
					if not stock.is_empty():
						var sorted: Array = stock.duplicate()
						sorted.sort()
						var id: StringName = sorted[rng.randi() % sorted.size()]
						stock.erase(id)
						thief_struck.emit(id)
					_set_state(c, Customer.State.LEAVING)
					customer_left.emit(c, 0)
				elif not _take_machine(c):
					_set_state(c, Customer.State.WAITING)
		Customer.State.WAITING:
			c.hope -= data.wait_hope_loss * maxf(0.0, 1.0 - upgrade_value(&"chair")) * dt
			if c.hope <= 0.0:
				_leave(c)
			else:
				_take_machine(c)
		Customer.State.ROLLING:
			if c.pending != &"":   # 대박 캡슐이 나와 있다: 바꿔치기를 기다린다
				c.pending_t += dt
				if c.pending_t >= data.swap_window:
					_resolve(c)
				return
			if c.t >= data.roll_time:
				c.t = 0.0
				if c.budget < price or c.hope <= 0.0:
					_leave(c)
				else:
					_roll(c)
		Customer.State.LEAVING:
			if c.t >= data.walk_in_time:
				c.state = Customer.State.GONE


## 빈 기계가 있으면 잡고 돌리기 시작한다. 먼저 온 손님이 먼저(손님 목록 순서).
func _take_machine(c: Customer) -> bool:
	for other in customers:
		if other == c:
			break
		if other.state == Customer.State.WAITING:
			return false   # 앞에 기다리는 손님이 있다
	var used: Dictionary = {}
	for o in customers:
		if o.state == Customer.State.ROLLING and o.machine >= 0:
			used[o.machine] = true
	for m in machine_count():
		if not used.has(m):
			c.machine = m
			_set_state(c, Customer.State.ROLLING)
			customer_reached.emit(c)
			return true
	return false


func _set_state(c: Customer, s: int) -> void:
	c.state = s
	c.t = 0.0


func _roll(c: Customer) -> void:
	if c.kind == Customer.Kind.INSPECTOR and rigged():   # 변장한 검사관: 돌리기 전에 확률을 본다
		_inspect(c, true)
		return
	c.budget -= price
	money += price
	c.rolls += 1
	stats.rolls += 1
	stats.income += price
	var g: int = roll_grade()
	var id: StringName = _take_prize(g) if g > 0 else &""
	var got: int = (prizes[id] as PrizeData).grade if id != &"" else 0
	c.best = maxi(c.best, got)
	if id != &"":
		c.got.append(id)
	_check_goal()
	if got == 0:
		var st: float = _stinginess()
		c.hope -= data.hope_loss + data.price_hope * float(price) + data.cheat_hope * st
		c.cheated += st
	elif got < JACKPOT_GRADE:
		c.hope += data.hope_gain[got]
	rolled.emit(c, got, id)
	if got >= JACKPOT_GRADE:   # 대박: 바로 주지 않고 swap_window 동안 바꿔치기를 기다린다
		c.pending = id
		c.pending_t = 0.0
		jackpot_pending.emit(c, got, id)
		return
	_after_roll(c, got, id)


## 대박 캡슐을 그대로 준다(바꿔치기 시간이 지났다).
func _resolve(c: Customer) -> void:
	var id: StringName = c.pending
	c.pending = &""
	c.t = 0.0
	var got: int = (prizes[id] as PrizeData).grade
	c.hope += data.hope_gain[got]
	_after_roll(c, got, id)


func _after_roll(c: Customer, got: int, id: StringName) -> void:
	if c.kind == Customer.Kind.INSPECTOR and (c.rolls >= data.inspector_rolls or got >= JACKPOT_GRADE):
		_inspect(c, false)
	if c.kind == Customer.Kind.REGULAR and id != &"" and id == fav_of(c.regular_name):
		_rep(data.fav_rep, &"fav")
		c.hope += 10.0
		fav_won.emit(c, id)
	if got > 0 and rng.randf() < data.trash_chance:   # 캡슐 껍데기를 바닥에 버린다
		trash.append(_drop_id)
		trash_dropped.emit(_drop_id, c)
		_drop_id += 1
	if got >= JACKPOT_GRADE:
		stats.jackpots += 1
		var k: float = (data.regular_bonus if c.kind == Customer.Kind.REGULAR else 1.0) * (2.0 if c.vip else 1.0) * (1.0 + series_bonus(&"jackpot_rep"))
		_rep(data.rep_jackpot * k * (1.0 + float(got - JACKPOT_GRADE) * 0.5), &"jackpot")
		jackpot.emit(c, got, id)
		if (prizes[id] as PrizeData).treasure:
			(stats.lost as Array).append(id)
			lost_treasures.append(id)
			treasure_lost.emit(id)
		_leave(c)   # 대박을 뽑으면 들고 떠난다


## 귀함 이상 중 하나라도 표지판보다 눈에 띄게 짜면 조작이다.
func rigged() -> bool:
	for g in range(2, 6):
		if rig[g] < data.rig_tolerance:
			return true
	return sign_boost > data.sign_tolerance or not decoys.is_empty()   # 표지판을 속였거나 모형을 넣었다


## 가게 안에 (떠나지 않은) 검사관이 있는가.
func inspector_here() -> Customer:
	for c in customers:
		if c.kind == Customer.Kind.INSPECTOR and c.state != Customer.State.LEAVING and c.state != Customer.State.GONE:
			return c
	return null


## 대박 캡슐 바꿔치기: 나와 있는 캡슐을 기계로 되돌리고 가장 싼 것(괜찮음)을 준다. 없으면 빈 캡슐.
## 검사관이 가게에 있으면 걸리고(벌금), 아니면 swap_notice 확률로 손님이 눈치챈다(평판).
func swap(cid: int) -> bool:
	for c in customers:
		if c.id != cid or c.pending == &"":
			continue
		var old: StringName = c.pending
		c.pending = &""
		c.t = 0.0
		stock.append(old)
		c.got.erase(old)
		var cheap: Array = []
		for id in stock:
			if (prizes[id] as PrizeData).grade == 1:
				cheap.append(String(id))
		cheap.sort()
		var new: StringName = &""
		if not cheap.is_empty():
			new = StringName(cheap[0])
			stock.erase(new)
			c.got.append(new)
		c.best = 0
		for id in c.got:
			c.best = maxi(c.best, (prizes[id] as PrizeData).grade)
		c.hope -= data.swap_hope
		stats.swaps += 1
		var ins: Customer = inspector_here()
		var caught: bool = ins != null
		var noticed: bool = false
		var fine: int = 0
		if caught:
			fine = int(float(money) * data.swap_fine)
			money -= fine
			_rep(-data.inspector_rep, &"inspector")
		elif rng.randf() < data.swap_notice:
			noticed = true
			_rep(-data.swap_rep, &"swap")
		swapped.emit(c, old, new, noticed, caught, fine)
		if caught:
			inspected.emit(true, fine)
			_leave(ins)
		return true
	return false


# ---------------------------------------------------------------- 용사 알바와 던전

## 일자리를 찾는 용사 차림 손님을 채용한다(가게를 나가 알바가 된다).
func hire(cid: int) -> bool:
	if heroes.size() >= data.hero_max:
		return false
	for c in customers:
		if c.id != cid or (c.kind != Customer.Kind.HERO and c.kind != Customer.Kind.MINER) or not c.hireable or c.state == Customer.State.LEAVING or c.state == Customer.State.GONE:
			continue
		if c.pending != &"":   # 대박 캡슐을 들고 있었으면 기계로 되돌린다
			stock.append(c.pending)
			c.got.erase(c.pending)
			c.pending = &""
		var miner: bool = c.kind == Customer.Kind.MINER
		var name: String = _hero_name(data.miner_names if miner else data.hero_names)
		var places: Array = places_for(miner)
		heroes.append({"name": name, "job": &"miner" if miner else &"hero", "pet": &"", "dungeon": (places[0] as DungeonData).id if not places.is_empty() else &"", "rolls": 0})
		c.hireable = false
		c.machine = -1
		_set_state(c, Customer.State.LEAVING)
		customer_left.emit(c, 0)
		hired.emit(name)
		return true
	return false


## 알바가 갈 수 있는 곳: 광부는 갱도, 용사는 던전.
func places_for(miner: bool) -> Array:
	return dungeon_defs.filter(func(d: DungeonData) -> bool: return d.mine == miner)


func is_miner(i: int) -> bool:
	return heroes[i].get("job", &"hero") == &"miner"


func _hero_name(names: PackedStringArray) -> String:
	for n in names:
		var used: bool = false
		for h in heroes:
			used = used or h.name == n
		if not used:
			return n
	return "알바 %d" % (heroes.size() + 1)


## 알바의 힘: 1 + 펫(가장 좋은 캡슐) 등급의 힘.
func hero_power(i: int) -> int:
	var pet: StringName = heroes[i].pet
	var g: int = (prizes[pet] as PrizeData).grade if pet != &"" and prizes.has(pet) else 0
	return 1 + data.pet_power[g]


## 알바에게 가게 기계에서 캡슐을 뽑게 한다(실제 확률·기계 속 경품 그대로). 펫보다 좋으면 새 펫이 되고 옛 펫은 창고로.
func hero_roll(i: int) -> StringName:
	if i < 0 or i >= heroes.size() or money < data.hero_roll_cost or int(heroes[i].rolls) >= data.hero_rolls_per_day:
		return &""
	money -= data.hero_roll_cost
	heroes[i].rolls = int(heroes[i].rolls) + 1
	var g: int = roll_grade()
	var id: StringName = _take_prize(g) if g > 0 else &""
	var became: bool = false
	if id != &"":
		var old: StringName = heroes[i].pet
		var og: int = (prizes[old] as PrizeData).grade if old != &"" else 0
		if (prizes[id] as PrizeData).grade > og:
			if old != &"":
				owned.append(old)
			heroes[i].pet = id
			became = true
		else:
			owned.append(id)
		note_collected()
	hero_rolled.emit(i, id, became)
	return id


func set_dungeon(i: int, id: StringName) -> void:
	var d: DungeonData = dungeon_def(id)
	if i >= 0 and i < heroes.size() and d and d.mine == is_miner(i):
		heroes[i].dungeon = id


func dungeon_def(id: StringName) -> DungeonData:
	for d in dungeon_defs:
		if (d as DungeonData).id == id:
			return d
	return null


## 하루가 끝나면 알바마다 던전을 돈다: 품삯을 내고, 힘이 need 이상이면 늘, 아니면 힘/need 확률로 돈과 재료를 가져온다.
func _run_dungeons() -> void:
	dungeon_log.clear()
	if heroes.is_empty():
		return
	money = maxi(0, money - data.hero_wage * heroes.size())
	for i in heroes.size():
		var h: Dictionary = heroes[i]
		h.rolls = 0
		var d: DungeonData = dungeon_def(h.dungeon)
		if d == null:
			continue
		var pw: int = hero_power(i)
		var ok: bool = pw >= d.need or rng.randf() < float(pw) / float(d.need)
		var got_money: int = 0
		var got: Array = []
		if ok:
			got_money = roundi(float(rng.randi_range(d.money_min, d.money_max)) * (1.0 + 0.15 * float(pw - 1)))
			var total: int = 0
			for w in d.weights:
				total += w
			for k in mini(6, 1 + pw / 2):
				var r: int = rng.randi_range(1, total)
				for j in d.mats.size():
					r -= d.weights[j]
					if r <= 0:
						var m := StringName(d.mats[j])
						mats[m] = int(mats.get(m, 0)) + 1
						got.append(m)
						break
			money += got_money
		dungeon_log.append({"name": h.name, "dungeon": d.id, "ok": ok, "money": got_money, "mats": got, "pet": h.pet, "job": h.get("job", &"hero")})
	dungeons_done.emit(dungeon_log)


## 레시피에 필요한 재료 수(id → 개수).
static func needs_of(r: RecipeData) -> Dictionary:
	var n: Dictionary = {}
	for m in r.needs:
		n[StringName(m)] = int(n.get(StringName(m), 0)) + 1
	return n


func can_craft(r: RecipeData) -> bool:
	if money < r.cost:
		return false
	var n: Dictionary = needs_of(r)
	for m in n:
		if int(mats.get(m, 0)) < int(n[m]):
			return false
	return true


## 재료로 레시피 인형을 만든다(창고로).
func craft(r: RecipeData) -> bool:
	if not can_craft(r):
		return false
	var n: Dictionary = needs_of(r)
	for m in n:
		mats[m] = int(mats[m]) - int(n[m])
		if int(mats[m]) <= 0:
			mats.erase(m)
	money -= r.cost
	owned.append(r.result)
	note_collected()
	crafted.emit(r.result)
	return true


## 오늘의 목표 수입.
func goal() -> int:
	return roundi(float(data.goal_base + data.goal_per_day * (day - 1)) * (1.0 + data.goal_stage * stage))


func _check_goal() -> void:
	if not stats.get("goal_hit", true) and int(stats.income) >= goal():
		stats.goal_hit = true
		var bonus: int = roundi(goal() * data.goal_bonus)
		money += bonus
		goal_reached.emit(goal(), bonus)


## 가게에 함께 들 수 있는 손님 수(넓힐수록 많다).
func max_guests() -> int:
	return data.max_customers + data.expand_queue * stage


## 다음 단계로 넓히는 값(다 넓혔으면 -1).
func expand_cost() -> int:
	return data.expand_costs[stage] if stage < data.expand_costs.size() else -1


func stage_name(st: int = -1) -> String:
	var k: int = stage if st < 0 else st
	return data.expand_names[clampi(k, 0, data.expand_names.size() - 1)]


func expand() -> bool:
	var cost: int = expand_cost()
	if cost < 0 or money < cost:
		return false
	money -= cost
	stage += 1
	expanded.emit(stage)
	return true


## 지금 실제 확률이 표지판보다 짠 몫(0 정직 ~ 1 아주 짬). 귀함 이상만 본다.
func _stinginess() -> float:
	var s: float = 0.0
	for g in range(2, 6):
		s += maxf(0.0, 1.0 - rig[g])
	return s / 4.0 + data.sign_cheat * sign_boost / maxf(0.01, data.sign_boost_max)   # 부풀린 표지판도 속은 느낌


func _leave(c: Customer) -> void:
	if c.state == Customer.State.LEAVING or c.state == Customer.State.GONE:
		return
	_set_state(c, Customer.State.LEAVING)
	c.machine = -1
	if c.kind == Customer.Kind.INSPECTOR:
		customer_left.emit(c, 0)
		return
	if c.best >= 2 or c.hope > data.hope_start * 0.5:
		c.mood = 1
		stats.happy += 1
		_rep(data.rep_happy + (6.0 if c.vip else 0.0), &"happy")
		if c.kind == Customer.Kind.GUEST and rng.randf() < data.regular_chance + upgrade_value(&"regulars"):
			regulars.append(_new_regular_name())
		elif c.kind == Customer.Kind.REGULAR:
			regulars.append(c.regular_name)
		if rng.randf() < data.coin_chance:   # 동전을 흘리고 간다
			var amt: int = rng.randi_range(data.coin_min, data.coin_max)
			coins[_drop_id] = amt
			coin_dropped.emit(_drop_id, amt, c)
			_drop_id += 1
	elif c.hope <= 0.0:
		c.mood = -1
		stats.angry += 1
		var felt: float = clampf(c.cheated / maxf(1.0, float(c.rolls)) * 2.0, 0.0, 1.0)   # 정직하게 운이 없었으면 덜 화낸다
		_rep(-data.rep_angry * (0.3 + felt), &"angry")
	customer_left.emit(c, c.mood)


## 검사관 결과: 걸렸으면 벌금과 평판, 아니면 고개를 끄덕이고 나간다.
func _inspect(c: Customer, caught: bool) -> void:
	var fine: int = 0
	if caught:
		fine = int(float(money) * data.inspector_fine)
		money -= fine
		_rep(-data.inspector_rep, &"inspector")
	inspected.emit(caught, fine)
	_leave(c)


func _rep(v: float, reason: StringName = &"") -> void:
	var before: float = reputation
	reputation = clampf(reputation + v * _ev(&"rep_mult", 1.0), 0.0, data.rep_cap)
	if reputation != before:
		reputation_changed.emit(reputation - before, reason)


## 새 단골 이름: 아직 단골이 아닌 이름 중 하나(다 쓰면 번호를 붙인다).
func _new_regular_name() -> String:
	var free: Array[String] = []
	for n in data.regular_names:
		if not regulars.has(n) and not _regulars_today.has(n) and not _regulars_in_shop().has(n):
			free.append(n)
	if free.is_empty():
		return "%s %d" % [data.regular_names[rng.randi() % data.regular_names.size()], _next_id]
	return free[rng.randi() % free.size()]


## 단골이 좋아하는 인형. 이야기가 있는 단골은 표대로, 아니면 이름으로 정한다(rng를 쓰지 않는다).
func fav_of(name: String) -> StringName:
	var st: StoryData = story_defs.get(name)
	if st and st.fav != &"":
		return st.fav
	var pool: Array = []
	for id in prizes:
		var p: PrizeData = prizes[id]
		if not p.treasure and p.grade <= 3:
			pool.append(String(id))
	if pool.is_empty():
		return &""
	pool.sort()
	return StringName(pool[absi(name.hash()) % pool.size()])


func _regulars_in_shop() -> Array[String]:
	var out: Array[String] = []
	for c in customers:
		if c.kind == Customer.Kind.REGULAR:
			out.append(c.regular_name)
	return out


func _end_day() -> void:
	open = false
	for c in customers:
		if c.state != Customer.State.GONE:
			c.state = Customer.State.GONE
	customers.clear()
	_roll_store()
	_run_dungeons()
	day += 1   # 먼저 올린다: 받는 쪽은 rules.day - 1이 끝난 날
	day_ended.emit()


## 저장할 것(하루 사이에만 부른다). 손님·시계는 저장하지 않는다(하루가 끝난 뒤라 비어 있다).
func to_dict() -> Dictionary:
	return {"v": 1, "day": day, "money": money, "reputation": reputation, "stock": Array(stock).map(func(x): return String(x)),
		"owned": Array(owned).map(func(x): return String(x)), "rig": Array(rig), "price": price, "regulars": Array(regulars),
		"lost": lost_treasures.map(func(x): return String(x)), "next_id": _next_id, "drop_id": _drop_id, "upgrades": upgrades.duplicate(), "showcase": Array(showcase).map(func(x): return String(x)), "flyer_next": flyer_next, "collected": collected.keys().map(func(x): return String(x)), "store": Array(store_today).map(func(x): return String(x)), "story": story.duplicate(), "requests": _str_dict(requests), "event": String(event.id) if event else "", "decor": decor.keys().map(func(x): return String(x)), "skin": String(skin), "wall": String(wall), "stage": stage, "sign_boost": sign_boost, "decoys": Array(decoys).map(func(x): return String(x)), "weights": _str_keys(weights), "heroes": heroes.map(func(h): return {"name": h.name, "job": String(h.get("job", "hero")), "pet": String(h.pet), "dungeon": String(h.dungeon), "rolls": h.rolls}), "mats": _str_keys(mats), "seed": str(rng.seed), "state": str(rng.state)}   # 64비트라 글로(JSON 수는 깨진다)


## 2026-11-29 경품을 인형으로 다시 지으며 바뀐 id(옛 저장을 옮긴다).
const OLD_IDS: Dictionary = {"bottle_letter": "whale_sleepy", "firefly_jar": "firefly_ghost", "marble": "bear_scruffy", "pinwheel": "frog_umbrella", "whistle": "hamster_star", "conch": "crab_shell", "keyring": "robot_mailbox", "mouse": "cat_night", "star_map": "bunny_moon", "tin_robot": "robot_clean", "top": "bunny_mail", "lighthouse_lamp": "octo_princess", "mermaid_comb": "whale_galaxy", "mirror": "kappa_night", "moon_shard": "owl_boss", "musicbox": "octo_steam", "watch": "dragon_choco", "amber": "cat_polaris", "coin": "dragon_king", "comet_feather": "unicorn_jelly", "ghost_lantern": "toad_lucky", "inkstone": "mecha_bear"}


static func _mig(id: Variant) -> StringName:
	return StringName(OLD_IDS.get(String(id), String(id)))


## 저장한 것을 읽는다. 옛 경품 id는 새 인형으로 옮기고, 표에 없는 것은 버린다(옛 저장).
func from_dict(d: Dictionary) -> void:
	day = int(d.get("day", day))
	_next_id = int(d.get("next_id", _next_id))
	_drop_id = int(d.get("drop_id", _drop_id))
	upgrades.clear()
	var up: Dictionary = d.get("upgrades", {})
	for k in up:
		if upgrade_defs.has(StringName(k)):
			upgrades[StringName(k)] = clampi(int(up[k]), 0, (upgrade_defs[StringName(k)] as UpgradeData).max_level())
	showcase.clear()
	for id in d.get("showcase", []):
		if prizes.has(_mig(id)):
			showcase.append(_mig(id))
	flyer_next = bool(d.get("flyer_next", false))
	collected.clear()
	for id in d.get("collected", []):
		if prizes.has(_mig(id)):
			collected[_mig(id)] = true
	store_today.clear()
	for id in d.get("store", []):
		if prizes.has(_mig(id)):
			store_today.append(_mig(id))
	story.clear()
	var stv: Dictionary = d.get("story", {})
	for k in stv:
		story[String(k)] = int(stv[k])
	requests.clear()
	var rq: Dictionary = d.get("requests", {})
	for k in rq:
		if prizes.has(_mig(rq[k])):
			requests[String(k)] = _mig(rq[k])
	decor.clear()
	for id in d.get("decor", []):
		if decor_defs.has(StringName(id)):
			decor[StringName(id)] = true
	skin = StringName(d.get("skin", "")) if decor.has(StringName(d.get("skin", ""))) else &""
	wall = StringName(d.get("wall", "")) if decor.has(StringName(d.get("wall", ""))) else &""
	event = null
	for e in event_defs:
		if String((e as EventData).id) == String(d.get("event", "")):
			event = e
	stage = clampi(int(d.get("stage", 0)), 0, data.expand_costs.size())
	sign_boost = clampf(float(d.get("sign_boost", 0.0)), 0.0, data.sign_boost_max)
	decoys.clear()
	for id in d.get("decoys", []):
		if prizes.has(_mig(id)):
			decoys.append(_mig(id))
	weights.clear()
	var wv: Dictionary = d.get("weights", {})
	for k in wv:
		if prizes.has(_mig(k)):
			weights[_mig(k)] = clampf(float(wv[k]), 0.0, data.weight_max)
	heroes.clear()
	for h in d.get("heroes", []):
		var pet: StringName = _mig(h.get("pet", ""))
		heroes.append({"name": String(h.get("name", "알바")), "job": StringName(h.get("job", "hero")), "pet": pet if prizes.has(pet) else &"", "dungeon": StringName(h.get("dungeon", "")), "rolls": int(h.get("rolls", 0))})
	mats.clear()
	var mv: Dictionary = d.get("mats", {})
	for k in mv:
		if material_defs.has(StringName(k)) and int(mv[k]) > 0:
			mats[StringName(k)] = int(mv[k])
	money = int(d.get("money", money))
	reputation = float(d.get("reputation", reputation))
	price = clampi(int(d.get("price", price)), data.price_min, data.price_max)
	stock.clear()
	for id in d.get("stock", []):
		if prizes.has(_mig(id)):
			stock.append(_mig(id))
	owned.clear()
	for id in d.get("owned", []):
		if prizes.has(_mig(id)):
			owned.append(_mig(id))
	var r: Array = d.get("rig", [])
	for g in mini(r.size(), 6):
		rig[g] = clampf(float(r[g]), data.rig_min, data.rig_max)
	regulars.clear()
	for n in d.get("regulars", []):
		regulars.append(String(n))
	lost_treasures.clear()
	for id in d.get("lost", []):
		lost_treasures.append(_mig(id))
	if d.has("seed"):
		rng.seed = String(d.seed).to_int()
		rng.state = String(d.get("state", str(rng.state))).to_int()


static func _str_keys(x: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in x:
		out[String(k)] = x[k]
	return out


static func _str_dict(x: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in x:
		out[String(k)] = String(x[k])
	return out


## 결정성 확인용.
func state_hash() -> int:
	var parts: Array = [day, snappedf(clock, 0.001), money, snappedf(reputation, 0.001), stock, owned, rig, price, regulars, rng.state, upgrades, showcase, flyer_today, String(event.id) if event else "", collected.size(), store_today, story, requests, trash, coins, decor, skin, stage, heroes, mats, snappedf(sign_boost, 0.001), decoys, weights]
	for c in customers:
		parts.append([c.id, c.kind, c.state, snappedf(c.t, 0.001), c.budget, snappedf(c.hope, 0.001), c.rolls, c.best, c.machine])
	return hash(var_to_str(parts))
