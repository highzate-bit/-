extends RefCounted
# Cut-paper guardians. Coordinates in local brush units, folded about x=0.
const K:=Color("#0a1924")
const D:=Color("#213d47")
const M:=Color("#598285")
const T:=Color("#8dcac3")
const P:=Color("#efe9d7")
const G:=Color("#eab574")
const R:=Color("#bc4838")
const C:=Color("#ed785a")
var c:Control
var u:=0.

func path(coords:Array)->PackedVector2Array:
	var out:=PackedVector2Array()
	for j in range(0,coords.size(),2):out.append(Vector2(coords[j],coords[j+1]))
	return out

func fill(col:Color,pts:Array,edge:Color=K,width:float=1.35)->void:
	var vs:=path(pts)
	c.draw_colored_polygon(vs,col)
	vs.append(vs[0])
	c.draw_polyline(vs,edge,width,true)

func mark(col:Color,pts:Array,width:float=1.)->void:
	c.draw_polyline(path(pts),col,width,true)

func dot(x:float,y:float,r:float,col:Color)->void:
	c.draw_circle(Vector2(x,y),r,col,true,-1,true)

func ring(x:float,y:float,r:float,col:Color,w:float=1.)->void:
	c.draw_arc(Vector2(x,y),r,0.,TAU,36,col,w,true)

func gem(x:float,y:float,w:float,h:float,col:Color)->void:
	fill(col,[x-w,y,x,y-h,x+w,y,x,y+h])

func petal(col:Color,x:float,y:float,w:float,h:float)->void:
	fill(col,[x,y,x+w*.17,y-h*.7,x+w*.61,y-h,x+w,y-h*.6,x+w*.62,y+h*.53,x+w*.23,y+h*.46])
	mark(K,[x+3,y,x+w*.7,y-h*.37],.8)

func draw(b,p:Vector2)->void:
	c=b;u=b.time_in_phase
	var n:int=b.phase_index
	var paint:=G if b.second else P
	var beat:=sin(u*2.5)
	var glow:=P if b.break_light>0. else C
	if n==1 or n==4 or n==14:
		c.draw_set_transform(p,.06*sin(2.*u),Vector2(-1. if cos(u*[1.13,.61,1.4][[1,4,14].find(n)])<0 else 1.,1.))
		match n:
			1:carp(beat,paint)
			4:whale(beat,paint)
			14:dragon(beat,paint)
	elif n==5 or n==9 or n==16:
		radial(b,p,paint)
	else:
		for s in [-1.,1.]:
			c.draw_set_transform(p,0.,Vector2(s,1.))
			match n:
				3:hornet(sin(u*14.)*6.,paint)
				6:crane(beat*16.,paint)
				7:fox(beat,paint)
				8:beetle(13.*cos(u*2.),paint)
				10:wolf(paint)
				11:manta(12.*sin(u*2.4),paint)
				12:tower(paint)
				13:spider(paint)
				15:hare(beat,paint)
				17:mask(paint)
				19:phoenix(sin(2.3*u)*10.,paint)
	c.draw_set_transform(Vector2.ZERO)
	# Lacquer inlay marks the core; brass rivets show actual firing points.
	c.draw_set_transform(p,0.)
	gem(0,0,5.,8.,glow)
	dot(0,-1,1.7,P)
	c.draw_set_transform(Vector2.ZERO)
	var ports:int=[0,2,0,2,2,6,2,9,2,6,2,2,6,8,2,2,10,2,0,6][n]
	for j in ports:
		var q:Vector2=b.Guardian.port(b,j)
		c.draw_circle(q,3.1,K,true,-1,true)
		c.draw_circle(q,1.95,P if b.curtain_wait<.063 else G,true,-1,true)

