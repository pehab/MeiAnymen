extends RefCounted

const Art = preload("res://game/art.gd")
const Race = preload("res://game/escape.gd")
const GOLD := 24.0
const SILVER := 31.0
const END := 8660
const SKY := Color("#73c5df")
const CLOUD := Color("#ecfaff")
const PURPLE := Color("#cfa8ff")
const RED := Color("#ff785a")
const JUMPS := [2360, 4590, 8300]
var elapsed := 0.0
var reason := ""
var wall := false
var ice := false
var smashed := false
var charged := false
var field := false
var flight := -1.0
var route := -1
var start := 0.0
var floor_x := 150.0
var boost := 0.0


func tailwind() -> bool:
	return fmod(elapsed, 4.0) < 2.6


func hook_x() -> float:
	return 3680 + 300 * sin(elapsed * 1.8)


func in_reach() -> bool:
	return hook_x() < 3660


func target(g) -> int:
	if flight >= 0: return -1
	var x: float = g.player.x
	match g.active_power:
		g.Power.SHADOW:
			if not wall and x >= 490: return 0
			if charged and not field and x >= 6210: return 6
		g.Power.AERO:
			if x >= 1190 and x <= 1520: return 1
			if x >= 7110 and x <= 7450: return 7
		g.Power.FROST:
			if not ice and x >= 2740 and x <= 3080: return 2
		g.Power.THREAD:
			if not ice and x >= 2740 and x <= 3080: return 3
		g.Power.TITAN:
			if not smashed and x >= 4840: return 4
		g.Power.VOLT:
			if not field and absf(x - 5650) <= 165: return 5
	return -1


func use_power(g) -> void:
	var id := target(g)
	match id:
		0:
			wall = true
			floor_x = 920
			g.player.x = floor_x
		1, 7:
			if not tailwind():
				# The gust pushes the hero back onto the runway.
				g.player.x -= 155
				g.sound.play_event("wrong")
				return
			_launch(g, 0 if id == 1 else 2)
		2: ice = true
		3:
			if not in_reach():
				_fail(g,"Der Haken war zu weit weg. Achte auf Grün!")
				return
			g.thread_anchor = Vector2(hook_x(), 212)
			_launch(g,1)
		4: smashed = true
		5:
			charged = true
			boost = 4.6
		6:
			field = true
			floor_x = 6680
			g.player.x = floor_x
		_: return
	g._pulse(g.player - Vector2(0,65))
	g.marked = target(g)


func _launch(g, index: int) -> void:
	route = index
	start = g.player.x
	flight = 0


func _fail(g, message: String) -> void:
	reason = message
	g._lose_life()
	g.skyway.reason = message


func step(g, dt: float, direction: float) -> void:
	if elapsed == 0 and direction <= 0: return
	elapsed += dt
	if elapsed > Race.LIMIT:
		_fail(g,"Zeit abgelaufen.")
		return
	if flight >= 0:
		flight = minf(1, flight + dt / 1.45)
		g.player.x = lerpf(start,JUMPS[route],smoothstep(0,1,flight))
		g.player.y = g.GROUND - sin(PI*flight)*172
		if flight >= 1:
			floor_x = JUMPS[route] - 40
			g.player.y = g.GROUND
			flight = -1
		return
	boost = maxf(0,boost-dt)
	charged = boost > 0
	var limit := END
	if not wall: limit = 740
	elif floor_x < 2000: limit = 1500
	elif not smashed: limit = 5130
	elif not field: limit = 6480
	elif floor_x < 8000: limit = 7430
	var x := clampf(g.player.x + direction * g.SPEED * dt, floor_x, limit)
	g.moving = x != g.player.x
	if direction != 0: g.facing = direction
	g.player.x = x
	if not ice and x > 3080 and x < 4270:
		_fail(g,"Die Wolken tragen dich nicht.")
		return
	if x >= END:
		g.done = true
		g.sky_last = snappedf(elapsed,0.01)
		if g.sky_best <= 0 or g.sky_last < g.sky_best:
			g.sky_best = g.sky_last
		g._advance(4)
		g._show_menu(true)


func hint(x: float) -> String:
	if x >= END: return "Luftschiff erreicht!"
	if elapsed == 0:
		return "Lauf los! 45 Sekunden bis zum Luftschiff." if reason.is_empty() else reason
	if flight >= 0: return "Auf zum Luftschiff!"
	if not wall: return "Was hilft gegen die violette Wand?"
	if floor_x < 2000 or (field and floor_x < 8000):
		return "Rückenwind! Jetzt fliegen!" if tailwind() else "Gegenwind! Warte auf den grünen Pfeil."
	if x < 3080 and not ice: return "Frost baut eine Brücke. Der Haken spart Zeit."
	if not smashed: return "Zerbrich die Kisten vor dem Generator."
	if not field:
		if charged: return "Schnell durch das Kraftfeld!  %.1f s" % boost
		return "Zurück zum Generator!" if x > 5815 else "Der Generator braucht Strom."
	return "Zum Luftschiff!"


