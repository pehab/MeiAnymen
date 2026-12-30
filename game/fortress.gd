extends RefCounted

const Art = preload("res://game/art.gd")
const NAMES := ["","Faden","Titan","Frost","Volt","Schatten","Aero","Aqua","Chronos"]
const COLORS := [Color.WHITE,Art.MINT,Art.GOLD,Color("#91eaff"),Color("#ffe054"),Color("#cc9fff"),Color("#a8eda7"),Color("#61baff"),Color("#83eee4")]
const RED := Color("#ff8077")
const WALL := Color("#413657")
const PADS := [250,510,770,1030]
const ORDER := [[1,3,0,2],[2,0,3,1,2]]
const HANDS := [[1,2,3,0],[2,0,3,1]]
const MASKS := [3,7,14,12]
const BOSS := [[1,2],[3,4,5],[6,7,8]]
const RUN := [2,3,1,6,5,7,4,8]
const LIMIT := 45.0
const END := 7980
const Patrol = preload("res://game/patrol.gd")
var sentry := Patrol.new(520,755,3.2,Color("#a572c6"))
var mask := 0
var phase := 0
var room := 0
var moves := 0
var ticks := 0.0
var held := 0
var tiles := []
var flash := 0.0
var elapsed := 0.0
var record := 0.0
var last := 0.0


func owns(k: int) -> bool:
	return k>=1 and k<=8 and (mask & (1<<(k-1)))!=0


func count() -> int:
	var n := 0
	for k in range(1,9):
		if owns(k): n+=1
	return n


func available(k: int) -> bool:
	return not owns(k) and k<=2+2*floori(count()/2.0)


func reset(g) -> void:
	room = 0
	moves = 0
	held = 0
	ticks = 0
	flash = 0
	elapsed = last if g.done else 0.0
	g.player = Vector2(END if g.done else 130,550)
	if g.done: moves = 8


func save(cfg: ConfigFile) -> void:
	cfg.set_value("keep","mask",mask)
	cfg.set_value("keep","phase",phase)
	cfg.set_value("keep","last",last)
	cfg.set_value("keep","record",record)


func load_state(cfg: ConfigFile) -> void:
	mask = int(cfg.get_value("keep","mask",0)) & 255
	phase = clampi(int(cfg.get_value("keep","phase",0)),0,3) if mask==255 else 0
	last = float(cfg.get_value("keep","last",0))
	record = float(cfg.get_value("keep","record",0))


func gate(i: int) -> int:
	return 985+i*910


func dial(i: int) -> int:
	if held & (1<<i): return HANDS[room-3][i]
	return (floori(ticks*(1.15+i*0.18))+i)%4


func shield() -> bool:
	return fmod(ticks,4.0)<1.25


func target(g) -> int:
	var x: float = g.player.x
	if g.done or room>=10: return -1
	if phase==3:
		if moves<8 and x>=gate(moves)-350: return RUN[moves]
		return -1
	if phase>0 or room==9:
		return expected() if x>=435 and x<=845 else -1
	if room==0:
		if x<75 and not (g.secrets & 512): return 10
		if x>1205 and not (g.secrets & 1024): return 11
		if mask==255: return 9 if absf(x-640)<100 else -1
		for i in 8:
			if absf(x-(185+i*130))<63 and available(i+1): return i+1
	else:
		for i in 4:
			if absf(x-PADS[i])<112: return i
	return -1


func expected() -> int:
	var pattern: Array = BOSS[phase]
	return pattern[pattern.size()-1-moves if phase==1 else moves]


