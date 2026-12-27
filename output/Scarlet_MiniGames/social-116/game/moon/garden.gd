extends RefCounted
# Brush motifs in the 360 x 640 design space. Every entry resets the drawing transform.

static func _path(coords:Array)->PackedVector2Array:
	var v:=PackedVector2Array()
	v.resize(coords.size()/2)
	for k in v.size():v[k]=Vector2(coords[2*k],coords[2*k+1])
	return v

static func _stroke(c:Control,coords:Array,col:Color,width:float)->void:
	c.draw_polyline(_path(coords),col,width,true)

static func _wash(c:Control,coords:Array,col:Color)->void:
	c.draw_colored_polygon(_path(coords),col)

static func _faint(ink:Color,k:float)->Color:
	return Color(ink,ink.a*k)

# Three broken washes build a flat umbrella. Deterministic edges, even in motion.
static func _needles(c:Control,at:Vector2,w:float,h:float,ink:Color)->void:
	for j in 3:
		var ridge:=PackedVector2Array()
		var lower:=PackedVector2Array()
		for i in 21:
			var u:=i*.10-1.
			var wave:=at.x+j*4.5+i*1.72
			var edge:=1.-u*u
			var x:=w*(u*(1.-.095*j)+.054*j)
			var y:=h*(.098*u-.135*j+.036*sin(wave))
			ridge.append(at+Vector2(x,y-h*edge*(.61+.21*sin(wave*.51)+.23*sin(wave*2.1))))
			lower.append(at+Vector2(x,y+h*(.03+edge*(.09+.08*cos(wave)))))
		lower.reverse()
		ridge.append_array(lower)
		c.draw_colored_polygon(ridge,_faint(ink,.79-.223*j))
		if j==0:c.draw_polyline(lower,_faint(ink,.71),.55,true)
	var pins:=PackedVector2Array()
	for k in 10:
		var a:=at+Vector2(w*(.2*k-.9),-.24*h)
		pins.append(a)
		pins.append(a+Vector2(-2.+.45*k,-h*(.53+.38*cos(at.x+k*2.2))))
	c.draw_multiline(pins,_faint(ink,.54),.55,true)

static func pine(c:Control,p:Vector2,scale_factor:float,ink:Color)->void:
	c.draw_set_transform(p,0.,Vector2.ONE*scale_factor)
	var smoke:=_faint(ink,.58)
	var silk:=Color(.73,.76,.68,ink.a*.38)
	# Roots clutch the ledge, then the trunk bends back into the prevailing wind.
	_wash(c,[3,1,-4,-2,-11,-1,-19,-8,-22,-15,-34,-18,-38,-23,-45,-26,-48,-32,-56,-36,-61,-43,-65,-45,-60,-45,-54,-38,-45,-34,-42,-28,-36,-26,-32,-21,-19,-20,-14,-12,-7,-10,2,-9],ink)
	_stroke(c,[-1,-6,-12,-7,-17,-11,-20,-18,-34,-20,-38,-24],silk,.84)
	_stroke(c,[2,-1,-6,-6,-13,-5,-21,-1],ink,1.32)
	_stroke(c,[1,-7,-5,-12,-11,-12,-17,-16],smoke,.72)
	_stroke(c,[-4,-3,-11,-4,-16,-8,-18,-12],silk,.53)
	_stroke(c,[-33,-20,-39,-20,-48,-24,-58,-24,-65,-29],ink,1.76)
	_stroke(c,[-49,-24,-58,-21,-61,-18,-69,-18],ink,.84)
	_stroke(c,[-42,-22,-53,-26,-54,-30],ink,.92)
	_stroke(c,[-47,-32,-54,-32,-60,-36,-72,-33],ink,1.10)
	_stroke(c,[-58,-35,-64,-39,-67,-39],ink,.85)
	_stroke(c,[-54,-37,-51,-43,-43,-47,-38,-51],ink,1.44)
	_stroke(c,[-48,-45,-36,-43,-30,-45],ink,.89)
	_stroke(c,[-21,-17,-26,-24,-24,-31,-28,-36],ink,1.82)
	_stroke(c,[-26,-26,-17,-30,-12,-35],ink,1.1)
	_stroke(c,[-14,-11,-23,-13,-29,-11,-34,-12,-36,-9],ink,1.04)
	_stroke(c,[-30,-11,-37,-14,-45,-15],ink,.81)
	_stroke(c,[-57,-39,-53,-37,-49,-36],silk,.54)
	_needles(c,Vector2(-63,-44),11.,4.,smoke)
	_needles(c,Vector2(-41,-49),15.,6.,ink)
	_needles(c,Vector2(-30,-44),11.,4.,ink)
	_needles(c,Vector2(-67,-34),13.,5.,ink)
	_needles(c,Vector2(-55,-30),8.,3.6,smoke)
	_needles(c,Vector2(-64,-28),9.,3.2,ink)
	_needles(c,Vector2(-68,-18),10.,3.,smoke)
	_needles(c,Vector2(-29,-34),13.,4.,ink)
	_needles(c,Vector2(-12,-33),11.,5.,ink)
	_needles(c,Vector2(-46,-14),9.,4.,ink)
	c.draw_set_transform(Vector2.ZERO)