func carp(f:float,w:Color)->void:
	fill(R,[-31,1,-63,-21+8*f,-56,1,-69,25+8*f,-44,18])
	fill(P,[-21,-9,-8,-28,14,-16,27,-8])
	fill(R,[-1,6,-27,31,2,24,14,8])
	fill(w,[-47,5,-23,-11,1,-20,30,-17,49,-7,54,2,37,14,10,18,-21,8])
	fill(R,[-13,-14,5,-18,18,-15,11,-1,-4,6,-20,3,-25,-6],R)
	fill(C,[24,-14,40,-10,46,-7,29,-2],C)
	fill(G,[9,5,-9,25,12,19,20,8])
	for j in 4:
		c.draw_arc(Vector2(6-j*10,-4+j%2*6),6.,1.,4.9,12,Color(K,.65),1.,true)
	mark(K,[26,-11,20,-2,23,8,29,14],1.7)
	dot(39,-3,3.8,K);dot(40,-4,1.5,P)
	mark(G,[51,2,60,7,65,4],1.4)
	mark(G,[52,4,55,13,64,15],1.1)

func hornet(f:float,w:Color)->void:
	petal(w,9,-3,56,27+f)
	petal(T,12,3,38,12)
	mark(M,[16,-5,33,-15,51,-15-f*.7],1.3)
	mark(M,[34,-16,40,-26-f*.8])
	mark(K,[7,-13,16,-29,28,-32],2.)
	fill(G,[0,-21,12,-15,16,1,9,22,0,39])
	fill(K,[0,4,15,2,12,10,0,14])
	fill(K,[0,18,10,15,6,25,0,27])
	fill(D,[0,-22,12,-19,15,-10,0,-5])
	gem(8,-14,3,4,w)

func whale(f:float,w:Color)->void:
	fill(T,[-49,0,-69,-25+8*f,-80,-27+8*f,-73,-6,-83,7,-61,8])
	fill(D,[-61,-2,-27,-12,-17,-27,-8,-18,33,-21,60,-14,69,0,61,16,32,25,-6,22,-39,7])
	fill(w,[-45,3,-11,10,26,13,52,8,68,0,61,16,32,25,-6,22])
	for i in 4:
		var x:=31.+i*7.
		mark(M,[x,13.-i,x-5,24.-i*2],.95)
	fill(M,[8,2,-9,29,-32,35,-16,11])
	mark(T,[-44,-3,-13,-12,24,-17,51,-12])
	dot(41,0,5,K);dot(41,0,2,G)
	for j in 7:dot(4+j*4,-11+sin(j*1.4)*2.,1.,P)

func crane(f:float,w:Color)->void:
	fill(K,[1,1,26,-16,83,-31+f,63,-8+f,71,-5+f,51,4+f,58,9+f,26,16,8,10])
	fill(w,[3,1,31,-24,81,-35+f,56,-15+f,32,6,14,18])
	for j in 4:
		var x:=43+j*7
		mark(M,[15+j*4,7,x,-20+f*.64],.87)
	fill(P,[0,-28,7,-14,5,14,13,32,0,24])
	fill(R,[0,-33,6,-25,0,-20])
	fill(G,[0,-44,2,-32,0,-30])

func fox(f:float,w:Color)->void:
	for i in 4:
		var a:=i*.39+.14+f*.065
		var x:=cos(a)*68.
		var y:=sin(a)*46.
		fill(C if i%2==0 else R,[2,4,x*.64,y*.44-7,x,y-8,x-6,y+5,x*.62,y*.81+8,9,18])
		fill(P,[x-15,y-5,x,y-9,x-5,y+3,x-12,y+6],K,.8)
	fill(w,[0,-16,10,-18,35,-36,30,-3,21,15,0,29])
	fill(R,[17,-14,30,-28,24,-8])
	fill(R,[0,-15,13,-14,0,-4],R)
	mark(K,[6,9,13,5,24,1],2.8)
	mark(C,[11,11,23,5],1.6)
	fill(K,[0,18,5,20,0,24])

func beetle(f:float,w:Color)->void:
	fill(D,[11,-4,42+f,-19,59+f,-2,51+f,30,29+f,37,42+f,21,36+f,3,12,8])
	fill(G,[44+f,-12,54+f,-3,48+f,20,42+f,9])
	fill(M,[0,-32,25,-20,32,4,19,23,2,32,0,12])
	fill(K,[0,-34,15,-24,24,-9,0,1])
	mark(w,[3,-27,15,-15,19,-6],2.)
	mark(T,[8,3,25,-5,26,5,11,18],2.)
	fill(G,[0,-28,9,-40,6,-23,0,-13])
	gem(13,-10,2,3,C)