func use_power(g) -> void:
	var id := target(g)
	if id<0: return
	flash = 0
	if phase==3:
		if g.active_power!=id:
			flash = 0.65
			g.sound.play_event("wrong")
			return
		moves+=1
	elif phase>0 or room==9:
		if shield() or g.active_power!=id:
			g._lose_life()
			return
		moves+=1
		if moves==BOSS[phase].size():
			phase+=1
			reset(g)
			g._save_game()
	elif room==0:
		if id>=10:
			var key := 5 if id==10 else 7
			if g.active_power!=key: return
			room = id
			sentry.time = 0
			sentry.alert = 0
			g.player.x = 130
		else:
			room = id
			ticks = 0
			moves = 0
			held = 0
			tiles = [3,1,4,2,5] if room==5 else [5,3,1,4,2]
			g.player.x = 130
	else:
		if room>2 and g.active_power!=room-2:
			flash = 0.8
			return
		var solved := false
		if room<=2:
			if id==ORDER[room-1][moves]:
				moves+=1
				solved = moves==ORDER[room-1].size()
			else:
				moves = 0
				flash = 0.7
		elif room<=4:
			if dial(id)==HANDS[room-3][id]: held |= 1<<id
			else: flash = 0.5
			solved = held==15
		elif room<=6:
			var tmp: int = tiles[id]
			tiles[id] = tiles[id+1]
			tiles[id+1] = tmp
			solved = tiles==[1,2,3,4,5]
		else:
			held ^= MASKS[id]
			solved = held==(15 if room==7 else 5)
		if solved:
			var won := room
			mask |= 1<<(won-1)
			reset(g)
			g.player.x = 185+(won-1)*130
			g._save_game()
	if flash>0: g.sound.play_event("wrong")
	else: g._pulse(g.player-Vector2(0,105))
	g.touches.clear()
	g.mouse_direction = 0
	g.marked = target(g)


func step(g,dt: float,direction: float) -> void:
	if g.done: return
	ticks+=dt
	flash = maxf(0,flash-dt)
	var low := 115
	var high := 1165
	if phase==0 and room==0:
		if owns(5): low = 40
		if owns(7): high = 1240
	if phase==3:
		if direction!=0 or elapsed>0: elapsed+=dt
		if elapsed>=LIMIT:
			g._lose_life()
			return
		high = END if moves==8 else gate(moves)-50
	var before: float = g.player.x
	g.player.x = clampf(g.player.x+direction*g.SPEED*dt,low,high)
	g.moving = direction!=0
	if direction!=0: g.facing = direction
	if room>=10:
		sentry.step(g,dt,before)
		if g.player.x>=1080:
			g.secrets |= 512 if room==10 else 1024
			g.lives = mini(6,g.lives+1)
			reset(g)
			g.player.x = 640
			g.touches.clear()
			g.mouse_direction = 0
			g._pulse(g.player-Vector2(0,100))
			g._save_game()
	if phase==3 and g.player.x>=END:
		g.done = true
		last = elapsed
		if record==0 or last<record: record = last
		g._advance(0)
		g._show_menu(true)


func title() -> String:
	if room>=10: return "Geheimgang"
	if phase==3: return "Flucht   ·   %.1f s   ·   %d / 8" % [LIMIT-elapsed,moves]
	if room==9 or phase>0: return "Kraftdieb   ·   Schild %d / 3" % (phase+1)
	if room==0: return "Torhalle   ·   %d / 8 Kräfte" % count()
	return "Prüfung   ·   "+NAMES[room]


