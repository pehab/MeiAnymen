extends RefCounted

const Art = preload("res://game/art.gd")
const BLUE := Color("#41dfff")
const HOT := Color("#ff735b")
const NAMES := ["Tauchschule","Schwimmkran","Korallengänge","Pumpwerk","Rettungsstation","Flutwelle"]
const MACHINES := [228,452,676,900]
const FINISH := 5940
var stage := 0
var aqua := false
var high := false
var air := 12.0
var full := false
var untied := false
var lifted := false
var frozen := false
var isolated := false
var powered := false
var machines := [false,false,false,false]
var elapsed := 0.0
var barrier := 0
var reason := ""


func ready_gate() -> bool:
	match stage:
		0: return aqua and high
		1: return lifted and not full
		2: return frozen
		3: return isolated and not full and powered
		4: return machines[0] and machines[2] and machines[3]
	return false


func target(g) -> int:
	var x: float = g.player.x
	var k: int = g.active_power
	match stage:
		0:
			if k == g.Power.AQUA and x >= 400 and x < 710: return 0
		1:
			if k == g.Power.AQUA and absf(x-305)<135: return 1
			if k == g.Power.THREAD and absf(x-705)<145 and not untied: return 2
		2:
			if k == g.Power.FROST and absf(x-515)<130 and not frozen: return 3
			if k == g.Power.AQUA: return 0
		3:
			if k == g.Power.THREAD and x<320 and not isolated: return 4
			if k == g.Power.AQUA and absf(x-480)<130 and full and isolated: return 1
			if k == g.Power.VOLT and absf(x-840)<140 and not full and not powered: return 5
		4:
			if k == g.Power.VOLT and machines.count(true)<3:
				for i in 4:
					if absf(x-MACHINES[i])<109 and not machines[i]: return 6+i
			if k == g.Power.TITAN and x<335 and not ready_gate(): return 10
		5:
			if barrier==0 and k==g.Power.TITAN and x>=645: return 11
			if barrier==1 and k==g.Power.AQUA and x>=1540: return 12
			if barrier==2 and k==g.Power.FROST and x>=2670: return 13
			if barrier==3 and k==g.Power.SHADOW and x>=3890: return 14
			if barrier==4 and k==g.Power.VOLT and x>=5040: return 15
	return -1


func use_power(g) -> void:
	var id := target(g)
	match id:
		-1: return
		0:
			if stage==2 and (absf(g.player.x-340)<51 or absf(g.player.x-850)<51): return
			high = not high
		1: full = not full
		2,4:
			if id == 2: untied = true
			else: isolated = true
			g.thread_anchor = Vector2(705 if id==2 else 215,312)
			g.thread_flash = 0.32
		3: frozen = true
		5: powered = true
		6,7,8,9: machines[id-6] = true
		10: machines.fill(false)
		_: barrier += 1
	if stage==1 and full and untied: lifted = true
	g._pulse(g.player-Vector2(0,70))
	g.marked = target(g)


func underwater(x: float) -> bool:
	return (stage==2 and x>=185) or (stage==0 and x>=400) or (stage==1 and full) or (stage==3 and full and x>330)


func _fail(g, why: String) -> void:
	reason = why
	g._lose_life()
	g.city.reason = why


func wave() -> float:
	return elapsed*178-660


