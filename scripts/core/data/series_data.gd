class_name SeriesData
extends Resource
## 도감 시리즈 하나: 다 모으면(한 번이라도 가져 보면) 영구 보너스.
## bonus: hope(손님 기대 +value), jackpot_rep(대박 평판 ×(1+value)), arrive(손님 ×(1+value)), budget(지갑 ×(1+value))

@export var id: StringName = &""
@export var display_name: String = ""
@export var bonus: StringName = &""
@export var value: float = 0.0
@export var bonus_text: String = ""
@export var order: int = 0
