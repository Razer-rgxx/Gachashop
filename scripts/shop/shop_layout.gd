class_name ShopLayout
extends RefCounted
## 가게 화면 자리(픽셀, 360 × 640 화면). 위 0~56은 HUD, 아래 572~640은 단추.

const SCREEN: Vector2 = Vector2(360, 640)
const WALL_TOP: float = 56.0
const FLOOR_TOP: float = 176.0
const FLOOR_BOTTOM: float = 566.0
const DOOR: Vector2 = Vector2(180, 590)        ## 문 밖(여기서 나타나고 사라진다)
const MACHINE: Vector2 = Vector2(180, 232)     ## 기계 받침 아래 가운데
const COUNTER: Rect2 = Rect2(296, 270, 44, 120)
const SIGN: Rect2 = Rect2(30, 92, 70, 52)
const LAMP: Vector2 = Vector2(180, 70)
## 기계 앞 줄 자리(앞에서부터, 발 위치).
const QUEUE: Array[Vector2] = [Vector2(180, 288), Vector2(146, 318), Vector2(214, 330), Vector2(160, 362), Vector2(202, 388), Vector2(176, 420)]
