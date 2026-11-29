class_name PersonArt
extends RefCounted
## 사람 그림(화면만, 2026-11-29 사용자 그림 참고): 하얀 몸에 검은 테두리, 바깥은 은은한 빛,
## 아래·오른쪽은 회색 그늘, 발밑 그림자. 위치 o = 발 가운데. 머리 가운데는 o + (0, -28).
## pose: step(0/1, 걷는 발), arms(&"down"·&"up"·&"hold"), sag(처짐 px), body(몸 색), head(머리 색), glow(빛 세기 0~1)

const K := Color8(18, 14, 22)
const WHITE := Color8(250, 248, 244)
const SHADE := Color8(196, 196, 206)
const HEAD_Y: float = -28.0


static func draw(ci: CanvasItem, o: Vector2, pose: Dictionary, lift: float = 0.0) -> void:
	var body: Color = pose.get("body", WHITE)
	var head: Color = pose.get("head", body)
	var glow: float = pose.get("glow", 1.0)
	# 발밑 그림자(땅에 남는다)
	var so := Vector2(o.x, o.y + lift)
	ci.draw_rect(Rect2(so + Vector2(-9, -2), Vector2(18, 3)), Color(0, 0, 0, 0.22 if lift < 3.0 else 0.12))
	ci.draw_rect(Rect2(so + Vector2(-7, -3), Vector2(14, 5)), Color(0, 0, 0, 0.16 if lift < 3.0 else 0.08))
	# 바깥 빛 → 테두리 → 그늘 → 몸(안으로 줄여 왼쪽 위로 비켜 그려서 아래·오른쪽에 그늘이 남는다)
	_sil(ci, o, 3.0, Color(1, 1, 1, 0.07 * glow), pose)
	_sil(ci, o, 2.0, Color(1, 1, 1, 0.16 * glow), pose)
	_sil(ci, o, 1.0, K, pose)
	_sil(ci, o, 0.0, body.darkened(0.2) if body != WHITE else SHADE, pose, head.darkened(0.2) if head != WHITE else SHADE)
	_sil(ci, o + Vector2(-1, -1), -1.0, body, pose, head)


## 몸 윤곽 하나(g만큼 키우거나 줄인다).
static func _sil(ci: CanvasItem, o: Vector2, g: float, col: Color, pose: Dictionary, head_col: Color = Color(0, 0, 0, 0)) -> void:
	var step: int = pose.get("step", 0)
	var sag: float = pose.get("sag", 0.0)
	var arms: StringName = pose.get("arms", &"down")
	var hc: Color = col if head_col.a == 0.0 else head_col
	# 다리
	ci.draw_rect(Rect2(o + Vector2(-5 - g, -9 - step - g), Vector2(4 + g * 2, 9 + step + g * 2)), col)
	ci.draw_rect(Rect2(o + Vector2(1 - g, -9 - (1 - step) - g), Vector2(4 + g * 2, 9 + (1 - step) + g * 2)), col)
	# 팔(몸통보다 먼저: 몸통이 어깨를 덮는다)
	match arms:
		&"up":
			ci.draw_rect(Rect2(o + Vector2(-10 - g, -31 + sag - g), Vector2(3 + g * 2, 12 + g * 2)), col)
			ci.draw_rect(Rect2(o + Vector2(7 - g, -31 + sag - g), Vector2(3 + g * 2, 12 + g * 2)), col)
		&"hold":
			ci.draw_rect(Rect2(o + Vector2(-9 - g, -20 + sag - g), Vector2(3 + g * 2, 9 + g * 2)), col)
			ci.draw_rect(Rect2(o + Vector2(6 - g, -36 + sag - g), Vector2(3 + g * 2, 16 + g * 2)), col)
		_:
			ci.draw_rect(Rect2(o + Vector2(-9 - g, -20 + sag - g), Vector2(3 + g * 2, 10 + g * 2)), col)
			ci.draw_rect(Rect2(o + Vector2(6 - g, -20 + sag - g), Vector2(3 + g * 2, 10 + g * 2)), col)
	# 몸통(둥근 어깨)
	ci.draw_rect(Rect2(o + Vector2(-7 - g, -18 + sag - g), Vector2(14 + g * 2, 11 + g * 2)), col)
	ci.draw_rect(Rect2(o + Vector2(-5 - g, -21 + sag - g), Vector2(10 + g * 2, 3)), col)
	ci.draw_circle(o + Vector2(-4, -18 + sag), 3.0 + g, col)
	ci.draw_circle(o + Vector2(3, -18 + sag), 3.0 + g, col)
	# 머리
	ci.draw_circle(o + Vector2(0, HEAD_Y + sag), 7.0 + g, hc)


