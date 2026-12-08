extends RefCounted

const MINT := Color("#89ffe0")
const GOLD := Color("#ffd48e")
const INK := Color("#1a2440")
const SLATE := Color("#33496a")
const SKY_TOP := Color("#273e66")
const SKY_BOTTOM := Color("#eb9d83")


static func backdrop(canvas: Node2D, offset: float) -> void:
	for band in 20:
		var color := SKY_TOP.lerp(SKY_BOTTOM, float(band) / 19.0)
		canvas.draw_rect(Rect2(0, band * 36, 1280, 37), color)
	canvas.draw_circle(Vector2(1020 - offset * 0.04, 260), 93, Color("#f6aa8e"))
	canvas.draw_circle(Vector2(1020 - offset * 0.04, 260), 78, Color("#ffcd9a"))
	for index in 8:
		var x := fposmod(index * 225.0 - offset * 0.11, 1700.0) - 185.0
		var y := 202.0 + (index * 79 % 140)
		canvas.draw_rect(Rect2(x, y, 122, 7), Color("#e8a7a5"))
		canvas.draw_rect(Rect2(x + 32, y + 15, 140, 5), Color("#e8a7a5"))
	_skyline(canvas, offset * 0.20, 550.0, 98.0, Color("#746a89"), false)
	_skyline(canvas, offset * 0.37, 586.0, 139.0, Color("#4b527a"), true)
	canvas.draw_rect(Rect2(0, 582, 1280, 138), Color("#384468"))
	for index in 14:
		var x := fposmod(index * 109.0 - offset * 0.6, 1550.0) - 100
		var y := 598.0 + (index * 29 % 106)
		canvas.draw_rect(Rect2(x, y, 56, 2), Color("#61729b"))
	for index in 7:
		var star := Vector2(32.0 + (index * 213 % 1200), 165.0 + (index * 71 % 105))
		canvas.draw_circle(star, 1.8, Color("#ffdbc3"))


static func _skyline(canvas: Node2D, offset: float, base: float, pitch: float, color: Color, windows: bool) -> void:
	var first := int(offset / pitch)
	for index in range(first - 1, first + int(1280 / pitch) + 2):
		var x := index * pitch - offset
		var height := 47.0 + posmod(index * 53, 144)
		var y := base - height
		canvas.draw_rect(Rect2(x, y, pitch - 5, height), color)
		if posmod(index, 3) == 1:
			_poly(canvas, [Vector2(x - 7, y), Vector2(x + pitch * 0.47, y - 32),
				Vector2(x + pitch, y)], color)
		else:
			canvas.draw_rect(Rect2(x + 12, y - 14, pitch * 0.43, 16), color)
		if windows:
			for window in 6:
				var light := Color("#c38a75") if (index + window) % 4 == 0 else Color("#64678b")
				canvas.draw_rect(Rect2(x + 14 + (window % 3) * 29, y + 18 + 22 * (window / 3), 9, 6), light)


static func world(canvas: Node2D, offset: float, time: float, spans: Array,
		gate_progress: Array, gates: Array, targets: Array, marked: int) -> void:
	for area in spans.size():
		var span: Vector2 = spans[area]
		if span.y < offset or span.x > offset + 1280:
			continue
		_platform(canvas, span, offset)
		for index in 5:
			var x := span.x + 82 + index * 149
			if x < span.y - 75 and x > offset - 130 and x < offset + 1330:
				_prop(canvas, x, index + area, time)
	for i in 3:
		var x: float = [1015.0, 2155.0, 3558.0][i]
		if absf(x - offset - 640) < 730:
			_gate(canvas, x, gate_progress[i])
	for index in targets.size():
		var target: Dictionary = targets[index]
		var point: Vector2 = target.position
		if point.x < offset - 110 or point.x > offset + 1390:
			continue
		var ready: bool = target.kind == "lever" or gates[target.gate]
		_anchor(canvas, point, target.kind == "hook", ready, index == marked, time)
	if offset < 850:
		_workshop(canvas, 142, "WERKHOF", Color("#945b65"), false, time)
	if offset > 2900:
		_workshop(canvas, 4380, "WERKSTATT", Color("#327e83"), true, time)


static func _platform(canvas: Node2D, span: Vector2, offset: float) -> void:
	canvas.draw_rect(Rect2(span.x, 550, span.y - span.x, 111), INK)
	canvas.draw_rect(Rect2(span.x, 551, span.y - span.x, 61), SLATE)
	canvas.draw_rect(Rect2(span.x, 546, span.y - span.x, 8), Color("#ffc18e"))
	canvas.draw_rect(Rect2(span.x, 555, span.y - span.x, 4), Color("#647d9d"))
	var x := span.x + floorf(maxf(0, offset - span.x) / 65.0) * 65.0
	while x < minf(span.y, offset + 1280):
		var width := minf(60, span.y - x)
		canvas.draw_rect(Rect2(x, 567, width, 16), Color("#475e7c"))
		canvas.draw_rect(Rect2(x + 5, 592, maxf(0.0, width - 8), 4), Color("#597493"))
		x += 65


