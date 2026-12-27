extends SceneTree
## Fast, renderer-independent playthrough of all 60 phases via public player commands.
const Battle=preload("res://battle.gd")
const Driver=preload("res://combat_pilot.gd")
var answer:Dictionary={}
func _initialize()->void:call_deferred("run")
func result(r:Dictionary)->void:answer=r
func run()->void:
	var cfg:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/chapter.json"))
	var failures:=0
	for m in cfg.missions:
		var b=Battle.new();root.add_child(b)
		b.configure(m,["FW-04","MR-01"]);b.set_process(false);b.finished.connect(result)
		answer={}
		var ticks:=0
		while b.running and ticks<ceili(float(m.duration_s)*30.0)+5:
			Driver.drive(b,1.0/30.0);b.advance(1.0/30.0);ticks+=1
		print("FLIGHT | ",m.id," | ",JSON.stringify(answer))
		if not answer.get("win",false) or answer.phase_log.size()!=3:failures+=1
		b.free()
	# Fail an untouched route honestly; then compare two real loadouts at first fire.
	var idle=Battle.new();root.add_child(idle);idle.configure(cfg.missions[0],["FW-04"]);idle.set_process(false)
	idle.finished.connect(result);answer={}
	idle.steer_to(Vector2(28,493));idle.advance(0.05)
	idle.tap(idle.PAUSE_RECT.get_center(),0)
	var frozen=float(idle.t)
	idle.advance(0.20)
	var pause_ok=idle.held and is_equal_approx(float(idle.t),frozen)
	idle.tap(idle.RESUME_RECT.get_center(),0)
	idle.steer_to(Vector2(26,500))
	for i in 520:
		if not idle.running:break
		idle.advance(1.0/30.0)
	var fail_ok=not bool(answer.get("win",true)) and answer.get("mission_id","")=="M01"
	print("FLIGHT | pause=%s unattended_fails=%s stage=%s" % [pause_ok,fail_ok,answer.get("phase_index",-1)])
	if not pause_ok or not fail_ok:failures+=1
	idle.free()
	var counts:Array=[]
	for list in [["FW-04","MR-01"],["FW-04","FW-02"]]:
		var ship=Battle.new();root.add_child(ship);ship.configure(cfg.missions[0],list);ship.set_process(false)
		ship.advance(1.0/60.0);counts.append(ship.shots.size());ship.free()
	print("FLIGHT | formation first volley: ",counts)
	if counts!=[1,3]:failures+=1
	print("COMBAT FAILURES | ",failures)
	quit(failures)