func step(g, dt: float, direction: float) -> void:
	var x: float = g.player.x
	if direction!=0: g.facing = direction
	var next: float = x+direction*g.SPEED*dt
	if stage==5:
		if elapsed>0 or direction>0: elapsed += dt
		g.player.x = clampf(next,120,[945,1850,2980,4200,5350,FINISH][barrier])
		g.moving = x!=g.player.x
		if g.player.x <= wave()+15:
			_fail(g,"Die Welle war schneller. Versuche es noch einmal!")
		elif g.player.x>=FINISH:
			g.done = true
			g.flood_last = snappedf(elapsed,0.01)
			if g.flood_best<=0 or g.flood_last<g.flood_best: g.flood_best = g.flood_last
			g._advance(5)
			g._show_menu(true)
		return
	if stage==0 and not aqua and next>=330:
		aqua = true
		g._pulse(Vector2(350,468))
		g._save_game()
	var limit := 1160 if ready_gate() else 1030
	if stage==0 and not high: limit = 705
	if stage==2 and not frozen:
		limit = 595
		if x>468: next = maxf(460,next-dt*117) if direction>=0 else next-dt*117
	var y := 318.0 if high else 550.0
	g.player.y = move_toward(g.player.y,y,dt*530)
	if stage==2:
		for rock in [340,850]:
			var blocked: bool = g.player.y>330 if rock==340 else g.player.y<535
			if blocked:
				if x<=rock-52: next = minf(next,rock-52)
				elif x>=rock+52: next = maxf(next,rock+52)
	if stage==0 and x>=750: next = maxf(next,751)
	if stage==0 and x>=400: next = maxf(next,400)
	if stage==0 and g.player.y>330: limit = 705
	next = clampf(next,120,limit)
	g.moving = next!=x
	g.player.x = next
	if stage==3 and not isolated and next>325:
		_fail(g,"Das Wasser steht unter Strom. Erst die Leitung trennen!")
		return
	if underwater(next) and g.active_power!=g.Power.AQUA:
		air = maxf(0,air-dt)
		if air<=0:
			_fail(g,"Luft holen! Wähle Aqua zum Atmen.")
			return
	else: air = 12
	if next>=1150:
		g.touches.clear()
		g.mouse_direction = 0
		g._advance(stage+1)
		g._respawn()


func hint(x: float) -> String:
	if not reason.is_empty() and x<160: return reason
	if stage!=5 and ready_gate() and x>910: return "Weiter zum nächsten Tor!"
	match stage:
		0: return "Aqua wartet am Hafen." if not aqua else "Mit Aqua und der Aktionstaste auf- und abtauchen."
		1:
			if lifted: return "Die Kiste sitzt! Lass das Wasser wieder ab."
			return "Welche Kiste kann schwimmen? Prüfe Seil und Schleuse."
		2: return "Tauche durch die Lücken. Stoppe die Strömung am Ventil."
		3:
			if not isolated: return "Strom im Wasser! Bleib am Ufer."
			return "Erst abpumpen, dann den Tormotor starten."
		4:
			if machines.count(true)==3 and not ready_gate(): return "Keine Energie mehr. Titan setzt links die Maschinen zurück."
			return "Drei Ladungen für vier Geräte. Folge den Leitungen."
		5:
			if elapsed==0: return "Lauf los! Die Flut kommt von links."
			return ["Die Kisten versperren den Weg!","Lenke die Strömung um!","Friere den Wasserfall ein!","Durch die violette Wand!","Das Rettungstor braucht Strom!","Zum Rettungsboot!"][barrier]
	return ""


func _water(c, start: float, top: float, width: float, live := false) -> void:
	var color := HOT if live else BLUE
	c.draw_rect(Rect2(start,top,width,554-top),Color(color,0.22))
	for i in range(0,int(width),28):
		var p := Vector2(start+i,top+sin(i+c.clock*4)*4)
		c.draw_line(p,p+Vector2(27,0),color,4)
	for i in 12:
		var p := Vector2(start+fmod(i*113,width),540-fmod(i*47+c.clock*43,535-top))
		c.draw_arc(p,5+i%4,0,TAU,12,color,2)


func _valve(c,x: int) -> void:
	var p := Vector2(x,347)
	c.draw_line(p,Vector2(x,548),Art.SLATE,14)
	c.draw_circle(p,42,Art.INK)
	c.draw_arc(p,34,0,TAU,28,BLUE,6)
	for i in 5: c.draw_line(p,p+Vector2.from_angle(i*TAU/5+float(full))*34,BLUE,5)