static func _prop(canvas: Node2D, x: float, index: int, time: float) -> void:
	if index % 3 == 0:
		canvas.draw_line(Vector2(x, 551), Vector2(x, 407), INK, 9.0)
		canvas.draw_line(Vector2(x, 407), Vector2(x + 38, 407), INK, 8.0)
		canvas.draw_circle(Vector2(x + 35, 428), 30, Color(1.0, 0.77, 0.45, 0.09))
		canvas.draw_rect(Rect2(x + 20, 410, 29, 28), Color("#ffbd80"))
		canvas.draw_rect(Rect2(x + 17, 404, 35, 8), INK)
		canvas.draw_line(Vector2(x + 20, 438), Vector2(x + 49, 438), INK, 5.0)
	elif index % 3 == 1:
		canvas.draw_rect(Rect2(x - 29, 511, 61, 39), INK)
		canvas.draw_rect(Rect2(x - 25, 515, 53, 32), Color("#946b69"))
		canvas.draw_line(Vector2(x - 24, 545), Vector2(x + 28, 517), Color("#c58a76"), 4)
	else:
		canvas.draw_rect(Rect2(x - 27, 530, 54, 20), Color("#5a4a6b"))
		for leaf in 5:
			var to := Vector2(x - 23.0 + leaf * 11.0, 507.0 + sin(time * 2.0 + leaf) * 4)
			canvas.draw_line(Vector2(x, 535), to, Color("#62a59c"), 6, true)
			canvas.draw_circle(to, 5, Color("#7dcaaf"))


static func _workshop(canvas: Node2D, x: float, name: String, color: Color, exit: bool, time: float) -> void:
	canvas.draw_rect(Rect2(x - 80, 391, 177, 154), INK)
	canvas.draw_rect(Rect2(x - 74, 396, 165, 149), color)
	_poly(canvas, [Vector2(x - 102, 403), Vector2(x + 6, 345), Vector2(x + 114, 403)], INK)
	_poly(canvas, [Vector2(x - 81, 397), Vector2(x + 6, 353), Vector2(x + 95, 397)], Color("#ed9479"))
	canvas.draw_rect(Rect2(x - 40, 454, 92, 96), INK)
	canvas.draw_rect(Rect2(x - 32, 465, 76, 80), Color("#405673"))
	canvas.draw_rect(Rect2(x - 67, 412, 150, 31), INK)
	canvas.draw_string(ThemeDB.fallback_font, Vector2(x - 58, 434), name, HORIZONTAL_ALIGNMENT_CENTER, 132, 17, GOLD)
	if exit:
		canvas.draw_circle(Vector2(x + 6, 497), 10 + sin(time * 4.0) * 2, MINT)
	else:
		canvas.draw_rect(Rect2(x - 29, 472, 69, 25), Color("#ffc88d"))


static func _gate(canvas: Node2D, x: float, lift: float) -> void:
	canvas.draw_rect(Rect2(x - 29, 385, 58, 167), INK)
	canvas.draw_rect(Rect2(x - 23, 392, 46, 159), Color("#6a5d7d"))
	canvas.draw_rect(Rect2(x - 16, 402, 32, 148), Color("#283c58"))
	var height := 142 * (1.0 - lift)
	if height > 0.4:
		canvas.draw_rect(Rect2(x - 16, 406, 32, height), Color("#b67569"))
		for index in 6:
			var y := 407.0 + index * 24.0
			if y < 406 + height:
				canvas.draw_rect(Rect2(x - 16, y, 32, 4), Color("#e29b7a"))
	canvas.draw_circle(Vector2(x, 397), 6.0, MINT if lift > 0.85 else GOLD)


static func _anchor(canvas: Node2D, point: Vector2, hook: bool, ready: bool, active: bool, time: float) -> void:
	if hook:
		canvas.draw_line(point - Vector2(0, 100), point, INK, 7)
		canvas.draw_line(point - Vector2(74, 103), point + Vector2(74, -103), SLATE, 14)
	else:
		canvas.draw_line(point + Vector2(0, 147), point, INK, 7)
		canvas.draw_line(point + Vector2(0, 38), point, Color("#b17982"), 4)
	if active:
		canvas.draw_circle(point, 28.0 + sin(time * 7.0) * 3, Color(0.48, 1.0, 0.82, 0.2))
		canvas.draw_arc(point, 24.0, 0, TAU, 28, MINT, 2, true)
	canvas.draw_circle(point, 14.0, INK)
	canvas.draw_arc(point, 10.0, 0, TAU, 24, MINT if ready else Color("#927a96"), 4, true)
	canvas.draw_circle(point - Vector2(3, 4), 2.4, Color("#fff1cc"))