func hint(g) -> String:
	if room>=10:
		if g.release_direction: return "Entdeckt! Ein Herz weg. Lass die Taste los."
		var warning := sentry.hint(g.player.x)
		return warning if warning!="" else "Schleich an der Wache vorbei zum goldenen Herz!"
	if g.done: return "Geschafft! Die Kräfte sind frei."
	if phase==3:
		if moves==8: return "Alle Tore offen! Schnell zum Ausgang!"
		return "Wähle "+NAMES[RUN[moves]]+" und drücke die Aktion am Tor."
	if room==9 or phase>0:
		if g.player.x<435 or g.player.x>845: return "Zur Mitte! Rot oder falsche Kraft kostet ein Herz."
		if shield(): return "Stopp! Warte auf Grün. Rot kostet ein Herz."
		return "Von rechts nach links!" if phase==1 else "Von links nach rechts! Nutze die Kräfte bei Grün."
	if room==0:
		if target(g)==10: return "Geheimgang! Öffne die Wand mit Schatten."
		if target(g)==11: return "Geheimgang! Öffne die Quelle mit Aqua."
		if mask==255: return "Alle Kräfte zurück! Starte in der Mitte den Kampf um die Schilde."
		if count()==0: return "Der Kraftdieb hat alle Kräfte! Wähle ein helles Tor mit Aktion."
		return "Wähle ein helles Tor. Schau auch hinter die Seitenwände!"
	if room>2 and g.active_power!=room-2: return "Wähle "+NAMES[room-2]+" für diese Prüfung."
	if room<=2: return "Drücke die Bodenplatten in der gezeigten Reihenfolge."
	if room<=4: return "Stoppe jeden Zeiger am goldenen Punkt."
	if room<=6: return "Tausche Nachbarn, bis die Zahlen von 1 bis 5 stehen."
	return "Triff das obere Muster. Jede Taste schaltet auch ihre Nachbarn."


func label(c,x: float,y: float,value: String,size:=24,color:=Color.WHITE) -> void:
	c.draw_string(ThemeDB.fallback_font,Vector2(x-120,y),value,HORIZONTAL_ALIGNMENT_CENTER,240,size,color)


func draw(c) -> void:
	c.draw_rect(Rect2(c.camera_x,0,1280,720),Color("#17152f"))
	var start := floori(c.camera_x/160)
	for i in range(start,start+10):
		var x := i*160
		c.draw_rect(Rect2(x,144,157,406),WALL)
		c.draw_circle(Vector2(x+80,246),60,Art.INK)
		c.draw_rect(Rect2(x+20,246,120,304),Art.INK)
		for j in 6:
			c.draw_circle(Vector2(x+30+fmod(j*57,100),505-fmod(ticks*22+j*55,270)),2,Art.GOLD)
		c.draw_rect(Rect2(x,516,157,34),WALL.darkened(0.3))
	Art._platform(c,Vector2(0,8400 if phase==3 else 1280),c.camera_x)
	if room>=10:
		sentry.draw(c)
		for j in 8:
			c.draw_arc(Vector2(1100,462),40+j*4,ticks+j,ticks+j+0.6,14,Art.GOLD,3)
		c._heart(Vector2(1100,462+sin(ticks*3)*6),Art.GOLD)
	elif phase==3:
		c.draw_rect(Rect2(c.camera_x+38,139,1200,8),Art.INK)
		c.draw_rect(Rect2(c.camera_x+38,139,1200*(1-elapsed/LIMIT),8),RED if elapsed>35 else Art.MINT)
		for i in 8:
			var x := gate(i)
			if absf(x-c.camera_x-640)>750: continue
			Art._gate(c,x,float(i<moves))
			c._draw_power(Vector2(x,267),RUN[i],COLORS[RUN[i]],true)
			c.draw_line(Vector2(x-350,540),Vector2(x-45,540),Art.MINT if i<moves else Art.GOLD,7)
			label(c,x,370,"✓" if i<moves else str(i+1))
		Art._workshop(c,END,"FREIHEIT",Art.MINT,true,ticks)
	elif room==9 or phase>0:
		_draw_boss(c)
	elif room==0:
		for i in 8:
			var x := 185+130*i
			var k := i+1
			var color: Color = COLORS[k] if available(k) else Art.SLATE
			c.draw_rect(Rect2(x-57,230,114,315),Art.INK)
			c.draw_rect(Rect2(x-57,230,114,315),Art.MINT if owns(k) else color,false,5)
			c._draw_power(Vector2(x,289),k,color,true)
			label(c,x,394,"✓" if owns(k) else ("↓" if available(k) else "×"),34,Art.MINT if owns(k) else color)
			if target(c)==k: c.draw_line(Vector2(x-56,538),Vector2(x+56,538),Color.WHITE,8)
		for side in [0,1]:
			var x: int = 55+1170*side
			if owns(5+side*2) and not (c.secrets & (512<<side)):
				c.draw_rect(Rect2(x-40,382,80,168),Color("#100d21"))
				label(c,x,355,"«" if side==0 else "»",40,Art.GOLD)
				c._heart(Vector2(x,421),Art.GOLD)
		if mask==255: label(c,640,201,"↓ Kraftdieb",32,Art.GOLD)
	else:
		_draw_trial(c)
	if flash>0: c.draw_rect(Rect2(10,144,1260,410),RED,false,5)


