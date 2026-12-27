extends RefCounted
# All landmarks use the waterline in sky.gdshader. Only this layer mirrors;
# collision, the HUD and the bullet transforms stay in world coordinates.
const Garden=preload("res://moon/garden.gd")
const WASH:=Color("#97aca6")
const INK:=Color("#071416")

static func _mirror(c:Control,right:bool,y:float)->void:
	c.draw_set_transform(Vector2(360. if right else 0.,y),0.,Vector2(-1. if right else 1.,1.))

# The tapered marks are split at the heel, like lifting a wet brush.
static func _leaf(c:Control,a:Vector2,d:Vector2,w:float,ink:Color)->void:
	var bend:=d.orthogonal().normalized()*w
	c.draw_colored_polygon(PackedVector2Array([a,a+d*.32+bend,a+d,a+d*.62-bend*.45]),ink)

# A wedge of pale mist separates dark silhouettes from the nearest ridge.
static func _haze(c:Control,opacity:float)->void:
	for i in 4:
		var x:=float(123+9*i)
		var y:=float(-91+i*22)
		var veil:=Color(WASH,opacity*(.055+.013*i))
		var soft:=Color(WASH,0.)
		c.draw_polygon(PackedVector2Array([Vector2(-2,y),Vector2(x*.48,y+13),Vector2(x,0),Vector2(-2,0)]),
				PackedColorArray([soft,soft,soft,veil]))

static func _stone(c:Control,ink:Color,high:Color)->void:
	Garden._wash(c,[-6,-24,11,-22,18,-18,31,-21,39,-17,57,-14,60,-11,73,-12,78,-7,96,-5,107,0,116,2,-6,2],ink)
	Garden._stroke(c,[3,-19,11,-18,23,-11,32,-13,48,-11],high,.8)
	Garden._stroke(c,[42,-6,59,-7,65,-5,74,-6,81,-3],high,.68)
	for i in 11:
		var p:=Vector2(7*i,-8.+4.*sin(2.8*i))
		c.draw_line(p,p+Vector2(-9.+i%3,4.),Color(high,high.a*.43),.83,true)

static func _bridge(c:Control,ink:Color,high:Color,detail:bool)->void:
	# Humpback bridge: an unpainted opening, a thin coping and stone posts.
	var shape:=PackedVector2Array()
	var balustrade:=PackedVector2Array()
	var arch:=PackedVector2Array()
	for i in 31:
		var u:=(i-15.)/15.
		var pos:=Vector2(64.+66.*u,-31.+29.*u*u)
		shape.append(pos)
		balustrade.append(pos-Vector2(0,3.2))
		if i%2==0:c.draw_line(pos,pos-Vector2(0,4.9),ink,1.14,true)
	shape.append(Vector2(132,1))
	for i in 27:
		var a:=PI*i/26.
		var v:=Vector2(64.+30.*cos(a),1.-25.*sin(a))
		shape.append(v)
		arch.append(v-Vector2(0,1.))
	shape.append(Vector2(-3,1))
	c.draw_colored_polygon(shape,ink)
	c.draw_polyline(arch,high,.91,true)
	c.draw_polyline(balustrade,ink,1.15,true)
	c.draw_polyline(balustrade,high,.51,true)
	if detail:
		for i in 12:
			var v:=arch[1+i*2]
			c.draw_line(v,v+(v-Vector2(64,0))*.106,Color(high,high.a*.55),.55,true)
		# Broken reflections under the span leave the centre of the river open.
		for i in 14:
			var v:=Vector2(64.+(30.-.084*i*i)*(-1. if i%2 else 1.),3.+i*1.12)
			c.draw_line(v-Vector2(5,0),v+Vector2(8,0),Color(ink,.36*ink.a),1.4,true)

