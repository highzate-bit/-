extends RefCounted
# Mid-stage encounters have their own clock, path, shot origins and two attacks.
const G=preload("res://moon/guardian.gd")

static func center(n:int,t:float)->Vector2:
	var u:=t*(.82+.085*(n%4))
	var p:=Vector2(180,143)
	match n:
		0,3,10,13:p+=Vector2(69.*sin(u),17.*sin(2.*u))
		1,7,12,15:p+=Vector2(42.*sin(u*.83),11.*cos(2.4*u))
		2,4,9,17:p+=Vector2(35.*cos(u),18.*sin(u))
		5,8,16,19:p+=Vector2(68.*tanh(2.*sin(1.25*u)),13.*cos(2.5*u))
		6,11,14,18:p+=Vector2(87.*sin(.95*u),13.*cos(1.3*u))
	return Vector2(180,72).lerp(p,smoothstep(0.,.63,t))

static func tip(n:int,t:float,side:int)->Vector2:
	var r:float=[39,32,34,29,31,38,18,22,42,33,26,37,27,42,32,35,44,25,27,30][n]
	var y:float=[-8,5,10,-6,0,-4,12,4,-6,0,0,0,-9,-7,7,0,1,0,0,0][n]
	if n in [0,3,5,10,11,13,19]:y+=6.*sin(3.*t)
	if n in [2,4,9,15,17,18]:return Vector2(side*r,0.).rotated(t*.93)
	return Vector2(side*r,y)

