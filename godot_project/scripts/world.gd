extends RefCounted
## Dungeon map generator for one floor.
## Rooms sit on a grid and connect to every neighbour room on the grid.
## The first room is the start, the farthest room holds the boss,
## one middle room is a rest room and one is a treasure room.

const GRID := Vector2i(7, 5)
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


static func generate(floor_num: int, rng: RandomNumberGenerator) -> Dictionary:
	var rooms := {}
	var cells: Array = []
	var x := GRID.x / 2
	var y := GRID.y / 2
	var target: int = 10 + rng.randi() % 4
	var guard := 0
	while cells.size() < target and guard < 5000:
		guard += 1
		var c := Vector2i(x, y)
		if not rooms.has(c):
			rooms[c] = {"pos": c, "visited": false, "cleared": false, "type": "fight"}
			cells.append(c)
		var d: Vector2i = DIRS[rng.randi() % 4]
		x = clampi(x + d.x, 0, GRID.x - 1)
		y = clampi(y + d.y, 0, GRID.y - 1)

	var start: Vector2i = cells[0]
	rooms[start]["type"] = "start"
	rooms[start]["cleared"] = true

	# Distance from the start room, used to place the boss far away.
	var dist := {start: 0}
	var queue: Array = [start]
	while queue.size() > 0:
		var cur: Vector2i = queue.pop_front()
		for d in DIRS:
			var n: Vector2i = cur + d
			if rooms.has(n) and not dist.has(n):
				dist[n] = dist[cur] + 1
				queue.append(n)

	var boss: Vector2i = start
	for c in cells:
		if dist.get(c, 0) > dist.get(boss, 0):
			boss = c
	rooms[boss]["type"] = "boss"

	var mids: Array = []
	for c in cells:
		if c != start and c != boss:
			mids.append(c)
	for i in range(mids.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = mids[i]
		mids[i] = mids[j]
		mids[j] = tmp
	if mids.size() > 0:
		rooms[mids[0]]["type"] = "rest"
	if mids.size() > 1:
		rooms[mids[1]]["type"] = "treasure"

	for c in cells:
		var r: Dictionary = rooms[c]
		r["doors"] = {
			"n": rooms.has(c + Vector2i(0, -1)),
			"s": rooms.has(c + Vector2i(0, 1)),
			"w": rooms.has(c + Vector2i(-1, 0)),
			"e": rooms.has(c + Vector2i(1, 0)),
		}
	return {"rooms": rooms, "start": start, "boss": boss, "floor": floor_num}