func radial(b,p:Vector2,w:Color)->void:
	var n:int=b.phase_index
	c.draw_set_transform(p,0.)
	if n==16:
		for i in 9:
			var a:Vector2=b.Guardian.port(b,i)-p
			var z:Vector2=b.Guardian.port(b,i+1)-p
			fill(w if i%2==0 else R,[0,16,a.x,a.y,z.x,z.y])
			mark(G,[a.x*.82,a.y*.82+3,z.x*.82,z.y*.82+3],1.4)
			mark(K,[a.x,a.y,0,17],1.6)
		ring(0,3,14,G,2.)
		dot(0,3,11,K)
		for i in [-1,1]:mark(C,[i*3,14,i*9,26,i*9+sin(u*3.)*5,44],2.)
		return
	for i in 6:
		var q:Vector2=b.Guardian.port(b,i)-p
		var end:Vector2=b.Guardian.port(b,(i+1)%6)-p
		mark(G,[q.x,q.y,end.x,end.y],1.4)
		mark(K,[0,0,q.x,q.y],3.)
	for i in 6:
		var q:Vector2=b.Guardian.port(b,i)
		c.draw_set_transform(q,u*.35)
		if n==5:
			dot(0,0,15,K);ring(0,0,13,w,2.)
			dot(0,0,10,R);ring(0,0,7,G)
			mark(w,[-6,1,0,-6,6,-1,0,6,-6,1])
		else:
			for j in 2:
				var r:=18.-6.*j
				fill(D if j==0 else G,[-r,0,-r*.5,-r*.86,r*.5,-r*.86,r,0,r*.5,r*.86,-r*.5,r*.86],w)
	c.draw_set_transform(p,-u*.54)
	dot(0,0,27,K);ring(0,0,26,G,1.6)
	for i in 6:
		c.draw_set_transform(p,i*PI/3.-u*.54)
		gem(0,-16,6,9,R if n==5 else G)
		dot(0,-16,2,w)

func wolf(w:Color)->void:
	fill(D,[0,-30,17,-19,40,-34,36,-11,53,2,41,1,50,14,30,12,36,26,16,18,0,37])
	fill(M,[8,-15,35,-28,25,-6,41,8,17,6])
	fill(w,[0,-24,16,-9,9,1,30,11,15,10,0,29])
	fill(K,[4,-6,29,-9,13,3])
	mark(T,[10,-3,21,-6],1.8)
	fill(K,[0,14,8,15,0,21])
	mark(T,[32,13,22,12,12,19],1.4)

func manta(f:float,w:Color)->void:
	fill(M,[0,-24,17,-12,50,-3+f,81,-19+f,68,10+f,35,22,14,16,0,28])
	fill(D,[0,-20,19,-7,46,3+f*.73,70,-7+f,54,11+f*.55,39,17,11,10,0,18])
	mark(w,[3,-21,25,-7,46,-3+f,62,-6+f],1.5)
	fill(T,[8,-11,16,-32,22,-13,16,-6])
	for j in 5:dot(15+j*6,4+j*1.4,1.35,T)
	mark(w,[0,20,2,28,8*sin(u*3.),47],1.5)
	dot(11,-7,2.6,G)

func tower(w:Color)->void:
	for i in 3:
		var x:=27.+i*9.
		var y:=-24.+i*21.
		fill(R,[0,y-3,x*.62,y-4,x*.58,y+13,0,y+13])
		for j in 3:mark(G,[5+j*5,y,5+j*5,y+9],2.)
		fill(D,[0,y-15,x*.7,y-5,x+6,y-10,x,y,0,y+2])
		mark(w,[0,y+2,x,y,x+6,y-10],1.38)
		mark(G,[x-4,y,x-4,y+9],1.)
		dot(x-4,y+8,2.4,C)
	mark(G,[0,-34,0,-51],2.)
	dot(0,-47,3.6,w)

