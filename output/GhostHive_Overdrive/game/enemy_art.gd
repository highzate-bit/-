extends RefCounted

# A visual vocabulary for ordinary Chapter 1 shooters. The battle supplies
# positions, timing, model IDs and velocities; this renderer has no game state.
const INK := Color("#112638")
const CORE := Color("#fff3dd")
const CAST_SHADOW:=Color(0.035,0.075,0.11,0.34)
# Frequently drawn projectiles: build these small local meshes once, not once per bullet.
static var diamond_outer:=PackedVector2Array([Vector2(0,-5),Vector2(5,0),Vector2(0,5),Vector2(-5,0)])
static var diamond_inner:=PackedVector2Array([Vector2(0,-3.6),Vector2(3.6,0),Vector2(0,3.6),Vector2(-3.6,0)])
static var needle_outer:=PackedVector2Array([Vector2(5.3,0),Vector2(-4.2,4.2),Vector2(-4.2,-4.2)])
static var needle_inner:=PackedVector2Array([Vector2(3.3,0),Vector2(-2.8,2.4),Vector2(-2.8,-2.4)])
const PAINT := {
	"EA-01":Color("#ff8bad"), "EG-05":Color("#ddb1ff"),
	"EG-07":Color("#ffab8e"), "EG-01":Color("#fb8092"),
	"EN-01":Color("#aeb1ff"), "ES-01":Color("#e69cdd"),
	"EG-02":Color("#ee997a"), "EG-03":Color("#bfaff0"), "EG-04":Color("#dcaacc"), "ES-02":Color("#e9ad83")
}

static func panel(c:Control,rect:Rect2,tone:Color)->void:
	c.draw_rect(rect,INK)
	c.draw_rect(rect.grow(-1.35),tone)

static func shell(c:Control,points:PackedVector2Array,tone:Color)->void:
	c.draw_colored_polygon(points,tone)
	var edge:=points.duplicate()
	edge.append(points[0])
	c.draw_polyline(edge,INK,1.8,true)

