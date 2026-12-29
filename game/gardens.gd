extends RefCounted

const Art = preload("res://game/art.gd")
const NAMES := ["Quellterrassen", "Windhain", "Sonnenspiegel", "Mondbrunnen", "Blütenkrone"]
const X := [335, 605, 875]
const WIND := [1, 3, 2]
const SKY := Color("#88cfcf")
const LEAF := Color("#186351")
const WATER := Color("#46cbff")
const SUN := Color("#ffe67c")
const PINK := Color("#fa8f97")
const VIOLET := Color("#c59bff")
var stage := 0
var solved := false
var capacity := [6,4,2]
var goal := [2,2,2]
var water := [6,0,0]
var source := -1
var turns := [0,0,0]
var locked := [false,false,false]
var mirrors := [false,false,true,true]
var power := false
var wall := false
var bloom := 0.0
var flow := -1.0
var path := Vector2.ZERO


func reset(index: int, finished := false) -> void:
	stage = index
	solved = finished
	bloom = float(finished)
	capacity = [8,5,3] if stage == 3 else [6,4,2]
	goal = [4,4,0] if stage == 3 else [2,2,2]
	water = goal.duplicate() if finished else [capacity[0],0,0]
	source = -1
	flow = -1
	turns = WIND.duplicate() if finished else [0,0,0]
	locked = [false,false,false]
	mirrors = [false,false,true,false] if stage == 4 else [false,false,true,true]
	if finished: mirrors = [true,true,false,false]
	power = finished
	wall = stage == 4 and not finished


func step(g, dt: float, direction: float) -> void:
	bloom = move_toward(bloom,float(solved),dt*2)
	flow = maxf(-1,flow-dt)
	var limit := 1170 if solved else (555 if wall else 1000)
	var x := clampf(g.player.x+direction*g.SPEED*dt,115,limit)
	g.moving = x != g.player.x
	if direction != 0: g.facing = direction
	g.player.x = x
	if x >= 1150:
		if stage == 4:
			g.done = true
			g._advance(4)
			g._show_menu(true)
		else:
			reset(stage+1)
			g.player.x = 130
			g._advance(stage)


func target(g) -> int:
	if solved: return -1
	var x: float = g.player.x
	var k: int = g.active_power
	if stage in [0,1,3]:
		for i in 3:
			if absf(x-X[i]) > 120: continue
			if stage == 1:
				if k in [g.Power.AERO,g.Power.FROST]: return i
			elif k == g.Power.THREAD: return i
		return -1
	if not power and x < 280 and k == g.Power.VOLT: return 4
	if wall and x >= 455 and k == g.Power.SHADOW: return 5
	for i in [0,2]:
		if absf(x-X[i]) > 120: continue
		if k == g.Power.TITAN: return i
		if stage == 2 and k == g.Power.THREAD: return i+1
		if stage == 4 and k in [g.Power.FROST,g.Power.AERO]: return i+1
	return -1


func use_power(g) -> void:
	var id := target(g)
	if id < 0: return
	if stage in [0,3]:
		g.thread_anchor = Vector2(X[id],407)
		g.thread_flash = 0.22
		if source < 0:
			if water[id] == 0: return
			source = id
		else:
			var amount := mini(water[source],capacity[id]-water[id])
			if source != id and amount > 0:
				water[source] -= amount
				water[id] += amount
				flow = 0.55
				path = Vector2(X[source],X[id])
			source = -1
		solved = water == goal
	elif stage == 1:
		if g.active_power == g.Power.FROST:
			locked[id] = not locked[id]
		else:
			for i in 3:
				if not locked[i]: turns[i] = (turns[i]+1)%4
		solved = turns == WIND
	else:
		if id == 4: power = true
		elif id == 5: wall = false
		elif g.active_power == g.Power.FROST: locked[id >> 1] = not locked[id >> 1]
		elif g.active_power == g.Power.AERO:
			for i in [1,3]:
				if not locked[i >> 1]: mirrors[i] = not mirrors[i]
		else:
			mirrors[id] = not mirrors[id]
			if id%2 == 1:
				g.thread_anchor = _pivot(id)
				g.thread_flash = 0.25
		solved = power and not wall and mirrors == [true,true,false,false]
	if solved:
		g._advance(stage)
		g._pulse(Vector2(1024,348))
	else: g._pulse(g.player-Vector2(0,104))
	g.marked = target(g)


