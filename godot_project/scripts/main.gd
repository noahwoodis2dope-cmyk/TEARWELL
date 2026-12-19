extends Control
## Tearwell remake - app flow: title screen, hero select, run, end screen.
## Everything is drawn in code so the project needs no image files.

const Data = preload("res://scripts/data.gd")
const SaveData = preload("res://scripts/save_data.gd")
const GameScript = preload("res://scripts/game.gd")

const W := 1280.0
const H := 720.0

var save = null
var state := "title"      # title | select | game | end
var game = null
var selected_hero := "mange"
var result := {}
var new_unlock := ""
var buttons: Array = []


func _ready() -> void:
	save = SaveData.new()
	save.load_data()
	selected_hero = save.selected_hero
	if not save.is_unlocked(selected_hero):
		selected_hero = "mange"
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func _add_button(id: String, rect: Rect2, label: String, action: String, arg = null, enabled: bool = true, sub: String = "") -> void:
	buttons.append({"rect": rect, "label": label, "action": action, "arg": arg, "enabled": enabled, "sub": sub})


func _gui_input(event: InputEvent) -> void:
	if state == "game":
		return
	var pressed := false
	var pos := Vector2.ZERO
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
		pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
		pos = event.position
	if not pressed:
		return
	for b in buttons:
		if b.rect.has_point(pos):
			if b.enabled:
				_on_action(b.action, b.arg)
				accept_event()
			return


func _unhandled_input(event: InputEvent) -> void:
	if state == "game":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			if state == "title":
				state = "select"
			elif state == "end":
				_start_run(selected_hero)
			elif state == "select":
				_start_run(selected_hero)
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and state == "select":
			state = "title"
			queue_redraw()


func _on_action(action: String, arg = null) -> void:
	match action:
		"select":
			state = "select"
			queue_redraw()
		"title":
			state = "title"
			queue_redraw()
		"play":
			_start_run(str(arg))
		"again":
			_start_run(selected_hero)


func _start_run(hero_id: String) -> void:
	selected_hero = hero_id
	save.selected_hero = hero_id
	new_unlock = ""
	if game != null:
		game.queue_free()
		game = null
	game = GameScript.new()
	add_child(game)
	game.run_finished.connect(_on_run_finished)
	game.quit_requested.connect(_on_quit_requested)
	game.start(hero_id, save)
	state = "game"
	buttons.clear()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _on_quit_requested() -> void:
	if game != null:
		game.queue_free()
		game = null
	save.save_data()
	state = "select"
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func _on_run_finished(res: Dictionary) -> void:
	result = res
	new_unlock = ""
	save.total_kills += int(res.kills)
	save.ivory += int(res.ivory)
	save.best_floor = maxi(save.best_floor, int(res.floor_reached))
	if res.won:
		save.wins += 1

	var unlock_ids: Array = []
	if int(res.floor_reached) >= 2:
		unlock_ids.append("vesper")
	if save.total_kills >= 50:
		unlock_ids.append("grave")
	if int(res.floor_reached) >= 3:
		unlock_ids.append("tooth")
	if res.near_death:
		unlock_ids.append("penit")
	if int(res.floor_reached) >= 3 and int(res.hearts_taken) == 0:
		unlock_ids.append("saint")
	for id in unlock_ids:
		if save.is_unlocked(id):
			continue
		if save.unlock(id):
			new_unlock += ("%s  " % Data.hero_by_id(id).name)
	save.save_data()

	if game != null:
		game.queue_free()
		game = null
	state = "end"
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


# --------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------

