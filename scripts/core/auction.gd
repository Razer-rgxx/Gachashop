class_name Auction
extends RefCounted
## 하루 사이의 경매 한 판(규칙 랜덤 rules.rng를 쓴다: 같은 시드면 같은 경매).
## 물건 하나(진귀·보물, 가끔 경매에서만 나오는 가게의 보물)와 입찰자 2~3명. 입찰자마다 속으로 정한 최대값이 있다.
## 내가 올리면(bid) 최대값이 남은 입찰자 하나가 다시 올린다. 아무도 안 올리면 내가 산다. 포기(give_up)하면 앞선 입찰자가 산다.
## 최대값에 가까워진 입찰자는 "망설인다"(hesitant): 짧은 심리전의 단서.

var rules: ShopRules
var prize: StringName = &""
var value: int = 0
var step: int = 1
var current: int = 0          ## 지금 값(아직 아무도 안 불렀으면 시작 값)
var leader: int = -2          ## -2 아무도, -1 나, 0.. 입찰자
var bidders: Array = []       ## [{name, max, out}]
var done: bool = false
var won: bool = false
var log: Array[String] = []   ## 화면에 보일 한 줄씩


func _init(r: ShopRules) -> void:
	rules = r
	var rng: RandomNumberGenerator = r.rng
	var pool3: Array = []
	var pool4: Array = []
	var treasures: Array = []
	for id in r.prizes:
		var p: PrizeData = r.prizes[id]
		if p.auction_only and p.treasure:
			if not r.owned.has(id) and not r.stock.has(id) and not r.showcase.has(id) and not r.lost_treasures.has(id):
				treasures.append(id)
		elif p.recipe_only:
			continue
		elif not p.treasure and not p.auction_only and p.grade == 3:
			pool3.append(id)
		elif not p.treasure and not p.auction_only and p.grade == 4:
			pool4.append(id)
	pool3.sort()
	pool4.sort()
	treasures.sort()
	var roll: float = rng.randf()
	if not treasures.is_empty() and roll < r.data.auction_treasure_chance:
		prize = treasures[rng.randi() % treasures.size()]
		value = r.data.auction_treasure_value
	elif roll < 0.55:
		prize = pool4[rng.randi() % pool4.size()]
	else:
		prize = pool3[rng.randi() % pool3.size()]
	if value == 0:
		value = (r.prizes[prize] as PrizeData).cost
	step = maxi(1, roundi(float(value) * 0.1))
	current = maxi(1, roundi(float(value) * 0.5))
	var names: Array = Array(r.data.auction_names)
	var n: int = rng.randi_range(2, 3)
	for i in n:
		var nm: String = names.pop_at(rng.randi() % names.size())
		bidders.append({"name": nm, "max": roundi(float(value) * rng.randf_range(0.65, 1.45)), "out": false})


func prize_data() -> PrizeData:
	return rules.prizes[prize]


## 다음에 내가 부를 값.
func next_bid() -> int:
	return current if leader == -2 else current + step


func can_bid() -> bool:
	return not done and leader != -1 and rules.money >= next_bid()


## 입찰자 i가 망설이는가(최대값의 85% 넘게 올라왔다).
func hesitant(i: int) -> bool:
	var b: Dictionary = bidders[i]
	return not b.out and float(current) >= float(b.max) * 0.85


## 내가 올린다. 그러면 입찰자 하나가 맞받거나, 아무도 못 받으면 내가 산다.
func bid() -> void:
	if not can_bid():
		return
	current = next_bid()
	leader = -1
	log.append("내가 %d원" % current)
	var can: Array = []
	for i in bidders.size():
		var b: Dictionary = bidders[i]
		if not b.out and b.max >= current + step:
			can.append(i)
		elif not b.out:
			b.out = true
			log.append("%s 손을 내린다" % b.name)
	if can.is_empty():
		_finish(true)
		return
	var who: int = can[rules.rng.randi() % can.size()]
	current += step
	leader = who
	log.append("%s %d원" % [bidders[who].name, current])


## 포기: 앞선 입찰자가 산다(아직 아무도 안 불렀으면 그냥 지나간다).
func give_up() -> void:
	if done:
		return
	log.append("포기했다")
	_finish(false)


func _finish(me: bool) -> void:
	done = true
	won = me
	if me:
		rules.money -= current
		rules.owned.append(prize)
		rules.note_collected()
		log.append("낙찰! %s · %d원" % [prize_data().display_name, current])
	elif leader >= 0:
		log.append("%s에게 넘어갔다" % bidders[leader].name)
