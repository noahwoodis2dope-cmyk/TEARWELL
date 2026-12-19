extends Node2D
## Tearwell remake - one run: rooms, spawning, input, room flow.
## The drawing lives in draw_world.gd and draw_actors.gd; the combat rules
## live in combat.gd. One room fills the screen, like the web game.

signal run_finished(result: Dictionary)
signal quit_requested()

const Data = preload("res://scripts/data.gd")
const World = preload("res://scripts/world.gd")
const Combat = preload("res://scripts/combat.gd")
const DrawWorld = preload("res://scripts/draw_world.gd")
const DrawActors = preload("res://scripts/draw_actors.gd")

const W := 1280.0
const H := 720.0
const ARENA := Rect2(56.0, 92.0, 1168.0, 548.0)
const TILE := 48
const MAX_FLOOR := 3
const PLAYER_R := 16.0

const BTN_ATTACK := Vector2(1172.0, 616.0)
const BTN_ATTACK_R := 58.0
const BTN_DASH := Vector2(1044.0, 660.0)
const BTN_DASH_R := 40.0
const BTN_PAUSE := Vector2(1234.0, 34.0)
const BTN_PAUSE_R := 24.0
const RESUME_RECT := Rect2(460.0, 330.0, 360.0, 64.0)
const QUIT_RECT := Rect2(460.0, 420.0, 360.0, 64.0)

var save_data = null
var rng := RandomNumberGenerator.new()
var hero: Dictionary = {}
var state := "play"
var paused_menu := false

# --- player ---
var p_pos := Vector2.ZERO
var p_hp := 0.0
var p_max_hp := 0.0
var p_dmg := 0.0
var p_spd := 0.0
var p_reach := 0.0
var p_arc := 0.0
var p_ranged := false
var p_facing := Vector2.RIGHT
var p_crit := 0.08
var p_regen := 0.0
var atk_cd := 0.0
var swing_t := 0.0
var swing_dir := Vector2.RIGHT
var dash_cd := 0.0
var dash_t := 0.0
var dash_dir := Vector2.RIGHT
var invuln := 0.0
var hit_flash := 0.0
const ATTACK_TIME := 0.42
const DASH_TIME := 0.16
const DASH_COOLDOWN := 1.5

# --- run stats ---
var floor_num := 1
var floors_seen := 1
var kills := 0
var ivory := 0
var hearts_taken := 0
var near_death_room_win := false
var run_time := 0.0

# --- dungeon ---
var dungeon := {}
var rooms := {}
var current_room := Vector2i.ZERO
var portal_active := false
var transition_cd := 0.0

# --- entities (plain dictionaries, updated in _process) ---
var enemies: Array = []
var bullets: Array = []
var pickups: Array = []
var fx_texts: Array = []
var fx_parts: Array = []

# --- input ---
var move_vec := Vector2.ZERO
var touch_move_id := -1
var touch_move_origin := Vector2.ZERO
var touch_move_pos := Vector2.ZERO


func start(hero_id: String, save_ref, seed_value: int = -1) -> void:
	save_data = save_ref
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	hero = Data.hero_by_id(hero_id)
	p_max_hp = float(hero.hp)
	p_hp = p_max_hp
	p_dmg = float(hero.dmg)
	p_spd = float(hero.spd) * 2.4
	p_reach = float(hero.reach)
	p_arc = float(hero.arc)
	p_ranged = bool(hero.ranged)
	floor_num = 1
	floors_seen = 1
	kills = 0
	ivory = 0
	hearts_taken = 0
	near_death_room_win = false
	run_time = 0.0
	state = "play"
	paused_menu = false
	_start_floor(true)


# --------------------------------------------------------------------------
# Floor and room set-up
# --------------------------------------------------------------------------

func _start_floor(first: bool = false) -> void:
	dungeon = World.generate(floor_num, rng)
	rooms = dungeon.rooms
	enemies.clear()
	bullets.clear()
	pickups.clear()
	fx_texts.clear()
	fx_parts.clear()
	portal_active = false
	_enter_room(dungeon.start, Vector2(W * 0.5, H * 0.5), not first)


