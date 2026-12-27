extends RefCounted
## Screen-space scores for the three later bosses. Neither origins nor openings use the
## player's position. Positive angles point right of the downward screen axis.
const NAMES:={"M10":["翼尖开扇","蜂巢双拍","折翼门"],"M15":["舷侧接浪","三舷错峰","回航织潮"],"M20":["摆锤钟齿","分针叠影","刻度闸雨","逆时回拨"]}
const HINTS:={"M10":["沿翼找缝","等回拍","过门再切"],"M15":["先快后慢","等侧舷","顺回潮"],"M20":["随钟摆","留意慢针","跟空列","换向折返"]}
const BRIEFS:={"M10":"看翼尖找扇口；第二拍过去再换边。","M15":"先过快弹，再等慢浪，最后切向另一舷。","M20":"跟刻度空列；预告后折返，避开原路慢针。"}
const ROW:=395.0
const DEADBAND:={"M10":36.0,"M15":27.0,"M20":20.0}
const FORM_TIME:={"M10":13.0,"M15":11.0,"M20":7.5}
# The value is the wait before the incoming beat; the first beat of every form
# is scheduled independently, by the battle's cross-form warning.
const TEMPO:={"M10":[.99,.73,.99,.80],"M15":[.84,.42,.68,.52],"M20":[.62,.43,.52,.42]}

static func wait_for(id:String,form:int,n:int)->float:
	var beat:Array=TEMPO[id]
	return float(beat[(n+form)%beat.size()])

static func gap_x(id:String,form:int,n:int)->float:
	match id:
		"M10":return 180.0+54.0*sin(float(n/2)*.57+form*.80)
		"M15":return 180.0+54.0*sin(float(n/2)*.65+form*.66)
		_: # A pendulum with an actual reversal, not a wrapping staircase.
			var k:=(n+form*2)%12
			return 108.0+24.0*mini(k,12-k)

static func ports(id:String,form:int,n:int,ship:Vector2)->PackedVector2Array:
	var side:float=-1.0 if n%2==0 else 1.0
	var p:=PackedVector2Array()
	match id:
		"M10":
			match form:
				0:p.append(ship+Vector2(54*side,4))
				1:p.append(ship+Vector2(0,-8) if n%2==0 else ship+Vector2(46*(-1 if n%4==1 else 1),8))
				_:p.append(ship+Vector2(-48,7));p.append(ship+Vector2(48,7))
		"M15":
			match form:
				0: # Side gun fires first, the bow answers on the alternate beat.
					p.append(ship+Vector2(-57.0 if n%4<2 else 57.0,3) if n%2==0 else ship+Vector2(0,-10))
				1:
					p.append(ship+Vector2(-58 if n%3!=1 else 58,7))
					p.append(ship+Vector2(0,-12) if n%3!=2 else ship+Vector2(58,7))
				_:p.append(ship+Vector2(-55,7));p.append(ship+Vector2(55,7));p.append(ship+Vector2(0,-11))
		"M20":
			match form:
				0:p.append(ship+Vector2(sin(float(n)*.48)*39,4));p.append(ship+Vector2(0,-8))
				1:p.append(ship+Vector2(side*45,5));p.append(ship+Vector2(-side*41,-8))
				2:
					var gap:=gap_x(id,form,n)
					for i in 13:
						var x:=36.0+i*24
						if absf(x-gap)>29:p.append(Vector2(x,148))
					p.append(ship+Vector2(0,0))
				_:p.append(ship+Vector2(-48,-2));p.append(ship+Vector2(48,-2));p.append(ship+Vector2(0,-12))
	return p

# Preserve a genuine empty strip in the current volley at the reading band.
# It is NOT a permanent invulnerable lane: earlier waves are still live.
static func note(b,p:Vector2,a:float,speed:float,ink:bool,gap:float,half:float)->void:
	if p.distance_squared_to(b.pilot)<55.0*55.0:return
	var dy:=cos(a)
	if dy>0.01:
		var intercept:float=p.x+sin(a)/dy*(ROW-p.y)
		if absf(intercept-gap)<half:return
	b.curtain_round(p,a,speed,ink)

static func towards(p:Vector2,x:float)->float:return atan2(x-p.x,ROW-p.y)

static func comb(b,p:Vector2,gap:float,half:float,cols:int,step:float,offset:float,speed:float,ink:bool)->void:
	for j in cols:
		var x:=180.0+(j-(cols-1)*.5)*step+offset
		note(b,p,towards(p,x),speed,ink,gap,half)

static func petal(b,p:Vector2,gap:float,half:float,teeth:int,a:float,speed:float,ink:bool)->void:
	for j in teeth:note(b,p,a+TAU*j/teeth,speed,ink,gap,half)

static func emit(b,loc:PackedVector2Array)->void:
	var id:String=b.mission_id;var f:int=b.boss_spell;var n:int=b.boss_volley
	var gap:=gap_x(id,f,n);var half:float=DEADBAND[id]
	var s:=1.0 if n%2==0 else -1.0
	match id:
		"M10":
			match f:
				0:comb(b,loc[0],gap,half,13,30,s*7.0,82,false)
				1:
					if n%2==0:petal(b,loc[0],gap,half,19,n*.105,76,false)
					else:comb(b,loc[0],gap,half,13,31,-s*8,94,true)
				_:
					for i in 2:
						for j in 8:note(b,loc[i],towards(loc[i],float(47+j*34)+(22 if i==0 else -22)),78+12*i,i==1,gap,half)
		"M15":
			match f:
				0:
					if n%2==0:comb(b,loc[0],gap,half,16,25,s*11,110,true)
					else:petal(b,loc[0],gap,half,23,n*.16,83,false)
				1:
					for i in 2:comb(b,loc[i],gap,half,9,41,(-19.0 if i==0 else 19.0)+s*8,82+27*i,i==1)
				_:
					for i in 2:
						for j in 6:note(b,loc[i],towards(loc[i],69+float(j*45)+(14 if i==0 else -14)),86+17*i,i==1,gap,half)
					petal(b,loc[2],gap,half,9,n*.23,81,false)
		"M20":
			match f:
				0:
					petal(b,loc[0],gap,half,25,sin(n*.42)*.43,100,false)
					comb(b,loc[1],gap,half,7,50,(-18.0 if n%2 else 18),85,true)
				1:
					comb(b,loc[0],gap,half,14,28,s*12,120,true)
					petal(b,loc[1],gap,half,14,-n*.20,91,false)
				2:
					for i in loc.size()-1:note(b,loc[i],0.0,115,i%2==0,gap,half)
					petal(b,loc[loc.size()-1],gap,half,15,n*.22,90,true)
				_:
					var arc:=float(6-absi(6-(n%12)))*.115
					for i in 2:petal(b,loc[i],gap,half,11,arc if i==0 else -arc,100+13*i,i==1)
					comb(b,loc[2],gap,half,9,40,s*8,90,true)
