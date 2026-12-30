extends RefCounted

const Art = preload("res://game/art.gd")
const Powers = preload("res://game/fortress.gd")
const PATH := "user://eigene_level.cfg"
const COLS := 12
const ROWS := 5
const CELL := 90
const ORIGIN := Vector2(100,120)
const SLOTS := 6
const RED := Color("#ff8076")
const LINKS := [Color("#77caff"),Art.GOLD,Color("#ef98d7")]
const TOOLS := ["Start","Ziel","Mauer","Kugel","Sperre","Schalter","Tor","Laser","Radierer"]
# Decades encode the kind, units encode the power or circuit.
enum { EMPTY, START, GOAL, WALL, ORB, LOCK, SWITCH, GATE, LASER }
const BRUSH := [START,GOAL,WALL,ORB,LOCK,SWITCH,GATE,LASER,EMPTY]
var share := preload("res://game/level_share.gd").new()
var cfg := ConfigFile.new()
var slot := 0
var cells := []
var history := []
var brush := 2
var power := 1
var link := 1
var choosing := false
var confirm := false
var testing := false
var won := false
var dirty := false
var hero := 0
var hearts := 3
var active := 0
var inventory := 0
var circuits := 0
var steps := 0
var ticks := 0.0
var note := ""
var facing := 1


func open() -> bool:
	cfg = ConfigFile.new()
	var result := cfg.load(PATH)
	if result!=OK and result!=ERR_FILE_NOT_FOUND:
		return false
	select_slot(clampi(int(cfg.get_value("editor","slot",0)),0,SLOTS-1))
	return true


func blank() -> Array:
	var level := []
	level.resize(COLS*ROWS)
	level.fill(0)
	level[24] = START*10
	level[35] = GOAL*10
	return level


func valid_tile(tile) -> bool:
	if not tile is int or tile<0: return false
	var kind: int = tile/10
	var key: int = tile%10
	if kind in [ORB,LOCK]: return key>=1 and key<=8
	if kind in [SWITCH,GATE]: return key>=1 and key<=3
	return kind in [EMPTY,START,GOAL,WALL,LASER] and key==0


func select_slot(index: int) -> void:
	slot = posmod(index,SLOTS)
	history.clear()
	choosing = false
	confirm = false
	testing = false
	cells = blank()
	var data = cfg.get_value(str(slot),"tiles",[])
	if data is Array and data.size()==cells.size() and data.all(valid_tile):
		cells = data.duplicate()
	elif slot==0:
		for i in [3,15,39,51,7,19,43,55]:
			cells[i] = WALL*10
		cells[13] = ORB*10+3
		cells[27] = LOCK*10+3
		cells[41] = SWITCH*10+1
		cells[31] = GATE*10+1
		cells[33] = LASER*10
	note = "Bauteil wählen und auf ein Feld tippen. Test startet dein Rätsel."
	save()


func save() -> void:
	cfg.set_value("editor","slot",slot)
	cfg.set_value(str(slot),"tiles",cells.duplicate())
	dirty = cfg.save(PATH)!=OK


func remember() -> void:
	history.append(cells.duplicate())
	if history.size()>80: history.pop_front()


func place(i: int) -> void:
	var kind: int = BRUSH[brush]
	var tile := kind*10
	if kind in [ORB,LOCK]: tile+=power
	if kind in [SWITCH,GATE]: tile+=link
	if cells[i]==tile: return
	remember()
	if kind in [START,GOAL]:
		var old := cells.find(tile)
		if old>=0: cells[old]=0
	cells[i] = tile
	note = "Gespeichert   ·   "+TOOLS[brush]+"   ·   Tippe weitere Felder an."
	save()


func adjacent(i: int,j: int) -> bool:
	return j>=0 and j<cells.size() and (abs(i-j)==COLS or (abs(i-j)==1 and i/COLS==j/COLS))


func blocked(tile: int,bag: int,links: int) -> bool:
	var bit := 1<<(tile%10)
	match tile/10:
		WALL: return true
		LOCK: return not (bag & bit)
		GATE: return not (links & bit)
	return false


