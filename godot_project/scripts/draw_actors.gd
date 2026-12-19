extends RefCounted
## Tearwell remake - draws pickups, bullets, enemies, the hero, effects and HUD.

const Data = preload("res://scripts/data.gd")

static func _text(ci: CanvasItem, pos: Vector2, text: String, size: int = 18, color: Color = Color("#e8dcc0"),
		align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	ci.draw_string(font, pos, text, align, width, size, color)


static func draw_pickups(ci: CanvasItem, g: Node2D) -> void:
	for p in g.pickups:
		var bob: float = sin(float(p.bob) * 3.2) * 3.0
		var pos: Vector2 = Vector2(p.pos) + Vector2(0.0, bob)
		if p.kind == "ivory":
			ci.draw_colored_polygon(PackedVector2Array([
				pos + Vector2(0.0, -9.0), pos + Vector2(7.0, 0.0), pos + Vector2(0.0, 9.0), pos + Vector2(-7.0, 0.0)]),
				Color("#ffd45a"))
			ci.draw_colored_polygon(PackedVector2Array([
				pos + Vector2(0.0, -9.0), pos + Vector2(7.0, 0.0), pos + Vector2(0.0, 0.0)]), Color("#fff3c0"))
		elif p.kind == "heart":
			ci.draw_circle(pos + Vector2(-5.0, -3.0), 5.5, Color("#e0384a"))
			ci.draw_circle(pos + Vector2(5.0, -3.0), 5.5, Color("#e0384a"))
			ci.draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-10.0, -1.0), pos + Vector2(10.0, -1.0), pos + Vector2(0.0, 11.0)]), Color("#e0384a"))
			ci.draw_circle(pos + Vector2(-5.0, -4.0), 2.0, Color("#ff9aa6"))
		else:
			var t: float = g.run_time * 3.0
			ci.draw_circle(pos, 18.0, Color(1.0, 0.85, 0.4, 0.22 + 0.1 * sin(t)))
			var pts := PackedVector2Array()
			for i in range(8):
				var a: float = TAU * float(i) / 8.0 + t * 0.4
				var rad: float = 14.0 if i % 2 == 0 else 6.5
				pts.append(pos + Vector2.from_angle(a) * rad)
			ci.draw_colored_polygon(pts, Color("#ffd45a"))
			ci.draw_circle(pos, 4.0, Color("#fff6d0"))


static func draw_bullets(ci: CanvasItem, g: Node2D) -> void:
	for b in g.bullets:
		var pos: Vector2 = b.pos
		ci.draw_circle(pos, float(b.r) + 2.0, Color(0.0, 0.0, 0.0, 0.35))
		ci.draw_circle(pos, float(b.r), b.color)
		ci.draw_circle(pos, float(b.r) * 0.45, Color("#ffffff"))


