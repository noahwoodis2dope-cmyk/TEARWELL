extends RefCounted
## Tearwell remake - combat rules: player attacks, enemy AI, bullets, pickups.
## Every function works on the running game object (`g`), so the rules
## stay separate from the drawing code in draw_world.gd / draw_actors.gd.

static func aim_direction(g: Node2D) -> Vector2:
	var best: Dictionary = {}
	var best_d: float = 280.0 if g.p_ranged else 190.0
	for e in g.enemies:
		if e.hp <= 0.0:
			continue
		var dist: float = g.p_pos.distance_to(e.pos)
		if dist < best_d:
			best_d = dist
			best = e
	if not best.is_empty():
		var d: Vector2 = best.pos - g.p_pos
		if d.length() > 0.01:
			return d.normalized()
	if g.move_vec.length() > 0.1:
		return g.move_vec.normalized()
	return g.p_facing


static func roll_damage(g: Node2D) -> Dictionary:
	var amount: float = g.p_dmg * g.rng.randf_range(0.9, 1.1)
	var crit: bool = g.rng.randf() < g.p_crit
	if crit:
		amount *= 1.75
	return {"amount": amount, "crit": crit}


static func try_attack(g: Node2D) -> void:
	if g.atk_cd > 0.0 or g.p_hp <= 0.0 or g.state != "play":
		return
	g.atk_cd = g.ATTACK_TIME
	var aim: Vector2 = aim_direction(g)
	g.p_facing = aim
	g.swing_dir = aim
	g.swing_t = 0.16
	if g.p_ranged:
		var roll: Dictionary = roll_damage(g)
		g.bullets.append({
			"pos": g.p_pos + aim * 22.0, "vel": aim * 580.0, "dmg": float(roll.amount),
			"friendly": true, "r": 6.0, "life": 0.85, "color": g.hero.weapon_color, "crit": bool(roll.crit),
		})
	else:
		var reach: float = g.p_reach * 2.2 + 16.0
		var half_arc: float = g.p_arc * 0.55
		for e in g.enemies:
			if e.hp <= 0.0:
				continue
			var d: Vector2 = e.pos - g.p_pos
			var dist: float = d.length()
			if dist <= reach + float(e.r):
				var diff: float = 0.0 if dist < 1.0 else absf(wrapf(aim.angle() - d.angle(), -PI, PI))
				if diff <= half_arc:
					var roll: Dictionary = roll_damage(g)
					g._hit_enemy(e, float(roll.amount), d.normalized() if dist > 0.01 else aim, bool(roll.crit))


static func try_dash(g: Node2D) -> void:
	if g.dash_cd > 0.0 or g.dash_t > 0.0 or g.p_hp <= 0.0 or g.state != "play":
		return
	g.dash_dir = g.move_vec.normalized() if g.move_vec.length() > 0.1 else g.p_facing
	g.dash_t = g.DASH_TIME
	g.dash_cd = g.DASH_COOLDOWN
	g.invuln = maxf(g.invuln, 0.32)


static func hit_enemy(g: Node2D, e: Dictionary, amount: float, dir: Vector2, crit: bool = false) -> void:
	if e.hp <= 0.0:
		return
	e.hp = e.hp - amount
	e.flash = 0.12
	e.kb = dir * (120.0 if e.boss else 280.0)
	g._add_text(
		e.pos + Vector2(g.rng.randf_range(-10.0, 10.0), -float(e.r) - 10.0),
		str(int(round(amount))),
		Color("#ffd45a") if crit else Color("#f4efe0"),
		22 if crit else 17)


static func update_enemies(g: Node2D, delta: float) -> void:
	for e in g.enemies:
		if e.hp <= 0.0:
			continue
		e.anim += delta
		e.flash = maxf(0.0, float(e.flash) - delta)
		e.hit_cd = maxf(0.0, float(e.hit_cd) - delta)
		var to_p: Vector2 = g.p_pos - e.pos
		var dist: float = to_p.length()
		var dirv: Vector2 = to_p / dist if dist > 0.01 else Vector2.ZERO

		if e.boss:
			e.pos += dirv * float(e.spd) * delta
			e.cd -= delta
			if e.cd <= 0.0 and dist < 640.0:
				e.cd = 2.4
				var n := 10
				var a0: float = g.rng.randf() * TAU
				for i in range(n):
					var a: float = a0 + TAU * float(i) / float(n)
					g.bullets.append({
						"pos": e.pos, "vel": Vector2.from_angle(a) * 200.0, "dmg": float(e.dmg) * 0.75,
						"friendly": false, "r": 8.0, "life": 3.2, "color": Color("#ff5a4a"), "crit": false,
					})
		elif e.ranged:
			if dist > float(e.range) * 0.75:
				e.pos += dirv * float(e.spd) * delta
			elif dist < float(e.range) * 0.38:
				e.pos -= dirv * float(e.spd) * delta
			e.cd -= delta
			if e.cd <= 0.0 and dist < float(e.range) and dist > 30.0:
				e.cd = 1.9
				g.bullets.append({
					"pos": e.pos + dirv * (float(e.r) + 4.0), "vel": dirv * 330.0, "dmg": float(e.dmg),
					"friendly": false, "r": 7.0, "life": 2.2,
					"color": Color("#ffb0e0") if e.type == "acolyte" else Color("#ffe0a0"), "crit": false,
				})
		else:
			e.pos += dirv * float(e.spd) * delta

		e.pos = e.pos + e.kb * delta
		e.kb = e.kb.move_toward(Vector2.ZERO, 900.0 * delta)
		e.pos = g._clamp_pos(e.pos, float(e.r))

		if dist < float(e.r) + g.PLAYER_R and float(e.hit_cd) <= 0.0:
			e.hit_cd = 0.8
			g._hurt_player(float(e.dmg))

	var alive: Array = []
	for e in g.enemies:
		if e.hp > 0.0:
			alive.append(e)
		else:
			on_enemy_killed(g, e)
	g.enemies = alive


