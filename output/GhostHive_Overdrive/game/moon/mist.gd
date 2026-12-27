extends RefCounted
# 烟水、云阙。Angles measured from down; the beat clock belongs to the fight.
const G=preload("res://moon/guardian.gd")

static func phrase(b,n:int,form:int,w:int,p:Vector2)->float:
	match n:
		0:return butterfly(b,form,w,p)
		1:return carp(b,form,w,p)
		2:return lantern(b,form,w)
		3:return hornet(b,form,w,p)
		4:return whale(b,form,w)
		5:return drum(b,form,w,p)
		6:return crane(b,form,w,p)
		7:return fox(b,form,w)
		8:return lock(b,form,w,p)
		9:return hive(b,form,w,p)
	return .2

# Draw a contour in velocity space: its outline expands in flight, so the
# smallest holes are above the player rather than at the bottom of the board.
static func trace(b,p:Vector2,v:Vector2,tint:int)->void:
	b.orb(p,atan2(v.x,v.y),v.length(),tint)

# 纸蝶 · Silk threads, an inside-out fold, then a four-winged silhouette.
static func butterfly(b,f:int,w:int,p:Vector2)->float:
	if f==2 and w%8==0:
		var drift:=Vector2(43.*sin(w*.176),151.)
		for i in 2:
			var s:=1.-2.*i
			for lobe in 2:
				var upper:=lobe==0
				var stem:=Vector2(s*(49. if upper else 36.),-29. if upper else 26.)
				var normal:=stem.orthogonal().normalized()*(23. if upper else 17.)
				for j in range(1,14):
					var a:=j*TAU/14.
					var tip:=stem*(1.-cos(a))+normal*sin(a)
					trace(b,p,drift+tip+Vector2(s*6.,0.),lobe)
		return .24
	var arc:=sin(.213*w)
	for i in 2:
		var s:=1.-2.*i
		var q:=p+Vector2(22.*s,0.)
		if f==0:
			# Opposing threads alternate in front of the body.
			for j in range(-3,4):
				b.brush(q,s*(.22+arc*.56+j*.43),159.,i,-s*.34,.88)
		elif f==1:
			for j in range(-3,4):
				var fold:=s*(.52+.25*arc)
				b.brush(q,fold+j*.285,144.,i,-1.67*fold,.64,.22,1.26)
		else:
			for j in range(-2,3):
				b.brush(q,s*(.68+.37*arc+j*.355),175.,i,-.44*s,.72,.13)
	if f==2 and w%8==7:return .31
	return .154 if f==0 else (.151 if f==1 else .127)

# 丹鲤 · Tangent ripples drift downstream; scales jump against the flow,
# roll over, then enter the water ahead of the next pair of rings.
static func carp(b,f:int,w:int,p:Vector2)->float:
	if f==0 or w%3==0:
		for i in 2:
			var q:=G.port(b,i)
			var s:=1.-2.*i
			var current:=Vector2((180.-p.x)*.34+s*(11.+14.*cos(w*.86)),133.+10.*f)
			for j in 24:
				var angle:=TAU*j/24.+s*w*.115
				trace(b,q,current+Vector2.from_angle(angle)*(73.+5.*f),i)
		if f==0:return .63 if w%2==0 else .8
		return .235
	var side:=1.-2.*((w/3)%2)
	if w%3==2:side=-side
	for j in range(-6,7):
		var a:=side*(1.96+.093*j)
		# The outer scales fall into place first.
		b.brush(p,a,127.+2.*j,2 if f==2 else 0,-a+side*(.161*j-.33),.69,.055,1.78)
	if f==1:
		G.fan(b,G.port(b,w%2),-.46*side,9,.21,171.,1)
		return .286
	for j in range(-4,5):
		trace(b,p,Vector2(j*28.+side*43.,229.-4.*j*j),1)
	return .224 if w%3==1 else .31

# 潮灯 · Three tentacles open like hanging blinds, then sail shapes drift
# either side of the fast middle tassel.
static func lantern(b,f:int,w:int)->float:
	var beat:=w%8
	for i in 3:
		var q:=G.port(b,i)
		var s:=i-1.
		var swing:=.24*sin(w*.26)
		if f==0:
			for j in range(-2,3):
				var a:=s*(.46+.17*sin(w*.28))+j*.29
				b.brush(q,a,164.,i%2,-.78*a+swing,.57,.16)
		elif f==1:
			# Long parallel raindrops interrupted by a short diagonal fringe.
			for j in range(-2,3):
				var a:=j*.48+s*.53
				b.brush(q,a,147.,i%2,-a+.18*sin((w/8)*1.85),.42,.11,1.41)
			if beat==7:G.fan(b,q,-s*.45,7,.254,174.,1-i%2)
		elif i==1:
			for j in range(-2,3):
				b.orb(q,swing+.162*j,212.+21.*(w%3),2)
		elif beat%4==0:
			var drift:=Vector2(46.*s+42.*sin(.4*w),175.)
			for j in 7:
				var t:=j/7.
				trace(b,q,drift+Vector2(-s*26.,37.-t*93.),i/2)
				trace(b,q,drift+Vector2(s*(-26.+74.*t),-56.+t*93.),i/2)
				trace(b,q,drift+Vector2(s*(48.-74.*t),37.),i/2)
		else:
			for j in range(-2,3):
				b.brush(q,s*(.72+.27*cos(.31*w))+.34*j,153.,i/2,-.76*s,.68)
	if f==0:return .19
	if f==1:return .46 if beat==7 else .122
	return .31 if beat==7 else .158