static func draw_enemies(ci: CanvasItem, g: Node2D) -> void:
	for e in g.enemies:
		var pos: Vector2 = e.pos
		var r: float = e.r
		ci.draw_circle(pos + Vector2(0.0, r * 0.85), r * 0.9, Color(0.0, 0.0, 0.0, 0.3))
		var col: Color = e.body
		if e.flash > 0.0:
			col = col.lightened(0.6)
		ci.draw_circle(pos, r + 2.0, Color("#0d0810"))
		if e.boss:
			ci.draw_rect(Rect2(pos.x - r * 0.8, pos.y - r * 0.4, r * 1.6, r * 1.5), col)
			ci.draw_rect(Rect2(pos.x - r * 0.8, pos.y - r * 0.4, r * 1.6, 5.0), col.lightened(0.3))
			# Crown
			var cy: float = pos.y - r * 0.4
			ci.draw_colored_polygon(PackedVector2Array([
				Vector2(pos.x - r * 0.7, cy), Vector2(pos.x - r * 0.55, cy - 16.0), Vector2(pos.x - r * 0.35, cy - 6.0),
				Vector2(pos.x, cy - 20.0), Vector2(pos.x + r * 0.35, cy - 6.0), Vector2(pos.x + r * 0.55, cy - 16.0),
				Vector2(pos.x + r * 0.7, cy)]), Color("#ffd45a"))
		else:
			ci.draw_circle(pos, r, col)
			ci.draw_rect(Rect2(pos.x - r * 0.55, pos.y - r * 0.75, r * 1.1, r * 0.5), col.lightened(0.15))
			if e.type == "hound":
				ci.draw_colored_polygon(PackedVector2Array([
					Vector2(pos.x - r * 0.6, pos.y - r * 0.6), Vector2(pos.x - r * 0.9, pos.y - r * 1.3),
					Vector2(pos.x - r * 0.2, pos.y - r * 0.8)]), col.darkened(0.2))
				ci.draw_colored_polygon(PackedVector2Array([
					Vector2(pos.x + r * 0.6, pos.y - r * 0.6), Vector2(pos.x + r * 0.9, pos.y - r * 1.3),
					Vector2(pos.x + r * 0.2, pos.y - r * 0.8)]), col.darkened(0.2))
		# Eyes look at the player.
		var eye_dir: Vector2 = (g.p_pos - pos).normalized() if g.p_pos.distance_to(pos) > 1.0 else Vector2.DOWN
		var ex: Vector2 = eye_dir * r * 0.22
		var eye_col: Color = Color("#ff4a3a") if e.boss else Color("#1a1014")
		ci.draw_rect(Rect2(pos.x - r * 0.38 + ex.x, pos.y - r * 0.2 + ex.y, 4.0, 4.0), eye_col)
		ci.draw_rect(Rect2(pos.x + r * 0.16 + ex.x, pos.y - r * 0.2 + ex.y, 4.0, 4.0), eye_col)
		# Health bar once damaged.
		if e.hp < e.max_hp:
			var bw: float = 180.0 if e.boss else 36.0
			var by: float = pos.y - r - (26.0 if e.boss else 16.0)
			ci.draw_rect(Rect2(pos.x - bw * 0.5 - 2.0, by - 2.0, bw + 4.0, 10.0), Color("#0d0810"))
			ci.draw_rect(Rect2(pos.x - bw * 0.5, by, bw * clampf(e.hp / e.max_hp, 0.0, 1.0), 6.0), Color("#d8384a"))


static func draw_player(ci: CanvasItem, g: Node2D) -> void:
	if g.p_hp <= 0.0:
		return
	var body: Color = g.hero.body
	var flash: bool = g.hit_flash > 0.0
	if g.invuln > 0.0 and int(g.invuln * 24.0) % 2 == 0:
		body = Color(body.r, body.g, body.b, 0.45)
	if flash:
		body = Color("#ffffff")

	var f: Vector2 = g.p_facing
	ci.draw_circle(g.p_pos + Vector2(0.0, 20.0), 15.0, Color(0.0, 0.0, 0.0, 0.32))
	# legs and body
	ci.draw_rect(Rect2(g.p_pos.x - 11.0, g.p_pos.y - 6.0, 22.0, 26.0), body.darkened(0.12))
	ci.draw_rect(Rect2(g.p_pos.x - 11.0, g.p_pos.y - 6.0, 22.0, 26.0), body.darkened(0.35), false, 2.0)
	# head
	ci.draw_rect(Rect2(g.p_pos.x - 9.0, g.p_pos.y - 24.0, 18.0, 16.0), Color("#e8dcc0") if not flash else Color("#ffffff"))
	ci.draw_rect(Rect2(g.p_pos.x - 9.0, g.p_pos.y - 24.0, 18.0, 16.0), Color("#0d0810"), false, 2.0)
	# eyes
	ci.draw_rect(Rect2(g.p_pos.x - 6.0 + f.x * 3.0, g.p_pos.y - 18.0 + f.y * 2.0, 3.0, 3.0), Color("#1a1014"))
	ci.draw_rect(Rect2(g.p_pos.x + 3.0 + f.x * 3.0, g.p_pos.y - 18.0 + f.y * 2.0, 3.0, 3.0), Color("#1a1014"))

	var wcol: Color = g.hero.weapon_color
	var dir: Vector2 = g.swing_dir if g.swing_t > 0.0 else f
	if g.p_ranged:
		# Bow in front of the hero.
		var bow_c: Vector2 = g.p_pos + f * 22.0
		ci.draw_arc(bow_c, 12.0, f.angle() - 1.0, f.angle() + 1.0, 10, wcol, 4.0)
		ci.draw_line(bow_c + Vector2.from_angle(f.angle() - 1.0) * 12.0, bow_c + Vector2.from_angle(f.angle() + 1.0) * 12.0, Color("#e8dcc0"), 1.5)
		if g.swing_t > 0.0:
			ci.draw_arc(g.p_pos, 26.0, dir.angle() - 0.5, dir.angle() + 0.5, 8, Color(1, 1, 1, 0.4), 2.0)
	else:
		var reach: float = g.p_reach * 2.0 + 12.0
		if g.swing_t > 0.0:
			var half_arc: float = g.p_arc * 0.55
			ci.draw_arc(g.p_pos, reach, dir.angle() - half_arc, dir.angle() + half_arc, 14, Color(wcol.r, wcol.g, wcol.b, 0.85), 9.0)
			ci.draw_arc(g.p_pos, reach - 6.0, dir.angle() - half_arc, dir.angle() + half_arc, 14, Color(1, 1, 1, 0.35), 3.0)
		ci.draw_line(g.p_pos + dir * 12.0, g.p_pos + dir * reach, wcol, 6.0)
		ci.draw_line(g.p_pos + dir * 12.0, g.p_pos + dir * (12.0 + (reach - 12.0) * 0.4), Color("#6b4630"), 6.0)


