class_name UpgradeData
extends Resource
## 가게 키우기 한 줄: 단계마다 값(costs)과 한 단계의 효과(value, 뜻은 id마다).

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var desc: String = ""
@export var costs: PackedInt32Array = []
@export var value: float = 0.0
@export var order: int = 0


func max_level() -> int:
	return costs.size()
