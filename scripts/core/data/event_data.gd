class_name EventData
extends Resource
## 그날의 사건 하나(아침에 굴린다). 배수는 1이면 그대로.

@export var id: StringName = &""
@export var display_name: String = ""
@export var desc: String = ""
@export var weight: float = 1.0
@export var arrive_mult: float = 1.0
@export var budget_mult: float = 1.0
@export var hope_bonus: float = 0.0
@export var cheap_mult: float = 1.0      ## 값이 쌀 때 손님이 늘어나는 정도의 배수
@export var rep_mult: float = 1.0        ## 그날 평판 변화 배수
@export var store_mult: float = 1.0      ## 그날 밤 상점 값 배수
@export var special: StringName = &""    ## thief(좀도둑), celebrity(유명인)
