class_name RoomView
extends Node2D
## 가게 방(픽셀 도형): 뒤 벽(나무 판자, 선반, 표지판), 마룻바닥, 문, 카운터, 천장 전구의 따뜻한 빛 웅덩이.

const WALL := Color8(58, 44, 40)
const WALL_DARK := Color8(44, 33, 31)
const FLOOR_A := Color8(92, 62, 44)
const FLOOR_B := Color8(84, 56, 40)
const FLOOR_LINE := Color8(62, 41, 30)
const WOOD := Color8(120, 78, 48)
const WOOD_DARK := Color8(86, 54, 34)
const SIGN := Color8(222, 206, 160)

var rules: ShopRules
var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()   # 카운터 시계 바늘


## 카운터 위 시계(누르면 장터): 자리.
const CLOCK: Vector2 = Vector2(318, 252)


func _draw() -> void:
	var L := ShopLayout
	draw_rect(Rect2(0, L.FLOOR_BOTTOM, L.SCREEN.x, 200), Color8(16, 12, 14))   # 문 밖(아래 단추 띠 뒤)
	var w: float = L.SCREEN.x
	# 뒤 벽: 세로 판자(벽지를 사면 그 색)
	var wall_c: Color = WALL
	if rules and rules.wall != &"" and rules.decor_defs.has(rules.wall):
		wall_c = (rules.decor_defs[rules.wall] as DecorData).color
	draw_rect(Rect2(0, L.WALL_TOP, w, L.FLOOR_TOP - L.WALL_TOP), wall_c)
	for x in range(0, int(w), 24):
		draw_rect(Rect2(x, L.WALL_TOP, 1, L.FLOOR_TOP - L.WALL_TOP), wall_c.darkened(0.25))
	draw_rect(Rect2(0, L.FLOOR_TOP - 6, w, 6), WOOD_DARK)   # 걸레받이
	# 선반(오른쪽 위)과 그 위 작은 상자들
	draw_rect(Rect2(250, 104, 90, 4), WOOD)
	for i in 4:
		draw_rect(Rect2(256 + i * 21, 90, 14, 14), [Color8(150, 60, 50), Color8(70, 110, 140), Color8(170, 140, 70), Color8(90, 120, 80)][i])
	# 표지판(확률은 확률 창에서 본다: 판에는 줄만)
	var sg: Rect2 = L.SIGN
	draw_rect(sg.grow(2), WOOD_DARK)
	draw_rect(sg, SIGN)
	for i in 5:
		draw_rect(Rect2(sg.position.x + 8, sg.position.y + 8 + i * 8, sg.size.x - 16 - (i % 2) * 14, 2), Color8(120, 100, 80))
	# 마룻바닥: 가로 판자, 줄마다 이음새가 어긋난다
	var row: int = 0
	var y: float = L.FLOOR_TOP
	while y < L.FLOOR_BOTTOM:
		draw_rect(Rect2(0, y, w, 16), FLOOR_A if row % 2 == 0 else FLOOR_B)
		draw_rect(Rect2(0, y + 15, w, 1), FLOOR_LINE)
		var off: int = (row * 37) % 60
		for x in range(off, int(w), 60):
			draw_rect(Rect2(x, y, 1, 15), FLOOR_LINE)
		y += 16
		row += 1
	# 옆 벽 그늘
	draw_rect(Rect2(0, L.FLOOR_TOP, 10, L.FLOOR_BOTTOM - L.FLOOR_TOP), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(w - 10, L.FLOOR_TOP, 10, L.FLOOR_BOTTOM - L.FLOOR_TOP), Color(0, 0, 0, 0.25))
	# 문(아래 가운데): 바깥 골목은 어둡다
	draw_rect(Rect2(140, L.FLOOR_BOTTOM - 4, 80, 10), Color8(20, 16, 18))
	draw_rect(Rect2(136, L.FLOOR_BOTTOM - 6, 4, 12), WOOD_DARK)
	draw_rect(Rect2(220, L.FLOOR_BOTTOM - 6, 4, 12), WOOD_DARK)
	# 카운터(오른쪽): 윗판과 앞판
	var c: Rect2 = L.COUNTER
	draw_rect(Rect2(c.position + Vector2(3, 6), c.size), Color(0, 0, 0, 0.35))
	draw_rect(c, WOOD_DARK)
	draw_rect(Rect2(c.position, Vector2(c.size.x, 10)), WOOD)
	draw_rect(Rect2(c.position.x + 8, c.position.y + 30, 28, 18), Color8(60, 60, 64))   # 돈통
	# 카운터 위 탁상시계(누르면 장터가 열린다): 하루가 지난 만큼 바늘이 돈다, 가볍게 숨 쉬는 테두리
	var ck: Vector2 = CLOCK
	draw_rect(Rect2(ck + Vector2(-9, 8), Vector2(18, 4)), WOOD_DARK)
	draw_circle(ck, 10.0, Color8(222, 176, 82))
	draw_circle(ck, 8.0, Color8(240, 232, 210))
	var k: float = (rules.clock / rules.day_length()) if rules and rules.open else 1.0
	var a: float = -PI / 2.0 + k * TAU
	draw_line(ck, ck + Vector2(cos(a), sin(a)) * 6.0, Color8(40, 30, 30), 2.0)
	draw_line(ck, ck + Vector2(0, -4), Color8(40, 30, 30), 1.0)
	var glow: float = 0.35 + 0.35 * absf(sin(_t * 2.0))
	draw_arc(ck, 12.0, 0, TAU, 24, Color(1.0, 0.85, 0.5, glow), 1.0)
	# 천장 전구
	draw_rect(Rect2(L.LAMP.x - 1, L.WALL_TOP, 2, L.LAMP.y - L.WALL_TOP), Color8(30, 26, 24))
	draw_rect(Rect2(L.LAMP.x - 4, L.LAMP.y - 2, 8, 8), Color8(255, 220, 150))
