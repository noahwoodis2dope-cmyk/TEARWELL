extends SceneTree
## Drawing check: runs the real app loop for some frames in every screen and
## room type, so errors in the draw code show up.
## Run:  godot --headless --path godot_project -s res://tests/draw_check.gd


func _initialize() -> void:
	_run()


func _run() -> void:
	if FileAccess.file_exists("user://tearwell_remake.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tearwell_remake.json"))
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._on_action("select")
	await process_frame
	await process_frame

	main._start_run("mange")
	var g = main.game
	for i in range(6):
		g._process(1.0 / 60.0)
		await process_frame

	for k in g.rooms.keys():
		if g.rooms[k].type == "boss":
			continue
		g._enter_room(k, Vector2(640.0, 400.0), true)
		g.p_hp = g.p_max_hp
		g._try_attack()
		for i in range(4):
			g._process(1.0 / 60.0)
			await process_frame
		for e in g.enemies.duplicate():
			g._hit_enemy(e, 99999.0, Vector2.RIGHT, true)
		for i in range(5):
			g._process(1.0 / 60.0)
			await process_frame

	# Boss room: bullets, portal, pause overlay.
	g._enter_room(g.dungeon.boss, Vector2(640.0, 400.0), true)
	for i in range(100):
		g.p_hp = g.p_max_hp
		g._process(1.0 / 60.0)
		await process_frame
	for e in g.enemies.duplicate():
		g._hit_enemy(e, 99999.0, Vector2.RIGHT, true)
	for i in range(5):
		g._process(1.0 / 60.0)
		await process_frame
	g.paused_menu = true
	await process_frame
	await process_frame
	g.paused_menu = false

	# End screen.
	g._finish(false)
	await process_frame
	await process_frame
	print("DRAW CHECK DONE state=", main.state)
	quit(0)
