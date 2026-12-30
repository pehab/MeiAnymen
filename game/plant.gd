extends RefCounted

const Art = preload("res://game/art.gd")
const ICE := Color("#89e4ff")
const VOLT := Color("#ffe353")
const HOT := Color("#ff695b")
const STOPS := [150, 1000, 1870, 3120, 4700]
const PANELS := [2020, 4850]
# Bit 0 is the leftmost lamp. Each switch flips itself and direct neighbours.
const MASKS := [0b0011, 0b0111, 0b1110, 0b1100]
const GOALS := [0b1111, 0b0101]
const SPACING := 174
const INK := Art.INK
var frost := false
var volt := false
var bridge := false
var powered := false
var lights := [0, 0]
var isolated := false
var frozen := false
var battery := false
var gate := false
var slide := 0.0


func restore(stage: int) -> void:
	frost = frost or stage >= 1
	volt = volt or stage >= 2
	bridge = stage >= 1
	powered = stage >= 2
	lights = [GOALS[0] if stage >= 3 else 0, 0]
	isolated = stage >= 4
	frozen = isolated
	battery = isolated
	gate = isolated
	slide = float(battery)


func step(g, dt: float, direction: float) -> void:
	slide = move_toward(slide, float(battery), dt * 1.4)
	if direction != 0:
		g.facing = direction
		g.moving = true
	var limit := 5850
	if not powered:
		limit = 1720
	elif lights[0] != GOALS[0]:
		limit = 2930
	elif not gate:
		limit = 4520
	elif lights[1] != GOALS[1]:
		limit = 5630
	var x := clampf(g.player.x + direction * g.SPEED * dt, STOPS[g.checkpoint], limit)
	var previous_x: float = g.player.x
	g.player.x = x
	g.plant_watch.step(g,dt,previous_x)
	g.gate_watch.step(g,dt,previous_x)
	x = g.player.x
	if not frost and x >= 395:
		frost = true
		g._pulse(Vector2(420, 470))
		g._save_game()
	if not volt and x >= 1245:
		volt = true
		g._pulse(Vector2(1270, 470))
		g._save_game()
	if (x > 640 and x < 930 and not bridge) or (x > 3660 and x < 4070 and not frozen):
		g._fall()
		return
	if g.checkpoint < 4 and x >= STOPS[g.checkpoint + 1]:
		g._advance(g.checkpoint + 1)
	if x >= 5810:
		g._enter_escape()


func target(g) -> int:
	var x: float = g.player.x
	match g.active_power:
		g.Power.FROST:
			if not bridge and x >= 475:
				return 0
			if isolated and not frozen and absf(x - 3600) <= 144:
				return 1
		g.Power.THREAD:
			if not isolated and absf(x - 3290) <= 125:
				return 2
		g.Power.TITAN:
			if frozen and not battery and absf(x - 3520) <= 114:
				return 3
		g.Power.VOLT:
			if not powered and absf(x - 1550) <= 123:
				return 4
			if slide >= 1 and not gate and absf(x - 4340) <= 126:
				return 5
			for p in 2:
				if lights[p] == GOALS[p]:
					continue
				for i in 4:
					if absf(x - (PANELS[p] + SPACING*i)) <= 83:
						return 6 + p*4 + i
	return -1


func use_power(g) -> void:
	var id := target(g)
	match id:
		-1: return
		0: bridge = true
		1: frozen = true
		2:
			isolated = true
			g.thread_anchor = Vector2(3290, 343)
			g.thread_flash = 0.35
		3: battery = true
		4: powered = true
		5: gate = true
		_:
			var p := 0 if id < 10 else 1
			lights[p] ^= MASKS[(id - 6) % 4]
	g._pulse(g.player - Vector2(0, 100))
	g.marked = target(g)


func hint(x: float) -> String:
	if not frost: return "Frost wartet am Kühlbecken."
	if not bridge: return "Wie wird aus Wasser ein Weg?"
	if not volt: return "Auf der anderen Seite wartet Volt."
	if not powered: return "Dem Tor fehlt Energie."
	if lights[0] != GOALS[0]: return "Alle Lampen an! Jeder Schalter ändert auch seine Nachbarn."
	if not isolated: return "Vorsicht! Welche Leitung führt ins Wasser?"
	if not frozen: return "Der Strom ist aus. Wie kommt der Akku hinüber?"
	if not battery: return "Der Akku muss auf den Kontakt am anderen Ufer."
	if slide < 1: return "Der Akku gleitet zum Kontakt."
	if not gate: return "Der Akku sitzt. Was fehlt dem Tor?"
	if lights[1] != GOALS[1]: return "Oben siehst du das Ziel. Welche Lampen bleiben dunkel?"
	return "Die Stadt leuchtet wieder!"


