class_name FxSprite
extends Sprite2D
## pixelfx(MIT, https://github.com/patch-gg/pixelfx)에서 뽑은 스프라이트 시트 하나를 튼다. 시트 옆의 .json(frames, meta.pixelfx: fps·loop·pivot)을 읽는다.
## 한 번만 도는 것은 끝나면 스스로 사라진다. 반복하는 것은 stop_soon(초)으로 서서히 꺼진다.
##
## 쓰는 법:  FxSprite.play(parent, "firework-burst", Vector2(180, 150))

const DIR: String = "res://assets/fx/"

static var _cache: Dictionary = {}   # 이름 → {tex, rects, fps, loop, pivot}

var _info: Dictionary
var _t: float = 0.0
var _fade: float = -1.0


static func info(name: String) -> Dictionary:
	if _cache.has(name):
		return _cache[name]
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + name + ".json"))
	var rects: Array[Rect2] = []
	for f in d.frames:
		var r: Dictionary = f.frame
		rects.append(Rect2(r.x, r.y, r.w, r.h))
	var px: Dictionary = d.meta.pixelfx
	var out: Dictionary = {"tex": load(DIR + name + ".png"), "rects": rects, "fps": float(px.fps), "loop": bool(px.loop), "pivot": Vector2(px.pivot[0], px.pivot[1])}
	_cache[name] = out
	return out


static func play(parent: Node, name: String, at: Vector2, flip: bool = false) -> FxSprite:
	var s := FxSprite.new()
	s._info = info(name)
	s.texture = s._info.tex
	s.region_enabled = true
	s.centered = false
	s.offset = -(s._info.pivot as Vector2)
	s.region_rect = (s._info.rects as Array)[0]
	s.position = at.round()
	s.flip_h = flip
	parent.add_child(s)
	return s


## 반복하는 효과를 secs 동안 서서히 끈다.
func stop_soon(secs: float) -> void:
	_fade = secs
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, secs)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	var rects: Array = _info.rects
	var i: int = int(_t * float(_info.fps))
	if i >= rects.size():
		if _info.loop:
			i = i % rects.size()
		else:
			queue_free()
			return
	region_rect = rects[i]
