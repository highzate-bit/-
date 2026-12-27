extends RefCounted

## QA-only deterministic pilot. Reads visible object positions, and uses only the same
## steer_to()/pulse() commands as a player. No timer, counter or win-flag writes.
static func drive(b, _dt:float)->void:
	if not b.running or b.held:return
	var destination:=Vector2(180,391)
	var best_priority:=-99999.0
	var closest_danger:=10000.0
	for o in b.objects:
		var k:String=o.kind
		var pos:Vector2=o.pos
		if k=="hazard":
			closest_danger=minf(closest_danger,b.pilot.distance_to(pos))
			continue
		if k=="seal":continue
		var v:=1000.0+pos.y
		var next:=Vector2(pos.x,388.0)
		match k:
			"gate","beacon","light","handoff":
				if pos.y>b.pilot.y+85:v-=900
				next=Vector2(pos.x,clampf(pos.y,246.0,446.0))
				if k in ["light","handoff"] and b.carried:continue
			"clear","escort_gate","boss_seal","chain":
				next=Vector2(pos.x,clampf(pos.y+116.0,280.0,490.0))
				if pos.y>b.pilot.y+25:v-=900
				if b.pilot.distance_to(pos)<92 and k!="boss_seal":b.pulse()
			_:continue
		if v>best_priority:
			best_priority=v;destination=next
	if b.carried:destination=b.escort_pos()
	if closest_danger<43:b.pulse()
	b.steer_to(avoid_curtain(b,destination))

# Test pilot only. Short, constant-velocity forecasts approximate looking at the
# coloured rounds on screen. Only normal steering and the actual pulse are used.
static func avoid_curtain(b,destination:Vector2)->Vector2:
	if b.invuln>0.38:return destination
	var here:Vector2=b.pilot
	var nearby:Array=[]
	for o in b.enemy_bullets:
		if here.distance_squared_to(o.pos)<180.0*180.0:nearby.append(o)
	if nearby.is_empty():return destination
	var direct:float=clearance(b,nearby,destination)
	if direct>=12.0:return destination
	if direct<10.0 and b.pulse_left<0.01:
		b.pulse()
		return destination
	var safest:Vector2=here
	var best:float=-1e9
	var options:Array[Vector2]=[here,destination]
	for radius in [17.0,39.0,78.0]:
		for n in 16:
			options.append(b.clamp_player(here+Vector2.from_angle(n*TAU/16)*radius))
	for endpoint in options:
		var gap:=clearance(b,nearby,endpoint)
		var rating:float=minf(17.0,gap)*1.25 - maxf(0.0,11.0-gap)*36.0 - endpoint.distance_to(destination)*0.20
		if rating>best:best=rating;safest=endpoint
	return safest

static func clearance(b,rounds:Array,endpoint:Vector2)->float:
	var here:Vector2=b.pilot
	var travel:Vector2=endpoint-here
	var top_speed:float=420 if b.lead.begins_with("MR-") else (450 if b.lead.begins_with("USV-") else 500)
	var velocity:Vector2=travel.normalized()*top_speed
	var stop:=minf(0.38,travel.length()/top_speed)
	var after:=here+velocity*stop
	var closest:=1e6
	for o in rounds:
		var pos:Vector2=o.pos
		var vel:Vector2=o.vel
		var a:=pos-here
		var v:=vel-velocity
		var s:=clampf(-a.dot(v)/maxf(0.001,v.length_squared()),0.0,stop)
		closest=minf(closest,(a+v*s).length_squared())
		if stop<0.38:
			a=pos+vel*stop-after
			s=clampf(-a.dot(vel)/maxf(0.001,vel.length_squared()),0.0,0.38-stop)
			closest=minf(closest,(a+vel*s).length_squared())
	return sqrt(closest)