static func _willow(c:Control,t:float,ink:Color,high:Color)->void:
	Garden._wash(c,[-5,-3,5,-18,8,-42,21,-56,28,-57,22,-53,14,-42,10,-16,14,-2],ink)
	Garden._stroke(c,[9,-33,1,-54,-2,-67],ink,3.35)
	Garden._stroke(c,[12,-44,24,-55,35,-60,44,-59,53,-63],ink,1.9)
	Garden._stroke(c,[13,-41,30,-48,40,-47],ink,1.38)
	Garden._stroke(c,[5,-16,10,-41,20,-52],high,.77)
	for i in 13:
		var p:=Vector2(8.+i*3.67,-54.+4.*cos(i*2.1)-i*.58)
		var sway:=2.4*sin(t*.92+i*.39)
		var d:=Vector2(1.+sway,18.+11.*sin(i*1.44))
		c.draw_polyline(PackedVector2Array([p,p+Vector2(3,3),p+d*.52+Vector2(2,0),p+d]),ink,.76,true)
		for j in 3:
			_leaf(c,p+Vector2(2.,3.)+d*(.23*j),Vector2((3. if j%2 else -3.)+sway*.56,6.+j),.96,ink)

static func _pagoda(c:Control,ink:Color,high:Color,detail:bool)->void:
	# Ascending eaves diminish toward the finial.
	for i in 5:
		var y:=-15.-11.*i
		var r:=11.-i*1.06
		c.draw_rect(Rect2(50.-r,y-9.,2.*r,10.),ink)
		if detail:
			for j in range(-1,2):
				var window:=Vector2(50.+j*r*.61,y-2.)
				c.draw_line(window,window-Vector2(0,4.2),high,1.32,true)
		var h:=y-8.
		var w:=r*1.77
		var roof:=PackedVector2Array([Vector2(50.-w,h-3.),Vector2(50.-w*.68,h-2.),Vector2(50.-r*.6,h-5.6),Vector2(50.,h-(12. if i==4 else 7.)),Vector2(50.+r*.6,h-5.6),Vector2(50.+w*.68,h-2.),Vector2(50.+w,h-3.),Vector2(50.+r,h+1.),Vector2(50.-r,h+1.)])
		c.draw_colored_polygon(roof,ink)
		c.draw_polyline(PackedVector2Array([roof[0],Vector2(50.-r,h),Vector2(50.+r,h),roof[6]]),high,.93,true)
	c.draw_line(Vector2(50,-78),Vector2(50,-88),ink,1.16,true)
	for i in 3:c.draw_line(Vector2(47.+i*.48,-80.-i*2.),Vector2(53.-i*.48,-80.-i*2.),ink,1.28,true)
	_stone(c,ink,high)

static func _bamboo(c:Control,t:float,ink:Color)->void:
	for j in 2:
		var p:=Vector2(-2,20-j*19)
		var sway:=sin(t*.64+j)*1.25
		for i in 5:
			var q:=p+Vector2(9.-j*4.-i*.79,-21.)
			c.draw_line(p,q,ink,2.65-j*.8-i*.21,true)
			c.draw_line(q-Vector2(2,.6),q+Vector2(2,.6),ink,1.2,true)
			if (i+j)%2==0:
				var stem:=q+Vector2(17.+sway,-11.+i)
				c.draw_line(q,stem,ink,.92,true)
				for k in range(-2,3):
					_leaf(c,stem+Vector2(-absf(k)*3.,absf(k)),Vector2(12.-k*k*1.8,k*8.+sway),1.84,ink)
			p=q

static func _junk(c:Control,t:float,ink:Color,high:Color,detail:bool)->void:
	# A battened fan sail and a stepped stern above its broken wake.
	Garden._wash(c,[-35,-9,-23,-6,-20,-9,-8,-9,-6,-5,20,-5,34,-10,27,-2,21,0,-26,0],ink)
	Garden._stroke(c,[-32,-7,-20,-4,14,-3,31,-8],high,.77)
	for i in 2:
		var x:=12.-24.*i
		var h:=50.-16.*i
		var p:=Vector2(x,-6.)
		var q:=Vector2(x-3.,-h)
		c.draw_line(p,q-Vector2(0,4),ink,1.56,true)
		var sail:=PackedVector2Array([q,q+Vector2(6,4),p+Vector2(5,-8),p+Vector2(-15,-3),q+Vector2(-12,14)])
		c.draw_colored_polygon(sail,Color(WASH,high.a*.89))
		for j in 6:
			var u:=j*.20
			var a:=sail[4].lerp(sail[3],u)
			var z:=sail[0].lerp(sail[2],u)
			c.draw_line(a,z,ink,.99,true)
	if detail:
		for i in 12:
			var x:=sin(t*.82+i*1.89)*9.
			var y:=i*2.+2.
			c.draw_line(Vector2(x-24.+i,y),Vector2(x+28.-2.*i,y),Color(ink,ink.a*(.7-i*.05)),1.21,true)
			c.draw_line(Vector2(x-17.,y+.82),Vector2(x+6.,y+.82),Color(high,high.a*(.6-i*.045)),.7,true)