func problem(level: Array = cells) -> String:
	var start := level.find(START*10)
	if start<0: return "Bitte setze erst ein Startfeld."
	if not level.has(GOAL*10): return "Bitte setze noch ein Ziel."
	# Permanent switches and reusable powers only expand the reachable area.
	var seen := {start:true}
	var bag := 0
	var links := 0
	var changed := true
	while changed:
		changed = false
		for i in seen.keys():
			for j in [i-1,i+1,i-COLS,i+COLS]:
				if seen.has(j) or not adjacent(i,j): continue
				var tile: int = level[j]
				if blocked(tile,bag,links): continue
				if tile==GOAL*10: return ""
				if tile/10==ORB: bag |= 1<<(tile%10)
				if tile/10==SWITCH: links |= 1<<(tile%10)
				seen[j] = true
				changed = true
	return "Kein Weg zum Ziel. Sind Kugeln und Schalter vor den Sperren erreichbar?"


func play() -> void:
	note = problem()
	if not note.is_empty(): return
	testing = true
	won = false
	choosing = false
	confirm = false
	hero = cells.find(START*10)
	hearts = 3
	active = 0
	inventory = 0
	circuits = 0
	steps = 0
	ticks = 0
	note = "Tippe ein Nachbarfeld an. Bei roten Lasern warten!"


func hot(i: int) -> bool:
	return fmod(ticks+i*0.43,4.0)<2.0


func choose(k: int) -> void:
	if inventory & (1<<k):
		active = k
		note = "Aktiv · "+Powers.NAMES[k]
	else:
		note = "Sammle zuerst die Kugel für "+Powers.NAMES[k]+"."


func move(i: int,g) -> void:
	if not testing or won or hearts==0: return
	if not adjacent(hero,i):
		note = "Gehe ein Feld nach oben, unten, links oder rechts."
		return
	var tile: int = cells[i]
	var kind := tile/10
	var key := tile%10
	if blocked(tile,1<<active,circuits):
		match kind:
			WALL: note = "Hier steht eine Mauer."
			GATE: note = "Suche Schalter "+str(key)+"."
			LOCK: note = "Wähle "+Powers.NAMES[key]+" für diese Sperre."
		return
	if kind==LASER and hot(i):
		hearts-=1
		g.sound.play_event("lost")
		note = "Ein Herz weg! Warte auf Grün." if hearts else "Alle Herzen weg. Mit Neustart geht es von vorn los."
		return
	if abs(hero-i)==1: facing = 1 if i>hero else -1
	hero = i
	steps+=1
	note = "Tippe das nächste Feld an."
	if kind==ORB and not (inventory & (1<<key)):
		inventory |= 1<<key
		note = Powers.NAMES[key]+" gefunden! Wähle die Kraft unten aus."
		g.sound.play_event("spark")
	elif kind==SWITCH:
		circuits |= 1<<key
		note = "Alle Tore mit der "+str(key)+" sind offen."
		g.sound.play_event("spark")
	elif kind==GOAL:
		won = true
		g.sound.play_event("spark")
		note = "Geschafft!   ·   %d Schritte   ·   %d Herzen übrig" % [steps,hearts]


func back(g) -> void:
	if not testing and share.state!=share.CLOSED:
		share.back(self)
		return
	if choosing or confirm:
		choosing = false
		confirm = false
	elif testing:
		testing = false
		note = "Vorschau · Noch nicht gespeichert." if share.state==share.PREVIEW else "Zurück am Bauplan. Deine Strecke ist unverändert."
	elif not dirty:
		g.editing = false
		g.ui.visible = true
	else:
		save()


func press(p: Vector2,g) -> void:
	if not testing and share.state!=share.CLOSED:
		share.press(p,self)
		return
	if dirty and p.y<78 and p.x>=174 and p.x<555:
		save()
		if dirty: return
	if p.y<78:
		if p.x<160: back(g)
		elif p.x>=1080 and not choosing and not confirm: play()
		elif not testing and not choosing and not confirm:
			if p.x>=174 and p.x<255: select_slot(slot-1)
			elif p.x>=470 and p.x<555: select_slot(slot+1)
			elif p.x>=585 and p.x<810 and not history.is_empty():
				cells = history.pop_back()
				note = "Letzte Änderung zurückgenommen."
				save()
			elif p.x>=825 and p.x<950: confirm = true
			elif p.x>=955 and p.x<1075:
				if dirty: save()
				if not dirty: share.menu()
		return
	if confirm:
		if Rect2(360,350,260,76).has_point(p): confirm = false
		elif Rect2(660,350,260,76).has_point(p):
			remember()
			cells = blank()
			confirm = false
			note = "Leere Strecke. Rückgängig holt den alten Bauplan zurück."
			save()
		return
	if choosing:
		if p.y>=594 and p.x>=40 and p.x<1240:
			if BRUSH[brush] in [ORB,LOCK]: power = 1+int((p.x-40)/150)
			else: link = 1+int((p.x-40)/400)
			choosing = false
			note = "Tippe auf das Feld für "+TOOLS[brush]+"."
		return
	if p.y>=594 and p.x>=40 and p.x<1240:
		if testing:
			if hearts>0 and not won: choose(1+int((p.x-40)/150))
		else:
			brush = int((p.x-40)*9/1200)
			choosing = BRUSH[brush] in [ORB,LOCK,SWITCH,GATE]
			note = "Wähle die Kraft." if BRUSH[brush] in [ORB,LOCK] else ("Wähle die gemeinsame Nummer für Schalter und Tor." if choosing else "Tippe auf ein Feld.")
		return
	var d := p-ORIGIN
	if d.x>=0 and d.y>=0 and d.x<COLS*CELL and d.y<ROWS*CELL:
		var i := int(d.x/CELL)+COLS*int(d.y/CELL)
		if testing: move(i,g)
		else: place(i)


