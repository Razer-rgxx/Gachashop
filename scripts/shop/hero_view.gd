class_name HeroView
extends Control
## 원정 창의 알바 그림(용사 + 펫). 화면만.

var pet: PrizeData = null
var miner: bool = false
var _t: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(56, 60)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	PersonArt.hero(self, Vector2(34, 56), pet, _t, 0, miner)
