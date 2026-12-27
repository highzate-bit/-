extends RefCounted
# 沧溟、绯月。Each phrase owns its pulse and its rest, but not the stage clock.
const G=preload("res://moon/guardian.gd")

static func phrase(b,n:int,form:int,w:int,p:Vector2)->float:
	match n:
		10:return wolf(b,form,w,p)
		11:return manta(b,form,w)
		12:return tower(b,form,w)
		13:return web(b,form,w,p)
		14:return dragon(b,form,w,p)
		15:return hare(b,form,w,p)
		16:return fan(b,form,w,p)
		17:return mask(b,form,w,p)
		18:return eclipse(b,form,w,p)
		19:return phoenix(b,form,w,p)
	return .2

# A contour is drawn in velocity space, so the picture grows from the live
# socket. No collision point is born downfield, even on the fastest route.
static func stroke(b,p:Vector2,d:Vector2,tint:int)->void:
	b.orb(p,atan2(d.x,d.y),d.length(),tint)

# 霜狼 · A single fast tip and two serrated flanks per tooth. Move off
# the pursuit line, then cut through the rest between bites.
static func wolf(b,f:int,w:int,p:Vector2)->float:
	var bite:=w%6
	var hunt:=atan2(b.pilot.x-p.x,maxf(175.,b.pilot.y-p.y))
	for i in 2:
		var jaw:=G.port(b,i)
		var s:=1.-2.*i
		var cross_angle:=.21+.29*cos(w*.79)
		for tooth in 2:
			if f==0 and tooth==1 and i==w%2:continue
			var axis:=.63*hunt+s*(.16+.36*tooth)
			if f==1:axis=-s*(cross_angle+.39*tooth)
			if f==2:axis=.46*hunt-s*(.17+.43*tooth+.27*cos(bite*1.19))
			var hook:=s*(.18 if f==0 else .31)
			for j:int in range(-3,4):
				var v:=250.-19.*absf(j)+12.*tooth
				if f==2 and i==w%2:v+=24.
				b.brush(jaw,axis+hook+.047*j,v,1 if j else 0,-hook,.38,.14)
	return .48 if bite==5 else .338-.026*f

# 青鳐 · The two fins paint opposite halves of a travelling sine.
# Bend the wave down after it forms instead of fanning out to the edges.
static func manta(b,f:int,w:int)->float:
	var parts:=1 if f==0 else 2
	var count:=18 if f==0 else 13
	for k in parts:
		var side:=(w+k)%2
		for i in count:
			var u:=i/float(count-1)
			var fin:=G.port(b,(1 if u<.5 else 0) if f==0 else side)
			var x:=13.+334.*u
			if f!=0:x=(118.+231.*u if side==1 else 11.+231.*u)
			var phase:=u*TAU*1.26+w*.76
			if f!=0:phase=phase*(2.*side-1.)+PI*k
			var dest:=Vector2(x,318.+39.*sin(phase)+20.*k)
			var delta:=dest-fin
			var a:=atan2(delta.x,delta.y)
			var speed:=delta.length()/1.06
			var fall:=182.+18.*f+(29.-58.*k if f==2 else 0.)
			b.brush(fin,a,speed,side,-a+.071*cos(w*.73),.35,.87,fall/speed)
	return .38 if f!=2 else .344

# 焰塔 · Eaves lengthen floor by floor. The missing windows climb
# first to one side, then back; do not seal a window with a second row.
static func tower(b,f:int,w:int)->float:
	var tier:=w%4
	var lane:=roundi(5.*sin(w*.228))
	var drift:=.035*sin(w*.51)
	for j:int in range(-9,10):
		if absi(j-lane)<=1:continue
		var offset:=absi(j)
		var y:=74.+13.*(6-absi(offset-5))
		if f==0:
			if offset>4+2*tier:continue
			y=72.+8.*offset-13.*maxi(0,offset-2-2*tier)
		elif f==1:
			var step:=(j+9)/3
			y=70.+14.*(step if w%8<4 else 6-step)
		else:y+=8.*(j%2)
		b.orb(Vector2(180.+18.*j,y),drift,182.+11.*f,0 if tier%2==0 else 2)
	if tier==2 or (f==2 and tier==0):
		for i in 2:
			var lamp:=G.port(b,i+2*(w%3))
			for j:int in range(-3,4):
				var s:=1.-2.*i
				b.brush(lamp,s*.69+j*.18,134.,1,-s*.81,.56,.09,1.72)
	return .36 if tier==3 else .266-.019*f