func handle(e: InputEvent,g) -> void:
	if e is InputEventScreenTouch and e.pressed: press(e.position,g)
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION:
		press(e.position,g)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: back(g)
		elif testing and not won and hearts>0:
			if e.keycode>=KEY_1 and e.keycode<=KEY_8: choose(e.keycode-KEY_1+1)
			elif e.keycode==KEY_LEFT: move(hero-1,g)
			elif e.keycode==KEY_RIGHT: move(hero+1,g)
			elif e.keycode==KEY_UP: move(hero-COLS,g)
			elif e.keycode==KEY_DOWN: move(hero+COLS,g)


func label(c,p: Vector2,value: String,size:=22,color:=Color.WHITE,width:=220) -> void:
	c.draw_string(ThemeDB.fallback_font,p+Vector2(-width*0.5,size*0.35),value,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)


func panel(c,r: Rect2,value: String,fill:=Art.SLATE,ink:=Color.WHITE) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(13)
	c.draw_style_box(style,r)
	if value!="": label(c,r.get_center(),value,22,ink)


func icon(c,p: Vector2,k: int,scale: float) -> void:
	c.draw_set_transform(p,0,Vector2.ONE*scale)
	c._draw_power(Vector2.ZERO,k,Powers.COLORS[k],true)
	c.draw_set_transform(Vector2.ZERO)


func tile_art(c,p: Vector2,tile: int,index: int) -> void:
	var key := tile%10
	var kind := tile/10
	var color: Color = LINKS[key-1] if kind in [SWITCH,GATE] else Art.MINT
	match kind:
		START:
			c.draw_arc(p,24,0,TAU,32,Art.MINT,5)
			Art._poly(c,[p+Vector2(-7,-12),p+Vector2(12,0),p+Vector2(-7,12)],Art.MINT)
		GOAL:
			c.draw_line(p+Vector2(-15,26),p-Vector2(15,27),Color.WHITE,5)
			Art._poly(c,[p-Vector2(15,27),p+Vector2(25,-15),p+Vector2(-15,0)],Art.GOLD)
		WALL:
			for j in 3:
				var split := 24 if j==1 else 44
				c.draw_rect(Rect2(p+Vector2(-33,j*21-30),Vector2(split,18)),Color("#8598a9"))
				c.draw_rect(Rect2(p+Vector2(-30+split,j*21-30),Vector2(63-split,18)),Color("#627e96"))
		ORB,LOCK:
			if kind==ORB and testing and (inventory & (1<<key)): return
			if kind==LOCK:
				c.draw_rect(Rect2(p-Vector2(35,35),Vector2(70,70)),Art.MINT if testing and active==key else RED,false,5)
			icon(c,p,key,0.58)
		SWITCH,GATE:
			var opened := testing and (circuits & (1<<key))!=0
			if kind==SWITCH:
				c.draw_circle(p,28,color)
				c.draw_arc(p,32,0,TAU,32,Art.MINT if opened else Art.INK,4)
			else:
				for side in [-1,1]:
					c.draw_rect(Rect2(p+Vector2(side*29-4,-30),Vector2(8,60)),color)
				c.draw_rect(Rect2(p-Vector2(33,31),Vector2(66,7 if opened else 58)),color)
			label(c,p,str(key),27,Art.MINT if opened and kind==GATE else Art.INK)
		LASER:
			var beam := RED if not testing or hot(index) else Art.MINT
			for side in [-1,1]:
				c.draw_rect(Rect2(p+Vector2(29*side-5,-23),Vector2(10,46)),beam)
			if beam==RED:
				for y in [-12,0,12]: c.draw_line(p+Vector2(-26,y),p+Vector2(26,y),RED,4)
			else: label(c,p,"✓",28,Art.MINT)