func hint() -> String:
	if solved: return "Die Blume blüht! Weiter nach rechts."
	if stage in [0,3]:
		if source >= 0: return "Zieh am Zielring. Das Wasser fließt, bis ein Becken voll oder leer ist."
		return "Fülle die Becken bis zur goldenen Marke. Wähle zuerst einen Ring."
	if stage == 1: return "Wind dreht alle Räder. Eis hält einzelne fest."
	if not power: return "Der Sonnenstein links braucht Energie."
	if wall: return "Die Schattenwand versperrt den Weg."
	if stage == 4: return "Oben wirken Wind und Eis, unten hilft Muskelkraft."
	return "Lenke das Licht zur Blume. Oben ziehen, unten drücken."


func _pivot(id: int) -> Vector2:
	return Vector2(335 if id < 2 else 875,370 if id%2==0 else 210)


func _beam(c) -> void:
	if not power: return
	# Trace the beam to the next mirror or the edge of the board.
	var p := Vector2(160,370)
	var direction := Vector2.RIGHT
	for bounce in 6:
		var distance := 1200.0
		var hit := -1
		for i in 4:
			var v := _pivot(i)-p
			var d := v.dot(direction)
			if d>0 and d<distance and v.cross(direction)==0:
				hit = i
				distance = d
		if wall and p.y>=264 and p.x<588 and direction.x>0 and p.x+distance>588:
			distance = minf(distance,588-p.x)
			hit = -1
		if direction.x > 0: distance = minf(distance,1024-p.x)
		if direction.x < 0: distance = minf(distance,p.x-150)
		if direction.y > 0: distance = minf(distance,444-p.y)
		if direction.y < 0: distance = minf(distance,p.y-155)
		var end := p+direction*distance
		c.draw_line(p,end,Color(1,0.82,0.19,0.29),19)
		c.draw_line(p,end,SUN,6)
		if hit < 0: break
		p = end
		direction = Vector2(direction.y,direction.x)*(-1 if mirrors[hit] else 1)


func draw(c) -> void:
	var t: float = c.clock
	c.draw_rect(Rect2(0,0,1280,720),SKY.lerp(Color("#8375b0"),stage*0.16))
	c.draw_circle(Vector2(1130,176),65,Color("#fff0be"))
	for i in 7:
		var p := Vector2(i*213-14,431+sin(i*7.7+t*0.25)*69)
		c.draw_circle(p,137,Color("#cce8d9"))
		c.draw_circle(p+Vector2(80,45),112,Color("#cce8d9"))
	for i in 12:
		var x := i*111
		Art._poly(c,[Vector2(x,550),Vector2(x+115,550),Vector2(x+55,636+55*sin(i*1.7))],Color("#305450"))
		c.draw_circle(Vector2(x+50,554),56,LEAF)
		for j in 3:
			c.draw_circle(Vector2(x+21+j*30,545),25,Color("#62aa69"))
	c.draw_rect(Rect2(0,545,1280,14),Color("#ace980"))
	for i in 14:
		var p := Vector2(fposmod(i*113+t*12,1280),450+sin(i*15+t)*51)
		c.draw_circle(p,3,SUN)
	c.draw_rect(Rect2(125,149,927,296),Color("#133647e8"))
	c.draw_rect(Rect2(125,149,927,296),LEAF,false,5)
	if stage in [0,3]: _basins(c)
	elif stage == 1: _wind(c)
	else: _mirrors(c)
	if not solved:
		# Match the touch controls with small pictograms on the puzzle board.
		if stage in [0,3]:
			_symbol(c,Vector2(184,250),c.Power.THREAD)
		elif stage == 1:
			_symbol(c,Vector2(178,215),c.Power.AERO)
			_symbol(c,Vector2(178,350),c.Power.FROST)
		else:
			_symbol(c,Vector2(467,396),c.Power.TITAN)
			if stage == 2:
				_symbol(c,Vector2(465,253),c.Power.THREAD)
			else:
				_symbol(c,Vector2(466,258),c.Power.AERO)
				_symbol(c,Vector2(732,258),c.Power.FROST)
				if wall: _symbol(c,Vector2(614,350),c.Power.SHADOW)
	Art._gate(c,1050,bloom)
	var flower := Vector2(1024,370-bloom*70)
	c.draw_line(Vector2(1024,542),flower,LEAF,12)
	for i in 8:
		c.draw_circle(flower+Vector2.from_angle(i*PI/4)*(8+21*bloom),10+7*bloom,PINK if solved else LEAF)
	c.draw_circle(flower,14,SUN)
	if solved:
		c.draw_string(ThemeDB.fallback_font,Vector2(1115,412),"→",0,-1,64,Art.INK)