static func draw_unit(c:Control,model:String,pos:Vector2,warning:float=0.0,muted:bool=false)->void:
	var tone:Color=PAINT.get(model,CORE)
	if muted:tone=tone.lerp(Color("#658097"),0.62)
	var trim:=tone.lightened(0.30)
	var metal:=tone.darkened(0.22)
	# A compact contact shadow, behind the hull rather than over its firing cue.
	c.draw_set_transform(pos+Vector2(2,5),0,Vector2(1,0.48))
	c.draw_circle(Vector2.ZERO,11.0 if model=="EN-01" else 14.0,CAST_SHADOW)
	c.draw_set_transform(pos)
	match model:
		"EA-01": # Swept wings and a narrow central cabin; nose faces down.
			shell(c,PackedVector2Array([Vector2(-17,-8),Vector2(-4,-5),Vector2(0,-11),Vector2(4,-5),Vector2(17,-8),Vector2(11,2),Vector2(4,3),Vector2(0,13),Vector2(-4,3),Vector2(-11,2)]),tone)
			c.draw_line(Vector2(-12,-5),Vector2(-6,0),trim,2)
			c.draw_line(Vector2(12,-5),Vector2(6,0),trim,2)
			shell(c,PackedVector2Array([Vector2(0,-8),Vector2(4,1),Vector2(0,10),Vector2(-4,1)]),metal)
			c.draw_line(Vector2(-1,-4),Vector2(-1,3),trim,2.0)
		"EG-05": # Mobile beacon: low carrier with a tall forked aerial.
			panel(c,Rect2(-13,-4,26,14),metal)
			for x in [-10,4]:panel(c,Rect2(x,7,6,6),tone)
			c.draw_line(Vector2(0,3),Vector2(0,-13),INK,4)
			c.draw_line(Vector2(0,1),Vector2(0,-13),trim,1.7)
			for s in [-1,1]:
				c.draw_line(Vector2(s*2,-7),Vector2(s*8,-12),INK,4)
				c.draw_line(Vector2(s*2,-7),Vector2(s*8,-12),tone,1.8)
			c.draw_circle(Vector2(0,-13),3.4,INK);c.draw_circle(Vector2(0,-13),2.1,CORE)
			c.draw_rect(Rect2(-8,1,4,2),trim);c.draw_rect(Rect2(4,1,4,2),trim)
			c.draw_line(Vector2(-12,5),Vector2(11,5),INK,1.5)
			c.draw_line(Vector2(-11,-3),Vector2(-3,-3),trim,1.5)
		"EG-07": # Side-on hauler: separate cabin, cargo blocks and wheels.
			panel(c,Rect2(-16,-6,19,12),tone)
			c.draw_line(Vector2(-10,-4),Vector2(-10,4),metal,2)
			c.draw_line(Vector2(-4,-4),Vector2(-4,4),metal,2)
			shell(c,PackedVector2Array([Vector2(2,-7),Vector2(10,-7),Vector2(15,-2),Vector2(15,6),Vector2(2,6)]),metal)
			c.draw_rect(Rect2(6,-4,5,3),trim)
			c.draw_rect(Rect2(-15,-5,17,3),trim)
			c.draw_rect(Rect2(-15,3,17,2),INK)
			for x in [-11,-4,10]:
				c.draw_circle(Vector2(x,7),4,INK);c.draw_circle(Vector2(x,7),1.5,trim)
		"EG-01": # Wide tracked hull and two separated rectangular outriggers.
			for x in [-15,7]:
				panel(c,Rect2(x,-10,8,21),metal)
				for y in [-6,0,6]:c.draw_line(Vector2(x+1,y),Vector2(x+6,y),tone,1.6)
			shell(c,PackedVector2Array([Vector2(-8,-7),Vector2(8,-7),Vector2(10,-2),Vector2(7,8),Vector2(-7,8),Vector2(-10,-2)]),tone)
			panel(c,Rect2(-3,-3,6,17),trim)
			c.draw_rect(Rect2(-5,-6,9,3),metal)
			c.draw_line(Vector2(-5,-6),Vector2(2,-6),trim,1.5)
		"EN-01": # Slender pointed hull, split wake and bridge.
			for s in [-1,1]:
				c.draw_line(Vector2(s*4,-9),Vector2(s*8,-14),metal,1.8,true)
			shell(c,PackedVector2Array([Vector2(-7,-10),Vector2(7,-10),Vector2(10,-4),Vector2(7,7),Vector2(0,15),Vector2(-7,7),Vector2(-10,-4)]),tone)
			panel(c,Rect2(-5,-5,10,8),metal);c.draw_line(Vector2(-3,0),Vector2(3,0),trim,2)
			c.draw_line(Vector2(0,5),Vector2(0,10),trim,2)
			c.draw_line(Vector2(-6,-8),Vector2(-6,3),trim,1.8)
			c.draw_line(Vector2(6,2),Vector2(1,11),metal,2.2)
		"ES-01": # Dish on tripod. The counterweight reads as a high-side dot.
			for s in [-1,1]:
				c.draw_line(Vector2(0,2),Vector2(s*9,11),INK,4)
				c.draw_line(Vector2(0,2),Vector2(s*9,11),metal,2)
			panel(c,Rect2(-12,9,24,4),tone)
			shell(c,PackedVector2Array([Vector2(-12,-12),Vector2(12,-3),Vector2(8,1),Vector2(3,3),Vector2(-3,2),Vector2(-9,-3)]),tone)
			c.draw_line(Vector2(0,-5),Vector2(5,-13),INK,3)
			c.draw_circle(Vector2(5,-13),2.4,trim)
			c.draw_line(Vector2(-9,-10),Vector2(8,-4),trim,1.6)
		"EG-02","EG-03","EG-04":
			panel(c,Rect2(-12,-7,24,16),metal)
			for x in [-10,2]:panel(c,Rect2(x,7,8,4),tone)
			if model=="EG-02":
				for x in [-5,3]:panel(c,Rect2(x,-7,4,22),trim)
			elif model=="EG-03":
				for x in [-8,1]:shell(c,PackedVector2Array([Vector2(x,-10),Vector2(x+5,-10),Vector2(x+5,9),Vector2(x+2,15),Vector2(x,9)]),trim)
			else:
				c.draw_line(Vector2(-4,5),Vector2(5,-11),trim,3)
				for rad in [4.0,8.0]:c.draw_arc(Vector2(5,-10),rad,-2.8,-0.4,8,tone,1.8,true)
		"ES-02":
			panel(c,Rect2(-15,4,30,7),metal)
			shell(c,PackedVector2Array([Vector2(-13,5),Vector2(-10,-8),Vector2(-3,-8),Vector2(-1,5)]),tone)
			shell(c,PackedVector2Array([Vector2(1,5),Vector2(3,-12),Vector2(10,-12),Vector2(13,5)]),trim)
		_:c.draw_circle(Vector2.ZERO,7,INK);c.draw_circle(Vector2.ZERO,4,tone)
	if warning>0.0:
		var f:=clampf(warning,0.0,1.0)
		# Short brackets contract onto the actual emission centre, not the pilot.
		var radius:=22.0-4.0*f
		var col:=tone.lerp(CORE,f*0.70)
		for k in 3:
			var theta:=TAU*k/3.0-PI*0.5
			c.draw_arc(Vector2.ZERO,radius,theta-0.20,theta+0.20,5,INK,3.1,true)
			c.draw_arc(Vector2.ZERO,radius,theta-0.20,theta+0.20,5,col,1.6,true)
	c.draw_set_transform(Vector2.ZERO)