func spider(w:Color)->void:
	for j in 4:
		var y:=j*20.-28.
		var x:=54.+10.*sin(u*3.+j)
		mark(K,[8,j*7.-10,37,y-11,x,y],4.8)
		mark(T,[8,j*7.-10,37,y-11,x,y],1.5)
		gem(37,y-11,4,5,G)
	fill(D,[0,-31,18,-19,22,1,12,15,0,30])
	fill(w,[0,-25,11,-16,15,-6,0,-12])
	fill(R,[0,-9,14,0,6,12,0,6])
	dot(7,13,2.4,w)
	mark(G,[10,15,13,25,6,31],1.9)

func dragon(f:float,w:Color)->void:
	for i in range(12,-1,-1):
		var x:=38.-i*9.
		var y:=19.*sin(i*.61+u*2.)
		var r:=17.-i*.73
		fill(G,[x-4,y-3,x-17,y-r-11,x+4,y-r+1])
		dot(x,y,r+1,K);dot(x,y,r,M)
		c.draw_arc(Vector2(x,y),r-3.,1.2,4.3,15,T,2.,true)
	fill(D,[15,-7,7,-23,29,-17,38,-31,46,-16,60,-7,71,8,57,19,29,10,8,17])
	fill(w,[30,-9,48,-12,60,-4,50,4,32,2])
	mark(G,[36,-10,18,-31,-5,-35],3.)
	mark(G,[14,-31,8,-43],2.)
	gem(46,-4,4,3,R)
	mark(G,[62,11,58,25,35+f*12,31,23,23],1.6)
	mark(K,[40,7,58,11,71,8],2.5)

func hare(f:float,w:Color)->void:
	fill(w,[5,-4,10,-34,23+f*3,-50,28+f*3,-28,16,-3])
	fill(C,[12,-10,15,-31,23+f*3,-42,22,-21])
	fill(w,[0,-14,17,-12,27,3,20,21,0,25])
	fill(G,[22,1,42,-9,51,-27,50,2,34,25,17,31,6,27,24,15])
	dot(13,5,3.25,K);dot(13,4,1.6,R)
	mark(M,[13,13,25,12,32,10])
	mark(M,[13,15,26,16,32,20])
	gem(0,14,3,2,R)

func mask(w:Color)->void:
	fill(G,[16,-14,37,-28,47,-46,48,-17,23,3])
	fill(R,[0,-34,19,-24,29,-8,41,-10,32,9,23,15,17,31,0,40])
	fill(C,[0,-27,18,-18,26,-8,5,-16],C)
	fill(K,[3,-7,32,-4,21,6,10,5])
	mark(w,[6,-8,18,-14,32,-12,36,-19],2.)
	fill(K,[0,13,20,10,15,24,0,30])
	fill(w,[8,12,16,10,11,24])
	mark(G,[8,12,22,7,36,18,48,12],2.5)
	gem(0,-20,6,9,G)

func phoenix(f:float,w:Color)->void:
	for j in range(3,-1,-1):
		var x:=83.-j*14.
		var y:=-39.+j*18.+f
		fill(R if j%2==0 else C,[5,6,20,y*.58+6,x-14,y+8,x,y,x-9,y+18,26,y+26,8,21])
		mark(G,[9,9,32,y+17,x-12,y+13,x,y],1.5)
		gem(x-17,y+13,5,3,w)
	fill(G,[2,-5,32,-27+f*.7,55,-24+f,33,-16+f*.7,16,5,6,13])
	fill(R,[0,-26,17,-8,11,15,27,43,6,30,0,46])
	fill(w,[0,-31,7,-16,4,2,0,22])
	mark(C,[2,-21,11,-35,25,-39],2.2)
	dot(25,-39,2.4,G)