static func draw_fx(ci: CanvasItem, g: Node2D) -> void:
	for p in g.fx_parts:
		var a: float = clampf(float(p.life) * 2.5, 0.0, 1.0)
		var col: Color = p.color
		var s: float = p.size
		ci.draw_rect(Rect2(float(p.pos.x) - s * 0.5, float(p.pos.y) - s * 0.5, s, s), Color(col.r, col.g, col.b, a))
	for t in g.fx_texts:
		var k: float = clampf(float(t.t) / 0.9, 0.0, 1.0)
		var col: Color = t.color
		var pos: Vector2 = Vector2(t.pos) + Vector2(0.0, -30.0 * k)
		_text(ci, pos, t.text, int(t.size), Color(col.r, col.g, col.b, 1.0 - k * k), HORIZONTAL_ALIGNMENT_CENTER, 160.0)


static func draw_hud(ci: CanvasItem, g: Node2D) -> void:
	# Health bar.
	var bar := Rect2(24.0, 22.0, 300.0, 22.0)
	ci.draw_rect(Rect2(bar.position.x - 3.0, bar.position.y - 3.0, bar.size.x + 6.0, bar.size.y + 6.0), Color("#0d0810"))
	ci.draw_rect(bar, Color("#3a1a22"))
	var ratio: float = clampf(g.p_hp / g.p_max_hp, 0.0, 1.0)
	ci.draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x * ratio, bar.size.y), Color("#c93a4a") if ratio > 0.3 else Color("#ff7a3a"))
	ci.draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x * ratio, 6.0), Color(1, 1, 1, 0.18))
	_text(ci, Vector2(bar.position.x + 8.0, bar.position.y + 17.0), "HP %d / %d" % [int(ceil(g.p_hp)), int(g.p_max_hp)], 16, Color("#f4efe0"))
	_text(ci, Vector2(24.0, 66.0), "%s  -  %s" % [g.hero.name, g.hero.weapon], 15, Color("#c9b98f"))

	# Floor title and room name.
	var r: Dictionary = g.rooms[g.current_room]
	var room_names := {"start": "Entrance", "fight": "Hall", "boss": "Boss", "rest": "Rest", "treasure": "Treasure"}
	_text(ci, Vector2(0.0, 34.0), "Floor %d  -  %s" % [g.floor_num, Data.FLOOR_NAMES[g.floor_num - 1]], 24, Color("#e8dcc0"), HORIZONTAL_ALIGNMENT_CENTER, g.W)
	_text(ci, Vector2(0.0, 58.0), str(room_names.get(r["type"], "")), 16, Color("#c9b98f"), HORIZONTAL_ALIGNMENT_CENTER, g.W)

	# Ivory and kills.
	_text(ci, Vector2(880.0, 34.0), "Ivory %d    Kills %d" % [g.ivory, g.kills], 18, Color("#ffd45a"), HORIZONTAL_ALIGNMENT_RIGHT, 290.0)

	# Boss hint.
	if g.portal_active:
		_text(ci, Vector2(0.0, 86.0), "The way down is open. Step into the portal.", 16, Color("#ffd45a"), HORIZONTAL_ALIGNMENT_CENTER, g.W)

	# On-screen controls (shown on phones and tablets).
	var show_touch: bool = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	if show_touch:
		ci.draw_circle(g.BTN_ATTACK, g.BTN_ATTACK_R + 4.0, Color(0.0, 0.0, 0.0, 0.35))
		ci.draw_circle(g.BTN_ATTACK, g.BTN_ATTACK_R, Color(0.72, 0.26, 0.26, 0.38))
		ci.draw_arc(g.BTN_ATTACK, g.BTN_ATTACK_R, 0.0, TAU, 36, Color(1, 0.9, 0.75, 0.7), 3.0)
		_text(ci, g.BTN_ATTACK + Vector2(-30.0, 7.0), "ATK", 22, Color("#f4efe0"), HORIZONTAL_ALIGNMENT_CENTER, 60.0)

		ci.draw_circle(g.BTN_DASH, g.BTN_DASH_R + 4.0, Color(0.0, 0.0, 0.0, 0.35))
		ci.draw_circle(g.BTN_DASH, g.BTN_DASH_R, Color(0.22, 0.42, 0.56, 0.42 if g.dash_cd <= 0.0 else 0.2))
		ci.draw_arc(g.BTN_DASH, g.BTN_DASH_R, 0.0, TAU, 28, Color(0.8, 0.92, 1.0, 0.7), 3.0)
		_text(ci, g.BTN_DASH + Vector2(-32.0, 6.0), "DASH", 16, Color("#f4efe0"), HORIZONTAL_ALIGNMENT_CENTER, 64.0)

		ci.draw_circle(g.BTN_PAUSE, g.BTN_PAUSE_R, Color(0.0, 0.0, 0.0, 0.45))
		ci.draw_arc(g.BTN_PAUSE, g.BTN_PAUSE_R, 0.0, TAU, 24, Color(0.9, 0.86, 0.75, 0.7), 2.5)
		ci.draw_rect(Rect2(g.BTN_PAUSE.x - 8.0, g.BTN_PAUSE.y - 10.0, 6.0, 20.0), Color("#f4efe0"))
		ci.draw_rect(Rect2(g.BTN_PAUSE.x + 2.0, g.BTN_PAUSE.y - 10.0, 6.0, 20.0), Color("#f4efe0"))

		if g.touch_move_id != -1:
			ci.draw_circle(g.touch_move_origin, 58.0, Color(1, 1, 1, 0.08))
			ci.draw_arc(g.touch_move_origin, 58.0, 0.0, TAU, 32, Color(1, 1, 1, 0.35), 2.0)
			var knob: Vector2 = g.touch_move_origin + (g.touch_move_pos - g.touch_move_origin).limit_length(46.0)
			ci.draw_circle(knob, 24.0, Color(1, 1, 1, 0.28))


