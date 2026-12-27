extends SceneTree

const Driver=preload("res://combat_pilot.gd")
var shell
var failures:=0
var passes:=0
var profile:String
var capture_dir:=""
var fatal:=false

func _initialize()->void: call_deferred("run")
func check(v:bool, msg:String)->void:
	if v:passes+=1;print("PASS | ",msg)
	else:failures+=1;print("FAIL | ",msg)

func snap(id:String)->void:
	if capture_dir.is_empty():return
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img!=null and img.save_png(capture_dir.path_join(id+".png"))==OK,"render "+id)

func press_path(id:String)->void:
	var b:Button=shell.page.get_node_or_null(NodePath(id))
	if b==null:
		check(false,"missing UI button "+id+" on "+shell.screen)
		return
	await click(b)

func click(b:Button)->void:
	var p:Vector2=b.get_global_transform_with_canvas()*(b.size/2)
	var motion:=InputEventMouseMotion.new();motion.position=p;motion.global_position=p
	root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.pressed=down;e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,true)
	await process_frame

func boot()->void:
	shell=load("res://main.tscn").instantiate()
	shell.profile_path=profile
	root.add_child(shell)
	await process_frame
	await process_frame

func fly(id:String, want_win:bool, collect_capture:bool=false)->void:
	var b=shell.battle
	if not is_instance_valid(b):
		check(false,"battle did not launch "+id)
		return
	b.set_process(false)
	var ticks:=0
	while b.running and ticks<9800:
		if want_win:Driver.drive(b,1.0/30.0)
		b.advance(1.0/30.0);ticks+=1
		if collect_capture and not capture_dir.is_empty() and ticks==roundi(float(shell.mc().phases[2].start_s+5)*30):
			await snap("battle_"+id)
	check(shell.screen=="result","battle -> settlement "+id)
	if shell.screen!="result":return
	check(bool(shell.last.win)==want_win,"outcome "+id+" "+str(want_win))
	if want_win:
		var logparts:Array=shell.last.phase_log
		check(logparts.size()==3 and logparts.all(func(e):return e.done>=e.required),"3 quotas completed "+id)
		print("MISSION | ",id," | t=",snappedf(shell.last.elapsed,0.1)," | score=",shell.last.score," | parts=",shell.receipt.parts," | rank=",shell.receipt.rank," | phases=",JSON.stringify(logparts))
	await process_frame

func run()->void:
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--captures="):capture_dir=s.trim_prefix("--captures=")
	if not capture_dir.is_empty():DirAccess.make_dir_recursive_absolute(capture_dir)
	profile=OS.get_temp_dir().path_join("hive-flow-"+str(Time.get_ticks_usec())+"-"+str(randi())+"/save")
	await boot()
	check(shell.screen=="map","clean profile opens mission map")
	check(shell.svc.state.cleared.is_empty() and not shell.svc.is_unlocked("M02"),"only M01 unlocked")
	await snap("map")
	await press_path("Stage_M05")
	check(shell.screen=="map" and not shell.svc.is_unlocked("M05"),"locking later mission leaves map unchanged")
	await press_path("Stage_M01")
	if shell.screen!="hangar":check(false,"UI input did not enter hangar");quit(1);return
	await press_path("Slot_0");await press_path("Unit_MR-01")
	check(shell.squad[0]=="MR-01","loan MR-01 can be placed in lead slot")
	await press_path("Unit_FW-04")
	check(shell.squad[0]=="FW-04","the two units swap without duplication")
	await snap("hangar")
	for i in range(5):
		var id:="M%02d"%(i+1)
		check(shell.screen=="hangar" and shell.selected==id,"select / next leads to "+id)
		if id in ["M03","M05"]:
			await press_path("Slot_1")
			await press_path("Unit_USV-01" if id=="M03" else "Unit_USV-02")
			check(str(shell.squad[1]).begins_with("USV"),"sea support assigned "+id)
		await press_path("Launch")
		var b=shell.battle
		check(shell.screen=="battle" and is_instance_valid(b),"launch "+id)
		if not is_instance_valid(b):quit(1);return
		if i==0:
			b.set_hold(true);var before:float=b.t;b.advance(0.6)
			check(is_equal_approx(before,b.t),"pause freezes mission clock");b.set_hold(false)
		await fly(id,true,true)
		if shell.screen!="result" or not shell.last.win:quit(1);return
		check(shell.receipt.first and shell.receipt.parts==160 and shell.svc.state.parts==160*(i+1),"correct first settlement "+id)
		check(shell.page.get_node_or_null("RewardAd")==null,"offline: no blocked continuation or ad CTA "+id)
		var r=shell.svc.settle(shell.active_run,shell.last)
		check(r.ok and shell.svc.state.parts==160*(i+1),"duplicate callback cannot double-pay "+id)
		if i==4:await snap("result")
		await press_path("Next")
	check(shell.screen=="hangar" and shell.selected=="M06" and shell.svc.state.slots==3 and shell.svc.state.parts==800,"chapter one complete: M06 unlocked, three slots and 800 parts")
	await press_path("Back")
	await press_path("Chapter_1")
	await press_path("Settings")
	check(shell.page.get_node_or_null("QAAds")==null,"settings has no ad controls")
	await press_path("Back");await press_path("Cabin");await press_path("Tide")
	check(shell.svc.active_paint()=="tide" and shell.svc.state.parts==800,"five clears unlock Tide at no cost")
	await press_path("Back")
	await press_path("Stage_M01");await press_path("Launch");await fly("M01",true)
	check(shell.receipt.parts==80,"replay pays only 80")
	await press_path("Map")
	await press_path("Stage_M01");await press_path("Launch");await fly("M01",false)
	check(shell.receipt.parts==0 and shell.page.get_node_or_null("RewardAd")==null,"failed sortie: zero parts and no ad")
	await press_path("Replay")
	check(shell.screen=="hangar","retry returns to formation")
	shell.free()
	await boot()
	check(shell.svc.state.cleared.size()==5 and shell.svc.state.slots==3 and shell.svc.state.parts==880,"five clears and currency survive restart")
	print("FLOW RESULT | passed=",passes," failures=",failures)
	quit(0 if failures==0 else 1)
