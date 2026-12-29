extends RefCounted

const Art = preload("res://game/art.gd")
const SHADE := Color("#d0a4ff")
const AIR := Color("#88ffbf")
const STOPS := [150, 1100, 2800, 4150, 5550]
const DIAL_GOAL := [2,3,1]
const SORTED := [1,2,3,4]
const COLORS := [Art.INK,Art.MINT,Art.GOLD,Color("#89e4ff"),Color("#ffe353"),SHADE,AIR]
const BOSS := [[1,5,4],[6,2,3,1],[4,2,5,3,6]]
var shade := false
var aero := false
var phased := false
var fan := false
var ice := false
var clear := false
var glide := -1.0
var origin := 0.0
var dials := [0,0,0]
var samples := [3,4,2,1]
var round_index := 0
var matched := 0
var error := 0.0


func restore(stage: int, finished: bool) -> void:
	shade = shade or stage >= 1
	aero = aero or stage >= 2
	phased = stage >= 1
	fan = false
	ice = stage >= 2
	clear = ice
	glide = -1
	dials = DIAL_GOAL.duplicate() if stage >= 3 else [0,0,0]
	samples = SORTED.duplicate() if stage >= 4 else [3,4,2,1]
	round_index = BOSS.size() if finished else 0
	matched = 0
	error = 0


func step(g, dt: float, direction: float) -> void:
	error = maxf(0,error-dt)
	if glide >= 0:
		glide = minf(1,glide+dt/1.35)
		g.player.x = lerpf(origin,2670,smoothstep(0,1,glide))
		g.player.y = g.GROUND - 170*sin(PI*glide)
		if glide >= 1:
			glide = -1
			clear = true
			g.player.y = g.GROUND
		return
	var limit := 6910
	if not phased: limit = 750
	elif not clear: limit = 1990
	elif dials != DIAL_GOAL: limit = 3910
	elif samples != SORTED: limit = 5310
	elif round_index < BOSS.size(): limit = 6380
	var left: int = STOPS[g.checkpoint]
	if phased: left = maxi(left,930)
	if clear and not ice and g.player.x >= 2600: left = maxi(left,2600)
	var x := clampf(g.player.x + direction*g.SPEED*dt,left,limit)
	g.moving = x != g.player.x
	if direction != 0: g.facing = direction
	g.player.x = x
	if not shade and x >= 395:
		shade = true
		g._pulse(Vector2(420,470))
		g._save_game()
	if not aero and x >= 1375:
		aero = true
		g._pulse(Vector2(1400,470))
		g._save_game()
	if x > 2070 and x < 2540 and not ice:
		g._fall()
		return
	if g.checkpoint < 4 and x >= STOPS[g.checkpoint+1]:
		g._advance(g.checkpoint+1)
	if x >= 6830:
		g.done = true
		g._advance(4)
		g._show_menu(true)


func target(g) -> int:
	if glide >= 0: return -1
	var x: float = g.player.x
	if x >= 5880 and round_index < BOSS.size() and g.active_power != g.Power.NONE:
		return 12
	match g.active_power:
		g.Power.SHADOW:
			if not phased and x >= 555: return 0
		g.Power.AERO:
			if not fan and absf(x-1670) <= 135: return 1
			if fan and x >= 1820 and x <= 2070: return 2
			if dials != DIAL_GOAL:
				for i in 3:
					if absf(x-(3030+260*i)) <= 125: return 5+i
		g.Power.TITAN:
			if not clear and absf(x-1960) <= 130: return 3
		g.Power.FROST:
			if clear and not ice and x <= 2070: return 4
		g.Power.THREAD:
			if samples != SORTED:
				for i in 3:
					if absf(x-(4510+220*i)) <= 106: return 8+i
			if shade and x < 245 and (g.secrets & 4) == 0: return 11
	return -1


func use_power(g) -> void:
	var id := target(g)
	match id:
		0:
			phased = true
			g.player.x = 948
		1: fan = true
		2:
			origin = g.player.x
			glide = 0
		3: clear = true
		4: ice = true
		5,6,7:
			var i := id-5
			for j in [i,(i+1)%3]:
				dials[j] = (dials[j]+1)%4
		8,9,10:
			var i := id-8
			var first: int = samples[i]
			samples[i] = samples[i+1]
			samples[i+1] = first
			g.thread_anchor = Vector2(4510+220*i,374)
			g.thread_flash = 0.32
		11:
			g.secrets |= 4
			g.lives += 1
			g._save_game()
		12:
			var pattern: Array = BOSS[round_index]
			var index := pattern.size()-1-matched if round_index == 1 else matched
			if g.active_power != pattern[index]:
				matched = 0
				error = 0.65
				g.sound.play_event("wrong")
				return
			error = 0
			matched += 1
			if matched == pattern.size():
				round_index += 1
				matched = 0
		_: return
	g.marked = target(g)
	g._pulse(g.player-Vector2(0,75))


