class_name Showcase2D
extends Node2D
## 보물 진열장(가게 키우기): 왼쪽 벽 아래 유리 진열장. 진열한 보물이 빛나는 공으로 보인다(잃지 않는다).

var rules: ShopRules
var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	visible = rules != null and rules.showcase_slots() > 0
	queue_redraw()


func _draw() -> void:
	var r: Rect2 = ShopLayout.SHOWCASE
	draw_rect(Rect2(r.position + Vector2(2, 4), r.size), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(r.position.x, r.end.y - 10, r.size.x, 10), Color8(86, 54, 34))      # 받침
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y - 10)), Color(0.7, 0.85, 1.0, 0.12))   # 유리
	draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color8(222, 176, 82))
	for i in rules.showcase.size():
		var p: PrizeData = rules.prizes[rules.showcase[i]]
		var c: Vector2 = r.position + Vector2(14 + i * 24, 14)
		var col: Color = rules.data.grade_colors[p.grade].lightened(0.2 + 0.2 * sin(_t * 2.5 + i))
		draw_circle(c, 6.0, col)
		draw_rect(Rect2(c + Vector2(-2, -4), Vector2(2, 2)), Color(1, 1, 1, 0.7))
	draw_rect(Rect2(r.position.x + 3, r.position.y + 3, 2, r.size.y - 16), Color(1, 1, 1, 0.25))