func draw(c) -> void:
	if not testing and share.state not in [share.CLOSED,share.PREVIEW,share.REPLACE]:
		share.draw(c,self)
		return
	c.draw_rect(Rect2(0,0,1280,720),Color("#101e35"))
	panel(c,Rect2(16,12,143,58),"Zurück" if choosing or confirm else (("Vorschau" if share.state==share.PREVIEW else "Bauen") if testing else "Menü"))
	if testing:
		label(c,Vector2(295,41),"Gastlevel" if share.state==share.PREVIEW else "Level "+str(slot+1),26,Art.GOLD)
		for j in 3: c._heart(Vector2(452+j*49,42),RED if j<hearts else Art.SLATE)
		label(c,Vector2(829,41),"Aktiv · "+(Powers.NAMES[active] if active else "keine Kraft"),23,Art.MINT,380)
	else:
		panel(c,Rect2(174,12,81,58),"◀")
		label(c,Vector2(362,41),"Level %d / %d" % [slot+1,SLOTS],26,Art.GOLD)
		panel(c,Rect2(470,12,85,58),"▶")
		panel(c,Rect2(585,12,225,58),"Rückgängig",Art.SLATE,Color("#8194ab") if history.is_empty() else Color.WHITE)
		panel(c,Rect2(825,12,125,58),"Leeren")
		panel(c,Rect2(955,12,120,58),"Teilen",Art.GOLD,Art.INK)
	panel(c,Rect2(1080,12,180,58),"Neustart" if testing else "Test  ▶",Art.MINT,Art.INK)
	label(c,Vector2(640,94),"Speichern fehlgeschlagen!" if dirty else note,22,RED if dirty or (testing and hearts==0) else Art.GOLD,1220)
	for i in cells.size():
		var p := ORIGIN+Vector2(i%COLS,i/COLS)*CELL+Vector2.ONE*45
		var r := Rect2(p-Vector2.ONE*43,Vector2.ONE*86)
		var nearby: bool = testing and adjacent(hero,i) and cells[i]!=WALL*10 and not won and hearts>0
		panel(c,r,"",Color("#29536a") if nearby else Color("#20364e"))
		if nearby: c.draw_rect(r.grow(-2),Color("#49849b"),false,2)
		tile_art(c,p,cells[i],i)
		if testing and i==hero:
			c.draw_circle(p,39,Art.GOLD if won else Art.INK)
			c.draw_set_transform(p+Vector2(0,34),0,Vector2.ONE*0.61)
			Art.hero(c,Vector2.ZERO,ticks,false,false,facing,active==1)
			c.draw_set_transform(Vector2.ZERO)
	if choosing and BRUSH[brush] in [SWITCH,GATE]:
		for i in 3: panel(c,Rect2(45+400*i,597,390,104),"Kreis "+str(i+1),LINKS[i],Art.INK)
	elif testing or choosing:
		for i in 8:
			var p := Vector2(115+150*i,650)
			panel(c,Rect2(p-Vector2(71,55),Vector2(142,110)),"",Art.MINT if testing and active==i+1 else Art.SLATE)
			if not testing or inventory & (1<<(i+1)): icon(c,p,i+1,0.97)
			else: label(c,p,Powers.NAMES[i+1],18,Color("#91a3bd"))
	else:
		for i in 9:
			var x := 40+(i+0.5)*1200/9
			var p := Vector2(x,634)
			var r := Rect2(x-63,593,126,116)
			panel(c,r,"",Color("#355674") if i==brush else Art.SLATE)
			if i==brush: c.draw_rect(r.grow(-2),Art.GOLD,false,3)
			var kind: int = BRUSH[i]
			if kind==EMPTY: label(c,p,"×",45,RED)
			else: tile_art(c,p,kind*10+(power if kind in [ORB,LOCK] else link),0)
			label(c,Vector2(x,688),TOOLS[i],19)
	if confirm:
		c.draw_rect(Rect2(0,0,1280,720),Color(0,0,0,0.65))
		panel(c,Rect2(320,238,640,222),"",Art.INK)
		label(c,Vector2(640,295),"Level %d wirklich leeren?" % (slot+1),29,Color.WHITE,600)
		panel(c,Rect2(360,350,260,76),"Abbrechen")
		panel(c,Rect2(660,350,260,76),"Leeren",RED,Art.INK)

	if not testing and share.state in [share.PREVIEW,share.REPLACE]: share.draw(c,self)