func hint(x: float) -> String:
	if not shade: return "Schatten wartet vor der Fabrik."
	if not phased: return "Die violette Wand flimmert. Was kommt hindurch?"
	if not aero: return "Aero kennt zwei Wege über den Kanal."
	if glide >= 0: return "Mit dem Wind!"
	if not clear:
		return "Der Wind trägt dich. Geh bis zur Kante." if fan else "Was hilft dir mehr, Windrad oder Muskelkraft?"
	if not ice and x <= 2070 and fan: return "Der Wind trägt dich. Geh bis zur Kante."
	if not ice and x <= 2070: return "Die Kiste ist weg. Vorsicht vor dem Wasser!"
	if dials != DIAL_GOAL: return "Der Wind dreht zwei Zeiger. Triff die goldenen Marken."
	if samples != SORTED: return "Sortiere die Proben. Jeder Ring tauscht zwei Nachbarn."
	if round_index >= BOSS.size(): return "Der Wächter schläft. Zum Ausgang!"
	if error > 0: return "Noch einmal! Achte auf die Pfeile."
	return "Spiegle die Zeichen von rechts nach links!" if round_index == 1 else "Antworte dem Wächter von links nach rechts."


func draw(c) -> void:
	var left: float = c.camera_x
	var t: float = c.clock
	c.draw_rect(Rect2(left,0,1280,720),Color("#101935"))
	for i in range(int(left/240),int(left/240)+6):
		var x := i*240
		var lab := x >= 4080
		var trim := AIR if lab else Art.GOLD
		c.draw_rect(Rect2(x+6,163,228,390),Color("#15354a") if lab else Color("#412d45"))
		c.draw_rect(Rect2(x+17,179,206,348),Color("#18203c"))
		c.draw_rect(Rect2(x+50,165,140,6),trim)
		if lab:
			for j in 3:
				c.draw_rect(Rect2(x+37+j*60,215,44,260),Color("#205066"))
				for k in 4:
					c.draw_circle(Vector2(x+59+j*60+sin(t+k)*12,455-fmod(t*28+k*53+j*76,220)),5,Color("#377e8f"))
		else:
			for j in 3:
				c.draw_line(Vector2(x,242+j*44),Vector2(x+240,242+j*44),Color("#714456"),21)
			_rotor(c,Vector2(x+120,413),t*0.55,Color("#513652"),68)
	for span in [Vector2(0,2070),Vector2(2540,7120)]:
		if span.y >= left and span.x <= left+1280: Art._platform(c,span,left)
	if left < 2550:
		_guide(c,290,"SCHATTEN",SHADE,shade)
		_guide(c,1270,"AERO",AIR,aero)
		if shade and (c.secrets & 4) == 0:
			c._heart(Vector2(164,301),Art.GOLD)
			Art._anchor(c,Vector2(164,365),false,true,c.marked==11,t)
		for j in 6:
			c.draw_rect(Rect2(785+21*j,222,16,328),Color(SHADE,0.45+0.3*sin(t*4+j)))
		c.plant._water(c,2070,2540,ice,false)
		_rotor(c,Vector2(1670,350),t*6 if fan else 0,AIR,83)
		if fan:
			for j in 8:
				var p := Vector2(1780+fmod(t*330+119*j,760),310+15*j)
				c.draw_line(p,p+Vector2(63,-14),AIR,3)
		if not clear:
			c.draw_rect(Rect2(1950,431,100,119),Art.INK)
			c.draw_rect(Rect2(1955,436,90,109),Art.GOLD,false,6)
			c.draw_line(Vector2(1955,436),Vector2(2045,545),Art.GOLD,7)
			c.draw_line(Vector2(2045,436),Vector2(1955,545),Art.GOLD,7)
	if left < 4000 and left+1280 >= 2850:
		for i in 3:
			var p := Vector2(3030+260*i,308)
			var q := Vector2(3030+260*((i+1)%3),308)
			var line_y := 420+i*15
			c.draw_polyline(PackedVector2Array([p,Vector2(p.x,line_y),Vector2(q.x,line_y),q]),AIR if c.marked==5+i else Art.SLATE,5)
		for i in 3:
			var p := Vector2(3030+260*i,308)
			c.draw_circle(p,104,Art.INK)
			c.draw_arc(p,92,0,TAU,48,AIR if c.marked==5+i else Art.SLATE,6)
			for j in 4:
				c.draw_circle(p+Vector2.UP.rotated(j*PI/2)*80,11,Art.GOLD if DIAL_GOAL[i]==j else Art.SLATE)
			c.draw_line(p,p+Vector2.UP.rotated(dials[i]*PI/2)*66,AIR,12)
			c.draw_circle(p,15,AIR)
		Art._gate(c,3940,float(dials==DIAL_GOAL))
	if left < 5400 and left+1280 > 4270:
		for i in 4:
			var p := Vector2(4400+220*i,284)
			c.draw_rect(Rect2(p-Vector2(63,80),Vector2(126,154)),Art.INK)
			c.draw_rect(Rect2(p-Vector2(49,54),Vector2(98,116)),COLORS[samples[i]],false,5)
			for j in samples[i]:
				c.draw_circle(p+Vector2(0,40-26*j),9,COLORS[samples[i]])
			for j in i+1:
				c.draw_circle(p+Vector2((j-i*0.5)*22,-68),7,Art.GOLD)
			if i < 3: Art._anchor(c,p+Vector2(110,90),false,true,c.marked==8+i,t)
		Art._gate(c,5340,float(samples==SORTED))
	if left+1280 > 5520:
		_guardian(c)
		Art._gate(c,6410,float(round_index==BOSS.size()))
		Art._workshop(c,6860,"AUSGANG",AIR,true,t)


