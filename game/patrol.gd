extends RefCounted

const Art = preload("res://game/art.gd")
const AMBER := Color("#ffb84c")
const WARN := Color("#ff8872")
const WATCH := 2.8
var left: float
var right: float
var period: float
var time := 0.0
var alert := 0.0
var uniform: Color


func _init(start: float, end: float, away: float, coat: Color) -> void:
	left = start
	right = end
	period = WATCH+away
	uniform = coat


func watching() -> bool:
	return time < WATCH


func step(g, dt: float, previous: float) -> void:
	time = fmod(time+dt,period)
	alert = maxf(0,alert-dt)
	# Sweep the movement segment too, so a slow frame can't skip the beam.
	if not watching() or maxf(previous,g.player.x)<left or minf(previous,g.player.x)>right:
		return
	g.player.x = right+15 if previous>right else left-75
	g.release_direction = true
	g.moving = false
	g.touches.clear()
	g.mouse_direction = 0
	if alert<=0: g.sound.play_event("wrong")
	alert = 0.75


func closing(x: float) -> bool:
	return not watching() and x<left and period-time < (right-maxf(x,left-155))/280.0+0.2


func hint(x: float) -> String:
	if x<left-155 or x>right: return ""
	if alert>0 and watching(): return "Entdeckt! Bleib kurz vor der Linie stehen."
	if watching(): return "Warte, bis die Wache sich umdreht."
	if x>=left: return "Weiter! Lauf bis hinter die zweite Linie."
	if closing(x): return "Gleich schaut die Wache wieder her. Warte kurz."
	return "Jetzt vorbei! Lauf bis hinter die zweite Linie."


func draw(c) -> void:
	if left>c.camera_x+1300 or right<c.camera_x-20: return
	var watch := watching()
	var phase := time/WATCH if watch else (time-WATCH)/(period-WATCH)
	var travel := smoothstep(0,1,phase)
	var x := lerpf(right-42,left+42,travel if watch else 1.0-travel)
	var dir := -1 if watch else 1
	var stride := sin(phase*TAU*2)*sin(phase*PI)
	var foot := Vector2(x,327)
	var coat := foot+Vector2(0,-51-absf(stride)*3)
	var head := coat-Vector2(0,31)
	var lamp := coat+Vector2(37*dir,5)
	var stop := watch or closing(c.player.x)
	var tint := AMBER if stop else Art.MINT
	if watch:
		Art._poly(c,[lamp,Vector2(right,550),Vector2(left,550)],Color(1,0.78,0.25,0.31))
		for edge in [left,right]:
			c.draw_line(lamp,Vector2(edge,550),Color(1,0.86,0.52,0.65),2)
	else:
		c.draw_line(lamp,lamp+Vector2(14,-4),Art.GOLD,4)
	c.draw_rect(Rect2(left,327,right-left,13),Art.INK)
	c.draw_line(Vector2(left,329),Vector2(right,329),tint,3)
	for edge in [left,right]:
		c.draw_line(Vector2(edge,288),Vector2(edge,327),Art.SLATE,7)
		c.draw_rect(Rect2(edge-4,524,8,27),tint)
	c.draw_line(Vector2(left,290),Vector2(right,290),Art.SLATE,5)
	# Boots, articulated legs and reflective jacket.
	for side in [-1,1]:
		var shoe := foot+Vector2(side*(10+stride*9),-5-maxf(0,side*stride)*7)
		var knee := (coat+shoe)*0.5+Vector2(dir*5,7)
		c.draw_polyline(PackedVector2Array([coat,knee,shoe,shoe+Vector2(dir*9,0)]),Art.INK,10)
	c.draw_rect(Rect2(coat-Vector2(17,15),Vector2(34,37)),Art.INK)
	c.draw_rect(Rect2(coat-Vector2(14,14),Vector2(28,32)),uniform)
	c.draw_line(coat+Vector2(-14,10),coat+Vector2(14,10),Art.GOLD,5)
	c.draw_circle(head,19,Art.INK)
	c.draw_circle(head+Vector2(3*dir,2),15,Color("#efb184"))
	c.draw_circle(head+Vector2(11*dir,2),3,Art.INK)
	c.draw_arc(head,13,PI,TAU,20,uniform,10)
	c.draw_line(head-Vector2(dir*17,6),head+Vector2(dir*25,-6),Art.INK,6)
	c.draw_line(coat+Vector2(dir*10,-6),lamp,uniform,11)
	c.draw_circle(lamp,9,Art.INK)
	c.draw_circle(lamp,6,Art.GOLD)
	var center := Vector2((left+right)/2,398)
	c.draw_circle(center,23,Art.INK)
	c.draw_arc(center,20,-PI/2,TAU*(1-phase)-PI/2,35,tint,4)
	if stop:
		c.draw_rect(Rect2(center-Vector2(9,3),Vector2(18,6)),tint)
	else:
		c.draw_line(center-Vector2(10,0),center+Vector2(8,0),tint,4)
		for side in [-1,1]:
			c.draw_line(center+Vector2(1,side*8),center+Vector2(9,0),tint,4)
	if alert>0:
		c.draw_circle(head-Vector2(0,42),16,WARN)
		c.draw_string(ThemeDB.fallback_font,head-Vector2(16,34),"!",HORIZONTAL_ALIGNMENT_CENTER,32,24,Art.INK)