# 络蛛 · Eight radial threads joined by actual straight polygon edges.
# After the first moult each pair of legs pulls its own threads sideways.
static func web(b,f:int,w:int,p:Vector2)->float:
	var knot:=w%5==0
	if f!=1:
		var rot:=.24*sin(w*.15)+.093*(w/5)
		for i in 8:
			var a:=i*PI/4.+rot
			var start:=Vector2(sin(a),cos(a))
			var end:=start.rotated(-PI/4.)
			var count:=6 if knot else 1
			for j in count:
				if knot and j==3 and i%2==(w/5)%2:continue
				stroke(b,p,start.lerp(end,j/float(count))*182.,1 if j==0 else 0)
	if f!=0 and not knot:
		var strand:=w%5-1
		for i in 2:
			var s:=1.-2.*i
			var leg:=G.port(b,2*strand+i)
			for j:int in range(-3,4):
				var pull:=s*(.48+.15*cos(.41*w))
				b.brush(leg,.224*j-.113*s*strand,165.+11.*strand,i,-pull,.46,.22)
	elif f==1:
		for i in 8:
			var leg:=G.port(b,i)
			G.fan(b,leg,(-.27 if i%2==0 else .27),4,.28,208.,i%2)
	return .196 if knot else (.12 if f==0 else .162)

# 苍龙 · Three scale trails wind around the pearl. Breath comes in
# triplets, then both whiskers unroll to either side of the jewel.
static func dragon(b,f:int,w:int,p:Vector2)->float:
	var beat:=w%15
	for arm in 3:
		var a:=TAU*arm/3.+w*.184+.24*sin(.28*w)
		for k:int in range(-2,3):
			b.brush(p,a+.068*k,218.-absi(k)*24.,1 if k else 0,-.66,.76,.09)
	if f==1 and beat in [2,5,8]:
		var axis:=.33*(beat/3-1)
		for speed in [219.,247.]:G.fan(b,p,axis,9,.152,speed,2)
	if f==2:
		if beat==0 or beat==8:
			for k in 24:
				if k in [5,6,7]:continue
				var arc:=k*TAU/24.
				stroke(b,p,Vector2(-25.*sin(.3*w),179.)+Vector2.from_angle(arc)*60.,2)
		elif beat%3==1:
			for i in 2:
				var s:=1.-2.*i
				for k in 6:
					b.brush(G.port(b,i),s*(1.14+.115*k),144.+8.*k,i,-s*1.69,.61,.1,1.33)
	return .34 if beat==14 else .119-.006*f

# 玉兔 · The cut in each lunar disc changes sides. Unlike the dragon's
# pearl, each ring stops expanding halfway to the pilot and falls intact.
static func hare(b,f:int,w:int,p:Vector2)->float:
	var paired:=f>0
	var count:=24 if not paired else 19
	var s:=1.-2.*(w%2)
	for k in (2 if paired else 1):
		var ear:=G.port(b,k) if paired else p
		var dx:=.52*(180.-ear.x)+(1.-2.*k)*60. if paired else .71*(180.-ear.x)+45.*s
		for i in count:
			var arc:=(i+.5)*TAU/count+.28*s
			if absf(cos(arc))>.91:continue
			var v:=Vector2(dx,190.+16.*k)+Vector2(sin(arc),cos(arc))*(59. if paired else 78.)
			var a:=atan2(v.x,v.y)
			b.brush(ear,a,v.length(),k if paired else w%2,-a+.07*s,.33,.78,(182.+17.*f)/v.length())
	if f==2 and w%3==1:
		# Golden osmanthus follows rather than crossing the lunar gateway.
		for j in 12:
			var x:=15.+30.*j
			if absf(x-180.)>58.:b.orb(Vector2(x,75.),.055*s,185.,2)
	return .75 if f==0 else (.665 if f==1 else .61)

