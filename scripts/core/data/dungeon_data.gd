class_name DungeonData
extends Resource
## 던전 하나: 알바의 힘이 need 이상이면 늘 돌아오고, 모자라면 힘/need 확률로만 성공한다.

@export var id: StringName = &""
@export var display_name: String = ""
@export var desc: String = ""
## 갱도(광부만 간다, 아니면 던전: 용사만 간다).
@export var mine: bool = false
@export var need: int = 1
@export var money_min: int = 5
@export var money_max: int = 10
## 나오는 재료와 무게(같은 길이).
@export var mats: PackedStringArray = []
@export var weights: PackedInt32Array = []
@export var order: int = 0
