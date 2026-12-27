extends RefCounted
# 绢本设色。All marks are deterministic in world space; no independent RNG.
const INK:=Color("#132925")
const PAPER:=Color("#f2e7cb")
const JADE:=Color("#a6c9b5")
const CLAY:=Color("#a84934")
const GILT:=Color("#eec385")

static func stroke(c:CanvasItem,a:Vector2,z:Vector2,width:float,dye:Color,bend:float=0.)->void:
	var d:=z-a
	if d.length_squared()<.36:return
	var n:=d.normalized().orthogonal()
	var p:=a+d*.30+n*bend
	var q:=a+d*.67+n*bend
	var verts:=PackedVector2Array([a,p+n*width*.41,q+n*width*.30,z,q-n*width*.09,p-n*width*.59])
	c.draw_colored_polygon(verts,dye)

# Dry-brushed silk slip for a selected tool, button or line of calligraphy.
static func slip(c:CanvasItem,r:Rect2,dye:Color,bristle:float=1.)->void:
	var p:=r.position
	var size:=r.size
	var phase:=p.y*.043
	var contour:=PackedVector2Array()
	for j in 17:
		var dx:=j*size.x/16.
		contour.append(p+Vector2(dx,bristle*(sin(4.11*j+phase)*.8+sin(.49*j)*.84-j*.11)))
	for j in range(16,-1,-1):
		var dx:=j*size.x/16.
		contour.append(p+Vector2(dx,size.y+bristle*(sin(2.6*j)*.87-j*.09)))
	c.draw_colored_polygon(contour,dye)
	for j in 15:
		var off:=size.y*(.04+j*.066)
		var left:=p+Vector2(-bristle*(.58+1.16*sin(j*4.)+sin(j)),off)
		var right:=p+Vector2(size.x+bristle*(.43+1.88*cos(j*6.7)+sin(3.*j)),off-1.3)
		c.draw_line(left,left+Vector2(5.,-.2),Color(dye,dye.a*.58),.65+bristle*(j%4)*.3,true)
		c.draw_line(right-Vector2(6.,-.2),right,Color(dye,dye.a*.61),.58+bristle*(j%5)*.28,true)
	for i in 4:
		var pos:=p+Vector2(size.x*(i*.25),size.y-1.2*sin(i*5.)-i*.45+1.)
		c.draw_line(pos,pos+Vector2(size.x*.23,-1.),Color(dye,dye.a*.71),bristle*.95,true)

static func plum(c:CanvasItem,p:Vector2,s:float)->void:
	c.draw_set_transform(p,0.,Vector2.ONE*s)
	var wood:=Color("#1b2b25")
	# Crooked branches in three passes of decreasing pressure.
	for arm in [[-5,3,21,-9,6.],[18,-8,32,-26,4.6],[30,-25,54,-29,3.],
		[47,-28,63,-39,2.4],[61,-38,85,-43,1.4],[28,-21,28,-37,2.],
		[28,-36,20,-48,1.6],[21,-11,39,-12,2.2],[36,-12,53,-19,1.55],
		[12,-4,9,-28,2.9],[10,-22,17,-42,1.65],[62,-37,72,-32,1.5],
		[69,-34,81,-35,1.1],[51,-30,50,-45,1.35],[48,-17,65,-18,1.2]]:
		var a:=Vector2(arm[0],arm[1])
		var z:=Vector2(arm[2],arm[3])
		c.draw_line(a,z,wood,arm[4]*.49,true)
		stroke(c,a,z,arm[4],wood,-.98)
		if arm[4]>2.:c.draw_line(a-Vector2(0,1.5),z-Vector2(0,1.),Color(PAPER,.37),.69,true)
	for j in 13:
		var point:Vector2=[Vector2(20,-43),Vector2(27,-32),Vector2(32,-24),Vector2(9,-27),Vector2(53,-18),Vector2(39,-12),Vector2(50,-40),Vector2(68,-38),Vector2(74,-42),Vector2(58,-35),Vector2(80,-35),Vector2(15,-14),Vector2(7,-31)][j]
		var size:=1.05+.42*sin(j*4.3)
		for k in 5:
			var d:=Vector2.from_angle(k*TAU*.2+float(j))
			c.draw_circle(point+d*size*1.75,size*1.24,Color(PAPER if j%3==1 else CLAY.lerp(Color("#e7b5a0"),.28 if k%2==0 else .06),.94),true,-1,true)
			c.draw_line(point,point+d*size*1.34,Color(GILT,.9),.58,true)
		c.draw_circle(point,.44,wood,true,-1,true)
	c.draw_set_transform(Vector2.ZERO)

