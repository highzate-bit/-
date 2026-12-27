extends RefCounted

## Pure presentation. All effect ages follow battle simulation time. An event is
## one record, not a Node, emitter, material or independent processing callback.
const FULL_LIMIT := 18
const LOW_LIMIT := 6
const TTL := {&"chip":0.16,&"break":0.36,&"shield":0.40,&"pick":0.29,&"relay":0.46}
const PRIORITY := {&"chip":0,&"pick":1,&"break":2,&"relay":3,&"shield":4}
const PEARL := Color("#ece9cc")
const ICE := Color("#97f4e3")
const BLUE := Color("#64bada")
const COPPER := Color("#eea674")
var events:Array[Dictionary]=[]
var reduced:=false
var serial:=0

func limit()->int:return LOW_LIMIT if reduced else FULL_LIMIT

func discard_one(incoming:int)->bool:
	var at:=0
	for i in range(1,events.size()):
		if PRIORITY[events[i].kind]<PRIORITY[events[at].kind]:at=i
	if int(PRIORITY[events[at].kind])>incoming:return false
	events.remove_at(at)
	return true

func quality(low:bool)->void:
	reduced=low
	while events.size()>limit():discard_one(4)

func reset()->void:
	events.clear()
	serial=0

func add(kind:StringName,p:Vector2,tint:Color,angle:float=0.0)->void:
	if not TTL.has(kind):return
	if events.size()>=limit() and not discard_one(int(PRIORITY[kind])):return
	serial+=1
	events.append({"kind":kind,"p":p,"tint":tint,"ttl":float(TTL[kind]),"age":0.0,
		"angle":angle,"spin":float((serial*7)%13)/13.0})

func advance(d:float)->void:
	for i in range(events.size()-1,-1,-1):
		var e:=events[i]
		e.age=float(e.age)+d
		if float(e.age)>=float(e.ttl):events.remove_at(i)

func draw_events(c:Control,pilot:Vector2)->void:
	for e in events:
		var u:float=clampf(float(e.age)/float(e.ttl),0.0,1.0)
		var fade:=1.0-u
		var ease:=1.0-fade*fade
		var a:float=e.angle
		var ph:float=e.spin
		var p:Vector2=e.p
		var tint:Color=e.tint
		match e.kind:
			&"chip": # Directional brittle slashes at the actual contact.
				var k:=2 if reduced else 4
				for i in k:
					var v:=Vector2.from_angle(a-1.10+2.2*(i+0.35)/float(k))
					var tip:=p+v*(6.0+ease*(15.0 if i%2 else 11.0))
					c.draw_line(tip-v*(2+5*fade),tip,Color(PEARL if i%2 else COPPER,fade),2.0)
			&"break": # Receding broken rim and tapered fragments, never a bright disk.
				var k:=3 if reduced else 6
				for i in k:
					var th:=TAU*i/float(k)+ph
					var d:=Vector2.from_angle(th)
					var tip:=p+d*(7.0+ease*(17.0+(i%3)*3.0))
					c.draw_line(tip-d*(2+7*fade),tip,Color(COPPER if i%2 else PEARL,fade*.9),2.0)
					if not reduced:
						c.draw_arc(p,7.0+ease*13.0,th+.12,th+.54,5,Color(tint,fade*.70),1.6,true)
			&"shield": # Three detached shield facets follow the ship; open centre.
				var k:=2 if reduced else 3
				for i in k:
					var th:float=TAU*i/float(k)+ph
					var radius:=14.0+ease*12.0
					c.draw_arc(pilot,radius,th-.52,th+.52,9,Color(PEARL if i==0 else BLUE,.88*fade),2.5,true)
					if not reduced:
						var n:=Vector2.from_angle(th)
						c.draw_line(pilot+n*(radius+2),pilot+n*(radius+4+3*ease),Color(tint,fade),2.0)
			&"pick": # Inward-facing ticks converge instead of scattering like hits.
				var k:=2 if reduced else 4
				for i in k:
					var d:=Vector2.from_angle(PI*.25+i*TAU/k)
					var pos:=p+d*(4+fade*13)
					c.draw_line(pos,pos+d*(2+3*fade),Color(tint,fade*.95),2.2)
			&"relay": # Expanding harbour ripples; different from an enemy explosion.
				for i in 3:
					var th:=TAU*i/3.0-PI/2
					c.draw_arc(p,10+ease*19,th-.63,th+.64,9,Color(ICE,fade*.92),2,true)
					if not reduced:c.draw_arc(p,7+ease*13,th-.50,th+.50,7,Color(BLUE,fade*.72),1.5,true)

func draw_echo(c:Control,p:Vector2,time_left:float,range_px:float)->void:
	if time_left<=0.0:return
	var fade:=clampf(time_left/0.37,0.0,1.0)
	var r:=maxf(1.0,range_px*(1.0-fade))
	c.draw_arc(p,r,0,TAU,48,Color(ICE,.88*fade),2.2,true)
	if reduced:return
	for i in 8:
		var th:float=TAU*i/8.0
		c.draw_arc(p,maxf(1,r-4),th+.08,th+.60,8,Color(BLUE,fade*.73),2,true)
		var d:=Vector2.from_angle(th)
		c.draw_line(p+d*r,p+d*maxf(1,r-6.0),Color(PEARL,fade*.8),1.6)
	if r>12:c.draw_arc(p,r*.70,0,TAU,38,Color(ICE,fade*.29),1.4,true)
