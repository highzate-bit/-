extends RefCounted
# A carrier owns one seal. Killing it only releases the seal; the reward
# belongs to the pilot who actually touches it, never to the shot.
enum Kind { POWER, POINTS, ECHO, LIFE }
const POWER_STEP:=10
const POINTS:=2000
const XP_RATE:=200
const LIMIT_Y:=578.
var items:Array[Dictionary]=[]
var notice:=""
var notice_kind:=0
var notice_left:=0.

func reset()->void:
	items.clear()
	notice=""
	notice_left=0.

func announce(kind:int,s:String)->void:
	notice_kind=kind
	notice=s
	notice_left=1.25

func release(p:Vector2,kind:int)->void:
	var pos:=p.clamp(Vector2(13,77),Vector2(347,535))
	items.append({"kind":kind,"pos":pos,"vel":Vector2(0,-36),"age":0.,
		"salvage":false,"amount":POWER_STEP,"pull":false})

func scatter(b)->void:
	# Re-entry uses the existing invulnerable window. Split the exact loss,
	# including the remainder, so a full recovery always restores the old XP.
	if b.practice or b.hp<=0:return
	var level:int=b.shot_level
	var count:=maxi(1,level-1)
	var previous:int=b.shot_xp
	var keep:=maxi(0,previous-count*POWER_STEP)
	if level>1:keep=mini(keep,b.SHOT_STEPS[level-1]-1)
	b.shot_xp=keep
	b.shot_flash=0.
	# At zero XP the first lost life still leaves a single starter spark.
	var lost:=maxi(1,previous-keep)
	for i in count:
		var side:=0. if count==1 else 2.*i/(count-1)-1.
		var amount:=lost/count+int(i<lost%count)
		items.append({"kind":Kind.POWER,"pos":b.pilot,"age":0.,"salvage":true,
			"vel":Vector2(98.*side,-251.+26.*absf(side)),"amount":amount,"pull":false})
	announce(Kind.POWER,"失机  ·  捡回火力")

func collect(b,item:Dictionary)->void:
	var kind:int=item.kind
	var sound:="pick"
	var msg:=""
	var bonus:=0
	match kind:
		Kind.POWER:
			var room:int=b.SHOT_STEPS.back()-b.shot_xp
			var gain:=mini(room,item.amount)
			bonus=(int(item.amount)-gain)*XP_RATE
			var tier:int=b.shot_level
			if gain>0:
				b.earn_feathers(gain)
				if b.shot_level>tier:sound="" # earn_feathers already played the upgrade cue
				msg=("收回火力" if item.salvage else "火力")+" +%d"%gain
			else:msg="满级折分"
		Kind.POINTS:
			bonus=POINTS
			msg="得分"
		Kind.ECHO:
			if b.bombs<3:
				b.bombs+=1
				sound="graze_ready"
				msg="回声 +1"
			else:
				bonus=5000
				msg="回声已满"
		Kind.LIFE:
			if b.hp<b.LIFE_CAP:
				b.hp+=1
				sound="graze_ready"
				msg="命数 +1"
			else:
				bonus=10000
				msg="命数已满"
	if bonus:
		b.score+=bonus
		msg+="  +%d"%bonus
	announce(kind,msg)
	if not sound.is_empty():b.cue.emit(sound)

func tick(b,d:float)->void:
	notice_left=maxf(0.,notice_left-d)
	for i in range(items.size()-1,-1,-1):
		var item:=items[i]
		item.age+=d
		var p:Vector2=item.pos
		var locked:bool=item.age<(.55 if item.salvage else .13)
		# The catch radius is deliberately larger than the tiny hurtbox.
		var radius:=70. if b.focused else 39.
		if item.salvage:radius+=14.
		if not locked and p.distance_squared_to(b.pilot)<=radius*radius:item.pull=true
		if item.pull:
			p=p.move_toward(b.pilot,675.*d)
			if p.distance_squared_to(b.pilot)<=16.*16.:
				items.remove_at(i)
				collect(b,item)
				continue
		else:
			var velocity:Vector2=item.vel
			if item.salvage:
				if item.age>.53:velocity.x=move_toward(velocity.x,0.,1300.*d)
			else:velocity.x=sin(item.age*3.4+item.kind)*12.
			velocity.y=minf(144.,velocity.y+410.*d)
			p+=velocity*d
			p.x=clampf(p.x,13.,347.)
			item.vel=velocity
		if p.y>LIMIT_Y:items.remove_at(i)
		else:item.pos=p

