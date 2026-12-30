extends RefCounted

const Art = preload("res://game/art.gd")
const SAND := Color("#ffd086")
const TIME := Color("#8debe8")
const NIGHT := Color("#181c36")
const STONE := Color("#5d5271")
const CORAL := Color("#ff8977")
const NAMES := ["Der Zeitlift", "Brücke der Erinnerung", "Die drei Pendel", "Das Sandtor", "Das Uhrwerk"]
const CENTERS := [287,560,833]
const GOAL := [-0.8,0.0,0.8]
const INITIAL := [3,2,1]
const REQUIRED := [1,2,3]
var stage := 0
var unlocked := false
var solved := false
var ticks := [0.0,0.0,0.0]
var held := [false,false,false]
var bridge := 0.0
var rewind := false
var door := 0.0
var closing := false
var motor := false
var choice := -1
var steps := 0
var reversing := false
var progress := 0.0
var feedback := 0.0


func restore(index: int, learned: bool, complete: bool) -> void:
	stage = index
	unlocked = learned or index>0
	solved = complete
	if complete:
		held.fill(true)
		for i in 3: ticks[i] = (asin(GOAL[i]/0.82)-i*1.1)/(1.55+i*0.17)
		bridge = 1
		door = 1
		motor = true
		choice = 1
		steps = 2


func lift_y() -> float:
	return 550.0 if solved else 260.0+425.0*(0.5-0.5*cos(ticks[0]*1.45))


func angle(i: int) -> float:
	return sin(ticks[i]*(1.55+i*0.17)+i*1.1)*0.82


func aligned(i: int) -> bool:
	return absf(angle(i)-GOAL[i]) < 0.20


func target(g) -> int:
	if solved: return -1
	var x: float = g.player.x
	var k: int = g.active_power
	match stage:
		0:
			if unlocked and k==g.Power.CHRONOS and x>=325: return 0
		1:
			if k==g.Power.THREAD and not motor and x<410: return 3
			if k==g.Power.CHRONOS and motor and x>=335 and not rewind: return 0
		2:
			if k==g.Power.CHRONOS:
				for i in 3:
					if absf(x-CENTERS[i])<130: return i
		3:
			if k==g.Power.THREAD and x<440: return 3
			if k==g.Power.CHRONOS and x>=605 and door>0: return 0
		4:
			if reversing or progress>0: return -1
			if steps==2: return 4 if k==g.Power.CHRONOS else -1
			if k==g.Power.VOLT and x>=930 and choice>=0: return 5
			if k==g.Power.CHRONOS and steps==0:
				for i in 3:
					if absf(x-CENTERS[i])<123: return i
	return -1


func use_power(g) -> void:
	var id := target(g)
	if id<0: return
	if id==3:
		g.thread_anchor = Vector2(280,330)
		g.thread_flash = 0.35
	match stage:
		0:
			held[0] = not held[0]
			solved = held[0] and absf(lift_y()-550)<=40
		1:
			if id==3: motor = true
			else: rewind = true
		2:
			held[id] = not held[id]
			solved = true
			for i in 3:
				if not held[i] or not aligned(i): solved = false
		3:
			if id==3:
				door = 1
				held[0] = false
				closing = true
			else:
				held[0] = not held[0]
				solved = held[0] and door>=0.62
		4:
			if id==4:
				reversing = true
				progress = 1
			elif id==5:
				progress = 0.001
			else:
				choice = -1 if choice==id else id
	g._pulse(g.player-Vector2(0,100))
	g.marked = target(g)
	if solved: g._advance(stage)


func step(g, dt: float, direction: float) -> void:
	feedback = maxf(0,feedback-dt)
	for i in 3:
		if not held[i]: ticks[i] += dt
	if rewind:
		bridge = minf(1,bridge+dt/1.65)
		if bridge>=1:
			rewind = false
			solved = true
			g._advance(stage)
	if closing and not held[0]:
		door = maxf(0,door-dt/5.5)
		if door==0: closing = false
	if reversing:
		progress = maxf(0,progress-dt)
		if progress==0:
			reversing = false
			steps = 0
			choice = -1
	elif progress>0:
		progress = minf(1,progress+dt*1.7)
		if progress>=1:
			progress = 0
			steps += 1
			if steps==2:
				solved = true
				for i in 3:
					if (INITIAL[i]+(0 if i==choice else steps))%4 != REQUIRED[i]: solved = false
				if solved: g._advance(stage)
				else:
					feedback = 0.75
					g.sound.play_event("wrong")
	var limit: int = 1160 if solved else [462,462,975,852,1030][stage]
	var x := clampf(g.player.x+direction*g.SPEED*dt,115,limit)
	g.moving = x!=g.player.x
	if direction!=0: g.facing = direction
	g.player.x = x
	if not unlocked and x>=325:
		unlocked = true
		g._pulse(Vector2(350,465))
		g._save_game()
	if x>=1150:
		g.touches.clear()
		g.mouse_direction = 0
		if stage==4:
			g.done = true
			g._advance(4)
			g._show_menu(true)
		else:
			g.checkpoint = stage+1
			g._respawn()
			g._advance(g.checkpoint)