func _symbol(c, p: Vector2, ability: int) -> void:
	c.draw_set_transform(p,0,Vector2(0.65,0.65))
	c._draw_power(Vector2.ZERO,ability,c.Factory.COLORS[ability],true)
	c.draw_set_transform(Vector2.ZERO)


func _basins(c) -> void:
	for i in 3:
		var x: int = X[i]
		for j in capacity[i]:
			c.draw_rect(Rect2(x-68,348-22*j,136,19),WATER if j<water[i] else Art.SLATE)
		var y: int = 369-goal[i]*22
		c.draw_line(Vector2(x-82,y),Vector2(x+82,y),SUN,4)
		for side in [-1,1]: c.draw_circle(Vector2(x+side*80,y),6,SUN)
		if source==i:
			c.draw_arc(Vector2(x,407),32,0,TAU,32,SUN,3)
		c.draw_line(Vector2(x,370),Vector2(x,405),Art.MINT,5)
		c.draw_arc(Vector2(x,407),18,0,TAU,32,SUN if source==i else Art.MINT,6)
		if c.marked==i: c.draw_arc(Vector2(x,407),28,0,TAU,32,Color.WHITE,3)
	if source>=0:
		c.draw_circle(Vector2(X[source],407),9,SUN)
	if flow>0:
		c.draw_line(Vector2(path.x,407),Vector2(path.y,407),WATER,4)
		c.draw_circle(Vector2(lerpf(path.x,path.y,1-flow/0.55),407),9,Color.WHITE)


func _wind(c) -> void:
	for i in 3:
		var p := Vector2(X[i],290)
		c.draw_line(p,p+Vector2(0,200),Art.INK,15)
		c.draw_circle(p,110,Art.INK)
		for j in 4:
			var ray := Vector2.UP.rotated(j*PI/2)
			c.draw_circle(p+ray*91,11,SUN if WIND[i]==j else Art.SLATE)
			c.draw_line(p,p+ray*71,Art.MINT if turns[i]==j else Art.SLATE,19)
		c.draw_circle(p+Vector2.UP.rotated(turns[i]*PI/2)*68,12,Color.WHITE)
		c.draw_arc(p,107,0,TAU,56,WATER if locked[i] else (Color.WHITE if c.marked==i else LEAF),8)
		if locked[i]: _snow(c,p)


func _snow(c,p: Vector2) -> void:
	for i in 6: c.draw_line(p,p+Vector2.from_angle(i*PI/3)*19,WATER,5)


func _mirrors(c) -> void:
	c.plant._bolt(c,Vector2(162,368),SUN if power else Color.WHITE)
	_beam(c)
	for i in 4:
		var p := _pivot(i)
		var v := Vector2(29,-29 if mirrors[i] else 29)
		c.draw_circle(p,41,Art.INK)
		c.draw_line(p-v,p+v,Color.WHITE,8)
		if c.marked == i: c.draw_arc(p,47,0,TAU,32,Art.MINT,4)
		if i%2==1:
			if stage == 2: c.draw_arc(p+Vector2(61,0),12,0,TAU,24,Art.MINT,5)
			elif locked[i >> 1]: _snow(c,p+Vector2(63,0))
		else:
			c.draw_rect(Rect2(p+Vector2(46,8),Vector2(33,33)),Art.GOLD,false,5)
	if wall:
		for j in 4: c.draw_rect(Rect2(588+j*14,264,10,285),VIOLET)