func draw(c) -> void:
	var left: float = c.camera_x
	var t: float = c.clock
	c.draw_rect(Rect2(left,0,1280,720), Color("#101b33"))
	for i in range(int(left / 240), int(left / 240) + 7):
		var x := i * 240
		c.draw_rect(Rect2(x+8,158,224,390), Color("#19364b"))
		c.draw_rect(Rect2(x+21,170,198,360), Color("#11283e"))
		for j in 3:
			c.draw_rect(Rect2(x+36+j*60,185,48,115), Color("#24516a"))
		var hub := Vector2(x+120,413)
		for j in 8:
			c.draw_line(hub, hub+Vector2.from_angle(t*0.65+j*TAU/8)*72, Color("#1c4056"), 16)
		c.draw_arc(hub,76,0,TAU,32,Color("#296077"),8)
		c.draw_circle(hub,18,Art.SLATE)
		c.draw_rect(Rect2(x+65,158,110,5), ICE)
	for span in [Vector2(0,640),Vector2(930,3660),Vector2(4070,6050)]:
		if span.y >= left and span.x <= left+1280:
			Art._platform(c,span,left)
	if left < 1800:
		_guide(c,295,"FROST",ICE,frost)
		_guide(c,1145,"VOLT",VOLT,volt)
		_water(c,640,930,bridge,false)
		_socket(c,1550,powered,4)
		Art._gate(c,1750,float(powered))
	for p in 2:
		if left < PANELS[p]+990 and left+1280 > PANELS[p]-100:
			_panel(c,p)
	if left+1280 > 3100 and left < 4650:
		_water(c,3660,4070,frozen,not isolated)
		var wire := Art.MINT if isolated else HOT
		c.draw_polyline(PackedVector2Array([Vector2(3290,343),Vector2(3290,245),Vector2(3890,245),Vector2(3890,305)]),wire,7)
		c.draw_line(Vector2(3890,305),Vector2(3960 if isolated else 3890,367),wire,7)
		c.draw_line(Vector2(3890,367),Vector2(3890,540),wire,7)
		Art._anchor(c,Vector2(3290,343),false,not isolated,c.marked==2,t)
		if not battery:
			for i in 3:
				var p := Vector2(4118+i*31,507)
				c.draw_line(p-Vector2(9,10),p,VOLT,5)
				c.draw_line(p-Vector2(9,-10),p,VOLT,5)
		c.draw_rect(Rect2(4100,538,100,12),VOLT)
		c.draw_line(Vector2(4150,540),Vector2(4340,540),VOLT if battery else Art.SLATE,7)
		var bx := lerpf(3520,4150,smoothstep(0,1,slide))
		c.draw_rect(Rect2(bx-44,455,88,84),INK)
		c.draw_rect(Rect2(bx-38,461,76,72),VOLT,false,5)
		c.draw_rect(Rect2(bx-14,445,28,12),VOLT)
		_bolt(c,Vector2(bx,495),VOLT)
		_socket(c,4340,gate,5)
		Art._gate(c,4550,float(gate))
	if left > 4400:
		Art._workshop(c,5840,"STADT",Art.MINT,lights[1]==GOALS[1],t)


func _guide(c, x: int, title: String, color: Color, taken: bool) -> void:
	Art.hero(c,Vector2(x,550),c.clock,true,false,1,true)
	c.draw_rect(Rect2(x-21,454,42,12),color)
	c.draw_rect(Rect2(x-18,481,36,31),color)
	c.draw_string(ThemeDB.fallback_font,Vector2(x-60,408),title,HORIZONTAL_ALIGNMENT_CENTER,120,21,color)
	if not taken:
		Art.orb(c,Vector2(x+125,470+sin(c.clock*4)*6),c.clock,color)


func _water(c, a: int, b: int, solid: bool, live: bool) -> void:
	c.draw_rect(Rect2(a,556,b-a,164),Color("#106b97"))
	for x in range(a,b,24):
		var y := 560 + 4*sin(c.clock*4 + x*0.07)
		c.draw_line(Vector2(x,y),Vector2(x+21,y+2),ICE,4)
	if solid:
		c.draw_rect(Rect2(a,546,b-a,26),ICE)
		for x in range(a,b-25,46):
			c.draw_line(Vector2(x,569),Vector2(x+20,549),Color.WHITE,4)
	elif live:
		for x in range(a+48,b,80):
			_bolt(c,Vector2(x,491+sin(c.clock*5)*6),HOT)


func _bolt(c, p: Vector2, color: Color) -> void:
	Art._poly(c,[p+Vector2(7,-24),p+Vector2(-14,3),p+Vector2(0,3),p+Vector2(-6,24),p+Vector2(14,-4),p+Vector2(2,-4)],color)


func _socket(c, x: int, on: bool, id: int) -> void:
	c.draw_line(Vector2(x,363),Vector2(x,545),INK,14)
	c.draw_circle(Vector2(x,363),39,Art.MINT if on else (Color.WHITE if c.marked==id else Art.SLATE))
	c.draw_circle(Vector2(x,363),32,INK)
	_bolt(c,Vector2(x,363),Art.MINT if on else VOLT)


func _panel(c, p: int) -> void:
	var start: int = PANELS[p]
	var solved: bool = lights[p] == GOALS[p]
	c.draw_rect(Rect2(start-80,167,685,264),Color("#0c1a31"))
	for i in 4:
		var x := start + SPACING*i
		Art._poly(c, [Vector2(x-8,231),Vector2(x+8,231),Vector2(x,238)], ICE)
		var focused: bool = c.marked == 6+p*4+i
		for j in 4:
			if MASKS[i] & (1<<j):
				c.draw_line(Vector2(x,363),Vector2(start+SPACING*j,263),ICE if focused else Art.SLATE,5)
				if focused:
					c.draw_arc(Vector2(start+SPACING*j,263),26,0,TAU,32,ICE,3)
	for i in 4:
		var x := start + SPACING*i
		for row in 2:
			var bits: int = GOALS[p] if row==0 else lights[p]
			var center := Vector2(x,203+row*60)
			c.draw_circle(center,23,Color.WHITE if row==0 else Art.SLATE)
			c.draw_circle(center,19,Art.MINT if bits & (1<<i) else INK)
			if not (bits & (1<<i)):
				c.draw_line(center-Vector2(9,0),center+Vector2(9,0),Color.WHITE,3)
		_socket(c,x,solved,6+p*4+i)
	Art._gate(c,2960 if p==0 else 5660,float(solved))
