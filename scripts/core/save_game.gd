class_name SaveGame
extends RefCounted
## 하루가 끝날 때 가게를 user://gachashop_save.json에 저장하고, 켤 때 이어 한다.

const PATH: String = "user://gachashop_save.json"


static func exists() -> bool:
	return FileAccess.file_exists(PATH)


static func save(r: ShopRules) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(r.to_dict()))


## 저장이 있으면 읽어 r에 넣고 true.
static func load_into(r: ShopRules) -> bool:
	if not exists():
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (d is Dictionary):
		return false
	r.from_dict(d)
	return true


static func wipe() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
