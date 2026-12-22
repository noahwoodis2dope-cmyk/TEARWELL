extends Node2D

const SCREEN := Vector2(1280, 720)
const ROOM := Rect2(120, 72, 1040, 570)
const TILE := 48

var rng := RandomNumberGenerator.new()
var player := Vector2(640, 390)
var facing := Vector2.RIGHT
var hp := 6
var max_hp := 6
var dash_time := 0.0
var attack_time := 0.0
var hurt_time := 0.0
var invuln := 0.0
var enemies: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var room_seed := 0
var kills := 0
var floor_number := 1
var game_over := false
var mobile_move := Vector2.ZERO
var touch_origin := Vector2.ZERO
var touch_id := -1
var attack_pressed := false
var dash_pressed := false
var elapsed := 0.0
var title_screen := true

func _ready() -> void:
	rng.randomize()
	_spawn_room()

func _process(delta: float) -> void:
	elapsed += delta
	if title_screen or game_over:
		queue_redraw()
		return
	dash_time = maxf(0.0, dash_time - delta)
	attack_time = maxf(0.0, attack_time - delta)
	hurt_time = maxf(0.0, hurt_time - delta)
	invuln = maxf(0.0, invuln - delta)
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if mobile_move.length() > 0.12:
		input = mobile_move
	if input.length() > 0.1:
		facing = input.normalized()
	var speed := 250.0
	if dash_time > 0.0:
		speed = 690.0
	player += input * speed * delta
	player.x = clampf(player.x, ROOM.position.x + 34, ROOM.end.x - 34)
	player.y = clampf(player.y, ROOM.position.y + 34, ROOM.end.y - 34)
	if (Input.is_action_just_pressed("attack") or attack_pressed) and attack_time <= 0.0:
		attack_time = 0.28
		attack_pressed = false
		_melee()
	if (Input.is_action_just_pressed("dash") or dash_pressed) and dash_time <= 0.0:
		dash_time = 0.18
		invuln = 0.24
		dash_pressed = false
	for e in enemies:
		var delta_to_player: Vector2 = player - e.pos
		if delta_to_player.length() > 22:
			e.pos += delta_to_player.normalized() * float(e.speed) * delta
		elif invuln <= 0.0 and hurt_time <= 0.0:
			hp -= 1
			hurt_time = 0.7
			invuln = 0.7
			_burst(player, Color("#ff6b69"), 12)
			if hp <= 0:
				game_over = true
	for p in pickups:
		if player.distance_to(p.pos) < 28:
			if p.kind == "heart":
				hp = mini(max_hp, hp + 2)
			else:
				kills += 1
			p.collected = true
	pickups = pickups.filter(func(p): return not p.collected)
	_update_particles(delta)
	if enemies.is_empty():
		_next_wave()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if title_screen and event.keycode in [KEY_ENTER, KEY_SPACE]:
			title_screen = false
		elif game_over and event.keycode == KEY_ENTER:
			_restart()
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < SCREEN.x * 0.45:
				touch_id = event.index
				touch_origin = event.position
			elif event.position.x > SCREEN.x * 0.78:
				if event.position.y > SCREEN.y * 0.72:
					dash_pressed = true
				else:
					attack_pressed = true
		elif event.index == touch_id:
			mobile_move = Vector2.ZERO
			touch_id = -1
	if event is InputEventScreenDrag and event.index == touch_id:
		mobile_move = (event.position - touch_origin).limit_length(1.0) * 1.5

func _spawn_room() -> void:
	enemies.clear()
	pickups.clear()
	particles.clear()
	for i in range(5 + floor_number * 2):
		var p := Vector2(rng.randf_range(ROOM.position.x + 110, ROOM.end.x - 110), rng.randf_range(ROOM.position.y + 100, ROOM.end.y - 100))
		if p.distance_to(player) < 190:
			p.x += 220
		enemies.append({"pos": p, "hp": 2 + floor_number, "speed": rng.randf_range(52.0, 86.0), "phase": rng.randf_range(0.0, TAU), "kind": rng.randi_range(0, 2)})
	if rng.randf() < 0.8:
		pickups.append({"pos": Vector2(rng.randf_range(ROOM.position.x + 100, ROOM.end.x - 100), rng.randf_range(ROOM.position.y + 100, ROOM.end.y - 100)), "kind": "heart" if rng.randf() < 0.45 else "soul", "collected": false})

