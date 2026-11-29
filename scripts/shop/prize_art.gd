class_name PrizeArt
extends RefCounted
## 인형 그림(화면만): PrizeData의 shape·ears·face·acc·main·sub로 24×24 픽셀 그림을 짓고 캐시한다.
## 다 그린 뒤 위·왼쪽 가장자리는 밝게, 아래·오른쪽은 어둡게, 바깥은 검은 테두리 1픽셀.
## 등급 2(파랑) 이상은 종류마다 모양이 다르다(테스트가 본다).

const SIZE: int = 24
const K := Color8(22, 18, 28)          ## 테두리·눈
const GOLD := Color8(244, 196, 64)
const PINK := Color8(244, 140, 160)
const BEAK := Color8(240, 160, 48)
const BACK: Array[StringName] = [&"cape", &"tails", &"wings"]

static var _cache: Dictionary = {}

var img: Image
var p: PrizeData


## 그 경품의 그림(캐시).
static func tex(prize: PrizeData) -> Texture2D:
	if prize == null:
		return null
	if not _cache.has(prize.id):
		var a := PrizeArt.new()
		a.p = prize
		_cache[prize.id] = ImageTexture.create_from_image(a._build())
	return _cache[prize.id]


## 창에 넣을 그림 칸(정수배라 픽셀이 안 뭉개진다).
static func icon(prize: PrizeData, px: int = 48) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(prize)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## 2D에 그린다(center = 그림 가운데, s = 정수 배).
static func draw(ci: CanvasItem, prize: PrizeData, center: Vector2, s: int = 1, modulate: Color = Color.WHITE) -> void:
	var t: Texture2D = tex(prize)
	if t == null:
		return
	var half := Vector2(SIZE, SIZE) * 0.5 * s
	ci.draw_texture_rect(t, Rect2((center - half).round(), half * 2.0), false, modulate)


# ---------------------------------------------------------------- 짓기

func _build() -> Image:
	img = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	if BACK.has(p.acc):
		_acc_back()
	_ears_back()
	_shape()
	_ears_front()
	_face()
	_acc()
	_rim()
	_outline()
	return img


func _px(x: int, y: int, c: Color) -> void:
	x += 1
	y += 1
	if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
		img.set_pixel(x, y, c)


func _has(x: int, y: int) -> bool:
	x += 1
	y += 1
	return x >= 0 and y >= 0 and x < SIZE and y < SIZE and img.get_pixel(x, y).a > 0.0


