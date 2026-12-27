extends RefCounted

# One entry per route. The briefing and the guns both read this score.
# Rhythm = seconds between consecutive launches, including the phrase break.
const SCORE := {
	"M06":["道岔双轨","看两股平行珠列，等慢珠过去再换轨。",[1.25,2.35]],
	"M07":["桥拱错层","两拍各补半道桥拱；先过第一层，别急着折返。",[1.18,2.35]],
	"M08":["盐晶空瓣","认准花环少掉的那一瓣，从空口绕出。",[1.70,1.60,2.20]],
	"M09":["铆钉合钳","两钳向内交叉，等交点下移后从侧面穿过。",[1.38,1.18,2.05]],
	"M10":["蜂翼梳羽","两翼交替梳射；向刚射完的那一翼挪。",[1.06,1.28,2.20]],
	"M11":["潮灯轮扫","沿灯束扫过的方向跟进，小心束末的慢珠。",[0.98,0.98,1.94]],
	"M12":["船队交织","两舷斜弹相交后会分开，在张开的菱格里换边。",[1.18,0.90,1.74]],
	"M13":["炉火叠浪","慢扇后面跟着快扇，等两层都过去再上移。",[0.94,1.56]],
	"M14":["跑道折梳","斜梳先扫过去再折回；盯着少一齿的缺口。",[0.95,0.94,0.95,1.72]],
	"M15":["三航错潮","三束潮线每拍空出一束；沿这一束的空位走。",[1.04,1.07,1.64]],
	"M16":["雪枝分扇","三簇雪枝轮流向外张开，穿簇与簇之间的大缝。",[0.96,0.86,1.45]],
	"M17":["移窗铁穹","栅窗先停两拍再平移，先对齐缺口，再横移一格。",[0.83,0.95,0.83,1.48]],
	"M18":["齿轮咬合","内外轮朝相反方向转，等双层齿隙对齐再穿。",[0.86,0.88,1.43]],
	"M19":["双闸编流","左闸、右闸、双闸依次开火，第三拍留在中间分界。",[0.85,0.85,1.44]],
	"M20":["钟盘切刻","先从钟环缺口穿过，再侧移避开下一拍的刻针。",[0.82,0.91,0.82,1.40]]
}
const Native = preload("res://enemy_patterns.gd")
static func title(id:String)->String:return SCORE[id][0] if SCORE.has(id) else ""
static func hint(id:String)->String:return SCORE[id][1] if SCORE.has(id) else ""
static func beat(id:String,model:String,salvo:int,phase:int)->float:
	var rhythm:Array=SCORE[id][2]
	# Airframes, emplacements and boats do not fire on an identical clock.
	var rate:=clampf(0.87+Native.interval(model)*0.09,0.92,1.06)
	var delay:=float(rhythm[posmod(salvo-1,rhythm.size())])*rate*(1.0-0.035*phase)
	if id=="M15" and phase==1 and salvo%3==0:delay+=1.00 # convoy rendezvous between sweeps
	if id=="M16" and phase==0 and salvo%3==0:delay+=0.74 # snowfield introduction
	return delay

# Return (velocity.x, velocity.y, local muzzle.x). Muzzles never exceed the enemy's silhouette.
static func add(out:Array[Vector3],angle:float,speed:float,mount:float=0)->void:
	out.append(Vector3(sin(angle)*speed,cos(angle)*speed,mount))

# Orchestrate the route score for each actual type of emitter. Re-voice the
# existing shots rather than stacking another salvo on top. The model shape
# and its two/three launch lines remain legible even on the very first beat.
static func voice(out:Array[Vector3],model:String,salvo:int,flank:float)->void:
	var raw:Array[Vector3]=out.duplicate()
	for i in raw.size():
		var q:=raw[i];var vec:=Vector2(q.x,q.y);var port:=q.z
		var side:float=-1.0 if i%2==0 else 1.0
		var last:=raw[maxi(0,i-1)]
		match model:
			"EA-01": # A quick, wing-mounted fan: port/starboard peel out from the same figure.
				port+=side*6.5;vec=vec.rotated(-side*.045)*1.045
			"EG-07": # Each second bead follows the previous one from the same gun, but later.
				if i%3==1:vec=Vector2(last.x,last.y)*0.78;port=last.z
			"EG-01": # Alternating twin tracks carry the fast and the slow train.
				port=clampf(port*.5+side*8,-12,12);vec=vec.rotated(-side*.038)*(1.07 if side>0 else .86)
			"EG-02": # A dual-bank staircase; neighbouring three-round groups get different lifts.
				var step:=float(floori(i/3.0)%3-1)
				port+=step*4;vec=vec.rotated(-step*.085*flank)
			"EG-03": # Short/long shuttle: bundled three-tines with one echo along the middle tine.
				if i%3==2:vec=Vector2(last.x,last.y)*1.16;port=last.z
				elif i%3==0:vec*=0.84
			"EG-04": # Petals alternately fold inward and outward.
				vec=vec.rotated(side*(.084 if salvo%2==0 else -.084))
			"EG-05": # Travelling missing tooth: stack its would-be ray behind its neighbour.
				if i==posmod(salvo+2,raw.size()) or i==posmod(salvo+3,raw.size()):
					var next:=raw[(salvo+4)%raw.size()]
					vec=Vector2(next.x,next.y)*(.79 if i%2==0 else .89);port=next.z
			"ES-01": # Radar dish sweeps the whole stencil over three bearings.
				vec=vec.rotated(-float(posmod(salvo,3)-1)*.17*flank)
			"ES-02": # Grille: bundle a pair onto the trailing tine, leaving visible empty teeth.
				if i%4==2:vec=Vector2(last.x,last.y)*.82;port=last.z
			"EN-01": # Two broadsides, separated by a slow and a fast tide.
				port=clampf(port*.45+side*9,-13,13);vec*=.82 if side<0 else 1.07
		out[i]=Vector3(vec.x,vec.y,clampf(port,-13.0,13.0))