func _next_wave() -> void:
	floor_number += 1
	if floor_number > 3:
		floor_number = 1
	player = Vector2(640, 390)
	_spawn_room()
	_burst(Vector2(640, 390), Color("#79e2d0"), 36)

func _restart() -> void:
	hp = max_hp
	kills = 0
	floor_number = 1
	game_over = false
	title_screen = false
	player = Vector2(640, 390)
	_spawn_room()

func _melee() -> void:
	_burst(player + facing * 55, Color("#f5d78c"), 16)
	for e in enemies:
		if e.pos.distance_to(player + facing * 52) < 78:
			e.hp -= 2
			_burst(e.pos, Color("#ff987e"), 9)
	enemies = enemies.filter(func(e): return e.hp > 0)

func _burst(at: Vector2, color: Color, count: int) -> void:
	for i in count:
		var a := rng.randf_range(0.0, TAU)
		var v := Vector2(cos(a), sin(a)) * rng.randf_range(45.0, 210.0)
		particles.append({"pos": at, "vel": v, "life": rng.randf_range(0.18, 0.48), "max": 0.48, "color": color, "size": rng.randf_range(2.0, 5.0)})

func _update_particles(delta: float) -> void:
	for p in particles:
		p.pos += p.vel * delta
		p.vel *= 0.91
		p.life -= delta
	particles = particles.filter(func(p): return p.life > 0.0)

func _draw() -> void:
	_draw_room()
	if title_screen:
		_draw_title()
		return
	for p in pickups:
		draw_circle(p.pos, 15, Color("#1c3938"))
		draw_circle(p.pos, 8, Color("#83e7d3") if p.kind == "soul" else Color("#ff7777"))
	for e in enemies:
		_draw_enemy(e)
	_draw_player()
	for p in particles:
		var alpha: float = clampf(p.life / p.max, 0.0, 1.0)
		draw_rect(Rect2(p.pos.x, p.pos.y, p.size, p.size), Color(p.color, alpha))
	_draw_hud()
	if game_over:
		draw_rect(Rect2(0, 0, SCREEN.x, SCREEN.y), Color(0.02, 0.01, 0.03, 0.78))
		_label(Vector2(0, 315), "THE WELL CLAIMS YOU", 46, Color("#ff8179"), true)
		_label(Vector2(0, 370), "TAP OR PRESS ENTER TO DESCEND AGAIN", 18, Color("#eadfc5"), true)

func _draw_room() -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color("#09080e"))
	draw_rect(ROOM, Color("#211b29"))
	for y in range(int(ROOM.position.y), int(ROOM.end.y), TILE):
		for x in range(int(ROOM.position.x), int(ROOM.end.x), TILE):
			var shade := 0.025 if ((x / TILE + y / TILE) % 2 == 0) else 0.0
			draw_rect(Rect2(x + 2, y + 2, TILE - 4, TILE - 4), Color(0.20 + shade, 0.16 + shade, 0.22 + shade))
			if (x * 7 + y * 13) % 11 == 0:
				draw_rect(Rect2(x + 12, y + 17, 3, 3), Color("#66546a"))
	draw_rect(ROOM, Color("#78627b"), false, 12)
	draw_rect(Rect2(ROOM.position + Vector2(18, 18), ROOM.size - Vector2(36, 36)), Color("#493b51"), false, 2)
	# Four carved pillars, with warm inset highlights.
	for p in [Vector2(250, 190), Vector2(1030, 190), Vector2(250, 520), Vector2(1030, 520)]:
		draw_rect(Rect2(p - Vector2(22, 22), Vector2(44, 44)), Color("#120f19"))
		draw_rect(Rect2(p - Vector2(17, 17), Vector2(34, 34)), Color("#59475e"))
		draw_rect(Rect2(p - Vector2(11, 11), Vector2(22, 22)), Color("#2d2535"))
		draw_rect(Rect2(p - Vector2(17, 17), Vector2(34, 34)), Color("#b58b67"), false, 2)
	# Central well sigil.
	draw_circle(Vector2(640, 355), 76, Color(0.35, 0.78, 0.72, 0.05))
	draw_arc(Vector2(640, 355), 64, 0, TAU, 64, Color("#568f88"), 3)
	draw_arc(Vector2(640, 355), 47, 0, TAU, 64, Color("#b58b67"), 2)
	draw_line(Vector2(640, 292), Vector2(640, 418), Color("#568f88"), 2)
	draw_line(Vector2(577, 355), Vector2(703, 355), Color("#568f88"), 2)

