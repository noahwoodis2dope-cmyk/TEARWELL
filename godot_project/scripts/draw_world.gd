extends RefCounted
## Tearwell remake - draws the room: floor tiles, walls, doors, portal.

const Data = preload("res://scripts/data.gd")


static func _hash01(i: int, j: int) -> float:
	var n: float = sin(float(i) * 127.1 + float(j) * 311.7) * 43758.5453
	return n - floor(n)


static func _text(ci: CanvasItem, pos: Vector2, text: String, size: int = 18, color: Color = Color("#e8dcc0"),
		align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	ci.draw_string(font, pos, text, align, width, size, color)


static func draw_room(ci: CanvasItem, g: Node2D) -> void:
	var theme: Array = Data.THEMES[Data.FLOOR_THEMES[g.floor_num - 1]]
	var base: Color = theme[0]
	var bone: Color = theme[1]
	var glow: Color = theme[2]
	var moss: Color = theme[3]
	var r: Dictionary = g.rooms[g.current_room]
	var doors: Dictionary = r["doors"]

	ci.draw_rect(Rect2(0.0, 0.0, g.W, g.H), Color("#120c14"))

	# Floor tiles with a little noise, inside the arena.
	var cols: int = int(ceil(g.ARENA.size.x / float(g.TILE)))
	var rows: int = int(ceil(g.ARENA.size.y / float(g.TILE)))
	for j in range(rows):
		for i in range(cols):
			var px: float = g.ARENA.position.x + float(i * g.TILE)
			var py: float = g.ARENA.position.y + float(j * g.TILE)
			var w: float = minf(float(g.TILE), g.ARENA.end.x - px)
			var h: float = minf(float(g.TILE), g.ARENA.end.y - py)
			var v: float = _hash01(i, j)
			var col: Color = base.darkened(0.28 - 0.22 * v)
			ci.draw_rect(Rect2(px, py, w, h), col)
			ci.draw_rect(Rect2(px, py, w, 2.0), base.lightened(0.12))
			ci.draw_rect(Rect2(px, py + h - 2.0, w, 2.0), base.darkened(0.45))
			if v > 0.80:
				ci.draw_rect(Rect2(px + 8.0, py + 10.0, 18.0, 4.0), moss.darkened(0.1))
				ci.draw_rect(Rect2(px + 14.0, py + 18.0, 10.0, 4.0), moss.darkened(0.2))
			elif v < 0.06:
				ci.draw_rect(Rect2(px + 18.0, py + 16.0, 10.0, 10.0), base.darkened(0.5))

	# Glow rune on the floor in the middle of the room.
	var c: Vector2 = g.ARENA.get_center()
	var rune: Color = Color(glow.r, glow.g, glow.b, 0.22)
	ci.draw_arc(c, 58.0, 0.0, TAU, 40, rune, 3.0)
	ci.draw_arc(c, 44.0, 0.0, TAU, 32, rune, 2.0)
	for i in range(6):
		var a: float = TAU * float(i) / 6.0
		var p1: Vector2 = c + Vector2.from_angle(a) * 16.0
		var p2: Vector2 = c + Vector2.from_angle(a) * 44.0
		ci.draw_line(p1, p2, rune, 2.0)

	# Walls: dark stone with bone bricks.
	var top := Rect2(0.0, 0.0, g.W, g.ARENA.position.y)
	var bottom := Rect2(0.0, g.ARENA.end.y, g.W, g.H - g.ARENA.end.y)
	var left := Rect2(0.0, g.ARENA.position.y, g.ARENA.position.x, g.ARENA.size.y)
	var right := Rect2(g.ARENA.end.x, g.ARENA.position.y, g.W - g.ARENA.end.x, g.ARENA.size.y)
	for wall in [top, bottom, left, right]:
		ci.draw_rect(wall, Color("#1b121d"))
	var brick := bone.darkened(0.25)
	var brick_hi := bone.lightened(0.25)
	for bx in range(0, int(g.W), 40):
		ci.draw_rect(Rect2(float(bx) + 6.0, 26.0, 26.0, 14.0), brick)
		ci.draw_rect(Rect2(float(bx) + 6.0, 26.0, 26.0, 4.0), brick_hi)
		ci.draw_rect(Rect2(float(bx) + 12.0, 58.0, 22.0, 12.0), brick.darkened(0.15))
		ci.draw_rect(Rect2(float(bx) + 6.0, g.ARENA.end.y + 16.0, 28.0, 14.0), brick)
		ci.draw_rect(Rect2(float(bx) + 14.0, g.ARENA.end.y + 42.0, 22.0, 12.0), brick.darkened(0.15))
	for by in range(int(g.ARENA.position.y), int(g.ARENA.end.y), 40):
		ci.draw_rect(Rect2(8.0, float(by) + 6.0, 18.0, 14.0), brick)
		ci.draw_rect(Rect2(30.0, float(by) + 22.0, 16.0, 12.0), brick.darkened(0.15))
		ci.draw_rect(Rect2(g.W - 28.0, float(by) + 6.0, 18.0, 14.0), brick)
		ci.draw_rect(Rect2(g.W - 48.0, float(by) + 22.0, 16.0, 12.0), brick.darkened(0.15))

	# Doors: an open gap in the wall when the room is cleared.
	var gap_col: Color = base.darkened(0.32)
	if r["cleared"]:
		if doors.n:
			ci.draw_rect(Rect2(g.W * 0.5 - 46.0, 0.0, 92.0, g.ARENA.position.y), gap_col)
			ci.draw_rect(Rect2(g.W * 0.5 - 46.0, 0.0, 6.0, g.ARENA.position.y), glow)
			ci.draw_rect(Rect2(g.W * 0.5 + 40.0, 0.0, 6.0, g.ARENA.position.y), glow)
		if doors.s:
			ci.draw_rect(Rect2(g.W * 0.5 - 46.0, g.ARENA.end.y, 92.0, g.H - g.ARENA.end.y), gap_col)
			ci.draw_rect(Rect2(g.W * 0.5 - 46.0, g.ARENA.end.y, 6.0, g.H - g.ARENA.end.y), glow)
			ci.draw_rect(Rect2(g.W * 0.5 + 40.0, g.ARENA.end.y, 6.0, g.H - g.ARENA.end.y), glow)
		if doors.w:
			ci.draw_rect(Rect2(0.0, g.ARENA.get_center().y - 46.0, g.ARENA.position.x, 92.0), gap_col)
			ci.draw_rect(Rect2(0.0, g.ARENA.get_center().y - 46.0, g.ARENA.position.x, 6.0), glow)
			ci.draw_rect(Rect2(0.0, g.ARENA.get_center().y + 40.0, g.ARENA.position.x, 6.0), glow)
		if doors.e:
			ci.draw_rect(Rect2(g.ARENA.end.x, g.ARENA.get_center().y - 46.0, g.W - g.ARENA.end.x, 92.0), gap_col)
			ci.draw_rect(Rect2(g.ARENA.end.x, g.ARENA.get_center().y - 46.0, g.W - g.ARENA.end.x, 6.0), glow)
			ci.draw_rect(Rect2(g.ARENA.end.x, g.ARENA.get_center().y + 40.0, g.W - g.ARENA.end.x, 6.0), glow)

	if g.portal_active:
		var t: float = g.run_time
		var pp := Vector2(g.W * 0.5, c.y)
		ci.draw_circle(pp, 42.0 + sin(t * 3.0) * 3.0, Color(glow.r, glow.g, glow.b, 0.25))
		ci.draw_arc(pp, 36.0, t, t + TAU * 0.8, 28, glow, 5.0)
		ci.draw_arc(pp, 24.0, -t * 1.4, -t * 1.4 + TAU * 0.65, 24, Color("#ffffff"), 3.0)
		ci.draw_circle(pp, 12.0, Color(0.02, 0.02, 0.05, 0.9))