static func hero(canvas: Node2D, foot: Vector2, time: float, other: bool, moving: bool,
		facing: float, powered: bool, swinging: bool = false) -> void:
	var bob := sin(time * (16.0 if moving else 4.0)) * (2.5 if moving else 1.0)
	var stride := sin(time * 17.0) * 12.0 if moving else 0.0
	var p := foot + Vector2(0, bob)
	var suit := Color("#f1a37c") if other else Color("#71cbb8")
	var shade := Color("#a65d79") if other else Color("#3d7188")
	var mask := Color("#754d78") if other else Color("#274871")
	var cape_tip := Vector2(-facing * (34.0 if moving or swinging else 22.0), -25.0 + bob * 2)
	_poly(canvas, [p + Vector2(-facing * 10, -70), p + Vector2(facing * 12, -55), p + cape_tip, p + cape_tip - Vector2(5, 19)], shade)
	for index in 2:
		var sign_value := -1.0 if index == 0 else 1.0
		var boot := foot + Vector2(sign_value * 9 + stride * sign_value, -4 - maxf(0, stride * sign_value) * 0.4)
		canvas.draw_line(p + Vector2(sign_value * 8, -34), boot, INK, 14, true)
		canvas.draw_circle(boot + Vector2(facing * 3, 0), 7, INK)
	canvas.draw_rect(Rect2(p + Vector2(-17, -72), Vector2(34, 41)), INK)
	canvas.draw_rect(Rect2(p + Vector2(-13, -69), Vector2(26, 34)), suit)
	var hand := p + Vector2(facing * (32 if swinging else 22), -70 if swinging else -47)
	canvas.draw_line(p + Vector2(facing * 10, -66), hand, INK, 11, true)
	canvas.draw_circle(hand, 5, suit)
	var head := p + Vector2(0, -89)
	canvas.draw_circle(head, 23, INK)
	canvas.draw_circle(head, 19.5, Color("#f9bb95"))
	canvas.draw_circle(head + Vector2(0, -9), 15.0, mask)
	canvas.draw_rect(Rect2(head + Vector2(-18, -5), Vector2(36, 11)), mask)
	canvas.draw_circle(head + Vector2(facing * 10, 0), 3.2, Color("#eafff6"))
	canvas.draw_circle(head - Vector2(facing * 2, 0), 2.7, Color("#eafff6"))
	var badge := p + Vector2(0, -57)
	_poly(canvas, [badge + Vector2(0, -7), badge + Vector2(7, 0),
		badge + Vector2(0, 7), badge + Vector2(-7, 0)], MINT if powered else Color("#fff0ba"))


static func orb(canvas: Node2D, center: Vector2, time: float, color: Color) -> void:
	var radius := 14.0 + sin(time * 5.0) * 2.0
	canvas.draw_circle(center, radius * 2.1, Color(color, 0.15))
	canvas.draw_arc(center, radius * 1.47, time * 1.6, time * 1.6 + 4.4, 25, color, 2, true)
	canvas.draw_circle(center, radius + 3, INK)
	canvas.draw_circle(center, radius, color)
	canvas.draw_circle(center - Vector2(4, 5), radius * 0.33, Color("#ffffe5"))


static func thread(canvas: Node2D, start: Vector2, end: Vector2) -> void:
	canvas.draw_line(start, end, Color("#2f7b86"), 8.0, true)
	canvas.draw_line(start, end, MINT, 3.0, true)


static func spark(canvas: Node2D, origin: Vector2, t: float) -> void:
	for index in 7:
		var ray := Vector2.RIGHT.rotated(TAU * index / 7.0)
		var head := origin + ray * (10.0 + t * 38.0)
		canvas.draw_line(head, head + ray * 7.0, Color(MINT, 1.0 - t), 2.5, true)


static func controls(canvas: Node2D, ready: bool) -> void:
	for index in 3:
		var center: Vector2 = [Vector2(72, 633), Vector2(180, 633), Vector2(1195, 633)][index]
		var color := MINT if index == 2 and ready else Color("#8ab7ce")
		canvas.draw_circle(center, 51, Color("#172943"))
		canvas.draw_circle(center, 47, color)
		canvas.draw_circle(center, 41, color.darkened(0.12))
		if index < 2:
			var direction := -1.0 if index == 0 else 1.0
			_poly(canvas, [center + Vector2(direction * 16, 0),
				center + Vector2(-direction * 10, -15), center + Vector2(-direction * 10, 15)], INK)


static func _poly(canvas: Node2D, points: Array, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array(points), color)