func _draw_player() -> void:
	var blink := invuln > 0 and int(elapsed * 18) % 2 == 0
	if blink: return
	draw_ellipse(player + Vector2(0, 18), Vector2(20, 8), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(player.x - 13, player.y - 18, 26, 34), Color("#314d5b"))
	draw_rect(Rect2(player.x - 10, player.y - 24, 20, 13), Color("#d4b98b"))
	draw_rect(Rect2(player.x - 11, player.y - 26, 22, 6), Color("#473b4b"))
	draw_rect(Rect2(player.x - 8, player.y - 13, 16, 20), Color("#527b83"))
	draw_line(player + Vector2(7, -4), player + Vector2(7, 14), Color("#e0c18c"), 3)
	draw_line(player + Vector2(7, 1), player + Vector2(7, 20), Color("#9b6e51"), 2)
	if attack_time > 0:
		draw_arc(player + facing * 48, 39, facing.angle() - 1.0, facing.angle() + 1.0, 24, Color("#ffe6a2"), 7)

func _draw_enemy(e: Dictionary) -> void:
	var p: Vector2 = e.pos
	draw_ellipse(p + Vector2(0, 15), Vector2(20, 7), Color(0, 0, 0, 0.45))
	var c := Color("#66735d") if e.kind == 0 else (Color("#79515b") if e.kind == 1 else Color("#77718b"))
	draw_rect(Rect2(p.x - 15, p.y - 17, 30, 32), c)
	draw_rect(Rect2(p.x - 12, p.y - 25, 24, 15), c.lightened(0.12))
	draw_rect(Rect2(p.x - 9, p.y - 18, 5, 3), Color("#d9b875"))
	draw_rect(Rect2(p.x + 4, p.y - 18, 5, 3), Color("#d9b875"))
	draw_line(p + Vector2(-9, 10), p + Vector2(-15, 22), c.darkened(0.3), 4)
	draw_line(p + Vector2(9, 10), p + Vector2(15, 22), c.darkened(0.3), 4)

func _draw_hud() -> void:
	draw_rect(Rect2(0, 0, SCREEN.x, 58), Color("#100d16"))
	_label(Vector2(28, 37), "TEARWELL", 22, Color("#e9d8b5"))
	for i in max_hp:
		draw_rect(Rect2(205 + i * 25, 20, 18, 18), Color("#e56f70") if i < hp else Color("#49343e"))
	_label(Vector2(900, 36), "FLOOR %d   •   SOULS %d" % [floor_number, kills], 18, Color("#c9b99c"))
	# Touch controls remain visible on phones.
	draw_circle(Vector2(105, 610), 58, Color(0.8, 0.85, 0.9, 0.10))
	draw_circle(Vector2(105, 610), 36, Color(0.8, 0.85, 0.9, 0.08))
	draw_circle(Vector2(1130, 590), 43, Color(0.85, 0.55, 0.42, 0.18))
	draw_circle(Vector2(1130, 590), 26, Color(0.95, 0.7, 0.5, 0.28))
	_label(Vector2(1088, 598), "ATK", 16, Color("#f6e9d3"))
	draw_circle(Vector2(1040, 650), 30, Color(0.4, 0.75, 0.8, 0.18))
	_label(Vector2(1017, 656), "DASH", 13, Color("#b9e8df"))

func _draw_title() -> void:
	draw_rect(Rect2(0, 0, SCREEN.x, SCREEN.y), Color(0.025, 0.018, 0.032, 0.82))
	_label(Vector2(0, 250), "T E A R W E L L", 76, Color("#ead9b7"), true)
	_label(Vector2(0, 300), "DESCENT INTO THE HOLLOW", 20, Color("#83cfc2"), true)
	_label(Vector2(0, 410), "A dark fantasy action roguelike", 22, Color("#c4b59a"), true)
	_label(Vector2(0, 510), "TAP OR PRESS ENTER TO BEGIN", 20, Color("#f0ce82"), true)

func _label(pos: Vector2, text: String, size: int, color: Color, centered := false) -> void:
	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT, SCREEN.x if centered else -1, size, color)

func draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	draw_set_transform(center)
	draw_circle(Vector2.ZERO, radii.x, color)
	draw_set_transform(Vector2.ZERO)
