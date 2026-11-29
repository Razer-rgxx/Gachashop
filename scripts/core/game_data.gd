class_name GameData
extends RefCounted
## 표를 읽어 온다(data/shop.tres, data/prizes/*.tres).

var shop: ShopData
var prizes: Array[PrizeData] = []
var upgrades: Array[UpgradeData] = []
var series: Array = []
var events: Array = []
var stories: Array = []
var materials: Array = []
var dungeons: Array = []
var recipes: Array = []
var decor: Array = []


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
	g.series = _load_dir("res://data/series")
	g.events = _load_dir("res://data/events")
	g.stories = _load_dir("res://data/stories")
	g.decor = _load_dir("res://data/decor")
	g.materials = _load_dir("res://data/materials")
	g.dungeons = _load_dir("res://data/dungeons")
	g.recipes = _load_dir("res://data/recipes")
	return g


static func _load_dir(path: String) -> Array:
	var names: Array = []
	for f in DirAccess.open(path).get_files():
		var n: String = f.trim_suffix(".remap")
		if n.ends_with(".tres"):
			names.append(n)
	names.sort()
	var out: Array = []
	for n in names:
		out.append(load(path + "/" + n))
	return out


func new_rules(seed_value: int = 1) -> ShopRules:
	return ShopRules.new(shop, prizes, seed_value, upgrades, {"series": series, "events": events, "stories": stories, "decor": decor, "materials": materials, "dungeons": dungeons, "recipes": recipes})
