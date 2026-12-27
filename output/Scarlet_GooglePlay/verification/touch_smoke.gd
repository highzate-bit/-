extends SceneTree

var app
var b
var failures:=0

func _initialize():
	call_deferred("run")

func check(expected:bool, msg:String):
	print("PASS " if expected else "FAIL ",msg)
	if not expected:failures+=1

func touch(rect:Rect2, id:=0):
	var e:=InputEventScreenTouch.new()
	e.position=rect.get_center()
	e.index=id
	e.pressed=true
	b._input(e)
	e.pressed=false
	if b.is_inside_tree():b._input(e)

func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	b=app.battle
	check(app.screen=="overdrive" and b.view==b.View.COVER,"title")
	touch(b.POLICY)
	await process_frame
	check(app.screen=="policy" and app.page.has_node("Done"),"privacy navigation")
	app._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	b=app.battle
	check(app.screen=="overdrive","privacy back")
	touch(b.SETTINGS)
	await process_frame
	check(app.screen=="settings","settings page")
	app._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	b=app.battle
	touch(b.STAR_CARD)
	check(b.ship==b.Ship.STAR,"ship")
	touch(b.SWALLOW_CARD)
	check(b.ship==b.Ship.SWALLOW,"ship return")
	touch(b.JOURNAL)
	check(b.view==b.View.LOG,"journal")
	touch(b.LOG_TRY)
	check(b.view==b.View.ATLAS,"atlas")
	touch(b.PRACTICE_SWITCH)
	check(b.select_tail,"practice form")
	var before=int(b.practice_level)
	touch(b.POWER_SWITCH)
	check(b.practice_level!=before,"practice power")
	touch(b.SPAR)
	check(b.running and b.journey_mode==b.Mode.MID and b.training_tail,"mid guardian practice")
	app._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(b.held,"system back pause")
	app._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(b.view==b.View.COVER,"system back to cover")
	touch(b.ATLAS)
	touch(b.DUEL)
	check(b.running and b.journey_mode==b.Mode.DUEL,"guardian practice")
	touch(b.STOP)
	check(b.held,"pause button")
	touch(b.TITLE)
	touch(b.ATLAS)
	touch(b.RUSH_BTN)
	check(b.running and b.journey_mode==b.Mode.RUSH,"rush")
	touch(b.STOP)
	touch(b.TITLE)
	touch(b.PRIMARY)
	check(b.running and b.tracked and b.journey_mode==b.Mode.JOURNEY and b.folio.saved and not b.marker.is_empty(),"journey + save")
	var down:=InputEventScreenTouch.new()
	down.position=Vector2(120,360)
	down.index=0
	down.pressed=true
	b._input(down)
	var drag:=InputEventScreenDrag.new()
	drag.index=0
	drag.position=Vector2(155,360)
	drag.relative=Vector2(35,0)
	b._input(drag)
	check(b.drag_id==0 and b.target.x>b.pilot.x,"drag")
	touch(b.FOCUS_BTN,1)
	check(b.touch_focus and b.drag_id==0,"multitouch focus")
	touch(b.BOMB,1)
	check(b.bombs==1 and b.drag_id==0,"multitouch echo")
	down.pressed=false
	b._input(down)
	check(b.drag_id==-100,"release")
	b._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(b.held,"pause on background")
	touch(b.CONTINUE)
	check(not b.held,"resume")
	b.set_process(false)
	for frame in 60*150:
		if not b.running:break
		b.advance(1.0/60.)
	check(b.view==b.View.RESULT and not b.win,"loss")
	b.result_age=1.
	touch(b.PRIMARY)
	check(b.running and b.tracked and b.hp>0,"retry without ad")
	b.android_back()
	b.android_back()
	b.android_back()
	await process_frame
	check(app.screen=="quit","quit confirmation")
	app._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	b=app.battle
	check(app.screen=="overdrive" and not b.marker.is_empty(),"save reload")
	touch(b.PRIMARY)
	check(b.running and b.tracked,"checkpoint resume")
	app.queue_free()
	await create_timer(0.8).timeout
	print("SCARLET_MOBILE failures=", failures)
	quit(mini(failures,1))