# A spray of split bamboo leaves, without an opaque panel behind it.
static func bamboo(c:CanvasItem,p:Vector2,k:float,dye:Color)->void:
	c.draw_set_transform(p,0.,Vector2(k,absf(k)))
	for section in [[0,6,15,-13],[13,-12,39,-24],[37,-23,61,-27],[26,-18,34,-41],[15,-13,25,-8]]:
		c.draw_line(Vector2(section[0],section[1]),Vector2(section[2],section[3]),dye,1.,true)
	for item in [[16,-14,8,-37],[20,-15,24,-36],[26,-8,53,-14],[26,-8,42,0],[34,-41,26,-54],[34,-41,46,-54],[32,-34,45,-43],[36,-21,61,-14],[45,-24,63,-37],[50,-25,77,-20],[59,-27,81,-32],[16,-12,5,-30]]:
		stroke(c,Vector2(item[0],item[1]),Vector2(item[2],item[3]),3.7,dye,1.4)
	c.draw_set_transform(Vector2.ZERO)

# A ruled zhuzhi slip. No round ink blot behind inscriptions.
static func panel(c:CanvasItem,r:Rect2)->void:
	c.draw_rect(r,PAPER)
	c.draw_rect(r.grow(-4),Color("#917347"),false,.85,true)
	c.draw_rect(r.grow(-6),Color("#917347",.42),false,.48,true)
	for i in 94:
		var p:=r.position+Vector2(fposmod(i*67.21,r.size.x-16.)+5.,fposmod(i*31.55,r.size.y-13.)+5.)
		c.draw_line(p,p+Vector2(4.+i%7,(i%3)-1),Color(INK,.036),.68,true)

# The path centre is the actual damage axis. Sparse flying-white strokes
# travel along it; no flares near the hit point or bright dots like bullets.
static func loom(b,clock:float)->void:
	var p:Vector2=b.pilot
	var thin:bool=b.clarity or b.visual_fx_low
	var alpha:=.26 if b.clarity else 1.
	for off:float in b.star_lanes():
		var x:=p.x+off
		if x<0. or x>360.:continue
		var main:=off==0.
		var a:=Vector2(x,p.y-(23. if main else 15.+absf(off)*.12))
		var z:=Vector2(x,60.)
		var gold:=GILT if main else JADE
		var w:float=b.star_radius() if b.focused else (2.8 if main else 1.8)
		if not main:
			var sign_x:=signf(off)
			var o:=p+Vector2(sign_x*23.,-8.)
			stroke(b,o,a,1.52,Color(GILT,.56*alpha),sign_x*3.)
			stroke(b,a+Vector2(-sign_x*4,3),a+Vector2(sign_x*2,-9),3.8,Color(JADE,.86*alpha),sign_x*1.2)
		b.draw_line(a,z,Color(gold,alpha*.16),w*1.6,true)
		b.draw_line(a,z,Color(gold,alpha*(.78 if b.focused else .42)),1.24 if main else .8,true)
		if b.focused:b.draw_line(a,z,Color(PAPER,alpha*.34),3.1,true)
		if thin:continue
		var y:=a.y-fposmod(clock*398.+absf(off)*.86,69.)
		while y>65.:
			var delta:=minf(y-60.,57.)
			stroke(b,Vector2(x,y),Vector2(x,y-delta),w*.91,Color(PAPER,.85 if main else .67),.55)
			if delta>26.:
				var h:=w*.68
				stroke(b,Vector2(x-h,y-13.),Vector2(x-h,y-delta),.92,Color(gold,.65),-.43)
				if b.focused:stroke(b,Vector2(x+h,y-7.),Vector2(x+h,y-delta),1.1,Color(gold,.63),.8)
			y-=69.

# An expanding broken wash instead of a set of concentric neon rings.
static func ripple(c:Control,p:Vector2,r:float,opacity:float,low:bool)->void:
	if r<1.5:return
	for i in 6:
		var a:=i*TAU/6.+.33
		var length:=.97+.05*sin(i*2.76)
		c.draw_arc(p,r,a,a+length,21,Color(JADE,.79*opacity),1.7,true)
		if low:continue
		c.draw_arc(p,r*.94,a+.19,a+.72,16,Color(PAPER,.55*opacity),.89,true)
		for j in 3:
			var start:=a+j*.26
			var end:=start+.35
			var radius:=r*(.983+.013*cos(i+j))
			stroke(c,p+Vector2.from_angle(start)*radius,p+Vector2.from_angle(end)*radius,minf(5.5,r*.15),Color(PAPER if j==2 else JADE,opacity*(.53-.09*j)),minf(7.,radius*.019))