static func tick(b,d:float)->void:
	var n:int=b.phase_index
	var p:Vector2=b.boss_pos()
	var u:float=b.time_in_phase
	var w:int=b.wave
	var late:bool=b.second
	var v:=146.+n*1.95+(20. if late else 0.)
	var aim:float=atan2(b.pilot.x-p.x,b.pilot.y-p.y)
	b.curtain_wait-=d
	if b.curtain_wait<=0.:
		var dt:=.216
		var l:=p+tip(n,u,-1)
		var r:=p+tip(n,u,1)
		var side:=1. if w%2==0 else -1.
		var hand:=r if side>0. else l
		var beat:=w%8
		match n:
			0: # 青鸢：牵线 / 纸翼双弧
				var string:=.53*sin(.31*w)
				dt=.28 if beat==7 else .137
				if not late:
					for j in range(-3,4):
						b.orb(p,string+j*.255,v+5.*absf(j),0 if j==0 else 1)
				else:
					for k in 2:
						var fold:=(1-2*k)*(.51+.17*cos(.31*w))
						for j in range(-2,3):
							b.brush(l if k==0 else r,string*.7-fold+.23*j,v+7.*j,k,fold*1.55,.68,.09)
			1: # 莲灯：six cusps, then two overlapping three-lobed flowers.
				dt=.32 if late else .37
				for k in (2 if late else 1):
					var count:=24 if late else 42
					var petal_count:=3 if late else 6
					var q:=p if not late else (l if k==0 else r)
					for j in count:
						var a:=TAU*j/count
						var petal:=cos(a*petal_count)
						b.orb(q,a+(1-2*k)*w*.185,v+33.*petal,k if late else int(petal<.1))
					if w%2==0:G.wheel(b,q,-w*.12,12,v-44.,1)
			2: # 砂星：pinpoints of light unwind from the five arms.
				dt=.22 if beat==7 else .114
				var spin:=1. if not late or w%24<12 else -1.
				var wind:=w*.102 if not late else .11*mini(w%24,24-w%24)
				for k in 5:
					var a:=wind+k*TAU/5.
					for j in range(-1,2):
						b.brush(p,a+.128*j,v-26.*absf(j),k%2,-spin*(.59 if late else .23),.77,.32)
					if late and w%3==0:b.orb(p,a+.42,v+32.,2)
			3: # 流萤：slow fireflies cross in pairs, the leaders break away first.
				dt=.122 if beat<6 else .33
				var blink:=.52*cos(w*.36)
				for k in 2:
					var skew:=(1-2*k)*(.35+blink)
					var q:=l if k==0 else r
					for j in range(-1,2):
						b.brush(q,skew+.315*j,v*.61,k,-skew*.65,.48,.29,1.8)
					if late:
						for j in [-1,1]:
							b.brush(q,skew+.19*j,v*.84,2,.18*j,.38,.13,1.55)
			4: # 舵灵：the wheel follows the actual helm; the tide slips through its spokes.
				dt=.128 if beat<7 else .31
				var helm:=-.93*u
				for j in 8:
					var a:=helm+j*TAU/8.
					b.brush(p,a,v,j%2,.68 if late else .34,.74,.2)
					if beat==0:
						for k in range(1,4):b.orb(p,a+k*TAU/32.,v+18.,1)
				if late and w%3==0:G.rain(b,180.+103.*sin(w*.21),0.,v-15.,0)
			5: # 雷雀：a lightning bolt changes heading at each elbow of the volley.
				var strike:=w%3
				dt=.42 if strike==2 else .114
				var tilt:=.44*side
				for j in range(-4,5):
					b.brush(hand,tilt+j*.24,v+12.*strike,w%2,-1.72*tilt,.19,.36+.04*strike)
					if late and strike==2:
						b.brush(p,-tilt+j*.24,v+26.,1-w%2,1.55*tilt,.17,.52)
				if late and strike==1:G.fan(b,p,0.,5,.27,v-25.,1)
			6: # 风铃：a swinging clapper sends a circular echo at each turning point.
				dt=.146 if beat!=0 else .245
				var sway:=cos(w*PI/8.)
				var clapper:=p+Vector2(22.*sway,19.-9.*sway*sway)
				for j in range(-3,4):
					b.orb(clapper,.68*sway+j*.19,v+3.*j,1)
				if beat==0:
					G.wheel(b,clapper,w*.064,28,v+12.,0)
					if late:G.wheel(b,clapper,.14+w*.064,28,v-26.,1)
				elif late and beat%2==0:G.fan(b,p,-.46*sway,8,.26,v+23.,0)
			7: # 鬼灯：a chain of hollow hovering lanterns. The halo falls as a unit.
				dt=.36 if late else .33
				var drift:=.42*sin(.72*w)
				for k in (2 if late else 1):
					var q:=p if not late else (l if k==0 else r)
					var angle:=drift if not late else (k*2-1)*.33+drift*.47
					for j in 14:
						var a:=TAU*j/14.
						var vel:=Vector2(sin(angle),cos(angle))*v+Vector2(cos(a)*47.,sin(a)*63.)
						b.orb(q,atan2(vel.x,vel.y),vel.length(),k)
					G.fan(b,q,angle,3,.45,v+78.,2)
			8: # 铁螯：parallel teeth translate sideways, then snap back into vertical files.
				dt=.21 if beat<7 else .41
				for k in 2:
					var s:=1.-2*k
					var bend:=s*(.48+.34*sin(w*.42))
					for j in 6:
						var a:=bend-.175*s*j
						b.brush(l if k==0 else r,a,v+4.*j,k,-a*(1.24 if late else .85),.34,.47)
				if late and beat%3==0:
					G.rain(b,clampf(p.x,70.,290.),.03*side,v-16.,1)
			9: # 蜜卫：interpolate velocity between six vertices for perfectly straight edges.
				dt=.33 if not late else .294
				var count:=6 if not late else 4
				for k in (2 if late else 1):
					var q:=p if not late else (l if k==0 else r)
					var spin:=(1-2*k)*u*.41
					for edge in 6:
						var a:=spin+edge*PI/3.
						var start:=Vector2.from_angle(a)
						var end:=Vector2.from_angle(a+PI/3.)
						for j in count:
							var ray:=start.lerp(end,float(j)/count)
							b.orb(q,atan2(ray.x,ray.y),v*ray.length(),k if late else edge%2)
			10: # 夜枭：each shadow is a V formation that passes beneath the warning.
				dt=.13 if beat<6 else .31
				var glide:=clampf(aim,-.64,.64)*.53+.26*sin(w*.41)
				for j in range(-4,5):
					var feather:=absf(j)
					b.orb(hand,glide+.185*j,v+39.-16.*feather,w%2)
					if late and j%2==0:
						b.brush(p,-glide+.17*j,v-32.+13.*feather,1-w%2,glide*.86,.47,.31)
			11: # 银梭：a crest travels sideways, with its reflection cresting in the trough.
				dt=.213
				for k in (2 if late else 1):
					var s:=1.-2*k
					for j in range(-6,7):
						var tide:=sin(.69*j-s*w*.63)
						var ray:=Vector2(29.*j+13.*s,v+38.*tide)
						b.orb((l if k==0 else r) if late else p,atan2(ray.x,ray.y),ray.length(),1-k)
			12: # 烛台：the wick draws a flame; red wax beads pause before spilling.
				dt=.146 if beat<7 else .38
				var flame:=.28*sin(w*.48)
				var spread:=sin(beat*PI/7.)
				for j in range(-3,4):
					b.brush(p,flame+j*(.11+.24*spread),v*.5,0,-j*.095,.38,.25,2.29)
				if late and beat%2==0:
					var lane:=180.+112.*sin(w*.27)
					for j in 16:
						var x:=15.+22.*j
						if absf(x-lane)>38.:
							b.brush(Vector2(x,81.),0.,v*.47,2,0.,.37,.28+.06*(j%3),2.45)
			13: # 丝蛾：scale dust crosses the lamp and curls back toward the departing wing.
				dt=.244 if beat<7 else .42
				for k in 2:
					var s:=1.-2*k
					for j in range(-5,6):
						var a:=s*(.46+.155*j+.2*sin(.39*w))
						var curl:=-s*(.84 if late else .42)
						b.brush(l if k==0 else r,a,v+26.*cos(.51*j),k,curl,.47,.49+.023*j)
				if late and w%3==1:G.fan(b,p,0.,7,.26,v+41.,2)
			14: # 夜珠：a spiral shell splits into two oppositely twisting strings of pearls.
				dt=.117 if beat<7 else .31
				for k in (2 if late else 1):
					var twist:=1.-2*k
					var q:=p if not late else (l if k==0 else r)
					for j in (6 if late else 9):
						var angle:=twist*(w*.19+j*TAU/(6. if late else 9.))
						b.brush(q,angle,v-5.*beat,k,twist*.61,.89,.14,1.18)
					if beat==0:G.wheel(b,q,0.,18,v+29.,1-k)
			15: # 月桂：all the branches bend with the wind; the two missing columns travel together.
				dt=.267 if beat<7 else .4
				var breeze:=.26*sin(w*.44)
				var gap:=8.+4.3*cos(.28*w)
				for j in 17:
					if absf(j-gap)<1.65:continue
					var origin:=Vector2(12.+j*21.,83.+16.*cos(.45*j))
					b.brush(origin,breeze,v-21.+10.*sin(j+w*.34),1,-1.52*breeze,.72,.34)
					if late and j%2==0:b.brush(origin,-breeze,v+19.,0,1.68*breeze,.62,.29)
				if late and beat==3:G.wheel(b,p,.27*w,24,v-17.,0,5)
			16: # 星槎：two opposing arches run over the river, then break into shooting stars.
				dt=.28 if beat<7 else .48
				for k in 2:
					var s:=1.-2*k
					for j in range(-6,7):
						var x:=j/6.
						var ray:=Vector2(s*(86.+114.*x),v-41.+78.*x*x)
						var a:=atan2(ray.x,ray.y)
						if late:
							b.brush(l if k==0 else r,a,ray.length(),k,-s*.31,.4,.74,1.26)
						else:b.orb(l if k==0 else r,a,ray.length(),k)
				if late and beat%2==1:G.fan(b,p,.48*sin(.38*w),9,.19,v+47.,2)
			17: # 炉心：three blows, a rest, and a spray of sparks from the anvil.
				var blow:=w%4
				dt=.45 if blow==2 else (.27 if blow==3 else .154)
				if blow<3:
					for j in 21:
						var angle:=j*TAU/21.+w*.19
						b.brush(p,angle,v*.47,0,.35,.36,.28,1.95+.2*blow)
				else:
					G.fan(b,p,.32*sin(.63*w),13,.155,v+64.,2)
					if late:
						for k in 2:G.wheel(b,l if k==0 else r,.14*w,15,v+12.,k,3)
			18: # 残月：a thin crescent drawn as inner and outer rims meeting at the tips.
				dt=.393 if not late else .518
				for k in (2 if late else 1):
					var s:=1.-2*k if late else side
					var q:=p if not late else (l if k==0 else r)
					for j in range(-8,9):
						if late and j in [-6,6]:continue
						var phi:=PI*j/16.
						var drift:=.38*sin(.68*w)+(.16*s if late else 0.)
						var ray:=Vector2(s*87.*cos(phi),v+86.*sin(phi))
						b.orb(q,atan2(ray.x,ray.y)+drift,ray.length(),1)
						if abs(j)<6:
							ray.x*=.33
							b.orb(q,atan2(ray.x,ray.y)+drift,ray.length(),0)
			19: # 赤翎：sweeping pinions close inwards on the seventh beat.
				dt=.16 if beat<7 else .46
				var fold:=cos(beat*PI/7.)
				for k in 2:
					var s:=1.-2*k
					var q:=l if k==0 else r
					for j in 7:
						var angle:=s*(.37-.55*fold-.218*j)
						b.brush(q,angle,v+49.-11.*j,k,s*(.68 if late else .33),.56,.23)
				if late and beat>=5:
					for j in range(-3,4):b.orb(p,.143*j,v+20.+19.*(beat-5),2)
		b.wave+=1
		b.curtain_wait+=dt*(.9 if b.expert else 1.)*(.91 if late else .95)
	if n not in [3,5,10,17,18]:return
	b.next_aim-=d
	if b.next_aim<=0.:
		b.aim_pos=b.pilot;b.aim_delay=.72;b.next_aim=2.9 if late else 3.85
		b.cue.emit("clock_turn")
	elif b.aim_delay>0.:
		b.aim_delay-=d
		if b.aim_delay<=0.:
			var locked:float=atan2(b.aim_pos.x-p.x,b.aim_pos.y-p.y)
			for dv in [38.,79.,115.]:G.fan(b,p,locked,5 if late else 3,.206,v+dv,2)
