class_name GameData
extends RefCounted
## 표를 읽어 온다(data/shop.tres, data/prizes/*.tres).

var shop: ShopData
var prizes: Array[PrizeData] = []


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
	return g


func new_rules(seed_value: int = 1) -> ShopRules:
	return ShopRules.new(shop, prizes, seed_value)
