class_name MaterialArt
extends PrizeArt
## 던전 재료 그림(화면만): MaterialData의 shape·main·sub로 24×24 픽셀(테두리·가장자리 빛은 PrizeArt와 같다).

static var _mcache: Dictionary = {}

var md: MaterialData


static func mtex(m: MaterialData) -> Texture2D:
	if m == null:
		return null
	if not _mcache.has(m.id):
		var a := MaterialArt.new()
		a.md = m
		_mcache[m.id] = ImageTexture.create_from_image(a._build_mat())
	return _mcache[m.id]


static func micon(m: MaterialData, px: int = 24) -> TextureRect:
	var t := TextureRect.new()
	t.texture = mtex(m)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _build_mat() -> Image:
	img = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var m: Color = md.main
	var s: Color = md.sub
	match md.shape:
		&"goo":   # 말랑한 젤리 덩어리
			_ell(11, 13, 7.5, 5.5, m, 17)
			_box(5, 16, 13, 2, m)
			_ell(8, 11, 2, 1.4, s)
			_px(14, 12, s)
		&"wing":   # 뾰족한 박쥐 날개
			for y in range(5, 17):
				var w: int = 17 - y
				_box(4 + (y - 5) / 2, y, maxi(1, w), 1, m)
			for x in [6, 10, 14]:
				_box(x, 15, 2, 3, m)
			_box(5, 5, 1, 9, s)
		&"bone":   # 뼈
			_box(6, 10, 10, 3, m)
			_ell(5, 9.5, 2.2, 2.2, m)
			_ell(5, 13, 2.2, 2.2, m)
			_ell(17, 9.5, 2.2, 2.2, m)
			_ell(17, 13, 2.2, 2.2, m)
			_box(7, 11, 8, 1, s)
		&"ore":   # 돌 속에 박힌 광석
			_ell(11, 12, 7.5, 6, m.darkened(0.25))
			_box(8, 9, 3, 3, s)
			_box(13, 13, 3, 2, s)
			_px(9, 15, s)
		&"crystal":   # 위로 솟은 결정
			for i in 3:
				var cx: int = 7 + i * 4
				var h: int = [9, 13, 8][i]
				_box(cx, 18 - h, 3, h, m if i != 1 else s)
				_px(cx + 1, 17 - h, m if i != 1 else s)
			_box(5, 17, 13, 2, m.darkened(0.3))
		&"core":   # 빛나는 핵(둥근 돌과 가운데 불빛)
			_ell(11, 11, 7, 7, m.darkened(0.2))
			_ell(11, 11, 4, 4, m)
			_ell(11, 11, 2, 2, s)
			_box(4, 10, 2, 2, m.darkened(0.4))
			_box(17, 10, 2, 2, m.darkened(0.4))
		&"feather":   # 깃털
			for y in range(3, 19):
				var w: float = sin(float(y - 3) / 16.0 * PI) * 4.0
				_box(roundi(11 - w + (y - 11) * 0.2), y, roundi(w * 2.0) + 1, 1, m if y < 12 else s)
			_box(11, 3, 1, 18, m.darkened(0.4))
		&"scale":   # 비늘(방패 모양)
			for y in range(4, 19):
				var w: int = 7 if y < 12 else 7 - (y - 12)
				_box(11 - w, y, w * 2 + 1, 1, m)
			_box(8, 7, 2, 6, s)
			_box(11, 5, 1, 12, m.darkened(0.2))
	_rim()
	_outline()
	return img
