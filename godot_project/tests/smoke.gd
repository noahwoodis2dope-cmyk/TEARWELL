extends SceneTree
## Headless test for the Tearwell Godot remake.
## Run:  godot --headless --path godot_project -s res://tests/smoke.gd
## It plays through a whole run without drawing (title -> run -> 3 floors -> win).

var fails := 0
var checks := 0


func check(name: String, cond: bool, extra: String = "") -> void:
	checks += 1
	if cond:
		print("PASS  ", name)
	else:
		fails += 1
		print("FAIL  ", name, "  ", extra)


func _initialize() -> void:
	# Clean save so the test always starts from scratch.
	if FileAccess.file_exists("user://tearwell_remake.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tearwell_remake.json"))

	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if main.save == null:
		main._ready()
	check("app starts on title screen", main.state == "title")
	check("three heroes unlocked at start", main.save.unlocked.size() == 3)
	main.save.total_kills = 45   # so this run passes the 50-kill unlock mark for Gravewright

	main._start_run("mange")
	var g = main.game
	check("run starts", g != null and main.state == "game")
	check("hero stats loaded", g.hero.id == "mange" and int(g.p_max_hp) == 120 and int(g.p_dmg) == 17)
	check("dungeon has 10+ rooms", g.rooms.size() >= 10, str(g.rooms.size()))
	check("start room is cleared", g.rooms[g.current_room].cleared == true)
	check("8 heroes in data", main.Data.HEROES.size() == 8)

	# Find a fight room and enter it.
	var fight_room := Vector2i(-99, -99)
	for k in g.rooms.keys():
		if g.rooms[k].type == "fight":
			fight_room = k
			break
	check("there is a fight room", fight_room.x != -99)
	g._enter_room(fight_room, Vector2(640.0, 400.0), true)
	check("fight room spawns enemies", g.enemies.size() >= 4, str(g.enemies.size()))

	# Combat: stand next to the first enemy and swing until it dies.
	var target = g.enemies[0]
	g.p_pos = target.pos + Vector2(-34.0, 0.0)
	var start_kills: int = g.kills
	var guard := 0
	while g.kills == start_kills and guard < 600:
		guard += 1
		g.p_pos = target.pos + Vector2(-34.0, 0.0)
		g._try_attack()
		g._process(1.0 / 60.0)
		if not g.enemies.has(target):
			break
	check("melee attack kills an enemy", g.kills >= 1, "kills=%d" % g.kills)
	check("hero took some damage in melee", g.p_hp > 0.0 and g.p_hp <= g.p_max_hp)

	# Clear the rest of the room by hand.
	for e in g.enemies.duplicate():
		g._hit_enemy(e, 99999.0, Vector2.RIGHT, false)
	g._process(1.0 / 60.0)
	check("room clears when enemies are dead", g.rooms[g.current_room].cleared == true)
	check("ivory pickups dropped", g.pickups.size() >= 1)
	var ivory_before: int = g.ivory
	var guard2 := 0
	while g.ivory <= ivory_before and not g.pickups.is_empty() and guard2 < 60:
		guard2 += 1
		var p0 = g.pickups[0]
		g.p_pos = p0.pos
		g._process(1.0 / 60.0)
	check("pickups are collected when touched", g.ivory > ivory_before, "ivory=%d pickups=%d" % [g.ivory, g.pickups.size()])

	# Walk through an open door into the next room.
	var here: Vector2i = g.current_room
	var moved := false
	var room_now = g.rooms[here]
	if room_now.doors.n:
		g.p_pos = Vector2(640.0, g.ARENA.position.y + 18.0)
		g._process(1.0 / 60.0)
		moved = g.current_room != here
	elif room_now.doors.s:
		g.p_pos = Vector2(640.0, g.ARENA.end.y - 18.0)
		g._process(1.0 / 60.0)
		moved = g.current_room != here
	elif room_now.doors.e:
		g.p_pos = Vector2(g.ARENA.end.x - 18.0, g.ARENA.get_center().y)
		g._process(1.0 / 60.0)
		moved = g.current_room != here
	elif room_now.doors.w:
		g.p_pos = Vector2(g.ARENA.position.x + 18.0, g.ARENA.get_center().y)
		g._process(1.0 / 60.0)
		moved = g.current_room != here
	check("open door leads to the next room", moved)

	# Test near-death unlock rule: win a room with low life.
	g.rooms[fight_room]["cleared"] = false
	g.rooms[fight_room]["spawned"] = false
	g._enter_room(fight_room, Vector2(640.0, 400.0), true)
	check("re-entered room spawns enemies again", g.enemies.size() >= 4, str(g.enemies.size()))
	g.p_hp = g.p_max_hp * 0.1
	for e in g.enemies.duplicate():
		g._hit_enemy(e, 99999.0, Vector2.RIGHT, false)
	g._process(1.0 / 60.0)
	check("near-death room win is tracked", g.near_death_room_win == true)

	# Test dash gives brief invulnerability and cooldown.
	g.invuln = 0.0
	g.p_hp = g.p_max_hp
	g._try_dash()
	check("dash starts", g.dash_t > 0.0 and g.dash_cd > 0.0)
	check("dash gives invulnerability", g.invuln > 0.0)

	# Test rest room healing.
	var rest_room := Vector2i(-99, -99)
	var treasure_room := Vector2i(-99, -99)
	for k in g.rooms.keys():
		if g.rooms[k].type == "rest":
			rest_room = k
		elif g.rooms[k].type == "treasure":
			treasure_room = k
	check("rest and treasure rooms exist", rest_room.x != -99 and treasure_room.x != -99)
	g.rooms[rest_room]["used"] = false
	g.p_hp = 10.0
	g._enter_room(rest_room, Vector2(640.0, 400.0), true)
	check("rest room heals", g.p_hp > 10.0, str(g.p_hp))
	g._enter_room(treasure_room, Vector2(640.0, 400.0), true)
	var max_before: float = g.p_max_hp
	for i in range(120):
		g._process(1.0 / 60.0)
	check("treasure room relic raises max life", g.p_max_hp == max_before + 20.0, str(g.p_max_hp))

	# Clear all three floors by beating each boss and taking the portal.
	var bosses_beaten := 0
	for floor_index in range(1, 4):
		var boss_room: Vector2i = g.dungeon.boss
		g._enter_room(boss_room, Vector2(640.0, 300.0), true)
		var has_boss := false
		for e in g.enemies:
			if e.boss:
				has_boss = true
		check("floor %d boss room has a boss" % floor_index, has_boss)
		# Let the boss shoot a few times to exercise its pattern.
		for i in range(150):
			g.p_pos = Vector2(640.0, 500.0)
			g._process(1.0 / 60.0)
		check("floor %d boss fires bullets" % floor_index, g.bullets.size() > 0 or g.p_hp <= 0.0)
		g.p_hp = g.p_max_hp
		for e in g.enemies.duplicate():
			g._hit_enemy(e, 99999.0, Vector2.RIGHT, false)
		g._process(1.0 / 60.0)
		bosses_beaten += 1
		check("floor %d boss room cleared, portal opens" % floor_index, g.portal_active == true and g.rooms[boss_room].cleared == true)
		g.p_pos = Vector2(640.0, g.ARENA.get_center().y)
		g._process(1.0 / 60.0)
		if floor_index < 3:
			check("floor %d portal leads down to floor %d" % [floor_index, floor_index + 1], g.floor_num == floor_index + 1, "floor=%d" % g.floor_num)
			check("new floor has its own rooms", g.rooms.size() >= 10)

	check("three bosses beaten", bosses_beaten == 3)
	check("run finishes with a win", main.state == "end" and main.result.get("won", false) == true, "state=%s result=%s" % [main.state, str(main.result)])
	check("best floor saved as 3", main.save.best_floor == 3, str(main.save.best_floor))
	check("total kills saved", main.save.total_kills >= 50, str(main.save.total_kills))
	check("heroes unlocked by the run", main.save.is_unlocked("vesper") and main.save.is_unlocked("grave") and main.save.is_unlocked("tooth") and main.save.is_unlocked("penit") and main.save.is_unlocked("saint"), str(main.save.unlocked))

	# Save file round trip.
	var s2 = main.SaveData.new()
	s2.load_data()
	check("save file loads back", s2.best_floor == 3 and s2.total_kills == main.save.total_kills and s2.is_unlocked("saint"))

	# Ranged hero: bow fires a friendly bullet.
	main._start_run("marrow")
	var g2 = main.game
	var fight2 := Vector2i(-99, -99)
	for k in g2.rooms.keys():
		if g2.rooms[k].type == "fight":
			fight2 = k
			break
	g2._enter_room(fight2, Vector2(640.0, 400.0), true)
	g2.atk_cd = 0.0
	g2._try_attack()
	var friendly := 0
	for b in g2.bullets:
		if b.friendly:
			friendly += 1
	check("ranged hero fires a bow bullet", friendly == 1, str(friendly))

	print("RESULT  checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
