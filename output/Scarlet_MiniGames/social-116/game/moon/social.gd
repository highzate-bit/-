extends Control

# A single blocking sheet for both the arcade and the classic campaign.
# No friend data is returned to Godot: only the position of the open-data canvas.
const Ink=preload("res://moon/moon_ink.gd")
const Service=preload("res://moon/mini_service.gd")
const ATLAS:=Rect2(44,282,87,39)
const LOG:=Rect2(136,282,88,39)
const RANK:=Rect2(229,282,87,39)
const STAMINA:=Rect2(42,322,136,40)
const LIST:=Rect2(28,145,304,338)
const PREVIOUS:=Rect2(28,497,94,43)
const REFRESH:=Rect2(133,497,94,43)
const NEXT:=Rect2(238,497,94,43)
const BACK:=Rect2(82,549,196,42)
const WATCH:=Rect2(54,352,252,51)
const CANCEL:=Rect2(78,417,204,43)
enum Sheet { ENERGY, FRIENDS, NATIVE }
var ink:=Ink.new()
var service:Service
var mode:=Sheet.ENERGY
var classic:=false
var pending:=false
var was_muted:=false
var hint:=""
var mouse:=Vector2(-1,-1)
var last_rect:=Rect2()
var connected:=false
var high:=0

func _init(provider:Service,is_classic:bool=false)->void:
	service=provider
	classic=is_classic
	size=Vector2(360,640)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func energy()->void:
	mode=Sheet.ENERGY
	hint=""
	show()
	queue_redraw()

func rank(value:int)->void:
	high=value
	mode=Sheet.FRIENDS if service.wechat else Sheet.NATIVE
	show()
	send("open")
	queue_redraw()

func send(action:String)->void:
	# Use the same portrait fit, letterbox and safe-area transform as the game.
	var pixels:=Vector2(get_window().size).max(Vector2.ONE)
	var scale_to_fit:=minf(pixels.x/360.,pixels.y/640.)
	var bar:=(pixels-Vector2(360,640)*scale_to_fit)*.5
	var box:=get_global_transform_with_canvas()*LIST
	var region:=Rect2((bar+box.position*scale_to_fit)/pixels,box.size*scale_to_fit/pixels)
	if action=="layout" and region==last_rect:return
	last_rect=region
	connected=service.rank(action,region)

func dismiss()->void:
	if not visible or pending:return
	if mode==Sheet.FRIENDS:service.rank("close")
	hide()
	if classic:queue_free()

func _exit_tree()->void:
	if visible and mode==Sheet.FRIENDS:service.rank("close")
	if pending:AudioServer.set_bus_mute(0,was_muted)

func _process(_dt:float)->void:
	if not visible:return
	if classic:service.poll()
	if not service.visible:return
	if pending:
		var outcome:=service.takeResult()
		if not outcome.is_empty():
			AudioServer.set_bus_mute(0,was_muted)
			pending=false
			match outcome:
				"earned":hint="体力已恢复 1 次"
				"full":hint="体力已满"
				"closed":hint="未看完，体力未变"
				_:hint="未能恢复，请稍后重试"
	elif mode==Sheet.FRIENDS:
		if service.rank_status=="error":connected=false
		if connected:send("layout")
	elif mode==Sheet.NATIVE and service.rank_status=="ok" and connected:
		dismiss()
	queue_redraw()

func can_watch()->bool:
	return not pending and service.readyForReward() and not service.storage_error and service.energy<3

func _input(raw:InputEvent)->void:
	if not visible:return
	get_viewport().set_input_as_handled()
	if pending or not service.visible:return
	var p:=Vector2(-1,-1)
	var key:=0
	if raw is InputEventKey and raw.pressed and not raw.echo:key=raw.keycode
	elif raw is InputEventMouse:
		if raw.device==InputEvent.DEVICE_ID_EMULATION:return
		mouse=make_input_local(raw).position
		if raw is InputEventMouseButton and raw.pressed and raw.button_index==MOUSE_BUTTON_LEFT:p=mouse
	elif raw is InputEventScreenTouch and raw.pressed:p=make_input_local(raw).position
	if key==KEY_ESCAPE or (BACK if mode==Sheet.FRIENDS else CANCEL).has_point(p):
		dismiss()
	elif mode==Sheet.FRIENDS:
		if REFRESH.has_point(p) or key==KEY_R:send("refresh")
		elif connected and (PREVIOUS.has_point(p) or key==KEY_LEFT):send("prev")
		elif connected and (NEXT.has_point(p) or key==KEY_RIGHT):send("next")
	elif mode==Sheet.ENERGY and WATCH.has_point(p) and can_watch():
		hint=""
		was_muted=AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0,true)
		pending=true
		service.presentReward()
	queue_redraw()

