class_name StoryData
extends Resource
## 단골 한 명의 이야기(장마다 부탁 하나). 부탁한 경품을 밤 장터에서 건네면 보상을 받고 다음 장이 열린다. 마지막 장은 선물(gift)도 준다.

@export var regular: String = ""                 ## ShopData.regular_names의 이름
@export var lines: PackedStringArray = []        ## 장마다 부탁할 때의 말
@export var thanks: PackedStringArray = []       ## 장마다 받았을 때의 말
@export var wants: PackedStringArray = []        ## 장마다 원하는 경품 id
@export var rewards: PackedInt32Array = []       ## 장마다 주는 돈
@export var gift: StringName = &""               ## 마지막 장을 끝내면 주는 경품
