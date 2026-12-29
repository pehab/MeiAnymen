extends RefCounted

const Art = preload("res://game/art.gd")
const LIMIT := 45.0
const GOLD := 27.0
const SILVER := 34.0
const FINISH := 7800
const RED := Color("#ff664c")
const ICE := Color("#95eaff")
const HOOK := Vector2(3790, 226)
var elapsed := 0.0
var broken := false
var drop := -1.0
var ice := false
var safe := false
var flight := -1.0
var launch := 0.0
var crumble := -1.0
var door := 0.0
var passed := false
var reason := ""


static func medal(seconds: float, gold: float = GOLD, silver: float = SILVER) -> String:
	if seconds <= 0 or seconds > LIMIT:
		return ""
	return "Gold" if seconds <= gold else ("Silber" if seconds <= silver else "Bronze")


func green() -> bool:
	return fmod(elapsed, 4.0) < 2.5


func target(g) -> int:
	if flight >= 0:
		return -1
	var x: float = g.player.x
	match g.active_power:
		g.Power.TITAN:
			if not broken and x >= 600: return 0
		g.Power.FROST:
			if not ice and x >= 2110: return 1
		g.Power.THREAD:
			if not safe and x >= 3040 and x <= 3330: return 2
		g.Power.VOLT:
			if not safe and x >= 3040 and x <= 3330: return 3
			if not passed and x >= 5980 and x <= 6340: return 4
	return -1


func use_power(g) -> void:
	match target(g):
		0: broken = true
		1: ice = true
		2:
			if not green():
				_fail(g, "Der Haken war rot. Warte auf Grün.")
				return
			launch = g.player.x
			flight = 0
			g.thread_anchor = HOOK
		3: safe = true
		4: door = 3.8
		_: return
	g._pulse(g.player - Vector2(0, 70))
	g.marked = target(g)


func _fail(g, message: String) -> void:
	reason = message
	g._lose_life()
	g.escape_run.reason = message


func press_y() -> float:
	return 287 + 263 * (smoothstep(0.82,1.14,drop) - smoothstep(1.82,2.25,drop))


func step(g, dt: float, direction: float) -> void:
	if elapsed == 0 and direction <= 0:
		return
	elapsed += dt
	if elapsed > LIMIT:
		_fail(g, "Zeit abgelaufen.")
		return
	door = maxf(0, door - dt)
	if flight >= 0:
		flight = minf(1, flight + dt / 1.24)
		g.player.x = lerpf(launch,4370,smoothstep(0,1,flight))
		g.player.y = g.GROUND - 184*sin(PI*flight)
		if flight >= 1:
			flight = -1
			g.player.y = g.GROUND
		return
	var limit := FINISH
	if not broken:
		limit = 865
	elif not safe and g.player.x < 3340:
		limit = 3320
	elif not passed and door <= 0:
		limit = 6850
	var left := 4330 if not safe and g.player.x >= 4330 else 150
	var x := clampf(g.player.x + direction * g.SPEED * dt, left, limit)
	g.moving = x != g.player.x
	if direction != 0:
		g.facing = direction
	g.player.x = x
	if drop < 0 and x >= 1440:
		drop = 0
	if drop >= 0:
		drop += dt
		if absf(x - 1830) <= 94 and press_y() >= 442:
			_fail(g, "Die Last fiel. Warte vor dem Warnstreifen.")
			return
	if x > 2400 and x < 2800 and not ice:
		_fail(g, "Das Wasser war noch flüssig.")
		return
	if crumble < 0 and x >= 4700:
		crumble = 0
	if crumble >= 0:
		crumble += dt
		if x >= 4700 and x < 5260 and gone(int((x-4700)/80)):
			_fail(g, "Der Steg bricht. Lauf ohne Pause!")
			return
	if x >= 6910:
		passed = true
	if x >= FINISH:
		g.done = true
		g.last_time = snappedf(elapsed,0.01)
		if g.record_time <= 0 or g.last_time < g.record_time:
			g.record_time = g.last_time
		g._advance(4)
		g._show_menu(true)


func gone(i: int) -> bool:
	return crumble >= 1.05 + i * 0.32


func hint(x: float) -> String:
	if elapsed == 0:
		return ("Lauf los! 45 Sekunden bis zum Ausgang." if reason.is_empty() else reason + "  →  Neuer Lauf")
	if x >= FINISH: return "Geschafft!"
	if not broken: return "Der Weg ist versperrt!"
	if x < 1960: return "Achtung, die Last fällt!" if drop < 2.25 else "Jetzt durch!"
	if not ice: return "Der Kanal ist zu breit zum Springen."
	if x < 3340 and not safe: return "Volt für die Brücke oder Faden bei Grün."
	if flight >= 0: return "Über den Dächern!"
	if x < 5260: return "Der Steg bricht hinter dir weg. Weiterlaufen!"
	if door > 0 and not passed: return "Tor schließt in %.1f s" % door
	if not passed: return "Zurück zum Blitz!" if x > 6340 else "Öffne das Tor und lauf!"
	return "Ziel in Sicht!"


