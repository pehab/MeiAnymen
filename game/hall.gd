extends RefCounted

const Art = preload("res://game/art.gd")
const STOPS := [150.0, 1150.0, 2240.0, 3200.0, 4140.0]
const SWITCHES := [1280, 1540, 1800]
const ORDER := [1, 0, 2]
const BOXES := [650, 3370, 3780]
const PADS := [850, 3520, 3640]
const RED := Color("#ff6967")
const BLUE := Color("#65cbff")
var strong := false
var boxes := [false, false, false]
var progress := 0
var mistake := 0.0
var time := 0.0
var riding := false


func restore(stage: int, unlocked: bool) -> void:
	strong = unlocked or stage >= 1
	boxes = [stage >= 1, stage >= 4, stage >= 4]
	progress = 3 if stage >= 2 else 0
	time = 0
	riding = false
	mistake = 0


func ferry() -> float:
	return 2510.0 + 420.0 * smoothstep(0.0, 1.0, (1.0 - cos(time * 1.45)) * 0.5)


func press_y() -> float:
	var phase := fmod(time, 4.5)
	return 325.0 + 225.0 * (smoothstep(2.6, 3.1, phase) - smoothstep(3.75, 4.4, phase))


func target(x: float, titan: bool) -> int:
	for i in 3:
		if titan and strong and not boxes[i] and absf(x - BOXES[i]) <= 100:
			return i
		if not titan and progress < 3 and absf(x - SWITCHES[i]) <= 108:
			return 3 + i
	return -1


func use_power(g) -> void:
	var id: int = g._active_target()
	if id < 0:
		return
	if id < 3:
		boxes[id] = true
		g._pulse(Vector2(PADS[id], 507))
	else:
		g.thread_anchor = Vector2(SWITCHES[id - 3], 362)
		g.thread_flash = 0.32
		if ORDER[progress] == id - 3:
			progress += 1
			mistake = 0
			g._pulse(g.thread_anchor)
		else:
			progress = 0
			mistake = 0.65
			g.sound.play_event("wrong")
	g.marked = g._active_target()


func step(g, dt: float, direction: float) -> void:
	var previous := ferry()
	time += dt
	mistake = maxf(0, mistake - dt)
	var x: float = g.player.x
	if direction != 0:
		g.facing = direction
		g.moving = true
	x += direction * g.SPEED * dt
	if riding:
		x += ferry() - previous
	if not strong and x >= 430:
		strong = true
		g._save_game()
		g._pulse(Vector2(452, 470))
	if not boxes[0]:
		x = minf(x, 615)
	elif progress < 3:
		x = minf(x, 2050)
	elif boxes.has(false):
		x = minf(x, 3990)
	var previous_x: float = g.player.x
	g.player.x = clampf(x, 48.0 if g.checkpoint == 0 else STOPS[g.checkpoint], 4900)
	g.hall_watch.step(g,dt,previous_x)
	x = g.player.x
	riding = x > 2420 and x < 3020 and absf(x - ferry()) <= 94
	if x > 2420 and x < 3020 and not riding:
		g._fall()
		return
	if absf(x - 4470) < 82 and press_y() >= 442:
		g._lose_life()
		return
	if g.checkpoint < 4 and x >= STOPS[g.checkpoint + 1]:
		g._advance(g.checkpoint + 1)
	if x >= 4830:
		g._enter_plant()


func hint(x: float) -> String:
	if not strong:
		return "Titan wartet mit der Kraftkugel."
	if not boxes[0]:
		return "Wo muss die Kiste hin, damit das Tor offen bleibt?"
	if progress < 3:
		return "Welche Reihenfolge zeigt die Leitung?" if mistake <= 0 else "Die Ringe sind zurückgesetzt. Versuche es noch mal."
	if x < 3020:
		return "Beobachte den Steg. Du kannst darauf stehen bleiben."
	if boxes.has(false):
		return "Ein Tor, zwei Leitungen. Was fehlt noch?"
	return "Beobachte die Presse. Wann ist der Weg frei?" if x < 4552 else "Zum Ausgang!"


