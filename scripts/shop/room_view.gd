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
	_draw_stage()


## 가게 넓히기 단계마다 모습이 더해진다(2026-11-29): 1 전등·포스터, 2 네온 띠·타일 길, 3 금빛 테·캡슐 문장, 4 샹들리에·붉은 융단.
func _draw_stage() -> void:
	if rules == null or rules.stage <= 0:
		return
	var L := ShopLayout
	var st: int = rules.stage
	var w: float = L.SCREEN.x
	if st >= 2:   # 문에서 기계까지 바닥 길(2: 흑백 타일, 4: 붉은 융단)
		var top: float = L.MACHINE.y + 8.0
		if st >= 4:
			draw_rect(Rect2(150, top, 60, L.FLOOR_BOTTOM - top), Color8(150, 36, 44))
			draw_rect(Rect2(150, top, 3, L.FLOOR_BOTTOM - top), Color8(222, 176, 82))
			draw_rect(Rect2(207, top, 3, L.FLOOR_BOTTOM - top), Color8(222, 176, 82))
		else:
			var y: float = top
			var i: int = 0
			while y < L.FLOOR_BOTTOM:
				for k in 4:
					draw_rect(Rect2(150 + k * 15, y, 15, 15), Color8(210, 204, 190) if (i + k) % 2 == 0 else Color8(52, 46, 50))
				y += 15
				i += 1
	if st >= 1:   # 전등 둘 더, 벽 포스터(캡슐 그림)
		for x in [90.0, 270.0]:
			draw_rect(Rect2(x - 1, L.WALL_TOP, 2, 12), Color8(30, 26, 24))
			draw_rect(Rect2(x - 4, L.WALL_TOP + 12, 8, 6), Color8(255, 220, 150))
			draw_circle(Vector2(x, L.WALL_TOP + 24), 22.0, Color(1.0, 0.8, 0.5, 0.05))
		var pr := Rect2(108, 96, 30, 40)
		draw_rect(pr.grow(2), Color8(22, 18, 28))
		draw_rect(pr, Color8(60, 90, 150))
		draw_circle(pr.get_center() + Vector2(0, -2), 9.0, Color8(240, 90, 80))
		draw_rect(Rect2(pr.get_center() + Vector2(-9, -2), Vector2(18, 9)), Color8(246, 240, 228))
		draw_rect(Rect2(pr.position + Vector2(4, 32), Vector2(22, 3)), Color8(250, 210, 90))
	if st >= 2:   # 벽 위 네온 띠(분홍·하늘이 번갈아 숨 쉰다)
		var a: float = 0.6 + 0.3 * sin(_t * 2.0)
		for x in range(0, int(w), 12):
			draw_rect(Rect2(x, L.WALL_TOP + 2, 8, 2), Color(1.0, 0.4, 0.7, a) if (x / 12) % 2 == 0 else Color(0.4, 0.9, 1.0, a))
	if st >= 3:   # 금빛 걸레받이·카운터 테, 벽의 캡슐 문장
		draw_rect(Rect2(0, L.FLOOR_TOP - 6, w, 1), Color8(222, 176, 82))
		var c: Rect2 = L.COUNTER
		draw_rect(Rect2(c.position.x, c.position.y + 9, c.size.x, 2), Color8(222, 176, 82))
		var e := Vector2(65, 74)
		draw_circle(e, 13.0, Color8(222, 176, 82))
		draw_circle(e, 11.0, Color8(240, 90, 80))
		draw_rect(Rect2(e + Vector2(-11, 0), Vector2(22, 11)), Color8(246, 240, 228))
		draw_circle(e + Vector2(0, 0), 3.0, Color8(222, 176, 82))
	if st >= 4:   # 샹들리에
		var cl: Vector2 = L.LAMP + Vector2(0, 4)
		draw_rect(Rect2(cl + Vector2(-16, 0), Vector2(32, 2)), Color8(222, 176, 82))
		for i in 5:
			var p: Vector2 = cl + Vector2(-16 + i * 8, 2)
			draw_rect(Rect2(p, Vector2(1, 6 + (i % 2) * 3)), Color8(222, 176, 82))
			var tw: float = 0.6 + 0.4 * sin(_t * 3.0 + i)
			draw_rect(Rect2(p + Vector2(-1, 7 + (i % 2) * 3), Vector2(3, 3)), Color(1.0, 0.95, 0.8, tw))
