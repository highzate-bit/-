extends RefCounted
# Deterministic wave score. Enemy bodies stay above the player's movement area.
# Each cell is spawned once; the elite at the end carries two escorts.
const Book=preload("res://moon/stagebook.gd")
const Loot=preload("res://moon/loot.gd")
const COUNTS:={"A":5,"B":6,"C":5,"D":6,"E":5,"F":4,"G":6,"H":3,"I":6,"J":5,"K":5,"L":6,"M":4,"N":5}
var pack:Array[Dictionary]=[]
var index:=-1
var kills:=0
var spawned:=0
var warning:=false
var muted:=0.
var scorecard:Array=[]
var inward:=false

func reset(cells:Array=[],return_leg:bool=false)->void:
	inward=return_leg
	scorecard=cells
	pack.clear();index=-1;kills=0;spawned=0;warning=false;muted=0.

# Only the last formation's captain can hold a rare seal. Earlier H waves
# are ordinary escorts, even when the stage contains several captains.
func cargo(n:int,i:int,count:int,elite:bool)->int:
	if index==scorecard.size()-1:
		if elite:return Loot.Kind.LIFE if inward else Loot.Kind.ECHO
		return -1
	var lead:=count/2
	if index>0 and count>3:lead+=(index+n)%3-1
	var primary:=Loot.Kind.POWER if index%2==0 else Loot.Kind.POINTS
	if i==lead:return primary
	if index%3==0 and i==(lead+count/2)%count:
		return Loot.Kind.POINTS if primary==Loot.Kind.POWER else Loot.Kind.POWER
	return -1

func deploy(cell:String,n:int)->void:
	var f:=cell[0]
	var count:int=COUNTS[f]
	var style:=int(cell[1])
	for i in count:
		var elite:=f=="H" and i==1
		var life:=(108+n*3 if elite else 12+n/3+style*2)
		var delay:float=([0.,.18,.12,.22,.25,.11,.18,.04,.14,.085,.19,.17,.06,.13]["ABCDEFGHIJKLMN".find(f)])*i
		var m:={"kind":f,"style":style if f!="H" or elite else (style+i+1)%4,
			"elite":elite,"drop":cargo(n,i,count,elite),"hp":life,"life":life,"age":-delay,"i":i,"pos":Vector2(180,25),
			"cd":.81+.04*(i%3),"beat":0,"glint":0.,"side":1. if (index+n)%2==0 else -1.}
		pack.append(m)
		spawned+=1

func path(m:Dictionary)->Vector2:
	var u:float=m.age
	var i:int=m.i
	var side:float=m.side
	var s:=1. if i%2==0 else -1.
	var rise:=smoothstep(0.,.74,u)
	var retreat:=smoothstep(3.62,4.54,u)
	var x:=0.
	var y:=0.
	match m.kind:
		"A": # migrating chevron
			x=(i-2)*58.+33.*sin(1.68*u);y=171.-absf(i-2)*29.
		"B": # two threading arcs
			x=s*(175.-u*85.);y=126.+s*22.+sin(1.6*u)*24.
		"C": # breathing file
			x=(i-2)*(55.+11.*sin(u*2.));y=131.+sin(u*2.+i)*30.
		"D": # descending S
			x=127.*sin(2.*u-1.1);y=98.+18.*u+12.*cos(2.*u)
		"E": # diagonal pursuit
			x=182.-u*87.;y=101.+i*16.+13.*sin(3.*u)
		"F": # drawbridge
			x=s*((58. if i<2 else 124.)+29.*cos(2.*u));y=110.+(47. if i<2 else 0.)+12.*sin(u*3.)
		"G": # revolving lanterns
			x=124.*sin(i*TAU/6.+u*1.45);y=137.+43.*cos(i*TAU/6.+u*1.45)
		"H":
			x=(i-1)*(89.+24.*sin(u*2.))+36.*sin(u*1.74);y=127.+(32. if i==1 else 0.)+11.*cos(u*2.)
		"I": # sliding double file
			x=(i/2-1)*101.+s*26.+28.*sin(u*1.7);y=138.+s*26.+9.*sin(u*2.)
		"J": # arch closes around a central opening
			x=(i-2)*(48.+19.*cos(1.85*u));y=168.-13.*(i-2)*(i-2)+11.*cos(u*1.6)
		"K": # five spokes fold in and out
			var theta:=i*TAU/5.-u*1.12
			x=(88.+46.*sin(1.8*u))*sin(theta);y=139.+44.*cos(theta)
		"L": # two snakes pass in opposite directions
			x=s*133.*cos(1.35*u);y=133.+s*24.+19.*sin(2.7*u)
		"M": # staggered dive
			x=(i-1.5)*70.+36.*cos(u*1.4+i);y=144.+42.*sin(u*2.3+i*1.51)
		"N": # converging waltz
			x=(i-2)*66.*cos(u*.91);y=139.+(i-2)*22.*sin(u*.91)
	return Vector2(180.+side*x,lerpf(32.,y,rise*(1.-retreat)))