## 얼굴: -1 화남, 0 실망, 1 보통, 2 기쁨. 바라보는 쪽(+x)으로 조금 비켜 있다.
static func face(ci: CanvasItem, o: Vector2, f: int, sag: float = 0.0, eye: Color = K) -> void:
	var c: Vector2 = o + Vector2(1, HEAD_Y + sag)
	var l := Vector2(-3, 0)
	var r := Vector2(2, 0)
	match f:
		-1:   # 찌푸린 눈썹
			for e in [l, r]:
				ci.draw_rect(Rect2(c + e + Vector2(0, -1), Vector2(1, 2)), eye)
			ci.draw_rect(Rect2(c + Vector2(-5, -4), Vector2(2, 1)), eye)
			ci.draw_rect(Rect2(c + Vector2(-3, -3), Vector2(1, 1)), eye)
			ci.draw_rect(Rect2(c + Vector2(3, -4), Vector2(2, 1)), eye)
			ci.draw_rect(Rect2(c + Vector2(2, -3), Vector2(1, 1)), eye)
			ci.draw_rect(Rect2(c + Vector2(-1, 3), Vector2(3, 1)), eye)
		0:    # 처진 눈, 내려간 입
			ci.draw_rect(Rect2(c + l + Vector2(-1, 0), Vector2(2, 1)), eye)
			ci.draw_rect(Rect2(c + r, Vector2(2, 1)), eye)
			ci.draw_rect(Rect2(c + Vector2(-1, 3), Vector2(3, 1)), eye)
			ci.draw_rect(Rect2(c + Vector2(-2, 4), Vector2(1, 1)), eye)
			ci.draw_rect(Rect2(c + Vector2(2, 4), Vector2(1, 1)), eye)
		2:    # 웃는 눈 ^^ 과 볼
			for e in [l, r]:
				ci.draw_rect(Rect2(c + e + Vector2(-1, 0), Vector2(1, 1)), eye)
				ci.draw_rect(Rect2(c + e + Vector2(0, -1), Vector2(1, 1)), eye)
				ci.draw_rect(Rect2(c + e + Vector2(1, 0), Vector2(1, 1)), eye)
			ci.draw_rect(Rect2(c + Vector2(-5, 2), Vector2(2, 1)), Color8(250, 160, 170))
			ci.draw_rect(Rect2(c + Vector2(4, 2), Vector2(2, 1)), Color8(250, 160, 170))
			ci.draw_rect(Rect2(c + Vector2(-1, 3), Vector2(3, 1)), eye)
		_:    # 보통: 세로로 긴 점 눈
			for e in [l, r]:
				ci.draw_rect(Rect2(c + e + Vector2(0, -1), Vector2(1, 2)), eye)


## 단골 장식(머리·몸). 이야기 단골은 표(StoryData.look), 아니면 이름으로 정한다.
const LOOKS: Array[StringName] = [&"beret", &"ribbon", &"tie", &"captain", &"headband", &"glasses", &"cap", &"clover"]


static func look_of(name: String) -> Array:
	var h: int = absi(name.hash())
	return [LOOKS[h % LOOKS.size()], Color.from_hsv(float(h % 997) / 997.0, 0.55, 0.85)]


