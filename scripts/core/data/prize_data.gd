class_name PrizeData
extends Resource
## 경품 한 종류(표 한 줄).

@export var id: StringName = &""
@export var display_name: String = ""
@export_range(0, 5) var grade: int = 0
## 사 오는 값(상점)과 손님이 느끼는 값어치.
@export var cost: int = 1
## 가게의 보물(한 번 잃으면 다시 살 수 없다).
@export var treasure: bool = false
## 경매에서만 나온다(상점에서 안 판다).
@export var auction_only: bool = false
## 시리즈(도감 세트). 비면 없음(보물).
@export var series: StringName = &""