func draw(c) -> void:
	var t: float = c.clock
	var left: float = c.camera_x
	c.draw_rect(Rect2(0,0,1280,720),Color("#092642"))
	for i in 9:
		var x := fposmod(i*190-left*0.25,1680)-190
		var h := 190+i*37%160
		c.draw_rect(Rect2(x,555-h,150,h),Color("#123953"))
		c.draw_circle(Vector2(x+75,555-h),75,Color("#123953"))
		for j in 3:
			c.draw_rect(Rect2(x+25+j*39,560-h,18,46),Color("#24768b"))
	for i in 8:
		var p := Vector2(fposmod(i*397+t*36-left*0.3,1460)-75,183+i*25+sin(t+i)*12)
		var tint := Color("#297b89")
		c.draw_circle(p,9,tint)
		Art._poly(c,[p,p+Vector2(-19,-8),p+Vector2(-19,8)],tint)
		c.draw_circle(p+Vector2(4,-2),2,Art.MINT)
	c.draw_set_transform(Vector2(-left,0))
	Art._platform(c,Vector2(0,6450 if stage==5 else 1280),left)
	for i in range(int(left/160),int(left/160)+9):
		for j in 4:
			var p := Vector2(32+i*160+j*9,543)
			c.draw_line(p,p+Vector2(sin(t+j)*8, -31-13*sin(j+i)),Color("#308f81"),7)
	if stage==5:
		_draw_wave(c)
		return
	match stage:
		0:
			_water(c,400,183,880)
			Art.hero(c,Vector2(230,550),t,true,false,1,true)
			c.draw_rect(Rect2(209,453,42,12),BLUE)
			if not aqua: Art.orb(c,Vector2(350,470+sin(t*5)*8),t,BLUE)
			c.draw_rect(Rect2(750,355,238,195),Art.SLATE)
			c.draw_rect(Rect2(750,345,238,15),Art.MINT)
			c.draw_string(ThemeDB.fallback_font,Vector2(555,302),"↑",0,-1,76,BLUE)
		1:
			if full: _water(c,0,210,1280)
			_valve(c,305)
			var y := 247 if lifted else 447
			c.draw_rect(Rect2(630,334,155,15),Art.GOLD if not lifted else Art.MINT)
			c.draw_rect(Rect2(650,y,110,90),Art.INK)
			c.draw_rect(Rect2(656,y+5,98,80),Art.GOLD,false,6)
			c.draw_line(Vector2(656,y+5),Vector2(754,y+85),Art.GOLD,7)
			if not untied:
				Art._anchor(c,Vector2(705,312),false,true,c.marked==2,t)
				c.draw_line(Vector2(705,312),Vector2(705,540),Art.MINT,4)
		2:
			_water(c,185,168,1095)
			c.draw_rect(Rect2(310,343,60,207),Art.SLATE)
			c.draw_rect(Rect2(820,160,60,249),Art.SLATE)
			_valve(c,515)
			if frozen:
				c.draw_rect(Rect2(610,183,44,359),Color(BLUE,0.42))
				c.gardens._snow(c,Vector2(633,300))
			else:
				for i in 6:
					var p := Vector2(680-fmod(t*135+i*21,130),220+i*51)
					c.draw_line(p,p+Vector2(-56,0),BLUE,5)
					Art._poly(c,[p+Vector2(-66,0),p+Vector2(-46,-12),p+Vector2(-46,12)],BLUE)
		3:
			if full: _water(c,330,221,950,not isolated)
			c.draw_line(Vector2(215,312),Vector2(410,216),Art.MINT if isolated else HOT,6)
			Art._anchor(c,Vector2(215,312),false,not isolated,c.marked==4,t)
			if not isolated:
				for i in 4: c.plant._bolt(c,Vector2(398+i*154,288),HOT)
			_valve(c,480)
			c.plant._socket(c,840,powered,5)
		4:
			for i in 4:
				var x: int = MACHINES[i]
				var color := Art.MINT if machines[i] else Art.GOLD
				var y := 175+35*i
				var end := 546 if i==1 else 1090
				c.draw_polyline(PackedVector2Array([Vector2(x,363),Vector2(x,y),Vector2(end,y)]),color,4)
				c.plant._socket(c,x,machines[i],6+i)
				if i==1:
					c.draw_line(Vector2(end-8,y-10),Vector2(end+8,y+10),HOT,7)
					c.draw_line(Vector2(end-8,y+10),Vector2(end+8,y-10),HOT,7)
				else:
					c.draw_circle(Vector2(end,y),14,color)
			for i in 3: c.draw_circle(Vector2(75,220+53*i),17,Art.GOLD if i<3-machines.count(true) else Art.SLATE)
			c.draw_string(ThemeDB.fallback_font,Vector2(152,427),"Titan  ↺",0,-1,24,Art.GOLD)
			for i in 2: Art.hero(c,Vector2(1155+i*62,550),t,true,false,-1,false)
	if c.marked >= 0:
		c.draw_arc(c.player-Vector2(0,8),29,PI,TAU,24,Art.MINT,5)
	Art._gate(c,1070,float(ready_gate()))
	if ready_gate(): c.draw_string(ThemeDB.fallback_font,Vector2(1090,374),"→",0,-1,58,Art.MINT)
	if underwater(c.player.x):
		c.draw_rect(Rect2(835,102,265,14),Art.INK)
		c.draw_rect(Rect2(835,102,265*air/12,14),BLUE if air>4 else HOT)
		c.draw_string(ThemeDB.fallback_font,Vector2(761,119),"Luft",0,-1,22,Color.WHITE)