func tick(b,d:float)->void:
	muted=maxf(0.,muted-d)
	var wave:=index
	if b.time_in_phase>=Book.downbeat(index+1,scorecard.size()):wave+=1
	if wave>=scorecard.size():
		if not warning:
			warning=true
			pack.clear();b.shots.clear();b.cancel_all(Vector2(180,130))
			b.cue.emit("clock_turn")
		if b.time_in_phase>=b.time_limit():b.start_spell(b.phase_index,b.leg==b.Leg.OUTWARD)
		return
	if index!=wave:
		index=wave
		deploy(scorecard[index],b.phase_index)
	for i in range(pack.size()-1,-1,-1):
		var m:=pack[i]
		m.age+=d
		if m.age<0:continue
		if m.age>4.54:
			pack.remove_at(i);continue
		m.pos=path(m)
		m.glint=maxf(0.,m.glint-d)
		m.cd-=d
		if m.cd<=0. and m.age<3.67 and m.pos.y>83 and muted<=0.:
			salvo(b,m)
			m.beat+=1
			m.cd=(.32 if m.elite else .74)*(1.-.009*b.phase_index)*(.9 if b.expert else 1.)

func salvo(b,m:Dictionary)->void:
	var p:Vector2=m.pos
	var a:float=atan2(b.pilot.x-p.x,b.pilot.y-p.y)
	var w:int=m.beat
	var v:float=140.+b.phase_index*2.15
	var shift:float=sin(m.i*1.32+w*.73)
	match m.style:
		0:
			for j in range(-3,4):b.orb(p,.18*shift+j*.24,v+5.*absf(j),w%2)
		1:
			for j in [-1,0,1]:
				for dv in [0.,28.]:b.orb(p,a+j*.28,v+dv,2 if j==0 else 1)
		2:
			for j in 12:b.orb(p,TAU*j/12.+w*.18,v-14.,j%2)
		3:
			for j in range(-2,3):
				b.orb(p,j*.17+.34*shift,v+22.,0)
				b.orb(p,-j*.17-.34*shift,v-15.,1)
		4: # alternately tighten and open a seam
			for j in [-3,-2,-1,1,2,3]:
				b.orb(p,j*(.19+.07*cos(w*1.46))+.16*shift,v-9.,int(j<0))
		5: # two speeds split into diamonds
			for j in [-1,1]:
				for k in 4:b.orb(p,.17*shift+j*(.15+k*.13),v-14.+k*12.,0 if k%2 else 1)
		6: # alternating ring and aimed tracer
			if w%2==0:
				for j in 14:b.orb(p,j*TAU/14.+.18*shift,v-23.,j%2)
			else:
				for j in [-1,0,1]:
					for dv in [4.,36.]:b.orb(p,a+j*.21,v+dv,2 if j==0 else 0)
	if m.elite:
		for j in 14:b.orb(p,j*TAU/14.+w*.16,v+9.,j%2)

func target_at(p:Vector2)->Vector2:
	var best:=INF
	var result:=Vector2(p.x,0)
	for m in pack:
		if m.pos.y<70:continue
		var cost:float=p.distance_squared_to(m.pos)
		if cost<best:
			best=cost
			result=m.pos
	return result

func strike(b,q:Dictionary)->bool:
	for i in range(pack.size()-1,-1,-1):
		var m:=pack[i]
		if m.pos.y<70 or Vector2(m.pos).distance_squared_to(q.pos)>(484. if m.elite else 169.):continue
		damage_at(b,i,q.power)
		return true
	return false

func damage_at(b,i:int,power:int)->void:
	var m:=pack[i]
	m.hp-=power;m.glint=.055
	b.score+=12
	if m.hp<=0:
		kills+=1
		b.score+=3000 if m.elite else 640
		b.defeat_enemy(m.pos,m.elite,m.get("drop",-1))
		pack.remove_at(i)