func _enter_room(room_pos: Vector2i, spawn_at: Vector2, heal_on_enter: bool = true) -> void:
	current_room = room_pos
	transition_cd = 0.3
	enemies.clear()
	bullets.clear()
	pickups.clear()
	var r: Dictionary = rooms[room_pos]
	r["visited"] = true
	p_pos = _clamp_pos(spawn_at, PLAYER_R)
	portal_active = false

	if r["type"] == "rest" and not r.get("used", false):
		r["used"] = true
		if heal_on_enter:
			var amount: float = p_max_hp * 0.3
			_heal(amount)
			_add_text(p_pos + Vector2(0.0, -30.0), "+%d life" % int(amount), Color("#7ee08a"))

	if r["type"] == "treasure" and not r.get("looted", false):
		r["looted"] = true
		pickups.append({"kind": "relic", "pos": Vector2(W * 0.5, H * 0.5), "r": 14.0, "bob": 0.0, "amount": 0})

	if not r["cleared"] and not r.get("spawned", false):
		r["spawned"] = true
		_spawn_room(r)


func _spawn_room(r: Dictionary) -> void:
	if r["type"] == "boss":
		var boss_id: String = Data.FLOOR_BOSSES[floor_num - 1]
		var boss_pos := Vector2(W * 0.5, ARENA.position.y + 150.0)
		enemies.append(_make_enemy(boss_id, boss_pos))
		if floor_num >= 2:
			enemies.append(_make_enemy("cultist", boss_pos + Vector2(-120.0, 40.0)))
			enemies.append(_make_enemy("cultist", boss_pos + Vector2(120.0, 40.0)))
	elif r["type"] == "fight":
		var pool: Array = Data.FLOOR_POOLS[floor_num - 1]
		var count: int = 3 + floor_num + rng.randi() % 2
		for _i in range(count):
			var t: String = pool[rng.randi() % pool.size()]
			enemies.append(_make_enemy(t, _random_arena_pos(170.0)))


func _make_enemy(type: String, pos: Vector2) -> Dictionary:
	var t: Dictionary = Data.ENEMY_TYPES[type]
	var boss: bool = t.get("boss", false)
	var hp_mult: float = 1.0 + 0.35 * float(floor_num - 1)
	var dmg_mult: float = 1.0 + 0.15 * float(floor_num - 1)
	var hp: float = float(t.hp) * hp_mult
	if boss:
		hp = float(t.hp) + 120.0 * float(floor_num - 1)
	return {
		"type": type, "name": t.name, "pos": pos, "r": float(t.r), "spd": float(t.spd),
		"hp": hp, "max_hp": hp, "dmg": float(t.dmg) * dmg_mult, "ranged": bool(t.ranged),
		"range": float(t.reach), "boss": boss, "body": t.body, "cd": rng.randf_range(0.7, 1.9),
		"hit_cd": 0.0, "flash": 0.0, "kb": Vector2.ZERO, "anim": rng.randf() * 6.28,
	}


func _random_arena_pos(min_dist: float) -> Vector2:
	for _i in range(40):
		var p := Vector2(
			rng.randf_range(ARENA.position.x + 70.0, ARENA.end.x - 70.0),
			rng.randf_range(ARENA.position.y + 70.0, ARENA.end.y - 70.0))
		if p.distance_to(p_pos) >= min_dist:
			return p
	return Vector2(ARENA.position.x + 90.0, ARENA.position.y + 90.0)


# --------------------------------------------------------------------------
# Main loop
# --------------------------------------------------------------------------

func _process(delta: float) -> void:
	queue_redraw()
	if state != "play" or paused_menu:
		return
	run_time += delta
	atk_cd = maxf(0.0, atk_cd - delta)
	swing_t = maxf(0.0, swing_t - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	invuln = maxf(0.0, invuln - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	transition_cd = maxf(0.0, transition_cd - delta)
	if p_regen > 0.0 and p_hp > 0.0:
		p_hp = minf(p_max_hp, p_hp + p_regen * delta)

	_update_move_input()
	if dash_t > 0.0:
		dash_t -= delta
		p_pos = _clamp_pos(p_pos + dash_dir * 660.0 * delta, PLAYER_R)
		_add_particles(p_pos, Color(0.85, 0.92, 1.0, 0.7), 1, 80.0, 0.25)
	elif move_vec.length() > 0.05:
		p_facing = move_vec.normalized()
		p_pos = _clamp_pos(p_pos + move_vec * p_spd * delta, PLAYER_R)

	if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_J) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_try_attack()
	if Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_K):
		_try_dash()

	_update_enemies(delta)
	if state != "play":
		return
	_update_bullets(delta)
	_update_pickups(delta)
	_update_fx(delta)
	_check_room_clear()
	_check_doors()
	_check_portal()


