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
## 레시피로만 만든다(상점·경매에 안 나온다).
@export var recipe_only: bool = false

## 인형 모양(화면만, `PrizeArt`가 20×20 픽셀로 짓는다). 등급 2(파랑) 이상은 종류마다 모양이 모두 다르다.
## shape: blob·robot·ghost·fish·slime·bird·octo·dragon·capsule
## ears: none·round·cat·bunny·horn·floppy·frog·fox·unicorn·antenna
## face: dot·sleepy·smile·mask·star·x·angry
## acc: none·scarf·crown·umbrella·star·halo·glasses·cape·bag·shell·lamp·plate·coin·tails·wings·spots·berry·cup·egg·moon·stripes·armor·compass·patch
@export var shape: StringName = &"blob"
@export var ears: StringName = &"none"
@export var face: StringName = &"dot"
@export var acc: StringName = &"none"
@export var main: Color = Color(0.9, 0.9, 0.9)
@export var sub: Color = Color(0.6, 0.6, 0.6)