func draw(c) -> void:
	var left: float = c.camera_x
	Art.backdrop(c,left)
	c.draw_rect(Rect2(0,0,1280,720),Color(0.13,0.04,0.22,0.42))
	c.draw_set_transform(Vector2(-left,0))
	for i in range(int(left/320),int(left/320)+6):
		var x := i*320
		c.draw_rect(Rect2(x+10,330,92,220),Art.INK)
		c.draw_rect(Rect2(x+5,322,102,12),Art.SLATE)
		c.draw_circle(Vector2(x+56,314),9,RED if sin(elapsed*7)>0 else Art.GOLD)
		for j in 4:
			c.draw_rect(Rect2(x+24,350+j*37,62,8),Color("#bf795a"))
	for span in [Vector2(0,2400),Vector2(2800,3340),Vector2(4300,4700),Vector2(5260,8200)]:
		if span.y >= left and span.x <= left + 1280:
			Art._platform(c,span,left)
	if left < 2050:
		if not broken:
			for i in 3:
				c.draw_rect(Rect2(890,398+i*51,111,49),Art.INK)
				c.draw_rect(Rect2(895,402+i*51,101,41),Color("#be7555"))
			c.draw_polyline(PackedVector2Array([Vector2(954,400),Vector2(926,465),Vector2(966,476),Vector2(936,544)]),Art.GOLD,7)
		var y := press_y()
		c.draw_rect(Rect2(1736,180,188,370),Color(1,0.23,0.12,0.22 if drop<2.25 else 0.03))
		for x in [1770,1890]:
			c.draw_line(Vector2(x,0),Vector2(x,y-60),Art.INK,8)
		c.draw_rect(Rect2(1736,y-75,188,75),Art.INK)
		for j in 6:
			c.draw_line(Vector2(1746+j*30,y-8),Vector2(1766+j*30,y-65),Art.GOLD,14)
		c.draw_rect(Rect2(1700,545,258,10),RED if drop<2.25 else Art.MINT)
		_sign(c,1830,192,"!" if drop<2.25 else "→",RED if drop<2.25 else Art.MINT)
	if left < 2800 and left+1280 > 2400:
		c.plant._water(c,2400,2800,ice,false)
	if left < 4320 and left+1280 > 3000:
		c.plant._socket(c,3170,safe,3)
		Art._anchor(c,HOOK,true,green(),c.marked==2 and green(),elapsed)
		if not green():
			c.draw_arc(HOOK,16,0,TAU,32,RED,6)
		var remaining := (2.5-fmod(elapsed,4.0))/2.5 if green() else (4.0-fmod(elapsed,4.0))/1.5
		c.draw_rect(Rect2(3370,300,120,7),Art.INK)
		c.draw_rect(Rect2(3370,300,120*remaining,7),Art.MINT if green() else RED)
		_sign(c,3430,278,"LOS" if green() else "STOP",Art.MINT if green() else RED)
		c.draw_line(Vector2(3340,608),Vector2(4300,608),Art.INK,12)
		if safe:
			Art._platform(c,Vector2(3340,4300),left)
			c.draw_rect(Rect2(3340,545,960,8),Art.MINT)
	if left < 5300 and left+1280 > 4700:
		for i in 7:
			var age := maxf(0,crumble-1.05-i*0.32)
			var y := 550 + age*age*1100
			if y > 720: continue
			c.draw_rect(Rect2(4700+i*80,y,78,40),Art.INK)
			c.draw_rect(Rect2(4703+i*80,y,72,11),RED if crumble > 0.45+i*0.32 else Art.GOLD)
			c.draw_line(Vector2(4748+i*80,y),Vector2(4733+i*80,y+30),Art.SLATE,5)
	if left+1280 > 5940:
		c.plant._socket(c,6160,door>0 or passed,4)
		Art._gate(c,6880,float(door>0 or passed))
		c.draw_rect(Rect2(6770,320,220,15),Art.INK)
		c.draw_rect(Rect2(6770,320,220*door/3.8,15),Art.MINT)
		Art._workshop(c,7820,"ZIEL",Art.MINT,true,elapsed)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_rect(Rect2(38,147,1204,9),Art.INK)
	c.draw_rect(Rect2(38,147,1204*clampf(c.player.x/FINISH,0,1),9),Art.MINT)
	c.draw_rect(Rect2(38,159,1204*maxf(0,1-elapsed/LIMIT),6),RED if elapsed>35 else Art.GOLD)
	c.draw_set_transform(Vector2(-left,0))


func _sign(c, x: float, y: float, label: String, color: Color) -> void:
	c.draw_rect(Rect2(x-60,y-31,120,48),Art.INK)
	c.draw_string(ThemeDB.fallback_font,Vector2(x-58,y+4),label,HORIZONTAL_ALIGNMENT_CENTER,116,29,color)

static func draw_medal(badge: Control, seconds: float, gold: float = GOLD, silver: float = SILVER) -> void:
	var color := Color("#ffd059") if seconds <= gold else (Color("#c4ddf0") if seconds <= silver else Color("#dc9061"))
	var center := Vector2(badge.size.x*0.5, 37)
	for side in [-1,1]:
		badge.draw_line(center, center + Vector2(17*side,-32),Color("#499bc9"),13)
	badge.draw_circle(center,23,color)
	badge.draw_arc(center,19,0,TAU,36,color.darkened(0.28),2)
	var star := PackedVector2Array()
	for i in 10:
		star.append(center + Vector2.from_angle(i*PI/5 - PI/2)*(14 if i%2==0 else 7))
	badge.draw_colored_polygon(star,Art.INK)