static func draw_pause(ci: CanvasItem, g: Node2D) -> void:
	ci.draw_rect(Rect2(0.0, 0.0, g.W, g.H), Color(0.0, 0.0, 0.0, 0.68))
	_text(ci, Vector2(0.0, 260.0), "Paused", 64, Color("#e8dcc0"), HORIZONTAL_ALIGNMENT_CENTER, g.W)
	_text(ci, Vector2(0.0, 300.0), "Floor %d  -  Kills %d" % [g.floor_num, g.kills], 20, Color("#c9b98f"), HORIZONTAL_ALIGNMENT_CENTER, g.W)

	ci.draw_rect(g.RESUME_RECT, Color("#3a2a2e"))
	ci.draw_rect(g.RESUME_RECT, Color("#ffd45a"), false, 3.0)
	_text(ci, Vector2(g.RESUME_RECT.position.x, g.RESUME_RECT.position.y + 42.0), "RESUME", 28, Color("#f4efe0"), HORIZONTAL_ALIGNMENT_CENTER, g.RESUME_RECT.size.x)

	ci.draw_rect(g.QUIT_RECT, Color("#2a2024"))
	ci.draw_rect(g.QUIT_RECT, Color("#a09070"), false, 3.0)
	_text(ci, Vector2(g.QUIT_RECT.position.x, g.QUIT_RECT.position.y + 42.0), "QUIT TO MENU", 24, Color("#f4efe0"), HORIZONTAL_ALIGNMENT_CENTER, g.QUIT_RECT.size.x)


static func draw_actors(ci: CanvasItem, g: Node2D) -> void:
	draw_pickups(ci, g)
	draw_bullets(ci, g)
	draw_enemies(ci, g)
	draw_player(ci, g)
	draw_fx(ci, g)
	draw_hud(ci, g)