func minion(b,m:Dictionary)->void:
	c=b;u=b.t
	var scale:=1.52 if m.elite else .87
	var tone:Color=[T,G,P,Color("#ce9375"),Color("#c6c795"),Color("#97bbcc"),Color("#dfbd9c")][m.style]
	var body:=P if m.glint>0 else D
	var chapter:int=b.phase_index/5
	var drift:float=0. if b.visual_fx_low else sin(4.3*u+.91*float(m.i))
	for s in [-1.,1.]:
		c.draw_set_transform(m.pos,0.,Vector2(scale*s,scale))
		match chapter:
			0: # 沙燕：分叉燕尾、弯翅和回锋
				fill(body,[0,3,2,-8,10,-14,7,-4,3,4])
				mark(G,[3,-3,8,-11],1.15)
				fill(tone,[2,-4,11,-8,20,-6,16,-2,20,2,11,5,4,3])
				mark(K,[4,0,12,-4,15,-3,12,0,9,-1],1.55)
				mark(P,[6,2,12,2,16,1],1.15)
			1: # 六角宫灯：挑檐、灯骨和流苏
				fill(body,[0,-10,13,-5,10,7,0,10])
				fill(tone,[2,-7,10,-4,8,5,2,7],K,.85)
				mark(D,[5,-6,6,0,5,6],1.1)
				mark(G,[0,-11,9,-8,15,-9,13,-6],1.65)
				mark(G,[0,9,9,7,11+drift*s,13,10+drift*s,16],1.25)
			2: # 飞鱼：翘尾、长鳍和墨眼
				fill(tone,[0,-7,10,-13,8,-6,2,-3])
				fill(body,[1,-3,17,-7,14,1,5,7,0,10])
				mark(tone,[6,2,14,-4,11,1],1.65)
				fill(tone,[0,-9,6,-5,8,2,5,8,0,12])
				mark(D,[3,-4,6,0,4,2],1.)
				dot(5,5,1.7,K)
			_: # 折扇：描金扇口、青黛扇骨
				fill(tone,[0,-11,8,-10,14,-7,19,-2,7,6,0,10])
				mark(G,[0,-10,8,-9,14,-6,18,-2],1.4)
				mark(D,[6,-7,0,9,13,-4],1.15)
				mark(body,[1,-2,7,-3,10,0],1.85)
		if not b.visual_fx_low:
			var dx:float=s*drift*2.
			mark(Color(tone,.78),[4,-6,7+dx,-12,6+dx,-15,9-dx,-19],.9)
		if m.elite:
			mark(G,[4,-8,13,-13,19,-16,18,-8],1.6)
			mark(G,[10,8,16,13,18,18],1.4)
	gem(0,0,4.5,8.,body)
	dot(0,0,2.8,P if m.cd<.18 else C)
	c.draw_set_transform(Vector2.ZERO)
	if m.elite:
		var q:Vector2=m.pos+Vector2(-23,32)
		c.draw_line(q,q+Vector2(46,0),K,3.)
		c.draw_line(q,q+Vector2(46.*m.hp/m.life,0),G,1.5)


