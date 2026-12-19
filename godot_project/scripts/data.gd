extends RefCounted
## Game data for the Tearwell Godot remake.
## Hero and enemy numbers are taken from the original web game so the
## remake plays like the real thing.

const HEROES := [
	{"id": "mange", "name": "Mange", "hp": 120, "spd": 72, "dmg": 17, "reach": 29, "arc": 2.4, "ranged": false,
		"hint": "", "weapon": "Meat cleaver", "weapon_color": Color("#ff8a78"), "body": Color("#a8443a"), "title": "The Butcher"},
	{"id": "apostate", "name": "The Apostate", "hp": 92, "spd": 84, "dmg": 12, "reach": 26, "arc": 1.9, "ranged": false,
		"hint": "", "weapon": "Blood dagger", "weapon_color": Color("#e0203a"), "body": Color("#7a2b3d"), "title": "The Priest"},
	{"id": "marrow", "name": "Marrow", "hp": 85, "spd": 90, "dmg": 12, "reach": 23, "arc": 2.0, "ranged": true,
		"hint": "", "weapon": "Bone crossbow", "weapon_color": Color("#efe4c0"), "body": Color("#b9b29a"), "title": "The Skeleton"},
	{"id": "vesper", "name": "Vesper", "hp": 80, "spd": 94, "dmg": 15, "reach": 24, "arc": 1.8, "ranged": true,
		"hint": "Reach floor 2", "weapon": "Hunter crossbow", "weapon_color": Color("#cfe8ff"), "body": Color("#3f6a4a"), "title": "The Huntress"},
	{"id": "grave", "name": "Gravewright", "hp": 150, "spd": 58, "dmg": 22, "reach": 32, "arc": 3.0, "ranged": false,
		"hint": "Slay 50 in total", "weapon": "Grave shovel", "weapon_color": Color("#a8b878"), "body": Color("#5d5a44"), "title": "The Gravedigger"},
	{"id": "tooth", "name": "The Toothed", "hp": 110, "spd": 80, "dmg": 20, "reach": 26, "arc": 2.6, "ranged": false,
		"hint": "Reach floor 3", "weapon": "Jaw saw", "weapon_color": Color("#ffb0a0"), "body": Color("#a8473a"), "title": "The Mimic"},
	{"id": "penit", "name": "The Penitent", "hp": 60, "spd": 92, "dmg": 24, "reach": 30, "arc": 2.2, "ranged": false,
		"hint": "Win a room near death", "weapon": "Barbed flail", "weapon_color": Color("#ff6040"), "body": Color("#5a4a66"), "title": "The Flagellant"},
	{"id": "saint", "name": "Hollow Saint", "hp": 70, "spd": 100, "dmg": 19, "reach": 34, "arc": 2.2, "ranged": true,
		"hint": "Reach floor 3 without hearts", "weapon": "Gilded spear", "weapon_color": Color("#ffe890"), "body": Color("#b89a4a"), "title": "The Hollow"},
]

const ENEMY_TYPES := {
	"cultist": {"name": "Cultist", "hp": 34, "spd": 44, "dmg": 9, "reach": 18, "ranged": false, "r": 13, "body": Color("#8a5a9a")},
	"bones": {"name": "Bones", "hp": 24, "spd": 64, "dmg": 7, "reach": 16, "ranged": false, "r": 12, "body": Color("#d9ccaa")},
	"hound": {"name": "Hound", "hp": 22, "spd": 70, "dmg": 11, "reach": 18, "ranged": false, "r": 13, "body": Color("#7a5440")},
	"knight": {"name": "Knight", "hp": 85, "spd": 29, "dmg": 18, "reach": 22, "ranged": false, "r": 16, "body": Color("#7a8494")},
	"acolyte": {"name": "Acolyte", "hp": 28, "spd": 36, "dmg": 10, "reach": 300, "ranged": true, "r": 13, "body": Color("#5a4a9a")},
	"bowman": {"name": "Bowman", "hp": 26, "spd": 34, "dmg": 12, "reach": 320, "ranged": true, "r": 13, "body": Color("#7a6a4a")},
	"bloat": {"name": "Bloat", "hp": 60, "spd": 24, "dmg": 24, "reach": 26, "ranged": false, "r": 18, "body": Color("#6a8a4a")},
	"shade": {"name": "Shade", "hp": 30, "spd": 40, "dmg": 12, "reach": 18, "ranged": false, "r": 13, "body": Color("#3a3a5a")},
	"regent": {"name": "The Regent", "hp": 520, "spd": 30, "dmg": 18, "reach": 70, "ranged": true, "r": 26, "body": Color("#8a2a3a"), "boss": true},
	"mother": {"name": "The Mother", "hp": 600, "spd": 26, "dmg": 16, "reach": 70, "ranged": true, "r": 26, "body": Color("#4a7a3a"), "boss": true},
	"cardinal": {"name": "The Cardinal", "hp": 640, "spd": 34, "dmg": 16, "reach": 70, "ranged": true, "r": 26, "body": Color("#7a2a6a"), "boss": true},
}

## Dungeon floors of the remake. The names and themes follow the web game:
## floor 1 = The Ossuary, floor 2 = The Drowned Vaults, floor 3 = The Cathedral of Teeth.
const FLOOR_NAMES := ["The Ossuary", "The Drowned Vaults", "The Cathedral of Teeth"]
const FLOOR_THEMES := [0, 2, 1]
const FLOOR_BOSSES := ["regent", "mother", "cardinal"]
const FLOOR_POOLS := [
	["cultist", "bones", "hound", "acolyte", "bowman"],
	["cultist", "bones", "hound", "knight", "acolyte", "bowman", "shade"],
	["cultist", "bones", "hound", "knight", "acolyte", "bowman", "shade", "bloat"],
]

## Floor themes: [floor colour, wall/bone colour, glow colour, moss colour]
const THEMES := [
	[Color("#4a4248"), Color("#8d8068"), Color("#ff8a28"), Color("#3c5434")],
	[Color("#4e2c34"), Color("#a0705c"), Color("#ff4030"), Color("#6a1420")],
	[Color("#2c4650"), Color("#7898a0"), Color("#40d0c0"), Color("#2a6a58")],
	[Color("#4c3c2c"), Color("#b09058"), Color("#ffb830"), Color("#5a4a20")],
	[Color("#342c50"), Color("#8880a8"), Color("#a070ff"), Color("#46306a")],
]

const SAVE_UNLOCK_HEROES := ["mange", "apostate", "marrow"]


static func hero_by_id(id: String) -> Dictionary:
	for h in HEROES:
		if h.id == id:
			return h
	return HEROES[0]
