extends RefCounted

const Art = preload("res://game/art.gd")
const NAMES := ["Werkhof","Maschinenhalle","Kraftwerk","Die Flucht","Fabrik und Labor","Wolkenlauf","Gärten","Versunkene Stadt","Tempel der Zeit","Festung"]
const START := [0,5,10,15,16,21,22,27,33,38]
const POINTS := [Vector2(130,261),Vector2(385,261),Vector2(640,261),Vector2(895,261),Vector2(1150,261),
	Vector2(1150,480),Vector2(895,480),Vector2(640,480),Vector2(385,480),Vector2(130,480)]
var visible := false
var confirm := false
var selected := 0
var position := 0.0
var held := 0.0


func open(index: int) -> void:
	visible = true
	confirm = false
	selected = index
	position = index
	held = 0


func step(dt: float, direction: float) -> void:
	if direction == 0:
		held = 0
	else:
		held -= dt
		if held <= 0:
			confirm = false
			selected = clampi(selected + int(direction),0,POINTS.size()-1)
			held = 0.38
	position = move_toward(position,selected,dt*5)


func pick(p: Vector2) -> void:
	for i in POINTS.size():
		if POINTS[i].distance_to(p) < 96:
			confirm = false
			selected = i
			return


func draw(c) -> void:
	c.draw_rect(Rect2(0,0,1280,720),Color("#102f49"))
	for j in 17:
		for i in 12:
			var p := Vector2(115*i+24*sin(j),162+24*j)
			c.draw_arc(p,16,0.2,2.9,10,Color("#1c425c"),3)
	for i in POINTS.size()-1:
		var color := Art.GOLD if c.best >= START[i+1] else Art.SLATE
		for j in 15:
			c.draw_circle(POINTS[i].lerp(POINTS[i+1],j/15.0),4,color)
	for i in POINTS.size():
		var p: Vector2 = POINTS[i]
		var open_world: bool = c.best >= START[i]
		var tint := Art.MINT if open_world else Color("#768699")
		c.draw_circle(p,55,Art.INK)
		c.draw_arc(p,51,0,TAU,40,tint,6)
		if i==selected: c.draw_arc(p,63,0,TAU,44,Art.GOLD,4)
		if open_world:
			c.draw_string(ThemeDB.fallback_font,p+Vector2(-40,12),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,80,34,tint)
		else:
			c.draw_arc(p+Vector2(0,-6),13,PI,TAU,20,tint,6)
			c.draw_rect(Rect2(p+Vector2(-19,-6),Vector2(38,28)),tint)
		c.draw_string(ThemeDB.fallback_font,p+Vector2(-130,87),NAMES[i],HORIZONTAL_ALIGNMENT_CENTER,260,21,tint)
		if open_world:
			for n in 3:
				star(c,p+Vector2(29*(n-1),108),13,Art.GOLD if n<c.stars[i] else Color("#58748c"))
	var i := mini(POINTS.size()-2,int(position))
	var foot: Vector2 = POINTS[i].lerp(POINTS[i+1],position-i)
	Art.hero(c,foot-Vector2(0,36),c.clock,false,position!=selected,1 if selected>position else -1,true)
	Art.controls(c,c.best>=START[selected] and position==selected)
	c.draw_string(ThemeDB.fallback_font,Vector2(280,654),"1 Ziel   ·   2 ohne Herzverlust   ·   3 zusätzlich Geheimnis",HORIZONTAL_ALIGNMENT_CENTER,720,23,Color.WHITE)


static func star(c, center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(center+Vector2.UP.rotated(i*PI/5)*radius*(1.0 if i%2==0 else 0.47))
	c.draw_colored_polygon(points,color)