static func deco(ci: CanvasItem, o: Vector2, look: StringName, col: Color, sag: float = 0.0) -> void:
	var h: Vector2 = o + Vector2(0, HEAD_Y + sag)
	match look:
		&"beret":   # 비스듬한 베레모
			ci.draw_rect(Rect2(h + Vector2(-8, -8), Vector2(14, 3)), K)
			ci.draw_rect(Rect2(h + Vector2(-7, -7), Vector2(12, 2)), col)
			ci.draw_rect(Rect2(h + Vector2(-5, -10), Vector2(9, 3)), K)
			ci.draw_rect(Rect2(h + Vector2(-4, -9), Vector2(7, 2)), col)
			ci.draw_rect(Rect2(h + Vector2(0, -12), Vector2(1, 2)), K)
		&"ribbon":   # 머리 위 리본
			ci.draw_rect(Rect2(h + Vector2(-1, -10), Vector2(11, 6)), K)
			ci.draw_rect(Rect2(h + Vector2(0, -9), Vector2(4, 4)), col)
			ci.draw_rect(Rect2(h + Vector2(6, -9), Vector2(3, 4)), col)
			ci.draw_rect(Rect2(h + Vector2(4, -8), Vector2(2, 2)), col.lightened(0.3))
		&"tie":   # 넥타이
			ci.draw_rect(Rect2(o + Vector2(-1, -21 + sag), Vector2(4, 11)), K)
			ci.draw_rect(Rect2(o + Vector2(0, -20 + sag), Vector2(2, 9)), col)
		&"captain":   # 선장 모자(챙과 금빛 닻 자리)
			ci.draw_rect(Rect2(h + Vector2(-8, -8), Vector2(17, 4)), K)
			ci.draw_rect(Rect2(h + Vector2(-6, -13), Vector2(13, 6)), K)
			ci.draw_rect(Rect2(h + Vector2(-5, -12), Vector2(11, 4)), WHITE)
			ci.draw_rect(Rect2(h + Vector2(-7, -7), Vector2(15, 2)), col)
			ci.draw_rect(Rect2(h + Vector2(0, -11), Vector2(2, 2)), Color8(240, 196, 64))
		&"headband":   # 머리띠 수건
			ci.draw_rect(Rect2(h + Vector2(-8, -6), Vector2(16, 4)), K)
			ci.draw_rect(Rect2(h + Vector2(-7, -5), Vector2(14, 2)), col)
			ci.draw_rect(Rect2(h + Vector2(-10, -5), Vector2(3, 3)), col)
		&"glasses":   # 동그란 안경
			ci.draw_rect(Rect2(h + Vector2(-4, -2), Vector2(4, 4)), K)
			ci.draw_rect(Rect2(h + Vector2(2, -2), Vector2(4, 4)), K)
			ci.draw_rect(Rect2(h + Vector2(-3, -1), Vector2(2, 2)), Color(0.75, 0.9, 1.0))
			ci.draw_rect(Rect2(h + Vector2(3, -1), Vector2(2, 2)), Color(0.75, 0.9, 1.0))
			ci.draw_rect(Rect2(h + Vector2(0, -1), Vector2(2, 1)), K)
		&"cap":   # 작은 모자와 십자
			ci.draw_rect(Rect2(h + Vector2(-5, -10), Vector2(10, 5)), K)
			ci.draw_rect(Rect2(h + Vector2(-4, -9), Vector2(8, 3)), WHITE)
			ci.draw_rect(Rect2(h + Vector2(-1, -9), Vector2(2, 3)), col)
		&"clover":   # 네잎클로버 머리핀
			for d in [Vector2(-2, 0), Vector2(1, 0), Vector2(0, -2), Vector2(0, 1)]:
				ci.draw_rect(Rect2(h + Vector2(4, -8) + d - Vector2(1, 1), Vector2(3, 3)), K)
			for d in [Vector2(-2, 0), Vector2(1, 0), Vector2(0, -2), Vector2(0, 1)]:
				ci.draw_rect(Rect2(h + Vector2(4, -8) + d, Vector2(2, 2)), col)


## 생각 풍선 속 인형(단골이 들어올 때·최애를 뽑았을 때).
static func bubble(ci: CanvasItem, o: Vector2, p: PrizeData, a: float, heart: bool = false) -> void:
	if p == null or a <= 0.0:
		return
	var c: Vector2 = o + Vector2(14, -58)
	var m := Color(1, 1, 1, a)
	ci.draw_rect(Rect2(c + Vector2(-15, -15), Vector2(30, 30)), Color(K, a))
	ci.draw_rect(Rect2(c + Vector2(-14, -14), Vector2(28, 28)), Color(WHITE, a))
	ci.draw_rect(Rect2(c + Vector2(-9, 14), Vector2(4, 3)), Color(K, a))
	ci.draw_rect(Rect2(c + Vector2(-8, 14), Vector2(2, 2)), Color(WHITE, a))
	ci.draw_rect(Rect2(c + Vector2(-12, 19), Vector2(3, 3)), Color(K, a))
	PrizeArt.draw(ci, p, c, 1, m)
	if heart:
		var hp: Vector2 = c + Vector2(10, -12)
		for d in [Vector2(-2, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 2), Vector2(-3, 1), Vector2(2, 1), Vector2(-2, 2), Vector2(1, 2), Vector2(-1, 3)]:
			ci.draw_rect(Rect2(hp + d, Vector2(2, 2)), Color(0.95, 0.3, 0.4, a))