func _text(pos: Vector2, text: String, size: int = 20, color: Color = Color("#e8dcc0"),
		align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	draw_string(font, pos, text, align, width, size, color)


func _draw_backdrop() -> void:
	draw_rect(Rect2(0.0, 0.0, W, H), Color("#0c090d"))
	draw_rect(Rect2(0.0, 0.0, W, 260.0), Color("#140b1c"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for _i in range(70):
		var p := Vector2(rng.randf_range(0.0, W), rng.randf_range(0.0, H))
		var s: float = rng.randf_range(1.5, 3.5)
		draw_rect(Rect2(p.x, p.y, s, s), Color(0.91, 0.86, 0.75, rng.randf_range(0.12, 0.5)))
	# A faint well glow in the middle.
	draw_circle(Vector2(W * 0.5, 560.0), 230.0, Color(0.49, 0.94, 0.88, 0.05))
	draw_arc(Vector2(W * 0.5, 560.0), 190.0, 0.0, TAU, 48, Color(0.49, 0.94, 0.88, 0.18), 4.0)
	draw_arc(Vector2(W * 0.5, 560.0), 150.0, 0.0, TAU, 40, Color(0.95, 0.84, 0.5, 0.2), 3.0)


func _draw() -> void:
	buttons.clear()
	if state == "game":
		return
	_draw_backdrop()
	match state:
		"title":
			_draw_title()
		"select":
			_draw_select()
		"end":
			_draw_end()


func _draw_title() -> void:
	var cy := 200.0
	_text(Vector2(0.0, cy), "T E A R W E L L", 96, Color("#e8dcc0"), HORIZONTAL_ALIGNMENT_CENTER, W)
	_text(Vector2(0.0, cy + 46.0), "The Godot remake", 24, Color("#9fe8e0"), HORIZONTAL_ALIGNMENT_CENTER, W)
	_text(Vector2(0.0, cy + 92.0), "Eight heroes. Three floors. One Well.", 20, Color("#c9b98f"), HORIZONTAL_ALIGNMENT_CENTER, W)

	var btn := Rect2(W * 0.5 - 190.0, 340.0, 380.0, 80.0)
	draw_rect(btn, Color("#3a2a2e"))
	draw_rect(btn, Color("#ffd45a"), false, 3.0)
	_text(Vector2(btn.position.x, btn.position.y + 52.0), "DESCEND", 36, Color("#f4efe0"), HORIZONTAL_ALIGNMENT_CENTER, btn.size.x)
	_add_button("descend", btn, "DESCEND", "select")

	_text(Vector2(0.0, 490.0),
		"Best floor: %d      Slain: %d      Ivory: %d      Wins: %d" % [save.best_floor, save.total_kills, save.ivory, save.wins],
		18, Color("#c9b98f"), HORIZONTAL_ALIGNMENT_CENTER, W)
	_text(Vector2(0.0, 640.0), "Keyboard: WASD move, Space attack, Shift dash, Esc pause.", 16, Color(0.78, 0.72, 0.56, 0.75), HORIZONTAL_ALIGNMENT_CENTER, W)
	_text(Vector2(0.0, 668.0), "Phone: left side to move, ATK and DASH buttons to fight.", 16, Color(0.78, 0.72, 0.56, 0.75), HORIZONTAL_ALIGNMENT_CENTER, W)


func _draw_select() -> void:
	_text(Vector2(0.0, 62.0), "CHOOSE YOUR HERO", 40, Color("#e8dcc0"), HORIZONTAL_ALIGNMENT_CENTER, W)
	_text(Vector2(0.0, 92.0), "Locked heroes open as you go deeper.", 16, Color("#c9b98f"), HORIZONTAL_ALIGNMENT_CENTER, W)

	var card_w := 266.0
	var card_h := 236.0
	var gap := 20.0
	var x0: float = (W - (card_w * 4.0 + gap * 3.0)) * 0.5
	var y0 := 116.0

	for i in range(Data.HEROES.size()):
		var h: Dictionary = Data.HEROES[i]
		var col: int = i % 4
		var row: int = i / 4
		var rect := Rect2(x0 + float(col) * (card_w + gap), y0 + float(row) * (card_h + gap), card_w, card_h)
		var unlocked: bool = save.is_unlocked(h.id)
		var chosen: bool = h.id == selected_hero

		if unlocked:
			draw_rect(rect, Color("#1c1420"))
			draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 64.0), h.body.darkened(0.35))
			draw_rect(Rect2(rect.position.x + 14.0, rect.position.y + 14.0, 36.0, 36.0), h.body)
			draw_rect(Rect2(rect.position.x + 14.0, rect.position.y + 14.0, 36.0, 36.0), Color("#0d0810"), false, 2.0)
			_text(Vector2(rect.position.x + 62.0, rect.position.y + 32.0), h.name, 21, Color("#f4efe0"))
			_text(Vector2(rect.position.x + 62.0, rect.position.y + 52.0), h.title, 14, Color("#c9b98f"))
			_text(Vector2(rect.position.x + 16.0, rect.position.y + 92.0), h.weapon, 16, h.weapon_color)
			_text(Vector2(rect.position.x + 16.0, rect.position.y + 122.0), "Life %d    Damage %d" % [h.hp, h.dmg], 16, Color("#e8dcc0"))
			_text(Vector2(rect.position.x + 16.0, rect.position.y + 146.0), "Speed %d    Reach %d" % [h.spd, h.reach], 16, Color("#e8dcc0"))
			_text(Vector2(rect.position.x + 16.0, rect.position.y + 174.0), "Bow: ranged" if h.ranged else "Blade: close combat", 15, Color("#9fe8e0") if h.ranged else Color("#ffb0a0"))
			_text(Vector2(rect.position.x + 16.0, rect.position.y + 214.0), "TAP TO PLAY", 17, Color("#ffd45a"))
			_add_button("hero_" + str(h.id), rect, h.name, "play", h.id)
		else:
			draw_rect(rect, Color("#151018"))
			draw_rect(rect, Color(0.35, 0.3, 0.36, 1.0), false, 2.0)
			_text(Vector2(rect.position.x + 16.0, rect.position.y + 42.0), "LOCKED", 22, Color("#7a7080"))
			_text(Vector2(rect.position.x + 16.0, rect.position.y + 76.0), "Hero %d of 8" % (i + 1), 16, Color("#7a7080"))
			_text(Vector2(rect.position.x + 16.0, rect.position.y + 120.0), "Unlock:", 16, Color("#c9b98f"))
			_text(Vector2(rect.position.x + 16.0, rect.position.y + 144.0), h.hint, 16, Color("#c9b98f"))
		if chosen and unlocked:
			draw_rect(rect, Color("#ffd45a"), false, 3.0)

	var back := Rect2(W * 0.5 - 130.0, 636.0, 260.0, 56.0)
	draw_rect(back, Color("#2a2024"))
	draw_rect(back, Color("#a09070"), false, 2.5)
	_text(Vector2(back.position.x, back.position.y + 36.0), "BACK", 24, Color("#f4efe0"), HORIZONTAL_ALIGNMENT_CENTER, back.size.x)
	_add_button("back", back, "BACK", "title")


func _draw_end() -> void:
	var won: bool = bool(result.get("won", false))
	var hero: Dictionary = Data.hero_by_id(str(result.get("hero_id", selected_hero)))
	var title := "THE WELL IS BROKEN" if won else "THE WELL CLAIMS YOU"
	var title_col := Color("#ffd45a") if won else Color("#ff6a5a")
	_text(Vector2(0.0, 150.0), title, 64, title_col, HORIZONTAL_ALIGNMENT_CENTER, W)
	_text(Vector2(0.0, 196.0), "%s  -  %s" % [hero.name, hero.weapon], 24, Color("#c9b98f"), HORIZONTAL_ALIGNMENT_CENTER, W)

	var mins: int = int(run_time_of(result)) / 60
	var secs: int = int(run_time_of(result)) % 60
	_text(Vector2(0.0, 276.0), "Floor reached: %d of 3" % int(result.get("floor_reached", 1)), 26, Color("#e8dcc0"), HORIZONTAL_ALIGNMENT_CENTER, W)
	_text(Vector2(0.0, 316.0), "Kills: %d" % int(result.get("kills", 0)), 26, Color("#e8dcc0"), HORIZONTAL_ALIGNMENT_CENTER, W)
	_text(Vector2(0.0, 356.0), "Ivory: %d" % int(result.get("ivory", 0)), 26, Color("#e8dcc0"), HORIZONTAL_ALIGNMENT_CENTER, W)
	_text(Vector2(0.0, 396.0), "Time: %d:%02d" % [mins, secs], 26, Color("#e8dcc0"), HORIZONTAL_ALIGNMENT_CENTER, W)
	if new_unlock != "":
		_text(Vector2(0.0, 450.0), "New hero unlocked: " + new_unlock, 26, Color("#9fe8e0"), HORIZONTAL_ALIGNMENT_CENTER, W)

	var again := Rect2(W * 0.5 - 400.0, 520.0, 380.0, 72.0)
	draw_rect(again, Color("#3a2a2e"))
	draw_rect(again, Color("#ffd45a"), false, 3.0)
	_text(Vector2(again.position.x, again.position.y + 46.0), "DESCEND AGAIN", 28, Color("#f4efe0"), HORIZONTAL_ALIGNMENT_CENTER, again.size.x)
	_add_button("again", again, "DESCEND AGAIN", "again")

	var choose := Rect2(W * 0.5 + 20.0, 520.0, 380.0, 72.0)
	draw_rect(choose, Color("#2a2024"))
	draw_rect(choose, Color("#a09070"), false, 3.0)
	_text(Vector2(choose.position.x, choose.position.y + 46.0), "CHOOSE HERO", 28, Color("#f4efe0"), HORIZONTAL_ALIGNMENT_CENTER, choose.size.x)
	_add_button("choose", choose, "CHOOSE HERO", "select")


func run_time_of(res: Dictionary) -> float:
	return float(res.get("time", 0.0))
