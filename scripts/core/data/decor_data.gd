class_name DecorData
extends Resource
## 꾸미기 하나(돈으로 산다): 가게 모습이 바뀌고 작은 보너스. slot이 skin이면 기계 색(하나만 쓴다).
## kind: arrive(손님 ×(1+value)), hope(기대 +value), budget(지갑 ×(1+value)), none

@export var id: StringName = &""
@export var display_name: String = ""
@export var desc: String = ""
@export var cost: int = 0
@export var kind: StringName = &"none"
@export var value: float = 0.0
@export var slot: StringName = &""
@export var color: Color = Color.WHITE
@export var order: int = 0
