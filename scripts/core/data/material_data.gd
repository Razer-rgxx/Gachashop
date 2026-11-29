class_name MaterialData
extends Resource
## 던전 재료 하나(용사 알바가 가져온다). 레시피로 새 인형을 만든다.

@export var id: StringName = &""
@export var display_name: String = ""
@export_range(1, 4) var rarity: int = 1
## 모양(화면만, MaterialArt): goo·wing·bone·ore·crystal·core·feather·scale
@export var shape: StringName = &"goo"
@export var main: Color = Color(0.5, 0.8, 0.5)
@export var sub: Color = Color(0.9, 1.0, 0.9)
