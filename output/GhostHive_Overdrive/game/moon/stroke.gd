extends RefCounted
# A straight lead-in, one circular brush stroke and a tangent release.
# Arc length is the integral of a linear speed ramp. Sampling by elapsed
# time keeps the silhouette identical at different frame rates and in replay.
var start:Vector2
var initial:Vector2
var delay:float
var span:float
var turn:float
var ramp:float
var exit_point:Vector2
var final:Vector2

func _init(p:Vector2,v:Vector2,bend:float,duration:float,wait:float,ratio:float)->void:
	start=p
	initial=v
	delay=wait
	span=maxf(.001,duration)
	turn=-bend # emitter angles are measured from DOWN towards RIGHT
	ramp=(ratio-1.)*.5
	exit_point=arc(1.)
	final=initial.rotated(turn)*ratio

func arc(u:float)->Vector2:
	var scaled:=u*(1.+ramp*u)
	var half:=.5*turn*scaled/(1.+ramp)
	var distance_time:=span*scaled
	if absf(half)>.00001:distance_time*=sin(half)/half
	return start+initial*delay+initial.rotated(half)*distance_time

func at(age:float)->Vector2:
	var local:=age-delay
	if local<=0.:return start+initial*age
	if local>=span:return exit_point+final*(local-span)
	return arc(local/span)