func _draw_trial(c) -> void:
	if room<=2:
		var order: Array = ORDER[room-1]
		for j in order.size():
			var x := 640+(j-(order.size()-1)*0.5)*138
			c.draw_circle(Vector2(x,239),47,Art.MINT if j<moves else Art.GOLD)
			label(c,x,252,str(order[j]+1),40,Art.INK)
	elif room<=6 and room>=5:
		for j in 5:
			var x := 120+j*260
			c.draw_rect(Rect2(x-52,213,104,108),Art.MINT if tiles[j]==j+1 else Art.GOLD)
			label(c,x,282,str(tiles[j]),44,Art.INK)
	for i in 4:
		var x: int = PADS[i]
		var active: bool = target(c)==i
		c.draw_rect(Rect2(x-102,536,204,14),Art.MINT if active else Art.SLATE)
		label(c,x,417,str(i+1) if room<=2 else ("↔" if room in [5,6] else "↓"),40,Art.MINT if active else Color.WHITE)
		if room in [3,4]:
			var p := Vector2(x,265)
			c.draw_circle(p,85,Art.INK)
			c.draw_arc(p,78,0,TAU,36,Art.MINT if held & (1<<i) else WALL,8)
			for j in 4:
				c.draw_circle(p+Vector2.UP.rotated(j*PI/2)*62,11,Art.GOLD if HANDS[room-3][i]==j else WALL)
			c.draw_line(p,p+Vector2.UP.rotated(dial(i)*PI/2)*53,Art.MINT,8)
		elif room>=7:
			var goal := 15 if room==7 else 5
			for j in 4:
				if MASKS[i] & (1<<j):
					c.draw_line(Vector2(x,379),Vector2(PADS[j],310),Art.GOLD if active else WALL,4)
			c.draw_circle(Vector2(x,209),30,Art.GOLD if goal & (1<<i) else Art.INK)
			c.draw_circle(Vector2(x,306),34,Art.MINT if held & (1<<i) else Art.INK)


func _draw_boss(c) -> void:
	var color := RED if shield() else Art.MINT
	var p := Vector2(640,307+sin(ticks*2)*9)
	for i in 3-phase:
		c.draw_arc(p,108+i*17,ticks+i*2,ticks+i*2+5.6,64,color,6)
	Art._poly(c,[p+Vector2(-87,90),p+Vector2(-48,-24),p+Vector2(48,-24),p+Vector2(87,90)],Color("#9a5dc2"))
	c.draw_circle(p-Vector2(0,27),65,Color("#713ba3"))
	c.draw_circle(p-Vector2(0,22),49,Art.INK)
	for side in [-1,1]:
		c.draw_line(p+Vector2(10*side,-21),p+Vector2(33*side,-32),Art.GOLD,9)
		c.draw_circle(p+Vector2(111*side,26),21,color)
	label(c,640,359,"×" if shield() else "✓",44,color)
	c.draw_line(Vector2(435,543),Vector2(845,543),color,11)
	var pattern: Array = BOSS[phase]
	for j in pattern.size():
		var k: int = pattern[j]
		var x := 190+j*138 if j==0 else 952+(j-1)*142
		c._draw_power(Vector2(x,268),k,COLORS[k],true)
		var order := pattern.size()-1-j if phase==1 else j
		label(c,x,371,"✓" if order<moves else str(order+1),32,Art.MINT if order<moves else Art.GOLD)