func draw(c) -> void:
	var left: float = c.camera_x
	var t: float = c.clock
	c.draw_rect(Rect2(0,0,1280,720),SKY)
	c.draw_circle(Vector2(1020-left*0.06,252),89,Color("#fff2bd"))
	for row in 2:
		for i in 9:
			var p := Vector2(fposmod(i*218-left*(0.1+row*0.18)+t*8,1800)-220,392+row*196+64*sin(i*7.7))
			var tint := Color("#bde4ed") if row==0 else CLOUD
			for j in 4:
				c.draw_circle(p+Vector2(j*62,22*sin(j*4)),91+12*j,tint)
	c.draw_set_transform(Vector2(-left,0))
	for span in [Vector2(0,1520),Vector2(2250,3080),Vector2(4270,7450),Vector2(8180,9050)]:
		if span.y >= left and span.x <= left+1280:
			Art._platform(c,span,left)
	for x in [780,6520]:
		if x < left-200 or x > left+1280: continue
		var open: bool = wall if x==780 else field
		c.draw_rect(Rect2(x-8,207,139,23),Art.INK)
		if not open:
			for i in 6:
				c.draw_rect(Rect2(x+i*21,230,17,320),Color(PURPLE,0.65+0.3*sin(t*5+i)))
		if x == 6520:
			c.draw_rect(Rect2(x-8,187,139,17),Art.INK)
			c.draw_rect(Rect2(x-8,187,139*boost/4.6,17),Art.MINT)
	for x in [1410,7330]:
		if x < left-150 or x > left+1280: continue
		var d := 1 if tailwind() else -1
		c.draw_rect(Rect2(x-8,280,16,270),Art.INK)
		c.draw_circle(Vector2(x,276),65,Art.INK)
		for j in 2:
			var a := Vector2(x+35*d-j*35*d,276)
			for side in [-1,1]:
				c.draw_line(a,a+Vector2(-24*d,side*27),Art.MINT if d>0 else RED,10)
		var phase := fmod(elapsed,4.0)
		var remaining := (2.6-phase)/2.6 if d>0 else (4.0-phase)/1.4
		c.draw_rect(Rect2(x-65,351,130,10),Art.INK)
		c.draw_rect(Rect2(x-65,351,130*remaining,10),Art.MINT if d>0 else RED)
		for j in 8:
			var p := Vector2(x+100+fposmod(225*t*d+j*94,610),320+j*24)
			c.draw_line(p,p+Vector2(60*d,-6),CLOUD,6)
	if left < 4490 and left+1280 > 2700:
		if ice:
			c.draw_rect(Rect2(3080,546,1190,31),Art.INK)
			c.draw_rect(Rect2(3080,546,1190,21),Race.ICE)
			for j in 22:
				c.draw_line(Vector2(3090+53*j,564),Vector2(3108+53*j,548),Color.WHITE,4)
		else:
			var hook: Vector2 = c.thread_anchor if flight>=0 and route==1 else Vector2(hook_x(),212)
			c.draw_line(Vector2(3300,178),Vector2(4050,178),Art.INK,14)
			c.draw_line(hook,Vector2(hook.x,178),Art.INK,10)
			c.draw_circle(hook,29,Art.INK)
			c.draw_arc(hook,18,0,TAU,32,Art.MINT if in_reach() else RED,8)
			c.escape_run._sign(c,3040,300,"LOS" if in_reach() else "STOP",Art.MINT if in_reach() else RED)
	if left < 5900 and left+1280 > 5150:
		if not smashed:
			for j in 2:
				var p := Vector2(5160,350+j*100)
				c.draw_rect(Rect2(p,Vector2(110,100)),Art.INK)
				c.draw_rect(Rect2(p+Vector2(6,6),Vector2(98,88)),Art.GOLD,false,7)
				c.draw_line(p,p+Vector2(107,97),Art.GOLD,7)
		c.plant._socket(c,5650,charged or field,5)
	if left+1280 > 8310:
		var p := Vector2(8650,305+sin(t*2)*6)
		c.draw_line(p+Vector2(-112,40),Vector2(8610,528),Art.INK,6)
		c.draw_line(p+Vector2(112,40),Vector2(8700,528),Art.INK,6)
		for j in range(-4,5):
			c.draw_circle(p+Vector2(43*j,0),101-4*j*j,Color("#cc5554") if j%2==0 else Art.GOLD)
		c.draw_rect(Rect2(8555,485,199,62),Art.INK)
		c.escape_run._sign(c,8650,515,"ZIEL",Art.MINT)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_rect(Rect2(38,147,1204,10),Art.INK)
	c.draw_rect(Rect2(38,147,1204*c.player.x/END,10),Art.MINT)
	c.draw_rect(Rect2(38,160,1204*maxf(0,1-elapsed/Race.LIMIT),6),RED if elapsed>35 else Art.GOLD)
	c.draw_set_transform(Vector2(-left,0))
