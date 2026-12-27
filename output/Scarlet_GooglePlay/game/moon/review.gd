extends RefCounted
# Store only the pilot trail and the single round which struck it.
const WINDOW:=.8
var trail:Array[Vector3]=[]
var track:Array[Vector3]=[]
var ready:=false
var clock:=0.
var duration:=0.
var hit:=Vector2.ZERO
var velocity:=Vector2.ZERO
var curve
var impact_age:=0.
var kind:=0
var zoom:=1.
var origin:=Vector2.ZERO
var section:=""

func watch(t:float,p:Vector2)->void:
	if not trail.is_empty() and t-trail.back().z<.007:return
	trail.append(Vector3(p.x,p.y,t))
	while trail.size()>2 and trail[1].z<t-WINDOW:trail.pop_front()

func capture(t:float,p:Vector2,h:Vector2,b:Dictionary,label:String,offset:float=0.)->void:
	hit=h;velocity=b.vel;kind=b.type;section=label
	curve=b.get("stroke")
	impact_age=b.age-offset if curve else hit.distance_to(b.origin)/maxf(velocity.length(),.001)
	duration=maxf(.001,minf(WINDOW,minf(t-trail[0].z,impact_age)))
	var box:=Rect2(h,Vector2.ZERO).expand(p)
	for i in 25:box=box.expand(round_at(i*duration/24.))
	track.clear()
	for item in trail:
		var when:float=item.z-t+duration
		track.append(Vector3(item.x,item.y,when))
		if track.size()>1 and when<0:track.pop_front()
		box=box.expand(Vector2(item.x,item.y))
	track.append(Vector3(p.x,p.y,duration))
	zoom=minf(3.,minf(272./maxf(1,box.size.x),316./maxf(1,box.size.y)))
	origin=box.get_center()
	clock=0.;ready=true

func project(p:Vector2)->Vector2:
	return Vector2(180,274)+(p-origin)*zoom

func at_time(s:float)->Vector2:
	for i in range(1,track.size()):
		var a:=track[i-1]
		var b:=track[i]
		if s<=b.z:
			var pos:=a.lerp(b,clampf((s-a.z)/maxf(.000001,b.z-a.z),0.,1.))
			return project(Vector2(pos.x,pos.y))
	return project(Vector2(track.back().x,track.back().y))

# Re-evaluate the very same curve instead of projecting a straight line
# backwards from the hit. The end point is the swept collision point.
func round_at(s:float)->Vector2:
	if s>=duration:return hit
	if curve:return curve.at(maxf(0.,impact_age-duration+s))
	return hit-velocity*(duration-s)
