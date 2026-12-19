extends RefCounted
## Save file for the remake. Stored in the app's private storage as JSON.

const PATH := "user://tearwell_remake.json"

var unlocked: Array = ["mange", "apostate", "marrow"]
var best_floor := 0
var total_kills := 0
var ivory := 0
var wins := 0
var selected_hero := "mange"


func load_data() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	unlocked = parsed.get("unlocked", unlocked)
	best_floor = int(parsed.get("best_floor", 0))
	total_kills = int(parsed.get("total_kills", 0))
	ivory = int(parsed.get("ivory", 0))
	wins = int(parsed.get("wins", 0))
	selected_hero = str(parsed.get("selected_hero", "mange"))


func save_data() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"unlocked": unlocked,
		"best_floor": best_floor,
		"total_kills": total_kills,
		"ivory": ivory,
		"wins": wins,
		"selected_hero": selected_hero,
	}))


func is_unlocked(id: String) -> bool:
	return unlocked.has(id)


func unlock(id: String) -> bool:
	if unlocked.has(id):
		return false
	unlocked.append(id)
	save_data()
	return true