static func pavilion(c:Control,p:Vector2,scale_factor:float,ink:Color)->void:
	c.draw_set_transform(p,0.,Vector2.ONE*scale_factor)
	var stone:=_faint(ink,.62)
	var paper:=Color(.85,.83,.69,ink.a*.68)
	# Open bays, distant pillars, and the stone steps.
	_wash(c,[-16,0,-15,-1.6,-13,-1.6,-13,-3,13,-3,13,-1.6,15,-1.6,16,0],ink)
	_stroke(c,[-8,-1.25,7,-1.25],paper,.47)
	c.draw_rect(Rect2(-10,-14,20,11),_faint(ink,.15))
	for side in [-1.,1.]:
		c.draw_line(Vector2(7.1*side,-14),Vector2(7.35*side,-3),stone,.92,true)
		for x in [4.,11.]:
			var a:=Vector2(side*x,-3.)
			c.draw_line(a,Vector2(side*(x-.34),-15.),ink,1.36,true)
			c.draw_line(a+Vector2(-1,0),a+Vector2(1,0),ink,1.4,true)
			c.draw_rect(Rect2(a.x-1.2,-14,2.4,1.3),ink)
			c.draw_line(a+Vector2(0,-8.8),a+Vector2(2.5*side,-11.1),ink,.85,true)
		c.draw_line(Vector2(4.*side,-6.5),Vector2(13.*side,-6.5),ink,.8,true)
		c.draw_line(Vector2(4.*side,-4.5),Vector2(13.*side,-4.5),stone,.54,true)
		for i in 3:
			var dx:float=side*(6.5+i*3.)
			c.draw_line(Vector2(dx,-6.5),Vector2(dx,-3.),ink,.67,true)
		var lamp:=Vector2(side*13.7,-14.7)
		c.draw_line(lamp,lamp+Vector2(0,5.6),ink,.55,true)
		c.draw_circle(lamp+Vector2(0,3.35),1.35,ink,true,-1,true)
		c.draw_line(lamp+Vector2(0,2.5),lamp+Vector2(0,4.25),Color(.88,.63,.34,ink.a),1.34,true)
	# Distinct ridge tiles; the tips curve upward while the eaves sag in the middle.
	_wash(c,[-21,-20.5,-18,-19.3,-14,-19.3,-10,-20.8,-6,-24.5,-6.5,-27.5,6.5,-27.5,6,-24.5,10,-20.8,14,-19.3,18,-19.3,21,-20.5,17,-16.4,12,-14,7,-13.6,-8,-13.6,-12,-14,-17,-16.4],ink)
	_stroke(c,[-8,-30,-6,-27.6,6,-27.6,8,-30],ink,1.22)
	_stroke(c,[-7,-30.8,-6,-29.3,0,-28.9,6,-29.3,7,-30.8],stone,.57)
	_stroke(c,[-6,-25.9,6,-25.9],paper,.51)
	_stroke(c,[-18,-18.6,-11,-17.1,0,-16.9,11,-17.1,18,-18.6],paper,.51)
	for i in range(-3,4):
		c.draw_line(Vector2(i*1.6,-25.),Vector2(i*3.4,-17.7),_faint(paper,.4),.5,true)
	for side in [-1.,1.]:
		_stroke(c,[4.7*side,-26.,6.7*side,-22.,10.8*side,-17.6],paper,.74)
		_stroke(c,[5.8*side,-25.,10.*side,-21.5,15.5*side,-19.7,19.4*side,-20.3,21.*side,-22.7],ink,1.06)
	_stroke(c,[-11,-14.8,11,-14.8],paper,.45)
	c.draw_set_transform(Vector2.ZERO)