static func volley(id:String,model:String,salvo:int,facing:float,phase:int)->Array[Vector3]:
	var out:Array[Vector3]=[]
	var a:=1.0 if salvo%2==0 else -1.0
	var sign_x:=1.0 if facing>=0 else -1.0
	var n:=posmod(salvo+phase,6)
	var chapter:=ceili(float(id.right(2).to_int())/5.0)
	var v:=68.0+9*(chapter-2)+1.5*phase
	match id:
		"M06": # Parallel railway ties; the succeeding pair takes the other turnout.
			for rail in [-1,1]:
				for offset in [-8.0,5.0,18.0]:add(out,a*.23+rail*.11,v+offset,rail*9)
		"M07": # Arch halves, one near, one far; mirror the open half next beat.
			for i in 5:add(out,sign_x*a*(.18+i*.14),v+i*2,a*7)
			for i in 2:add(out,-sign_x*a*(.42+i*.24),v-9)
		"M08": # Crystal rosette missing a contiguous pair of facets.
			for i in range(2,10):add(out,TAU*(i+n*.62)/10.0-.46,v+(8 if i%2==0 else -5))
		"M09": # Outer jaws cross inside the muzzle pair; release to the other side on the next beat.
			for jaw in [-1,1]:
				for i in 3:add(out,-jaw*(.16+i*.16)+a*.10,v+5*i,jaw*12)
			if n%3==2:add(out,a*.78,v-11)
		"M10": # Alternating wing sweeps, concentrated on one flank.
			for i in 6:add(out,a*(.09+i*.145),v+2*i,a*10)
			add(out,-a*.59,v-6,-a*10)
		"M11": # Searchlight: clustered spokes, with a slow trailing bead.
			var sweep:float=[-.62,-.19,.24,.67,.24,-.19][n]
			for side in [-1,1]:
				for i in 3:add(out,sweep+side*(.19+i*.11),v+i*4,side*6)
				add(out,sweep+side*.43,v-16,side*6)
		"M12": # Interleaving diamonds from two broadside guns, reversing skew.
			for side in [-1,1]:
				for i in 4:add(out,-side*(.14+.145*i)+a*.18,v+(8 if i%2==0 else -6),side*13)
		"M13": # Fast second wave overtakes the slow first wave; shared central seam.
			var rise:=19.0 if a<0 else -14.0
			for wing in [-1,1]:
				for i in 4:add(out,wing*(.16+i*.164)+(0.05*wing if a<0 else 0.0),v+rise,wing*5)
		"M14": # Fan-shaped comb folds back; a missing tooth moves off-centre.
			var rake:float=[-.56,-.27,.02,.32,.02,-.27][n]*sign_x
			for i in range(-4,5):
				if i==int(a):continue
				add(out,rake+i*.145,v+i*.9,clampf(i*2,-9,9))
		"M15": # Three shipping corridors. An entire corridor is silent on each beat.
			for lane in 3:
				if lane==(salvo+phase)%3:continue
				for i in 4:add(out,(lane-1)*.64+(i-1.5)*.105,v+4*i,(lane-1)*9)
		"M16": # Snow branches split into triplets; fire between clusters, not in the slit.
			for cluster in range(-1,2):
				for leaf in range(-1,2):add(out,cluster*(.57+.06*a)+leaf*.105+sign_x*.045,v+leaf*6,cluster*7)
		"M17": # A staircase grille; the window remains for two beats before moving.
			var hole:int=[-2,0,2,0][posmod(floori(salvo/2.0)+phase,4)]
			for i in range(-6,7):
				if abs(i-hole)<=1:continue
				add(out,i*.135,v+(8 if salvo%2 else -3),i*1.7)
		"M18": # Opposed four- and five-tooth wheels: slow outer teeth, fast inner teeth.
			for i in 5:add(out,TAU*i/5.0+salvo*.22,v-7,-7)
			for i in 4:add(out,TAU*i/4.0-salvo*.27+0.34,v+17,7)
		"M19": # Left lock, right lock, then opposed banks. The paired beat leaves a seam.
			var gate:=posmod(salvo+phase,3)
			for wing in [-1,1]:
				if gate!=2 and wing!=(-1 if gate==0 else 1):continue
				var count:=5 if gate==2 else 9
				for i in count:
					var ang:float=wing*(.23+.142*i) if gate==2 else wing*(i-2)*.123
					add(out,ang,v+(i%3)*7,wing*12)
		"M20": # Broken clock dial, alternating with a counter-stepping group of hands.
			if salvo%2==0:
				for i in range(2,13):add(out,TAU*i/13.0+salvo*.19-.54,v+(6 if i%2==0 else -4))
			else:
				for hand in range(-1,2):
					for tooth in 3:add(out,hand*.48+sign_x*(.26-.13*float(n))+tooth*.10,v+tooth*9,hand*9)
	voice(out,model,salvo,sign_x)
	# Every fourth beat has one native accent, sampled from THIS ship's original
	# fire pattern (e.g. one chain, one tine or one wing). It is not an extra emitter.
	if salvo%4==3:
		var tail:=Native.vectors(model,salvo,facing)
		if not tail.is_empty():
			var vel:Vector2=tail[posmod(salvo+phase,tail.size())]
			out.append(Vector3(vel.x,vel.y,0))
	return out
