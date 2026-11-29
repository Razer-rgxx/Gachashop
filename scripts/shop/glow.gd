class_name Glow
extends Sprite2D
## 더하는 빛 웅덩이(원형 그라데이션). 전구·기계 빛·번쩍임에 쓴다.

static var _tex: GradientTexture2D


static func make(parent: Node, at: Vector2, radius: float, color: Color) -> Glow:
	var g := Glow.new()
	if _tex == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		_tex = GradientTexture2D.new()
		_tex.gradient = gr
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
		_tex.width = 128
		_tex.height = 128
	g.texture = _tex
	g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = m
	g.position = at
	g.scale = Vector2.ONE * (radius * 2.0 / 128.0)
	g.modulate = color
	parent.add_child(g)
	return g


## 잠깐 번쩍이고 사라진다.
func flash(color: Color, peak: float, time: float) -> void:
	modulate = Color(color, peak)
	create_tween().tween_property(self, "modulate:a", 0.0, time).set_ease(Tween.EASE_OUT)
