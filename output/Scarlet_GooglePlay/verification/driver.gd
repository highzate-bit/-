extends RefCounted

# Test-only controller: choose one legal Shift + direction every 5 frames.
# Uses only on-screen positions and velocities, not the next volley or RNG.
static func plan(b)->Vector2:
	var p:Vector2=b.pilot
	var desired:=Vector2(b.boss_pos().x,492)
	var best:=Vector2.ZERO
	var cost:=INF
	var nearby:Array=[]
	for q in b.enemy_bullets:
		if p.distance_squared_to(q.pos)<150.*150.:nearby.append(q)
	for i in range(-1,8):
		var dir:=Vector2.ZERO if i<0 else Vector2.from_angle(PI*.25*i)
		var future:Vector2=b.clamp_player(p+dir*32.)
		var v:Vector2=(future-p)/.33
		var value:=future.distance_to(desired)*.19
		for q in nearby:
			var a:Vector2=q.pos-p
			var dv:Vector2=q.vel-v
			var eta:=clampf(-a.dot(dv)/maxf(.001,dv.length_squared()),0.,.33)
			var dist:float=(a+dv*eta).length()
			if dist<16.:value+=pow(16.-dist,2.)*(.5-eta)*1.75
			if dist<6.:value+=450.*(.5-eta)
		if value<cost:
			best=dir;cost=value
	if cost>79. and b.invuln<=0 and b.bombs>0:b.pulse()
	return best