func draw(c) -> void:
	var offset: float = c.camera_x
	c.draw_rect(Rect2(offset, 0, 1280, 720), Color("#101d32"))
	for i in range(int(offset / 260), int(offset / 260) + 6):
		var x := i * 260
		c.draw_rect(Rect2(x + 10, 168, 238, 390), Color("#223951"))
		c.draw_rect(Rect2(x + 16, 177, 226, 360), Color("#192d46"))
		for j in 3:
			c.draw_rect(Rect2(x + 32 + j * 69, 195, 59, 112), Color("#345675"))
		var hub := Vector2(x + 128, 274)
		for j in 6:
			c.draw_line(hub, hub + Vector2.from_angle(time * 0.6 + j * TAU / 6) * 55, Art.INK, 17)
		c.draw_arc(hub, 60, 0, TAU, 32, Art.INK, 10)
		c.draw_circle(hub, 10, Art.SLATE)
		c.draw_rect(Rect2(x + 84, 157, 90, 6), BLUE)
	for span in [Vector2(0, 2420), Vector2(3020, 5110)]:
		Art._platform(c, span, offset)
	c.draw_set_transform(Vector2(292 - offset, 550), 0, Vector2(1.34, 1.18))
	Art.hero(c, Vector2.ZERO, time, true, false, 1, true)
	c.draw_rect(Rect2(-23, -68, 46, 16), Art.GOLD)
	c.draw_set_transform(Vector2(-offset, 0))
	c.draw_string(ThemeDB.fallback_font, Vector2(259, 390), "TITAN", 0, -1, 21, Art.GOLD)
	if not strong:
		Art.orb(c, Vector2(452, 470 + sin(time * 5) * 7), time, Art.GOLD)
	for i in 3:
		var pad: int = PADS[i]
		var gate := 1040 if i == 0 else 4020
		var color := Art.MINT if boxes[i] else Art.GOLD
		var y := 580 + i * 13
		c.draw_polyline(PackedVector2Array([Vector2(pad, 548),Vector2(pad,y),Vector2(gate,y),Vector2(gate,520)]),color,4)
		c.draw_rect(Rect2(pad - 50, 539, 100, 11), color)
		var bx: int = pad if boxes[i] else BOXES[i]
		c.draw_rect(Rect2(bx - 42, 459, 84, 82), Art.INK)
		c.draw_rect(Rect2(bx - 37, 464, 74, 72), Color("#aa6349"))
		c.draw_rect(Rect2(bx - 33, 468, 66, 64), color, false, 4)
		if boxes[i]:
			c.draw_circle(Vector2(bx,500), 11, color)
		else:
			var d := signi(pad - bx)
			for side in [-1, 1]:
				c.draw_line(Vector2(bx - 11*d, 500 + side*17), Vector2(bx + 10*d, 500), color, 7)
	Art._gate(c, 1040, float(boxes[0]))
	Art._gate(c, 2080, float(progress == 3))
	Art._gate(c, 4020, float(not boxes.has(false)))
	for i in 3:
		var x: int = SWITCHES[i]
		var color := RED if mistake > 0 else (Art.MINT if ORDER.find(i) < progress else Art.GOLD)
		c.draw_line(Vector2(x, 362), Vector2(x, 231), color, 4)
		c.draw_line(Vector2(x, 231), Vector2(2080, 231), color, 4)
		Art._anchor(c, Vector2(x,362), false, c.marked == i + 3, ORDER.find(i) < progress, time)
		_dots(c, Vector2(x,305), i + 1, color)
		for start in [1280, 1800]:
			_dots(c, Vector2(start + (i-1)*94, 195), ORDER[i] + 1, Art.MINT if progress > i else Art.GOLD)
	c.draw_line(Vector2(2420, 580), Vector2(3020, 580), Art.SLATE, 7)
	c.draw_rect(Rect2(ferry()-94, 550, 188, 35), BLUE)
	c.draw_rect(Rect2(ferry()-85, 556, 170, 22), Art.SLATE)
	var bottom := press_y()
	var alarm := fmod(time,4.5) >= 1.7 and fmod(time,4.5) < 4.4
	c.draw_rect(Rect2(4388, 320, 164, 230), Color(1,0.2,0.2,0.24 if alarm else 0.08))
	c.draw_rect(Rect2(4440, 155, 60, bottom - 185), Art.SLATE)
	c.draw_rect(Rect2(4388, bottom - 53, 164, 53), Art.INK)
	for i in 6:
		c.draw_line(Vector2(4400+i*26,bottom-7), Vector2(4415+i*26,bottom-45), RED if alarm else Art.GOLD, 12)
	c.draw_circle(Vector2(4470, 213), 21, RED if alarm else Art.MINT)
	Art._workshop(c, 4850, "AUSGANG", BLUE, true, time)


func _dots(c, center: Vector2, count: int, color: Color) -> void:
	c.draw_rect(Rect2(center - Vector2(40,18), Vector2(80,36)), Art.INK)
	for j in count:
		c.draw_circle(center + Vector2((j - (count-1)*0.5)*21,0), 7, color)