static func draw_round(c:Control,model:String,pos:Vector2,vel:Vector2)->void:
	# Filled core marks the actual collision point. Short fins/rims identify the
	# volley source even when two types overlap or colours are hard to distinguish.
	var col:Color=PAINT.get(model,CORE)
	match model:
		"EA-01": # Compact circular bead.
			c.draw_circle(pos,4.8,INK);c.draw_circle(pos,3.7,col);c.draw_circle(pos,1.5,CORE)
		"EG-05": # Hollow rim with central pin.
			c.draw_circle(pos,5.0,INK);c.draw_circle(pos,4.0,col);c.draw_circle(pos,2.3,INK);c.draw_circle(pos,1,CORE)
		"EG-07": # Squared chain link.
			c.draw_rect(Rect2(pos-Vector2(4.5,4.5),Vector2(9,9)),INK)
			c.draw_rect(Rect2(pos-Vector2(3.2,3.2),Vector2(6.4,6.4)),col)
			c.draw_rect(Rect2(pos-Vector2(1,1),Vector2(2,2)),CORE)
		"EG-01": # Long-sided rail bead, aligned with travel.
			var axis:=vel.normalized()
			c.draw_line(pos-axis*4.5,pos+axis*4.5,INK,6.3,true)
			c.draw_line(pos-axis*3.6,pos+axis*3.6,col,3.8,true)
			c.draw_circle(pos,1.4,CORE)
		"EN-01": # Two cached diamonds retain the readable dark rim.
			c.draw_set_transform(pos)
			c.draw_colored_polygon(diamond_outer,INK);c.draw_colored_polygon(diamond_inner,col)
			c.draw_circle(Vector2.ZERO,1.3,CORE);c.draw_set_transform(Vector2.ZERO)
		_: # Radar needle: narrow triangular pip and bright hub.
			c.draw_set_transform(pos,vel.angle())
			c.draw_colored_polygon(needle_outer,INK);c.draw_colored_polygon(needle_inner,col)
			c.draw_circle(Vector2.ZERO,1.4,CORE);c.draw_set_transform(Vector2.ZERO)