# The outriders have a smaller folded silhouette and a gold health bar.
# Brass tips are the exact anchors used by Sentinel.tick, never target hit boxes.
func sentinel(b,p:Vector2)->void:
	c=b;u=b.time_in_phase
	var n:int=b.phase_index
	var w:=G if b.second else P
	var f:=sin(3.*u)
	var f6:=6.*f
	if n in [2,4,9,15,17,18]:
		orbitals(n,p,w)
	else:
		for side in [-1.,1.]:
			c.draw_set_transform(p,0.,Vector2(side,1.))
			match n:
				0: # kite
					var y:=-8.+f6
					fill(w,[0,-31,39,y,14,8,0,21])
					fill(T,[0,-26,14,-15,10,2,0,15])
					fill(R,[18,-8,35,y,22,y+7])
					mark(D,[0,-5,39,y])
					mark(G,[11,12,15+f*5,22,9,34,14+f*4,41],1.45)
					gem(10,30,4,3,C)
				1: # floating lotus
					fill(M,[0,21,15,6,43,6,29,18,11,24])
					fill(w,[0,13,21,-4,41,-14,36,1,21,14])
					fill(C,[2,11,7,-8,24,-25,25,-8,18,6])
					fill(w,[0,-34-f*3,10,-13,8,5,0,16])
					mark(R,[0,19,19,17,33,10])
					mark(T,[0,27,23,26,32+f*6,26])
				3: # glow worm with folding glass wings
					petal(T,2,-6,38,15-f*5)
					petal(w,4,2,27,9+f*3)
					mark(K,[1,-9,8,-24,16,-28],1.55)
					fill(D,[0,-17,7,-11,8,12,0,30])
					fill(G,[0,6,7,7,6,16,0,22])
					dot(14,-10,2.,K)
					dot(0,15,3.+f,P)
				5: # storm finch
					fill(D,[0,4,16,-11,46,-19+f6,38,-3+f6,21,11,6,16])
					fill(w,[0,0,22,-21+f6,40,-18+f6,24,-7,15,8])
					fill(G,[4,8,24,5,13,16,22,14,6,32,11,19,4,20])
					fill(T,[0,-22,10,-11,4,5,0,14])
					gem(5,-9,2,3,K)
				6: # hanging chime
					mark(G,[0,-41,0,-29,13,-21],1.3)
					fill(T,[0,-26,14,-21,20,-1,26,12,0,17])
					fill(w,[1,-21,10,-17,15,-2,9,5,2,3])
					fill(D,[0,6,21,4,24,11,0,14])
					mark(G,[0,9,20,7],1.4)
					mark(P,[0,16,0,23,5+4*f,36],1.)
					gem(4+3*f,33,3.8,9,R)
					dot(0,17,3.6,G)
				7: # foxfire lantern
					fill(R,[0,-19,16,-13,24,3,16,17,0,20])
					fill(w,[0,-17,8,-12,12,1,9,14,0,17])
					fill(D,[0,-24,13,-24,21,-17,0,-15])
					fill(D,[0,16,18,15,12,22,0,23])
					mark(C,[11,23,16,33,13+4*f,40],1.5)
					fill(G,[24,6,29,-12,36,-21-f6,35,-4,31,4])
					dot(0,-28,4,G)
				8: # crab
					for j in 3:
						mark(K,[10,4+j*4,29+j*3,13+j*4,24+j*4,22+j*4],3.)
						mark(T,[10,4+j*4,29+j*3,13+j*4,24+j*4,22+j*4],1.)
					fill(C,[15,-3,25,-10,30,-26,36,-14,44,-23,48,-3,35,7,16,8])
					fill(D,[0,-17,17,-12,23,1,14,16,0,18])
					mark(w,[0,-10,14,-7,18,4,9,10],2.)
					dot(12,-14,3.6,G)
				10: # owl
					fill(M,[10,3,32,-10+f6,37,21+f6,15,11,0,30])
					fill(D,[0,-13,29,-31,23,-5,27,11,0,20])
					fill(w,[0,-8,20,-18,18,1,6,11])
					dot(12,-3,7,K);dot(12,-3,4,G);dot(11,-2,2,K)
					mark(T,[4,16,9,21,16,12])
					mark(G,[4,22,7,26,10,21])
				11: # flying fish
					fill(T,[0,-22,12,-7,45,-15+f6,29,9+f6,6,14,14,29,0,23])
					fill(w,[1,-20,11,-8,6,12,0,24])
					mark(K,[10,-4,36,-7+f6,16,4])
					fill(C,[2,15,16,23,20,33,4,23])
					dot(6,-9,2.55,K)
				12: # votive stand
					fill(D,[0,13,17,21,21,27,0,29])
					mark(K,[0,-18,0,14,23,10,27,-1],6.)
					mark(G,[0,-18,0,14,23,10,27,-1],2.)
					fill(R,[22,-18,32,-18,32,-2,22,-2])
					fill(G,[17,-3,37,-3,31,3,23,3])
					gem(27+f,-22,4,8+f*2,w)
					gem(0,-21,7,14+f*3,C)
					dot(0,-17,3,P)
				13: # dusk moth
					fill(D,[0,-4,27,-26,47,-19+f6,44,-2,21,9,31,23,12,30,0,7])
					fill(T,[5,-1,27,-20,39,-14+f6,29,-2,11,6])
					mark(w,[4,-4,30,-22,44,-18+f6])
					gem(17,15,6,8,w)
					dot(29,-10+3*f,4,K);dot(29,-10+3*f,2,C)
					mark(G,[1,-11,8,-22,16,-25],1.5)
				14: # nacre shell
					fill(T,[0,-28,15,-25,29,-19,39,-4,34,10,16,22,0,19])
					for j in range(1,5):mark(D,[0,10,8*j,-27+j*j*1.27],1.)
					fill(w,[0,11,20,8,39,3,31,16,12,23,0,25])
					dot(0,0,13,K);dot(0,0,11,P)
					dot(3,-4,4,T)
				16: # lacquered barque
					fill(D,[0,4,25,6,48,-3,37,13,24,19,0,19])
					mark(G,[0,14,25,14,41,5],1.8)
					fill(w,[4,-30,22,-15,31,1,4,-1])
					mark(M,[6,-21,19,-14,7,-13])
					mark(K,[0,-35,0,5],2.)
					fill(C,[0,-34,17,-31+f,0,-27])
					dot(16,10,2,G)
				19: # feathered crest
					fill(R,[0,24,7,-9,25,-31,23,-11,36,-21+f6,32,-1+f6,14,15])
					fill(G,[0,-38,9,-15,6,7,0,34])
					fill(w,[7,14,24,0,40,-5+f6,25,14,10,21])
					mark(R,[5,22,20,26,25,36+f6],1.8)
					mark(G,[8,4,26,-16],1.4)
					gem(16,-12,3,6,T)
	c.draw_set_transform(p,0.)
	gem(0,0,6.,9.,P if b.break_light>0 else C)
	dot(0,-1,2.,P)
	c.draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:
		var q:Vector2=p+b.Sentinel.tip(n,u,side)
		dot(q.x,q.y,3.05,K)
		dot(q.x,q.y,1.95,P if b.curtain_wait<.08 else G)