# 星扇 · A hinged fan, drawn tip-to-root in one beat. Shorten every
# second rib to make the pleats legible as the stars descend.
static func fan(b,f:int,w:int,p:Vector2)->float:
	var beat:=w%5
	var fold:=.104+.13*absf(cos(w*.64))
	var axis:=.34*sin(w*.63)
	for i in 9:
		var a:=axis+(i-4)*fold
		var length:=254.-19.*(i%2)
		var bend:=0. if f==0 else -.39*sin(w*.63)
		for j in (4 if i%2==0 else 3):
			b.brush(p,a,length-j*29.,i%2,bend,.42,.48)
		if i<8:b.brush(p,a+.5*fold,length-9.,2,bend,.42,.48)
	if f!=0:
		for i in 2:
			var s:=-1.+2.*i
			var tip:=G.port(b,i*9)
			for k in 6:
				b.brush(tip,-s*.19+s*.155*k,125.+12.*k,1,-s*.78,.48,.31,1.59)
	if f==2 and beat%2==0:G.rain(b,180.+113.*sin(w*.46),-.09,221.,2)
	return .64 if beat==4 else .493-.034*f

# 傩面 · Each eye sheds a hollow flame. Their narrow ends bend toward
# each other; on the downbeat the colours swap and the mouth floods gold.
static func mask(b,f:int,w:int,p:Vector2)->float:
	var beat:=w%4
	for i in 2:
		var eye:=G.port(b,i)
		var s:=1.-2.*i
		var out_angle:=s*(.36+.39*cos(w*.84))
		if f==2:out_angle+=.27*sin(w*.38)
		for k in 18:
			var a:=k*TAU/18.
			var dx:=58.*sin(a)*(1.-.55*cos(a))+s*17.*sin(2.*a)
			var d:=Vector2(dx,183.+73.*cos(a))
			b.brush(eye,out_angle+atan2(d.x,d.y),d.length(),(i+w/4)%2,-s*.4,.51,.24)
	if f>0 and beat!=3:
		var tilt:=.46*cos(w*.55)
		G.fan(b,p,tilt,9,.16,214.+24.*beat,2)
		if f==2:G.fan(b,p,-tilt,8,.19,158.,w%2)
	return .67 if beat==3 else .474-.042*f

# 黑日 · The three orbiters braid broad streamers. The corona brakes
# before reversing its spin; the opposite colour traces the new orbit.
static func eclipse(b,f:int,w:int,p:Vector2)->float:
	var beat:=w%16
	var sign_x:=-1. if f==1 or (f==2 and beat>=8) else 1.
	for i in 3:
		var satellite:=G.port(b,i)
		var phase:=(w if f==0 else (-w if f==1 else absi(beat-8)))*.219+i*TAU/3.
		var swing:=sin(phase)
		var breadth:=.18+.092*cos(phase)
		for k:int in range(-3,4):
			var launch:=swing*.67+sign_x*k*breadth
			var turn:=-swing*(.36 if f==0 else 1.11)
			b.brush(satellite,launch,169.+14.*i+6.*absf(k),i,turn,.52,.16,1.14)
	if f!=0 and beat%8==0:
		for k in 30:
			var a:=k*TAU/30.
			b.brush(p,a,114.,(w/8)%2,sign_x*1.46,.71,.14,1.92)
	return .46 if beat%8==7 else .194-.014*f

# 朱凰 · Layered flight feathers, a pause as the wings fold, and a
# six-petalled seal. The seal grows outwards while drifting downriver.
static func phoenix(b,f:int,w:int,p:Vector2)->float:
	var beat:=w%12
	if beat<8:
		for i in 2:
			var s:=1.-2.*i
			var wing:=G.port(b,i+2*(beat%3))
			var fold:=cos(beat*PI/7.)
			var axis:=s*(.58*fold-.24)
			var sweep:=-s*(.32 if f==0 else .62)
			for k:int in range(-5,6):
				var offset:=k*.145
				var v:=175.+12.*absi(k)+13.*(beat%2)
				b.brush(wing,axis+offset,v,0 if k%3 else 2,sweep,.55,.26)
			if f==2 and beat in [1,5]:
				G.fan(b,wing,-s*.37,6,.213,169.,1)
		return .353 if beat==7 else .166-.011*f
	var rot:=.087*w
	var count:=42 if f==2 else 36
	for k in count:
		if (k+beat)%7==0 and f==2:continue
		var a:=k*TAU/count
		var petal:=78.+33.*cos(a*6.)
		var d:=Vector2.from_angle(a+rot)*petal+Vector2(0.,125.+17.*(beat-8))
		if d.length()<86.:continue
		stroke(b,p,d,2 if beat==8 else (beat%2))
	if f>0 and beat==10:G.wheel(b,p,-rot,30,245.,0,6)
	return .67 if beat==11 else .302-.019*f