func _box(x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in h:
		for xx in w:
			_px(x + xx, y + yy, c)


func _ell(cx: float, cy: float, rx: float, ry: float, c: Color, ymax: int = 99) -> void:
	for y in range(floori(cy - ry) - 1, ceili(cy + ry) + 1):
		if y > ymax:
			continue
		for x in range(floori(cx - rx) - 1, ceili(cx + rx) + 1):
			var dx: float = (x + 0.5 - cx) / rx
			var dy: float = (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				_px(x, y, c)


## 칠해진 곳에만 칠한다(무늬).
func _paint(x: int, y: int, c: Color) -> void:
	if _has(x, y):
		_px(x, y, c)


func _m() -> Color:
	return p.main


func _d() -> Color:
	return p.main.darkened(0.35)


## 눈 자리(모양마다).
func _eyes() -> Array:
	if p.ears == &"frog":
		return [Vector2i(7, 4), Vector2i(14, 4)]
	match p.shape:
		&"robot":
			return [Vector2i(8, 7), Vector2i(13, 7)]
		&"fish":
			return [Vector2i(5, 10), Vector2i(9, 10)]
		&"slime":
			return [Vector2i(8, 13), Vector2i(13, 13)]
		&"ghost", &"octo":
			return [Vector2i(8, 9), Vector2i(13, 9)]
	return [Vector2i(8, 9), Vector2i(13, 9)]


func _shape() -> void:
	var m: Color = _m()
	match p.shape:
		&"robot":
			_box(5, 3, 12, 9, m)
			_box(7, 12, 8, 6, m.darkened(0.15))
			_box(9, 14, 4, 2, p.sub)
			_box(7, 18, 3, 2, _d())
			_box(12, 18, 3, 2, _d())
			_box(3, 13, 2, 4, _d())
			_box(17, 13, 2, 4, _d())
		&"ghost":
			_ell(11, 9, 6.5, 6, m)
			_box(5, 9, 12, 8, m)
			for x in range(5, 17):
				if x % 3 != 1:
					_px(x, 17, m)
		&"fish":
			_ell(10, 11, 8, 5.5, m)
			_ell(10, 13.5, 5, 2.5, p.sub)
			for x in range(17, 21):
				for y in range(11 - (x - 16), 12 + (x - 16)):
					_px(x, y, m.darkened(0.1))
			_box(9, 5, 3, 1, m.darkened(0.1))
		&"slime":
			_ell(11, 14, 8, 6.5, m, 18)
			_box(4, 17, 2, 3, m)
			_ell(8, 11, 1.5, 1.2, Color(1, 1, 1, 0.9))
		&"bird":
			_ell(4.5, 12, 1.8, 3.5, _d())
			_ell(17.5, 12, 1.8, 3.5, _d())
			_ell(11, 11, 6.5, 7, m)
			_ell(11, 13.5, 4, 4, p.sub)
			_box(10, 11, 2, 2, BEAK)
			_box(8, 18, 2, 2, BEAK)
			_box(12, 18, 2, 2, BEAK)
		&"octo":
			for i in 5:
				_box(5 + i * 3, 13, 2, 5 + (i % 2), m.darkened(0.08))
			_ell(11, 8.5, 6.5, 6, m)
		&"dragon":
			for i in 4:
				_px(17 + i, 16 - i, m)
				_px(17 + i, 17 - i, m)
			_ell(11, 15.5, 5.5, 4, m)
			_ell(11, 16, 3, 2.5, p.sub)
			_ell(11, 9.5, 6.5, 5.5, m)
			_box(7, 18, 3, 2, _d())
			_box(12, 18, 3, 2, _d())
			_px(11, 3, p.sub)
		&"capsule":
			for y in range(3, 20):
				for x in range(3, 20):
					var dx: float = (x + 0.5 - 11.5) / 7.5
					var dy: float = (y + 0.5 - 11.5) / 8.0
					if dx * dx + dy * dy <= 1.0:
						_px(x, y, m if y < 11 else p.sub)
			_box(4, 10, 15, 2, m.darkened(0.3))
			_box(7, 5, 2, 2, Color(1, 1, 1, 0.85))
		_:   # blob(인형 몸): 큰 머리, 작은 몸
			_ell(11, 15.5, 5.5, 4, m)
			_ell(11, 16, 3, 2.5, m.lightened(0.25))
			_ell(11, 9.5, 6.5, 5.5, m)
			_box(7, 18, 3, 2, _d())
			_box(12, 18, 3, 2, _d())


func _ears_back() -> void:
	var m: Color = _m()
	match p.ears:
		&"round":
			_ell(6, 4.5, 2.3, 2.3, m)
			_ell(16, 4.5, 2.3, 2.3, m)
		&"cat", &"fox":
			var h: int = 5 if p.ears == &"fox" else 4
			for r in h:
				_box(5, 1 + (5 - h) + r, r + 1, 1, m)
				_box(17 - r, 1 + (5 - h) + r, r + 1, 1, m)
		&"bunny":
			_box(7, -1, 3, 7, m)
			_box(13, -1, 3, 7, m)
		&"frog":
			_ell(7.5, 4.5, 2.8, 2.6, m)
			_ell(14.5, 4.5, 2.8, 2.6, m)
		&"antenna":
			_box(11, 0, 1, 4, _d())


func _ears_front() -> void:
	match p.ears:
		&"round":
			_px(6, 4, p.sub)
			_px(16, 4, p.sub)
		&"cat":
			_px(6, 4, PINK)
			_px(15, 4, PINK)
		&"fox":
			_px(5, 1, Color.WHITE)
			_px(17, 1, Color.WHITE)
			_px(6, 4, p.sub)
			_px(15, 4, p.sub)
		&"bunny":
			_box(8, 0, 1, 5, PINK)
			_box(14, 0, 1, 5, PINK)
		&"horn":
			_box(7, 2, 1, 3, p.sub.darkened(0.1))
			_px(6, 1, p.sub.darkened(0.1))
			_box(14, 2, 1, 3, p.sub.darkened(0.1))
			_px(15, 1, p.sub.darkened(0.1))
		&"floppy":
			_ell(5, 10, 1.9, 3.6, _d())
			_ell(17, 10, 1.9, 3.6, _d())
		&"frog":
			for e in _eyes():
				_box(e.x - 1, e.y - 1, 3, 3, Color.WHITE)
		&"unicorn":
			_px(11, -1, GOLD)
			_px(11, 0, GOLD)
			_box(10, 1, 2, 1, GOLD)
			_box(10, 2, 3, 2, GOLD.lightened(0.3))
		&"antenna":
			_box(10, -1, 3, 2, p.sub)


func _face() -> void:
	var e: Array = _eyes()
	var a: Vector2i = e[0]
	var b: Vector2i = e[1]
	match p.face:
		&"none":
			return
		&"sleepy":
			_box(a.x - 1, a.y + 1, 2, 1, K)
			_box(b.x, b.y + 1, 2, 1, K)
		&"smile":
			for v in [a, b]:
				_px(v.x, v.y, K)
				_px(v.x, v.y + 1, K)
			_box(10, a.y + 3, 2, 1, K)
			_px(a.x - 1, a.y + 2, PINK)
			_px(b.x + 1, b.y + 2, PINK)
		&"mask":
			_box(5, a.y - 1, 13, 3, Color8(56, 48, 52))
			_px(a.x, a.y, Color.WHITE)
			_px(b.x, b.y, Color.WHITE)
		&"star":
			for v in [a, b]:
				_px(v.x, v.y, Color.WHITE)
				_px(v.x - 1, v.y, GOLD)
				_px(v.x + 1, v.y, GOLD)
				_px(v.x, v.y - 1, GOLD)
				_px(v.x, v.y + 1, GOLD)
		&"x":
			for v in [a, b]:
				_px(v.x, v.y, K)
				_px(v.x - 1, v.y - 1, K)
				_px(v.x + 1, v.y + 1, K)
				_px(v.x + 1, v.y - 1, K)
				_px(v.x - 1, v.y + 1, K)
		&"angry":
			for v in [a, b]:
				_px(v.x, v.y, K)
				_px(v.x, v.y + 1, K)
			_px(a.x - 1, a.y - 2, K)
			_px(a.x, a.y - 1, K)
			_px(b.x + 1, b.y - 2, K)
			_px(b.x, b.y - 1, K)
		_:   # dot
			for v in [a, b]:
				_px(v.x, v.y, K)
				_px(v.x, v.y + 1, K)


func _acc_back() -> void:
	match p.acc:
		&"cape":
			_ell(11, 14.5, 8.5, 5, p.sub)
		&"tails":
			_ell(17.5, 14, 3, 2, _m())
			_ell(18.5, 10.5, 2, 3, _m())
			_ell(16.5, 17, 3, 2, _m())
			_px(20, 14, p.sub)
			_px(19, 8, p.sub)
			_px(19, 17, p.sub)
		&"wings":
			_ell(3.5, 10, 2.5, 4.5, p.sub)
			_ell(18.5, 10, 2.5, 4.5, p.sub)


func _acc() -> void:
	var s: Color = p.sub
	match p.acc:
		&"scarf":
			_box(6, 13, 11, 2, s)
			_box(14, 15, 2, 2, s)
		&"crown":
			_box(7, 2, 9, 2, GOLD)
			_px(7, 1, GOLD)
			_px(11, 0, GOLD)
			_px(11, 1, GOLD)
			_px(15, 1, GOLD)
			_px(11, 2, Color8(220, 60, 70))
		&"umbrella":
			_ell(17, 2.5, 5, 2.8, s, 2)
			_box(17, 3, 1, 7, Color8(110, 80, 50))
		&"star":
			var c := Vector2i(18, 4)
			_px(c.x, c.y, Color.WHITE)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				_px(c.x + d.x, c.y + d.y, GOLD)
				_px(c.x + d.x * 2, c.y + d.y * 2, GOLD.darkened(0.1))
		&"halo":
			_box(8, -1, 7, 1, GOLD)
			_box(8, 1, 7, 1, GOLD)
			_px(7, 0, GOLD)
			_px(15, 0, GOLD)
		&"glasses":
			var fr: Color = s.darkened(0.5) if s.v > 0.8 else s   # 테
			for v in _eyes():
				_box(v.x - 1, v.y - 1, 3, 3, fr)
				_px(v.x, v.y, Color(0.8, 0.95, 1.0))
			_box(10, _eyes()[0].y, 2, 1, fr)
		&"bag":
			_box(14, 14, 4, 3, s)
			_box(14, 14, 4, 1, s.darkened(0.25))
			_px(13, 13, s.darkened(0.25))
		&"shell":
			_ell(11, 3, 4.2, 3, s)
			_px(11, 2, s.darkened(0.35))
			_px(12, 3, s.darkened(0.35))
			_px(10, 3, s.darkened(0.35))
		&"lamp":
			_box(11, 1, 1, 3, _d())
			_box(12, 0, 1, 1, _d())
			_ell(14, 0.5, 1.6, 1.6, s)
		&"plate":
			_ell(11, 4, 4.2, 1.6, s)
			_box(9, 4, 5, 1, s.darkened(0.2))
		&"coin":
			_ell(11, 16, 3.2, 3.2, GOLD)
			_box(11, 14, 1, 4, GOLD.darkened(0.3))
		&"spots":
			for v in [Vector2i(8, 12), Vector2i(14, 7), Vector2i(13, 16), Vector2i(7, 6), Vector2i(15, 12), Vector2i(10, 5), Vector2i(4, 9)]:
				_paint(v.x, v.y, s)
		&"berry":
			_ell(11, 3, 2.6, 2.4, s)
			_px(10, 3, Color(1, 1, 1, 0.8))
			_px(11, 0, Color8(80, 170, 80))
			_px(10, 0, Color8(80, 170, 80))
			_px(12, 0, Color8(80, 170, 80))
		&"cup":
			_box(8, 14, 7, 6, s)
			_box(8, 16, 7, 1, Color8(220, 60, 50))
			_box(9, 13, 5, 1, Color8(240, 210, 120))
		&"egg":
			_box(5, 17, 13, 3, s)
			for x in range(5, 18):
				if x % 2 == 1:
					_px(x, 16, s)
		&"moon":
			for y in range(-1, 8):
				for x in range(13, 22):
					var a: float = pow((x + 0.5 - 18.0) / 3.2, 2) + pow((y + 0.5 - 3.0) / 3.2, 2)
					var b: float = pow((x + 0.5 - 19.5) / 2.8, 2) + pow((y + 0.5 - 2.0) / 2.8, 2)
					if a <= 1.0 and b > 1.0:
						_px(x, y, s)
		&"stripes":
			var rainbow: bool = p.ears == &"unicorn"
			var cols: Array = [Color8(240, 90, 90), Color8(244, 180, 70), Color8(240, 230, 90), Color8(110, 200, 120), Color8(100, 160, 240), Color8(170, 110, 220)]
			for y in range(12, 20):
				if rainbow or y % 3 == 0:
					for x in range(2, 21):
						if _has(x, y) and img.get_pixel(x + 1, y + 1) != K:
							_px(x, y, cols[(y - 12) % 6] if rainbow else s)
		&"armor":
			_box(7, 13, 9, 4, s)
			_box(7, 13, 9, 1, s.lightened(0.4))
			_px(11, 15, GOLD)
		&"compass":
			_ell(11, 16, 3.3, 3.3, s)
			_ell(11, 16, 2.2, 2.2, Color8(250, 246, 230))
			_box(11, 14, 1, 2, Color8(220, 60, 60))
			_px(11, 16, K)
		&"patch":
			_box(13, 14, 3, 3, s)
			_px(13, 14, _d())
			_px(15, 16, _d())
		&"battery":
			_box(15, 12, 3, 5, s)
			_px(16, 11, _d())
			_box(15, 14, 3, 1, Color8(40, 40, 40))
		&"cloud":
			_ell(6, 19, 3.5, 2, s)
			_ell(11, 19.5, 4.5, 2, s)
			_ell(16, 19, 3.5, 2, s)
		&"hoard":
			_ell(11, 19.5, 8.5, 2.2, GOLD)
			for v in [Vector2i(6, 19), Vector2i(11, 18), Vector2i(15, 19), Vector2i(9, 20)]:
				_px(v.x, v.y, GOLD.lightened(0.5))


## 위·왼쪽 가장자리는 밝게, 아래·오른쪽은 어둡게(빛이 왼쪽 위에서 온다).
func _rim() -> void:
	var src: Image = img.duplicate()
	for y in SIZE:
		for x in SIZE:
			var c: Color = src.get_pixel(x, y)
			if c.a <= 0.0 or c == K or c == Color.WHITE:
				continue
			var open_br: bool = _empty(src, x + 1, y) or _empty(src, x, y + 1)
			var open_tl: bool = _empty(src, x - 1, y) or _empty(src, x, y - 1)
			if open_br:
				img.set_pixel(x, y, c.darkened(0.22))
			elif open_tl:
				img.set_pixel(x, y, c.lightened(0.22))


func _outline() -> void:
	var src: Image = img.duplicate()
	for y in SIZE:
		for x in SIZE:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not _empty(src, x + d.x, y + d.y):
					img.set_pixel(x, y, K)
					break


static func _empty(im: Image, x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= SIZE or y >= SIZE or im.get_pixel(x, y).a <= 0.0