## 용사 차림(2026-11-29): 등 뒤 붉은 망토(몸보다 먼저), 투구와 등에 멘 검(몸 다음).
static func hero_back(ci: CanvasItem, o: Vector2, sag: float = 0.0) -> void:
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-8, -23 + sag), o + Vector2(8, -23 + sag), o + Vector2(14, -2 + sag), o + Vector2(-14, -2 + sag)]), K)
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-7, -22 + sag), o + Vector2(7, -22 + sag), o + Vector2(13, -3 + sag), o + Vector2(-13, -3 + sag)]), Color8(176, 40, 48))
	ci.draw_rect(Rect2(o + Vector2(-12, -6 + sag), Vector2(24, 3)), Color8(130, 28, 36))


static func hero_front(ci: CanvasItem, o: Vector2, sag: float = 0.0, sword: bool = true) -> void:
	var hy: float = HEAD_Y + sag
	if sword:
		_back_sword(ci, o, sag)
	# 투구와 깃
	ci.draw_rect(Rect2(o + Vector2(-8, hy - 9), Vector2(16, 7)), K)
	ci.draw_rect(Rect2(o + Vector2(-7, hy - 8), Vector2(14, 5)), Color8(168, 174, 186))
	ci.draw_rect(Rect2(o + Vector2(-7, hy - 8), Vector2(14, 1)), Color8(220, 224, 232))
	ci.draw_rect(Rect2(o + Vector2(-2, hy - 14), Vector2(4, 6)), K)
	ci.draw_rect(Rect2(o + Vector2(-1, hy - 13), Vector2(2, 5)), Color8(220, 60, 60))


static func _back_sword(ci: CanvasItem, o: Vector2, sag: float) -> void:
	ci.draw_line(o + Vector2(-6, -12 + sag), o + Vector2(9, -38 + sag), K, 4.0)
	ci.draw_line(o + Vector2(-5, -13 + sag), o + Vector2(8, -37 + sag), Color8(200, 206, 216), 2.0)
	ci.draw_rect(Rect2(o + Vector2(5, -36 + sag), Vector2(6, 2)), Color8(222, 176, 82))


## 광부 차림: 노란 안전모와 이마의 등, 어깨에 멘 곡괭이(tool).
static func miner_front(ci: CanvasItem, o: Vector2, sag: float = 0.0, tool: bool = true) -> void:
	var hy: float = HEAD_Y + sag
	if tool:
		pickaxe(ci, o + Vector2(2, -22 + sag), -0.9)
	ci.draw_rect(Rect2(o + Vector2(-9, hy - 9), Vector2(18, 7)), K)
	ci.draw_rect(Rect2(o + Vector2(-8, hy - 8), Vector2(16, 5)), Color8(236, 190, 50))
	ci.draw_rect(Rect2(o + Vector2(-10, hy - 4), Vector2(20, 2)), K)
	ci.draw_rect(Rect2(o + Vector2(-9, hy - 4), Vector2(18, 1)), Color8(200, 150, 30))
	ci.draw_rect(Rect2(o + Vector2(3, hy - 8), Vector2(4, 3)), Color8(255, 250, 200))   # 이마 등
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(7, hy - 8), o + Vector2(30, hy - 14), o + Vector2(30, hy + 2), o + Vector2(7, hy - 5)]), Color(1.0, 0.95, 0.7, 0.12))


## 곡괭이(손잡이 끝 at, 각도 a: 0이면 오른쪽).
static func pickaxe(ci: CanvasItem, at: Vector2, a: float) -> void:
	var dir := Vector2(cos(a), sin(a))
	var tip: Vector2 = at + dir * 18.0
	ci.draw_line(at, tip, K, 4.0)
	ci.draw_line(at, tip, Color8(150, 104, 60), 2.0)
	var side := Vector2(-dir.y, dir.x)
	ci.draw_line(tip - side * 7.0 + dir * 2.0, tip + side * 7.0 + dir * 2.0, K, 4.0)
	ci.draw_line(tip - side * 6.0 + dir * 2.0, tip + side * 6.0 + dir * 2.0, Color8(176, 182, 196), 2.0)


## 알바 한 명(용사 차림 + 펫): 원정 창의 그림과 아침에 던전으로 나가는 모습이 같이 쓴다.
static func hero(ci: CanvasItem, o: Vector2, pet: PrizeData, t: float, step: int = 0, miner: bool = false, tool: bool = true, arms: StringName = &"down") -> void:
	if not miner:
		hero_back(ci, o)
	draw(ci, o, {"step": step, "arms": arms})
	face(ci, o, 1)
	if miner:
		miner_front(ci, o, 0.0, tool)
	else:
		hero_front(ci, o, 0.0, tool)
	if pet:   # 펫: 옆에서 둥실
		PrizeArt.draw(ci, pet, o + Vector2(-20, -14 + roundf(sin(t * 4.0) * 2.0)), 1)