static func _reeds(c:Control,t:float,ink:Color,high:Color)->void:
	for i in 11:
		var u:=i*.1
		var p:=Vector2(i*4.,0.)
		var a:=Vector2(13.+sin(t*.78+i*.38)*3.,-22.-cos(i*3.)*11.+u*10.)
		c.draw_line(p,p+a,ink,.94,true)
		_leaf(c,p+a,Vector2(10.,-3.+2.*sin(i*.67)),1.68,high)
		_leaf(c,p+a*.23,Vector2(11.,-11.+u*9.),1.13,ink)

static func _plum(c:Control,ink:Color,high:Color)->void:
	Garden._wash(c,[-6,8,5,-20,19,-38,21,-56,25,-43,24,-35,10,-15,5,11],ink)
	Garden._stroke(c,[5,-11,24,-25,40,-28,54,-40,59,-54],ink,2.37)
	Garden._stroke(c,[33,-27,43,-39,42,-47,48,-53],ink,1.4)
	Garden._stroke(c,[50,-37,67,-43,73,-52],ink,1.15)
	Garden._stroke(c,[18,-34,10,-46,11,-61,6,-70],ink,1.6)
	Garden._stroke(c,[12,-45,29,-53,32,-65,46,-72],ink,1.3)
	for p:Vector2 in [Vector2(41,-34),Vector2(40,-46),Vector2(48,-52),Vector2(59,-52),Vector2(54,-42),Vector2(67,-43),Vector2(31,-60),Vector2(42,-70),Vector2(10,-58),Vector2(24,-48),Vector2(14,-47)]:
		for j in 5:
			var d:=Vector2.from_angle(p.x+j*TAU*.2)
			c.draw_line(p+d*.57,p+d*2.8,high,1.63,true)

static func banks(b)->void:
	if b.clarity:return
	var rush:bool=b.journey_mode==b.Mode.RUSH
	var n:int=b.phase_index
	var chapter:int=n if rush else n/5
	var y:=342. if rush else 315.+27.*cos(n*1.68)
	var detail:bool=not b.visual_fx_low
	var t:float=b.t if detail else 0.
	var right:=n%2==0
	var opacity:=1. if b.road else .66
	var ink:=Color(INK,.82*opacity)
	var high:=Color(WASH,.22*opacity)
	_mirror(b,right,y)
	_haze(b,opacity)
	match chapter:
		0:
			_bridge(b,ink,high,detail)
			if detail:_willow(b,t,ink,high)
		1:
			_pagoda(b,ink,high,detail)
			if detail:
				_mirror(b,not right,y)
				_haze(b,opacity*.66)
				_bamboo(b,t,ink)
		2:
			var x:=78.+sin(t*.23+n)*12.
			b.draw_set_transform(Vector2(360.-x if right else x,y+18.+sin(t*1.2)),0.,Vector2(-1. if right else 1.,1.))
			_junk(b,t,ink,high,detail)
			if detail:
				_mirror(b,not right,y)
				_haze(b,opacity*.72)
				_reeds(b,t,ink,high)
		3:
			_stone(b,ink,high)
			Garden.pavilion(b,Vector2(298. if right else 62.,y-13.),1.05,Color(INK,.48*opacity))
			if detail:
				Garden.pine(b,Vector2(360. if right else 112.,y-10.),.85 if right else .79,Color(INK,.49*opacity))
				_mirror(b,not right,y)
				_haze(b,opacity*.72)
				_plum(b,ink,high)
	b.draw_set_transform(Vector2.ZERO)