static func on_enemy_killed(g: Node2D, e: Dictionary) -> void:
	g.kills += 1
	var boss: bool = bool(e.boss)
	var amount: int = 1 + g.rng.randi() % 3 + (3 if boss else 0)
	g.pickups.append({"kind": "ivory", "pos": e.pos, "r": 8.0, "bob": 0.0, "amount": amount})
	if boss:
		g.pickups.append({"kind": "ivory", "pos": e.pos + Vector2(26.0, 6.0), "r": 8.0, "bob": 1.0, "amount": 3})
		g.pickups.append({"kind": "heart", "pos": e.pos + Vector2(-26.0, 4.0), "r": 10.0, "bob": 2.0, "amount": 18})
	elif g.rng.randf() < 0.12:
		g.pickups.append({"kind": "heart", "pos": e.pos + Vector2(18.0, 0.0), "r": 10.0, "bob": 0.0, "amount": 18})
	g._add_particles(e.pos, Color(e.body), 12 if boss else 7, 220.0, 0.45)


static func update_bullets(g: Node2D, delta: float) -> void:
	var keep: Array = []
	for b in g.bullets:
		b.life -= delta
		if float(b.life) <= 0.0:
			continue
		b.pos += b.vel * delta
		if not g.ARENA.grow(8.0).has_point(b.pos):
			continue
		var gone := false
		if b.friendly:
			for e in g.enemies:
				if e.hp > 0.0 and b.pos.distance_to(e.pos) <= float(e.r) + float(b.r):
					g._hit_enemy(e, float(b.dmg), Vector2(b.vel).normalized(), bool(b.crit))
					g._add_particles(b.pos, Color(b.color), 3, 120.0, 0.2)
					gone = true
					break
		else:
			if b.pos.distance_to(g.p_pos) <= g.PLAYER_R + float(b.r):
				g._hurt_player(float(b.dmg))
				gone = true
		if not gone:
			keep.append(b)
	g.bullets = keep


static func update_pickups(g: Node2D, delta: float) -> void:
	for p in g.pickups:
		p.bob += delta
		if p.kind != "relic":
			var d: float = p.pos.distance_to(g.p_pos)
			if d < 150.0 and d > 0.01:
				p.pos += (g.p_pos - p.pos).normalized() * 280.0 * delta
	var keep: Array = []
	for p in g.pickups:
		if p.kind == "relic" or p.pos.distance_to(g.p_pos) <= 34.0:
			if not collect(g, p):
				keep.append(p)
		else:
			keep.append(p)
	g.pickups = keep


static func collect(g: Node2D, p: Dictionary) -> bool:
	match p.kind:
		"ivory":
			g.ivory += int(p.amount)
			g._add_text(p.pos + Vector2(0.0, -14.0), "+%d ivory" % int(p.amount), Color("#ffd45a"), 15)
			return true
		"heart":
			if g.p_hp >= g.p_max_hp:
				return false
			g.hearts_taken += 1
			g._heal(float(p.amount))
			g._add_text(g.p_pos + Vector2(0.0, -30.0), "+%d life" % int(p.amount), Color("#ff8a8a"), 17)
			return true
		"relic":
			g.p_max_hp += 20.0
			g.p_hp = g.p_max_hp
			g._add_text(g.p_pos + Vector2(0.0, -34.0), "Relic: +20 max life", Color("#ffd45a"), 20)
			return true
	return true


static func update_fx(g: Node2D, delta: float) -> void:
	var keep_t: Array = []
	for t in g.fx_texts:
		t.t += delta
		if float(t.t) < 0.9:
			keep_t.append(t)
	g.fx_texts = keep_t
	var keep_p: Array = []
	for p in g.fx_parts:
		p.life -= delta
		if float(p.life) > 0.0:
			p.pos += p.vel * delta
			p.vel = Vector2(p.vel) * 0.92
			keep_p.append(p)
	g.fx_parts = keep_p
