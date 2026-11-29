class_name RecipeData
extends Resource
## 인형 레시피: 재료(같은 id를 여러 번 쓰면 그만큼)와 돈으로 레시피 인형(PrizeData.recipe_only)을 만든다.

@export var result: StringName = &""
@export var needs: PackedStringArray = []
@export var cost: int = 0
@export var order: int = 0
