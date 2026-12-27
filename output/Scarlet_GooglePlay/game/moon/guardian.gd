extends RefCounted
# Movements and live emission points are shared with the illustration layer.
static func center(n:int,u:float)->Vector2:
	var x:=180.
	var y:=142.
	match n:
		0:x+=sin(u*.82)*23.+smoothstep(3.6,4.8,u)*sin((u-3.6)*1.64)*29.;y+=9.*cos(u*1.34)
		1:x+=76.*sin(u*1.13);y+=21.*sin(u*2.26)
		2:x+=49.*sin(u*.65);y+=12.*cos(u*3.1)-14.
		3:x+=74.*tanh(2.4*sin(u*1.52));y+=14.*cos(3.*u)
		4:x+=44.*sin(u*.61);y+=19.*cos(u*.97)
		5:x+=25.*sin(u*1.9);y+=9.*cos(u*3.8)
		6:x+=79.*sin(.82*u);y+=17.*sin(u*1.17)
		7:x+=62.*sin(u*.94)+19.*sin(u*2.8);y+=10.*cos(u*1.9)
		8:x+=53.*tanh(2.*sin(u*.75));y-=18.*cos(u*1.5)
		9:y+=8.*sin(2.2*u)
		10:x+=81.*tanh(2.1*sin(1.24*u));y+=18.*sin(2.48*u)
		11:x+=69.*cos(u*.96);y+=16.*sin(u*1.92)
		12:x+=26.*cos(1.21*u)
		13:x+=62.*sin(u*1.4);y-=25.*absf(sin(u*2.1))
		14:x+=42.*sin(1.4*u);y+=16.*cos(2.8*u)
		15:x+=77.*cos(u*1.7);y-=21.*absf(sin(u*1.7))
		16:x+=37.*sin(.64*u);y+=13.*sin(1.28*u)
		17:x+=45.*sin(u*.83);y+=9.*sin(3.*u)
		18:y=136.
		19:x+=43.*sin(.75*u);y-=11.*cos(1.5*u)
	return Vector2(x,y)

static func port(b,j:int)->Vector2:
	var p:Vector2=b.boss_pos()
	var u:float=b.time_in_phase
	var s:=1. if j%2==0 else -1.
	match b.phase_index:
		1:return p+Vector2(s*36.,sin(u*3.)*7.)
		2:return b.tentacle(j-1)
		3:return p+Vector2(s*25.,-5.)
		4:return p+Vector2(s*61.,-11.*cos(u*2.))
		5:return p+Vector2.from_angle(u*.8+j*TAU/6.)*Vector2(59,42)
		6:return p+Vector2(s*68.,-12.+16.*sin(u*2.5))
		7:return p+Vector2.from_angle(.37+j*.3)*Vector2(65.,48.)
		8:return p+Vector2(s*(45.+13.*cos(u*2.)),25.)
		9:return p+Vector2.from_angle(j*PI/3.+u*.35)*Vector2(60,47)
		10:return p+Vector2(s*20.,2.)
		11:return p+Vector2(s*70.,-4.+12.*sin(u*2.4))
		12:return p+Vector2(s*(25.+9.*(j/2)),(j/2)*21.-22.)
		13:return p+Vector2(s*(54.+10.*sin(u*3.+j/2)),(j/2)*20.-28.)
		14:return p+Vector2(s*38.,18.*sin(u*2.+s))
		15:return p+Vector2(s*16.,-34.)
		16:return p+Vector2.from_angle(-PI*.92+j*.33+.17*sin(u*2.))*Vector2(74,45)
		17:return p+Vector2(s*17.,0.)
		18:return b.satellite(j)
		19:return p+Vector2(s*(71.-(j/2)*14.),-17.+(j/2)*17.+10.*sin(2.3*u))
	return p

static func fan(b,p:Vector2,a:float,count:int,gap:float,v:float,color:int)->void:
	for j in count:
		var k:=j-(count-1)*.5
		b.orb(p,a+gap*k,v+absf(k)*1.45,color)

static func wheel(b,p:Vector2,a:float,count:int,v:float,color:int,petals:int=0)->void:
	for j in count:
		var phi:=j*TAU/count
		b.orb(p,a+phi,v+(22.*cos(phi*petals) if petals>0 else 0.),j%2 if color<0 else color)

# Horizontal combs always leave a safe pair of lanes.
static func rain(b,gap:float,drift:float,v:float,tint:int)->void:
	for i in 17:
		var x:=12.+21.*i
		if absf(x-gap)>32.:b.orb(Vector2(x,75.),drift,v,tint)