func _draw()->void:
	ink.c=self
	ink.face=ink.bold
	draw_rect(Rect2(0,0,360,640),Color(Ink.INK,.78))
	var panel:=Rect2(15,38,330,569) if mode==Sheet.FRIENDS else Rect2(25,149,310,334)
	Ink.Leaf.slip(self,panel,Ink.INK,.72)
	draw_rect(panel.grow(-4.),Color(Ink.GOLD,.42),false,.8,true)
	ink.corners(panel.grow(-4.),Ink.GOLD)
	if mode==Sheet.FRIENDS:
		ink.center(81,"好 友 榜",25,Ink.PAPER,ink.serif)
		ink.center(106,"旅程最高分   ·   两台自机与两档难度合榜",12,Ink.ASH)
		ink.center(129,"本机  %08d    /    "%high+("等待同步" if service.sync_pending else "不含练习与助力"),12,Ink.GOLD)
		if not connected:
			ink.center(311,"暂时无法打开好友榜",17,Ink.PAPER,ink.serif)
			ink.center(337,"请检查网络后刷新",12,Ink.ASH)
		ink.button(self,PREVIOUS,"上一页")
		ink.button(self,REFRESH,"刷新")
		ink.button(self,NEXT,"下一页")
		ink.button(self,BACK,"返回",true)
		return
	Ink.Leaf.bamboo(self,Vector2(35,468),.75,Color(Ink.ICE,.25))
	if mode==Sheet.NATIVE:
		ink.center(208,"好 友 榜",24,Ink.PAPER,ink.serif)
		ink.center(257,"旅程最高分   %08d"%high,16,Ink.GOLD)
		ink.center(284,"两台自机与两档难度合榜，不含练习与助力",12,Ink.ASH)
		var msg:="暂时无法打开，请稍后重试"
		match service.rank_status:
			"busy","idle","ok":msg="正在打开好友榜…" if connected else msg
			"login":msg="请先登录抖音再查看"
			"unavailable":msg="当前版本暂不支持好友榜"
		ink.center(363,msg,14,Ink.ICE)
		ink.button(self,CANCEL,"返回")
		return
	ink.center(198,"体力补给" if service.energy>0 else "体力不足",24,Ink.PAPER,ink.serif)
	var n:=service.energy
	for i in 3:
		var p:=Vector2(136+i*44,234)
		draw_circle(p,13.,Color(Ink.ICE,.32),false,1.,true)
		ink.diamond(p,6.,10.,Ink.ICE if i<n else Ink.RULE)
	var status:="体力已满   3 / 3" if n==3 else "剩余  %d / 3     ·     %02d:%02d 后恢复 1 次"%[n,service.wait_seconds/60,service.wait_seconds%60]
	if service.storage_error:status="存储异常，请检查可用空间后重试"
	ink.center(277,status,14,Ink.GOLD)
	ink.center(304,"每小时 3 次，开局或重试消耗 1 次",13,Ink.PAPER)
	ink.center(325,"暂停后继续、自动进入下一关不扣体力",12,Ink.ASH)
	if can_watch():ink.button(self,WATCH,"看完广告  ·  恢复 1 次",true)
	else:
		draw_rect(WATCH,Ink.DARK)
		ink.center(383,"正在播放广告…" if pending else ("体力已满" if n==3 else "广告暂不可用"),15,Ink.ASH)
	ink.button(self,CANCEL,"返回")
	if hint!="":ink.center(345,hint,12,Ink.ICE)