func orbitals(n:int,p:Vector2,w:Color)->void:
	var a:=u*.93
	c.draw_set_transform(p,0.)
	if n==4:
		dot(0,0,30,D);ring(0,0,29,G,2.4);ring(0,0,22,T)
	if n==15:
		ring(0,0,28,G,1.5)
		dot(0,0,15,w);dot(4,-3,13,D)
	if n==18:
		for side in [-1,1]:
			c.draw_set_transform(p,a+(PI if side<0 else 0.))
			c.draw_arc(Vector2.ZERO,29,-1.01,1.01,28,K,11.,true)
			c.draw_arc(Vector2.ZERO,29,-1.,1.,28,w if side<0 else M,7.,true)
			c.draw_arc(Vector2.ZERO,19,-.75,.75,21,C,2.,true)
			gem(16,24,3,6,G)
		return
	var count:=5 if n==2 else (8 if n==4 else (12 if n==15 else 6))
	for j in count:
		c.draw_set_transform(p,a+TAU*j/count)
		match n:
			2:
				fill(w,[0,0,13,-10,40,0,13,10])
				fill(C,[4,0,15,-5,32,0,15,4])
				dot(17,0,2,K)
			4:
				mark(K,[0,0,38,0],5.)
				mark(w,[4,0,36,0],1.5)
				gem(37,0,5,3,T)
			9:
				fill(D,[0,0,25,-14,39,-6,39,6,25,14],G)
				gem(27,0,9,6,w if j%2 else G)
				dot(18,0,2,P)
			15:
				fill(T if j%2==0 else w,[24,0,35,-9,40,-6,37,4,27,7])
				mark(M,[26,5,37,-5])
			17:
				fill(R,[0,0,17,-11,36,-16,29,4,18,11])
				fill(w,[5,0,15,-7,27,-11,21,3])
				gem(31,-10,4,5,C)
	c.draw_set_transform(p,0.)
	if n!=15:
		dot(0,0,11,D)
		ring(0,0,11,G)
