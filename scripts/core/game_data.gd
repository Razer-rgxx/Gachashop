class_name GameData
extends RefCounted
## 표를 읽어 온다(data/shop.tres, data/prizes/*.tres).

var shop: ShopData
var prizes: Array[PrizeData] = []
var upgrades: Array[UpgradeData] = []


static func load_default() -> GameData:
	var g := GameData.new()
	g.shop = load("res://data/shop.tres") as ShopData
	var dir := DirAccess.open("res://data/prizes")
	var names: Array = []
	for f in dir.get_files():
		var n: String = f.trim_suffix(".remap")
		if n.ends_with(".tres"):
			names.append(n)
	names.sort()
	for n in names:
		g.prizes.append(load("res://data/prizes/" + n) as PrizeData)
	var up: Array = []
	for f in DirAccess.open("res://data/upgrades").get_files():
		var n2: String = f.trim_suffix(".remap")
		if n2.ends_with(".tres"):
			up.append(n2)
	up.sort()
	for n2 in up:
		g.upgrades.append(load("res://data/upgrades/" + n2) as UpgradeData)
	return g


func new_rules(seed_value: int = 1) -> ShopRules:
	return ShopRules.new(shop, prizes, seed_value, upgrades)