func hint() -> String:
	if solved: return "Der Weg ist frei. Weiter nach rechts!"
	match stage:
		0:
			if not unlocked: return "Hol dir die Kraftkugel von Chronos."
			if held[0]: return "Noch einmal drücken lässt die Platte weiterfahren."
			return "Stoppe die Platte auf Höhe der grünen Linie."
		1:
			if rewind: return "Die Steine finden ihren Platz wieder."
			return "Spule jetzt den Einsturz zurück." if motor else "Zieh am Ring, um das Zeitrad zu lösen."
		2: return "Halte jedes Pendel im goldenen Ring an."
		3:
			if held[0]: return "Zu tief! Zieh noch einmal am Ring links."
			return "Halte das Tor über der grünen Marke an." if door>0 else "Öffne das Tor am Ring. Wer hält es offen?"
		4:
			if reversing: return "Die Zeiger laufen rückwärts."
			if steps==2: return "Das passt noch nicht. Spule beide Schritte zurück."
			if choice<0: return "Zwei Schritte im Uhrzeigersinn. Welche Uhr muss stehen bleiben?"
			return "Gib rechts noch einen Impuls." if steps==1 else "Volt bewegt die freien Zeiger. Zwei Impulse bis zum Ziel."
	return ""


func _dial(c, p: Vector2, radius: float, hand: float, goal: int, stopped: bool) -> void:
	c.draw_circle(p,radius+6,STONE)
	c.draw_circle(p,radius,NIGHT)
	c.draw_arc(p,radius-4,0,TAU,48,TIME if stopped else SAND,4)
	for j in 12:
		var v := Vector2.UP.rotated(j*PI/6)
		c.draw_line(p+v*radius*0.74,p+v*radius*0.86,STONE,4)
	if goal>=0:
		c.draw_circle(p+Vector2.UP.rotated(goal*PI/2)*radius*0.77,12,SAND)
	c.draw_line(p,p+Vector2.UP.rotated(hand)*radius*0.68,TIME,8)
	c.draw_circle(p,9,TIME)
	if stopped:
		for side in [-1,1]:
			c.draw_line(p+Vector2(side*6,radius+15),p+Vector2(side*6,radius+37),TIME,7)


func draw(c) -> void:
	c.draw_rect(Rect2(0,0,1280,720),NIGHT)
	for j in 5:
		var x := j*270+97
		c.draw_circle(Vector2(x,270),118,Color("#372e51"))
		c.draw_rect(Rect2(x-118,270,236,280),Color("#372e51"))
		for i in 12:
			c.draw_circle(Vector2(x+94*sin(i*3.7),185+fmod(i*43+ticks[2]*18,330)),2,Color("#986e69"))
		c.draw_rect(Rect2(x-130,120,23,430),STONE)
		c.draw_rect(Rect2(x-142,506,46,44),Art.INK)
	if stage<2:
		Art._platform(c,Vector2(0,486),0)
		Art._platform(c,Vector2(886,1280),0)
	else:
		Art._platform(c,Vector2(0,1280),0)
	match stage:
		0:
			Art.hero(c,Vector2(202,550),c.clock,true,false,1,true)
			if not unlocked: Art.orb(c,Vector2(350,465+sin(c.clock*4)*6),c.clock,TIME)
			var y := lift_y()
			for x in [516,855]: c.draw_line(Vector2(x,155),Vector2(x,y),STONE,7)
			c.draw_rect(Rect2(486,510,400,80),Color(0.35,1,0.9,0.15))
			c.draw_rect(Rect2(486,y,400,38),SAND if absf(y-550)>40 else TIME)
			c.draw_line(Vector2(466,550),Vector2(905,550),TIME,5)
			_dial(c,Vector2(686,y-69),54,ticks[0]*1.45,-1,held[0])
		1:
			Art._anchor(c,Vector2(280,330),false,not motor,c.marked==3,c.clock)
			_dial(c,Vector2(683,292),88,-bridge*TAU,-1,motor and not rewind)
			for i in 5:
				var fall := 1.0-smoothstep(i*0.1,0.6+i*0.1,bridge)
				var p := Vector2(526+i*80,566+fall*fall*(84+17*(i%3)))
				c.draw_set_transform(p,fall*(i-2)*0.36)
				c.draw_rect(Rect2(-39,-16,78,36),SAND)
				c.draw_rect(Rect2(-32,-8,64,20),STONE)
				c.draw_set_transform(Vector2.ZERO)
		2:
			for i in 3:
				var p := Vector2(CENTERS[i],194)
				var bob := p+Vector2.DOWN.rotated(angle(i))*145
				c.draw_arc(p,145,PI/2-0.83,PI/2+0.83,32,STONE,5)
				c.draw_circle(p,15,SAND)
				c.draw_line(p,bob,Art.GOLD,6)
				c.draw_circle(bob,22,TIME if held[i] and aligned(i) else (CORAL if held[i] else Color.WHITE))
				c.draw_arc(p+Vector2.DOWN.rotated(GOAL[i])*145,31,0,TAU,32,SAND,5)
				if c.marked==i: c.draw_line(Vector2(p.x-70,536),Vector2(p.x+70,536),TIME,6)
		3:
			Art._anchor(c,Vector2(280,330),false,true,c.marked==3,c.clock)
			var y := 550-245*door
			c.draw_rect(Rect2(881,150,118,y-150),STONE)
			c.draw_rect(Rect2(881,y-16,118,16),SAND)
			c.draw_line(Vector2(836,398),Vector2(1045,398),TIME,5)
			_dial(c,Vector2(670,285),78,door*TAU,-1,held[0])
		4:
			var movement := steps*progress if reversing else steps+progress
			for i in 3:
				var p := Vector2(CENTERS[i],292)
				var hand: float = INITIAL[i]+(0 if choice==i else movement)
				_dial(c,p,90,hand*PI/2,REQUIRED[i],choice==i)
				if feedback>0: c.draw_arc(p,101,0,TAU,48,CORAL,4)
			c.plant._bolt(c,Vector2(1015,302),SAND)
			for i in 2: c.draw_circle(Vector2(993+i*44,364),12,TIME if i<steps else STONE)
	if stage!=3: Art._gate(c,1070,float(solved))
	if solved: c.draw_string(ThemeDB.fallback_font,Vector2(1096,361),"→",0,-1,60,TIME)