func _update_move_input() -> void:
	var k := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		k.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		k.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		k.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		k.y += 1.0
	if k.length() > 0.0:
		move_vec = k.normalized()
	elif touch_move_id != -1:
		var d: Vector2 = touch_move_pos - touch_move_origin
		move_vec = d.normalized() if d.length() > 14.0 else Vector2.ZERO
	else:
		move_vec = Vector2.ZERO


# --------------------------------------------------------------------------
# Player state changes
# --------------------------------------------------------------------------

func _hurt_player(amount: float) -> void:
	if invuln > 0.0 or p_hp <= 0.0 or state != "play":
		return
	p_hp = p_hp - amount
	invuln = 0.6
	hit_flash = 0.18
	_add_text(p_pos + Vector2(0.0, -30.0), "-%d" % int(round(amount)), Color("#ff6a5a"), 19)
	if p_hp <= 0.0:
		p_hp = 0.0
		_finish(false)


func _heal(amount: float) -> void:
	p_hp = minf(p_max_hp, p_hp + amount)


func _finish(won: bool) -> void:
	if state != "play":
		return
	state = "done"
	run_finished.emit({
		"won": won, "hero_id": hero.id, "floor_reached": floors_seen, "last_floor": floor_num,
		"kills": kills, "ivory": ivory, "hearts_taken": hearts_taken,
		"near_death": near_death_room_win, "time": run_time,
	})


func _add_text(pos: Vector2, text: String, color: Color, size: int = 17) -> void:
	fx_texts.append({"pos": pos, "text": text, "color": color, "t": 0.0, "size": size})


func _add_particles(pos: Vector2, color: Color, count: int, speed: float, life: float) -> void:
	for _i in range(count):
		var a: float = rng.randf() * TAU
		fx_parts.append({
			"pos": pos, "vel": Vector2.from_angle(a) * rng.randf_range(speed * 0.3, speed),
			"life": life * rng.randf_range(0.6, 1.0), "size": rng.randf_range(3.0, 6.0), "color": color,
		})


# --------------------------------------------------------------------------
# Room flow
# --------------------------------------------------------------------------

func _check_room_clear() -> void:
	var r: Dictionary = rooms[current_room]
	if r["cleared"]:
		return
	if enemies.is_empty():
		r["cleared"] = true
		if r["type"] == "boss":
			portal_active = true
			_add_text(Vector2(W * 0.5, ARENA.position.y + 44.0), "The way down is open", Color("#ffd45a"), 24)
		if p_hp > 0.0 and p_hp <= p_max_hp * 0.15:
			near_death_room_win = true


func _check_doors() -> void:
	var r: Dictionary = rooms[current_room]
	if not r["cleared"] or transition_cd > 0.0 or portal_active:
		return
	var doors: Dictionary = r["doors"]
	if doors.n and p_pos.y <= ARENA.position.y + 22.0 and absf(p_pos.x - W * 0.5) < 74.0:
		_go(Vector2i(0, -1), Vector2(W * 0.5, ARENA.end.y - 44.0))
	elif doors.s and p_pos.y >= ARENA.end.y - 22.0 and absf(p_pos.x - W * 0.5) < 74.0:
		_go(Vector2i(0, 1), Vector2(W * 0.5, ARENA.position.y + 44.0))
	elif doors.w and p_pos.x <= ARENA.position.x + 22.0 and absf(p_pos.y - ARENA.get_center().y) < 74.0:
		_go(Vector2i(-1, 0), Vector2(ARENA.end.x - 44.0, ARENA.get_center().y))
	elif doors.e and p_pos.x >= ARENA.end.x - 22.0 and absf(p_pos.y - ARENA.get_center().y) < 74.0:
		_go(Vector2i(1, 0), Vector2(ARENA.position.x + 44.0, ARENA.get_center().y))