# 金蜂 · A stinger with two barbs; six dancers split from the same spoke.
static func hornet(b,f:int,w:int,p:Vector2)->float:
	if f==0:
		for i in 2:
			var s:=1.-2.*i
			var q:=G.port(b,i)
			for k in range(-1,2):
				var a:=.53*k+s*.55*cos(w*.46)
				b.orb(q,a,235.,2)
				for j in [-1,1]:b.brush(q,a+j*.32,137.,i,-j*.414,.67,.08,1.45)
		return .39 if w%4==3 else .217
	if f==2 and w%6==0:
		# Six looping petals open around a drifting gold centre.
		for i in 6:
			var a:=TAU*i/6.+w*.102
			var stalk:=Vector2.from_angle(a)
			for j in range(1,12):
				var t:=TAU*j/12.
				var petal:=stalk*(58.-42.*cos(t))+stalk.orthogonal()*19.*sin(t)
				trace(b,p,Vector2((180.-p.x)*.56,143.)+petal,i%2)
		return .31
	for i in 6:
		var a:=TAU*i/6.+.134*w
		for j in range(-1,2):
			b.brush(p,a,161.+19.*absf(j),2 if j==0 else i%2,.44*j,.48,.15,1.16)
	return .155 if f==1 else .132

# 玄鲸 · The notch moves less than a focused sidestep per beat. The changing
# height is visible right on the horizon, before it reaches the player.
static func whale(b,f:int,w:int)->float:
	var phase:=w*.219
	var gate:=180.+97.*sin(phase)
	var gap:=45.-5.*f
	for j in 21:
		var x:=10.+17.*j
		if absf(x-gate)<gap:continue
		var foam:=sin(.031*x-phase*1.7)
		var q:=Vector2(x,87.+23.*foam)
		b.orb(q,0.,162.+8.*f+10.*foam,0 if foam>.64 else 1)
	if f==0:return .277
	if w%3==0 or (f==2 and w%3==1):
		# Water thrown up from the fins rolls into heavy, falling drops.
		for i in 2:
			var s:=1.-2.*i
			var q:=G.port(b,i)
			for j in range(-4,5):
				var a:=s*(1.69+.141*j)
				b.brush(q,a,122.,2 if f==2 else i,-a+s*(.166*j-.28),.76,.045,1.78)
	elif f==2:
		for i in 2:G.fan(b,G.port(b,i),.38*(2*i-1),6,.235,203.,i)
	return .29 if f==1 else .255

# 鸣鼓 · One beat, its echo, and a pause. A bolt is a jagged line of beads
# drawn from fast to slow, never a solid laser.
static func drum(b,f:int,w:int,p:Vector2)->float:
	var hit:=w%3
	var i:=(w/3+3*hit)%6
	var q:=G.port(b,i)
	if f==0:
		for j in 22:
			var a:=j*TAU/22.+.126*w
			b.brush(q,a,121.,hit%2,.0,.28,.19,1.58)
		if hit==2:
			G.fan(b,G.port(b,(i+3)%6),.43*sin(.34*w),11,.176,224.,2)
			return .444
		return .122
	if f==1 or hit==2:
		var src:=p if f==1 else q
		for j in 8:
			var axis:=TAU*j/8.+.15*w
			for k in 6:
				var notch:=.11*sin(k*1.91)*(1.-2.*(w%2))
				b.brush(src,axis+notch,235.-22.*k,2 if k==0 else j%2,.14*sin(.58*w),.38)
		if f==1:
			G.wheel(b,q,.19*w,16,166.,w%2)
			return .482
		return .423
	var swing:=.29*sin(w*.47)
	for j in range(-6,7):
		b.brush(q,swing+.173*j,152.+24.*hit,hit,-.37*(1-2*hit),.54,.21,1.27)
	G.wheel(b,q,.118*w,16,176.,1-hit)
	return .146