static func crane(c:Control,p:Vector2,scale_factor:float,ink:Color,clock:float)->void:
	var size:=Vector2.ONE*scale_factor
	var white:=Color(.94,.93,.86,ink.a)
	var grey:=ink.lerp(white,.56)
	# Opposite wings in a bank, with a slight lag at the tips.
	var beat:=sin(clock*2.1)
	var far:=.70+.26*beat
	var near_wing:=.80-.27*sin(clock*2.1-.35)
	c.draw_set_transform(p,0.,size)
	_stroke(c,[1,.8,8,.8,14,1.3,19,1.9],ink,.74)
	_stroke(c,[4,.9,10,1.7,17,3.2,19,3.2],ink,.56)
	c.draw_set_transform(p,0.,size*Vector2(1,far))
	_wash(c,[-3,-.6,-5,-4.5,-4,-7,-.5,-10,6,-13,4,-11.1,7,-11.9,4.7,-10,7.6,-10.7,4,-8,2,-6,3,-1],_faint(ink,.85))
	_wash(c,[-2.8,-.5,-4.6,-4.8,-3.4,-7.2,-.8,-9.3,2.8,-10.8,.1,-8.7,1.3,-8.5,.4,-7.4,2.4,-1],grey)
	c.draw_set_transform(p,0.,size)
	# Outstretched neck and fine lance-like beak.
	_wash(c,[-21,-.8,-15.2,-2,-13,-1.4,-14.1,-.85],ink)
	_stroke(c,[-14.4,-1.5,-11.6,-1.4,-8,-.15,-4.4,-.12,-1,-.5],ink,1.48)
	_stroke(c,[-12,-1.8,-8.4,-.72,-4,-.96],white,.57)
	c.draw_circle(Vector2(-14.,-1.9),1.02,ink,true,-1,true)
	c.draw_line(Vector2(-14.8,-2.55),Vector2(-13.8,-2.82),Color(.59,.29,.19,ink.a),.68,true)
	_wash(c,[-5,-.15,-2,-1.7,1,-2.15,8.1,-.9,5.5,.06,8.5,.7,1,2,-2,1.8],ink)
	_wash(c,[-4.7,-.2,-1.3,-1.65,1.6,-1.6,6.3,-.8,4.3,.15,6.1,.6,.8,1.3,-2,1.28],white)
	c.draw_set_transform(p,0.,size*Vector2(1,near_wing))
	_wash(c,[-3,0,-.9,.8,3,.3,4,4,8.6,6.7,12,7.9,9.4,8.2,12,9.2,8.3,9.3,11,10.4,7.6,10.3,9.4,11.6,4.4,10,1,8,-1,4],ink)
	_wash(c,[-2.8,-.4,.4,-.8,2.7,.3,3.5,4.1,7,6.5,4.8,6.3,6.8,8,3.1,6.9,3.8,8.1,.3,5.8,-1.2,3],white)
	_stroke(c,[-2.2,.1,-.38,4.,1.8,6.1],grey,.68)
	c.draw_set_transform(Vector2.ZERO)
