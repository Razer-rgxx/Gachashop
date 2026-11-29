class_name HeroWalker
extends Node2D
## 아침에 알바가 펫을 데리고 카운터 옆에서 문으로 걸어 나간다(던전으로). 화면만.

var pet: PrizeData = null
var miner: bool = false
var to: Vector2 = Vector2.ZERO
var speed: float = 46.0
var _t: float = 0.0
var _walk: float = 0.0
var delay: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t < delay:
		visible = false
		return
	visible = true
	var d: Vector2 = to - position
	if d.length() <= 1.0:
		queue_free()
		return
	position += d.normalized() * minf(d.length(), speed * delta)
	_walk += delta * 10.0
	scale.x = -1.0 if d.x < 0.0 else 1.0
	queue_redraw()


func _draw() -> void:
	PersonArt.hero(self, Vector2.ZERO, pet, _t, int(_walk) % 2, miner)