# 白鹤 · V-shaped flocks leave the wingtips, bank across each other and
# feather out. The longer beat separates the trailing flight feathers.
static func crane(b,f:int,w:int,p:Vector2)->float:
	var wind:=(180.-p.x)*.43+27.*sin(.38*w)
	for i in 2:
		var q:=G.port(b,i)
		var s:=1.-2.*i
		if f==0 or (f==2 and w%4==0):
			for j in range(-7,8):
				var spread:=absf(j)/7.
				var wing:=Vector2(j*16.,226.-82.*spread+15.*sin(spread*TAU))
				trace(b,q,wing+Vector2(wind-s*(37.+36.*cos(.34*w)),0.),2 if j==0 else i)
		else:
			for j in range(-4,5):
				var a:=-s*(.71+.21*sin(w*.31))+.128*j
				var turn:=s*(.79+.099*j)
				b.brush(q,a,162.+7.*absf(j),i,turn,.71,.25,1.19)
	if f==0:return .374
	if f==1:return .429 if w%5==4 else .165
	if w%4==2:
		for j in range(-5,6):trace(b,p,Vector2(wind+j*35.,257.-absf(j)*15.),2)
	return .314 if w%4==0 else .173

# 烛狐 · Each tail has its own phase. Flames first wind around one another,
# then shed blue and red sparks at different speeds as they unwind.
static func fox(b,f:int,w:int)->float:
	var tails:=5 if f==0 else 9
	for j in tails:
		var k:=2*j if f==0 else j
		var q:=G.port(b,k)
		var side:=1.-k*.25
		var sway:=sin(.33*w+.47*k)
		if f==0:
			for t in range(-1,2):
				b.brush(q,.91*side+.49*sway+t*.156,142.,j%2,-.76*side-.24*sway,.98,.08,1.27)
		elif f==1:
			var twist:=.75*cos(.227*w)*side+.44*sway
			for t in 2:
				b.brush(q,twist+.12*t,168.+19.*t,k%2,-1.19*twist+.81*side,.81,.14)
		else:
			var flame:=.62*sin(.36*w+.53*k)+.85*side
			var bend:=-.76*side+.28*cos(.47*w+.39*k)
			for t in 3:
				b.brush(q,flame+.071*t,129.+24.*t,(j+w/5)%2,bend,.86,.055*t,1.27)
	if w%10==9:return .463
	return .203 if f==0 else (.176 if f==1 else .217)

# 铠甲 · Opposed jaws shut, straighten out and drop like two chains.
# Gold bolts mark the vertical ends of an open lock.
static func lock(b,f:int,w:int,p:Vector2)->float:
	var gate:=180.+83.*sin(.192*w)
	if f>0 and w%3==0:
		for i in 2:
			var x:=gate+(1.-2.*i)*39.
			for j in 4:b.orb(Vector2(x,82.+j*21.),0.,189.,2)
			for j in range(1,17):
				var edge:=x+(1.-2.*i)*j*23.
				if edge<5. or edge>355.:break
				b.orb(Vector2(edge,145.),0.,189.,i)
		return .418
	for i in 2:
		var q:=G.port(b,i)
		var s:=1.-2.*i
		var close:=.52+.55*cos(.426*w)
		if f==2 and w%3==2:
			# Elongated diamond links, with a seam between adjacent chains.
			for j in 16:
				var a:=TAU*j/16.
				var link:=Vector2(35.*sin(a),51.*cos(a))
				trace(b,q,link+Vector2(.4*(180.-p.x)-s*79.,183.),i)
		else:
			for j in range(-4,5):
				var a:=-s*close+j*.201
				var drift:=.26*sin(.29*w)
				b.brush(q,a,177.+6.*absf(j),i,-.84*a+drift,.457,.235,1.11)
	if f==0:return .406 if w%6==5 else .213
	return .304 if f==2 and w%3==2 else .208

# 巢母 · Six live sockets draw crystalline cells in the air, split into
# two rotating trios, then surround a rising tier of gold-edged hexagons.
static func hive(b,f:int,w:int,p:Vector2)->float:
	if f==0 or (f==2 and w%3==0):
		var count:=2 if f==0 else 3
		for i in count:
			var q:=G.port(b,i*6/count+w%6)
			var drift:=Vector2((i-(count-1)*.5)*93.+(180.-q.x)*.73,164.+24.*(i%2))
			for j in 6:
				var a:=TAU*j/6.+.151*w
				var start:=Vector2.from_angle(a)
				var end:=Vector2.from_angle(a+TAU/6.)
				for k in 4:
					var face:=start.lerp(end,k/4.)*(53.+4.*f)
					trace(b,q,drift+face,2 if k==0 else (i+w)%2)
		if f==0:return .559
		return .394
	for i in 3:
		var k:=2*i+w%2
		var q:=G.port(b,k)
		var phase:=(p-q).angle()
		for j in 3:
			var a:=PI*.5-phase+j*TAU/3.
			for t in range(-1,2):
				b.brush(q,a,185.+23.*t,i%2,t*.39+.28*(1.-2.*(w%2)),.52,.187)
	if f==1 and w%4==2:
		G.wheel(b,p,w*.173,24,211.,2,6)
		return .337
	return .19 if f==1 else .196