func _draw_wave(c) -> void:
	if barrier<1:
		for i in 3: c.draw_rect(Rect2(975,382+55*i,140,51),Art.GOLD)
	if barrier<2:
		_valve(c,1760)
		_water(c,1890,230,410)
		for j in 5:
			var a := Vector2(2200-fmod(c.clock*180+j*65,260),285+52*j)
			c.draw_line(a,a+Vector2(64,0),BLUE,5)
			Art._poly(c,[a-Vector2(12,0),a+Vector2(12,-10),a+Vector2(12,10)],BLUE)
	else:
		_water(c,1890,492,410)
	if barrier<3:
		_water(c,3010,160,230)
		c.gardens._snow(c,Vector2(3120,340))
	else:
		c.draw_rect(Rect2(3010,520,230,30),Color("#bcf7ff"))
	if barrier<4:
		for i in 6: c.draw_rect(Rect2(4230+i*22,212,15,338),Color("#bc8ef7"))
	c.plant._socket(c,5250,barrier==5,15)
	Art._gate(c,5380,float(barrier==5))
	Art._poly(c,[Vector2(5800,460),Vector2(6090,460),Vector2(6020,550),Vector2(5860,550)],Art.GOLD)
	c.draw_line(Vector2(5950,230),Vector2(5950,470),Art.INK,10)
	Art._poly(c,[Vector2(5940,230),Vector2(5940,435),Vector2(5810,435)],Color.WHITE)
	var x := wave()
	c.draw_rect(Rect2(x-650,176,635,375),Color("#167ec4"))
	for i in 9:
		var p := Vector2(x-30+12*sin(i+c.clock*6),207+39*i)
		c.draw_circle(p,34,BLUE)
		c.draw_circle(p-Vector2(10,0),28,Color("#167ec4"))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_rect(Rect2(38,147,1204*c.player.x/FINISH,10),Art.MINT)
	c.draw_rect(Rect2(38,159,1204*maxf(0,x)/FINISH,8),BLUE)
	c.draw_set_transform(Vector2(-c.camera_x,0))
