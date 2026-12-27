extends SceneTree
## Pokes the live UI with real ScreenTouch/ScreenDrag events in viewport coordinates.
## Only simulation ticks are advanced directly; no screen callback/signal is invoked.
var shell
var passed:=0
var failed:=0
var profile:=""
func _initialize()->void:call_deferred("run")
func check(ok:bool,desc:String)->bool:
	if ok:passed+=1;print("PASS | ",desc)
	else:failed+=1;print("FAIL | ",desc)
	return ok
func touch(p:Vector2,idx:int,down:bool)->void:
	var e:=InputEventScreenTouch.new();e.position=p;e.index=idx;e.pressed=down;e.device=0
	root.push_input(e,true)
func drag(p:Vector2,delta:Vector2,idx:int)->void:
	var e:=InputEventScreenDrag.new();e.index=idx;e.device=0;e.position=p;e.relative=delta;e.screen_relative=delta
	root.push_input(e,true)
func compat_mouse(p:Vector2,down:bool)->void:
	var e:=InputEventMouseButton.new();e.device=InputEvent.DEVICE_ID_EMULATION;e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
	root.push_input(e,true)
func tap_button(id:String)->void:
	var b:Button=shell.page.get_node_or_null(id)
	if not check(b!=null,"button exists: "+id):return
	var p:Vector2=b.get_global_transform_with_canvas()*(b.size/2.0)
	touch(p,0,true);touch(p,0,false)
	await process_frame
func end()->void:
	print("TOUCH SUMMARY | pass=",passed," fail=",failed)
	if is_instance_valid(shell):
		shell.sound_bus.active=false
		shell.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.22).timeout
	quit(0 if failed==0 else 1)
func run()->void:
	profile=OS.get_temp_dir().path_join("hive-touch-"+str(Time.get_ticks_usec())+"-"+str(randi())+"/save")
	print("TRANSIENT PROFILE | ",profile)
	shell=load("res://main.tscn").instantiate();shell.profile_path=profile;root.add_child(shell)
	await process_frame;await process_frame
	check(bool(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch")),"touch-to-mouse compatibility enabled")
	check(shell.screen=="map","fresh profile opens map")
	await tap_button("Stage_M01")
	if not check(shell.screen=="hangar","native tap selects stage"):end();return
	await tap_button("Slot_0");await tap_button("Unit_MR-01")
	check(shell.squad[0]=="MR-01","raw touch chooses MR-01 for lead")
	await tap_button("Launch")
	if not check(shell.screen=="battle","raw touch launches selected formation"):end();return
	var b=shell.battle
	b.set_process(false)
	check(b.squad[0]=="MR-01","selected lead passed to flight")
	var transform:Transform2D=b.get_global_transform_with_canvas()
	var from:=Vector2(111,405);var delta:=Vector2(41,-20);var pix:Vector2=transform*from
	var expected_delta:Vector2=(transform*(from+delta))-pix
	var orig:Vector2=b.target
	# Stress case: a platform's compatibility mouse press arrives before native touch.
	compat_mouse(pix,true);touch(pix,0,true)
	check(b.drag_id==0,"native primary pointer owns movement, not compatibility mouse")
	drag(pix+expected_delta,expected_delta,0)
	check(b.target.distance_to(orig+delta*1.16)<1.5,"single drag = one relative displacement, no finger warp")
	var moved:Vector2=b.target;b.advance(0.20)
	check(b.pilot.distance_to(orig)>10.0,"aircraft follows dragged target")
	var pulse_pixel:Vector2=transform*b.PULSE_RECT.get_center()
	touch(pulse_pixel,1,true);touch(pulse_pixel,1,false)
	check(b.pulse_left>0 and b.drag_id==0,"second finger fires pulse while movement finger retains ownership")
	compat_mouse(pix+expected_delta,false)
	check(b.drag_id==0,"emulated primary release cannot end native drag")
	var extra:=Vector2(17,9);var plus_dev:Vector2=(transform*(from+delta+extra))-(transform*(from+delta))
	drag(pix+expected_delta+plus_dev,plus_dev,0)
	check(b.target.distance_to(moved+extra*1.16)<1.5,"primary drag still works after pulsing")
	touch(pix+expected_delta+plus_dev,0,false)
	var stopped:Vector2=b.target
	var released_position:Vector2=b.pilot
	b.advance(0.10)
	check(b.pilot.is_equal_approx(released_position),"aircraft stops immediately on lift, without coasting to old target")
	drag(pix+expected_delta+plus_dev+plus_dev,plus_dev,0)
	check(b.drag_id==-100 and b.target.is_equal_approx(stopped),"release ends drag; orphan drag is ignored")
	var pause_pixel:Vector2=transform*b.PAUSE_RECT.get_center()
	touch(pause_pixel,0,true);touch(pause_pixel,0,false)
	var old_t:float=b.t;b.advance(0.2)
	check(b.held and is_equal_approx(old_t,b.t),"touch pause freezes mission clock")
	var resume_pixel:Vector2=transform*b.RESUME_RECT.get_center()
	touch(resume_pixel,0,true);touch(resume_pixel,0,false);b.advance(0.1)
	check(not b.held and b.t>old_t,"touch resume restarts clock")
	touch(pause_pixel,0,true);touch(pause_pixel,0,false)
	var exit_pixel:Vector2=transform*b.EXIT_RECT.get_center()
	touch(exit_pixel,0,true);touch(exit_pixel,0,false)
	await process_frame
	check(shell.screen=="result" and not shell.last.win and shell.last.reason=="已主动返航","return via pause goes to proper failure settlement")
	check(shell.receipt.get("parts",-1)==0 and shell.svc.state.parts==0 and not shell.svc.is_unlocked("M02"),"abandon grants no parts and unlocks no next stage")
	end()