func _guide(c, x: int, title: String, color: Color, taken: bool) -> void:
	Art.hero(c,Vector2(x,550),c.clock,true,false,1,true)
	c.draw_rect(Rect2(x-21,454,42,12),color)
	c.draw_rect(Rect2(x-18,481,36,31),color)
	c.draw_string(ThemeDB.fallback_font,Vector2(x-80,400),title,HORIZONTAL_ALIGNMENT_CENTER,160,20,color)
	if not taken: Art.orb(c,Vector2(x+130,470+sin(c.clock*4)*6),c.clock,color)


func _rotor(c, p: Vector2, angle: float, color: Color, radius: float) -> void:
	c.draw_arc(p,radius,0,TAU,40,color,5)
	for i in 5:
		c.draw_line(p,p+Vector2.from_angle(angle+i*TAU/5)*(radius-10),color,16)
	c.draw_circle(p,13,Art.INK)


func _guardian(c) -> void:
	var p := Vector2(6170,376+sin(c.clock*2)*8)
	var tint := Color("#ff674d") if error>0 else SHADE
	for side in [-1,1]:
		c.draw_line(p+Vector2(82*side,0),p+Vector2(161*side,46),Art.SLATE,26)
		_rotor(c,p+Vector2(161*side,46),c.clock*side,tint,40)
	c.draw_rect(Rect2(p-Vector2(106,62),Vector2(212,124)),Art.INK)
	c.draw_rect(Rect2(p-Vector2(106,62),Vector2(212,124)),tint,false,6)
	c.draw_rect(Rect2(p-Vector2(68,32),Vector2(136,31)),Art.SLATE)
	for i in 3:
		c.draw_circle(p+Vector2(35*i-35,25),11,AIR if round_index>i else Art.SLATE)
	if round_index == BOSS.size(): return
	c.draw_circle(p+Vector2(sin(c.clock)*42,-16),13,tint)
	var pattern: Array = BOSS[round_index]
	var reverse := round_index == 1
	for i in pattern.size():
		var pos := Vector2(6170+(i-(pattern.size()-1)*0.5)*130,226)
		var solved: bool = i >= pattern.size()-matched if reverse else i < matched
		c.draw_circle(pos,57,AIR if solved else Art.SLATE)
		c._draw_power(pos,pattern[i],COLORS[pattern[i]],true)
		if solved: c.draw_line(pos+Vector2(-30,43),pos+Vector2(30,43),AIR,7)
		if i+1 < pattern.size():
			var d := -1 if reverse else 1
			Art._poly(c,[pos+Vector2(65+9*d,0),pos+Vector2(65-7*d,-10),pos+Vector2(65-7*d,10)],Art.GOLD)
