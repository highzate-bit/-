extends RefCounted
# One JavaScript round trip per frame. The bridge consumes ad and lifecycle
# events; keep the result until the suspended game can process it.
var host:Object
var top:=0.
var bottom:=0.
var visible:=true
var paused:=false
var side_available:=false
var from_side:=false
var side_error:=""
var ready:=false
var result:=""
var wechat:=false
var has_rank:=false
var rank_status:=""
var sync_pending:=false
var energy:=3
var wait_seconds:=0
var storage_error:=false

func _init(provider:Object)->void:
	host=provider

func poll()->void:
	paused=false
	side_error=""
	if host==null:return
	var message:Variant=host.poll()
	if not message is String:return
	var state:Variant=JSON.parse_string(message)
	if not state is Dictionary:return
	top=clampf(float(state.get("top",0.)),0.,.4)
	bottom=clampf(float(state.get("bottom",0.)),0.,.4)
	visible=bool(state.get("visible",true))
	paused=bool(state.get("paused",false))
	side_available=bool(state.get("sideAvailable",false))
	from_side=bool(state.get("fromSide",false))
	side_error=str(state.get("sideError",""))
	ready=bool(state.get("ready",false))
	wechat=bool(state.get("wechat",false))
	has_rank=state.has("rankStatus")
	rank_status=str(state.get("rankStatus",""))
	sync_pending=bool(state.get("syncPending",false))
	energy=clampi(int(state.get("energy",3)),0,3)
	wait_seconds=maxi(0,int(state.get("nextEnergy",0)))
	storage_error=bool(state.get("storageError",false))
	var event:=str(state.get("reward",""))
	if event in ["earned","closed","failed","full"]:result=event

func spend()->bool:
	if not wechat:return true
	var ok:=bool(host.spend())
	poll()
	return ok

func rank(action:String,rect:Rect2=Rect2())->bool:
	return has_rank and bool(host.rank(action,rect.position.x,rect.position.y,rect.size.x,rect.size.y))

func go_sidebar()->bool:
	return side_available and host!=null and bool(host.goSidebar())

func readyForReward()->bool:
	return visible and host!=null and ready

func presentReward()->void:
	result=""
	ready=false
	if wechat:
		if not bool(host.showReward()):result="failed"
	else:host.showReward()

func takeResult()->String:
	var value:=result
	result=""
	return value