func _go(offset: Vector2i, spawn_at: Vector2) -> void:
	var next: Vector2i = current_room + offset
	if rooms.has(next):
		_enter_room(next, spawn_at, true)


func _check_portal() -> void:
	if not portal_active:
		return
	var portal_pos := Vector2(W * 0.5, ARENA.get_center().y)
	if p_pos.distance_to(portal_pos) <= 46.0:
		if floor_num < MAX_FLOOR:
			floor_num += 1
			floors_seen = maxi(floors_seen, floor_num)
			_start_floor(false)
		else:
			_finish(true)


func _clamp_pos(pos: Vector2, radius: float) -> Vector2:
	return Vector2(
		clampf(pos.x, ARENA.position.x + radius, ARENA.end.x - radius),
		clampf(pos.y, ARENA.position.y + radius, ARENA.end.y - radius))


# --------------------------------------------------------------------------
# Input (touch + mouse + Escape). Keyboard movement is polled in _process.
# --------------------------------------------------------------------------

func _to_game(screen_pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_pos


func _unhandled_input(event: InputEvent) -> void:
	if state != "play":
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		paused_menu = not paused_menu
		if paused_menu:
			move_vec = Vector2.ZERO
			touch_move_id = -1
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		_handle_touch(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == touch_move_id:
			touch_move_pos = _to_game(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos := _to_game(event.position)
		if paused_menu:
			if RESUME_RECT.has_point(pos):
				paused_menu = false
			elif QUIT_RECT.has_point(pos):
				quit_requested.emit()
		elif pos.distance_to(BTN_PAUSE) <= BTN_PAUSE_R:
			paused_menu = true
			move_vec = Vector2.ZERO
		get_viewport().set_input_as_handled()


func _handle_touch(e: InputEventScreenTouch) -> void:
	var pos := _to_game(e.position)
	if paused_menu:
		if e.pressed and RESUME_RECT.has_point(pos):
			paused_menu = false
		elif e.pressed and QUIT_RECT.has_point(pos):
			quit_requested.emit()
		return
	if e.pressed:
		if pos.distance_to(BTN_PAUSE) <= BTN_PAUSE_R:
			paused_menu = true
			move_vec = Vector2.ZERO
		elif pos.distance_to(BTN_ATTACK) <= BTN_ATTACK_R:
			_try_attack()
		elif pos.distance_to(BTN_DASH) <= BTN_DASH_R:
			_try_dash()
		elif touch_move_id == -1 and pos.x < W * 0.64:
			touch_move_id = e.index
			touch_move_origin = pos
			touch_move_pos = pos
	else:
		if e.index == touch_move_id:
			touch_move_id = -1
			touch_move_pos = touch_move_origin


# --------------------------------------------------------------------------
# Drawing entry point
# --------------------------------------------------------------------------

func _draw() -> void:
	if hero.is_empty():
		return
	DrawWorld.draw_room(self, self)
	DrawActors.draw_actors(self, self)
	if paused_menu:
		DrawActors.draw_pause(self, self)


# --------------------------------------------------------------------------
# Thin wrappers so combat, input and tests can call the rules in combat.gd
# --------------------------------------------------------------------------

func _aim_direction() -> Vector2:
	return Combat.aim_direction(self)


func _roll_damage() -> Dictionary:
	return Combat.roll_damage(self)


func _try_attack() -> void:
	Combat.try_attack(self)


func _try_dash() -> void:
	Combat.try_dash(self)


func _hit_enemy(e: Dictionary, amount: float, dir: Vector2, crit: bool = false) -> void:
	Combat.hit_enemy(self, e, amount, dir, crit)


func _update_enemies(delta: float) -> void:
	Combat.update_enemies(self, delta)


func _update_bullets(delta: float) -> void:
	Combat.update_bullets(self, delta)


func _update_pickups(delta: float) -> void:
	Combat.update_pickups(self, delta)


func _update_fx(delta: float) -> void:
	Combat.update_fx(self, delta)
