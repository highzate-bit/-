extends Control

## Fixed 360 × 640 arcade plane. Rendering never drives a collision or objective.
signal finished(result: Dictionary)
signal leave_requested
const Art = preload("res://battle_art.gd")
const EnemyPatterns = preload("res://enemy_patterns.gd")
const RoutePatterns = preload("res://route_patterns.gd")
const EnemyArt = preload("res://enemy_art.gd")
const CombatFX = preload("res://combat_fx.gd")
signal cue(kind: String)
signal soundtrack_state(chapter:int, finale:bool, suspended:bool)
const DRAG_GAIN := [0.72,1.16,1.55]
var drag_preset := 1
var turn_beat := -1
var turn_flash := 0.0

func set_drag_preset(index:int)->void:
	drag_preset=clampi(index,0,2)

func steer_keys(axis:Vector2,d:float,focus:bool)->void:
	steer_to(pilot+axis*(128.0 if focus else 320.0)*d)
const MINT = Color("#8cf2dc")
const AMBER = Color("#ffd18b")
const CORAL = Color("#ff8d79")
const WHITE = Color("#eff4e5")
const DIM = Color("#a4baba")
const DARK = Color("#0e2933")
const INK = Color("#183944")
const PAUSE_RECT = Rect2(310,6,44,44)
const PULSE_RECT = Rect2(188,561,162,65)
const RESUME_RECT = Rect2(67,296,226,51)
const EXIT_RECT = Rect2(67,366,226,48)
const LANES = [92.0,225.0,163.0,270.0,124.0,200.0,67.0,245.0,153.0,291.0]
const VERBS = {"gate":"穿过双旗缺口","clear":"对准标记自动射击","beacon":"回收青色菱形","light":"取信标，送到艇旁光圈","escort_gate":"拦下带叹号的目标","handoff":"取能量，在艇圈内停留","boss_seal":"对准舰身亮环自动射击","chain":"两秒内连续击破同形双靶"}
const BossScore = preload("res://boss_score.gd")
const CHAPTER_FORMS:=BossScore.NAMES
var chain_deadlines:Dictionary={}
var expanded:=false
var mission: Dictionary = {}
var mission_id := ""
var squad: Array = []
var pilot := Vector2(180,440)
var target := Vector2(180,440)
var phase_index := 0
var phase_count := 0
var phase_goal := 0
var phase_info: Dictionary = {}
var phase_log: Array = []
var sortie_elapsed:=0.0
var exit_pos:=Vector2.ZERO
var gate_dwell:=0.0
var drill_phase:=-1
var drill_form:=-1
var last_hit:Dictionary={}

static func form_names(id:String)->Array:
	return BOSS_FORMS if id=="M05" else BossScore.NAMES.get(id,[])

func form_span()->float:
	return float(BossScore.FORM_TIME.get(mission_id,FORM_DURATION))

func configure_drill(data:Dictionary,lineup:Array,section:int,form:int=-1)->void:
	configure(data,lineup)
	drill_phase=clampi(section,0,mission.phases.size()-1)
	var available:=form_names(mission_id)
	drill_form=clampi(form,-1,available.size()-1) if drill_phase==2 and not available.is_empty() else -1
	t=float(mission.phases[drill_phase].start_s)+(drill_form*form_span() if drill_form>=0 else 0.0)
	seal_sent=t>float(mission.get("optional_flight_seal",{}).get("absolute_gameplay_time_s",999))
	begin_phase(drill_phase)
	if drill_form>=0:
		boss_spell=drill_form
		curtain_wait=1.6 if drill_form==0 else FORM_WARNING
	refresh_art();queue_redraw()

func exit_available()->bool:
	return drill_phase<0 and mission_id in ["M07","M08"] and phase_count>=phase_goal and exit_pos!=Vector2.ZERO

var objects: Array = []
var shots: Array = []
# Separate enemy curtain: rounds threaten the pilot, not objectives or escort HP.
const CURTAIN_LIMIT := 150
const BOSS_CURTAIN_LIMIT := 224
const ROUND_HIT := 4.5
const GRAZE_RADIUS := 15.0
const GRAZE_GOAL := 3
const ECHO_REBATE := 2.0
const ROUND_ROSE := Color("#ff6b9f")
const ROUND_LILAC := Color("#b191ff")
var enemy_bullets: Array[Dictionary] = []
var curtain_wait := 0.0
var curtain_wave := 0
var field_models:Array=[]
var target_models:Array=[]
var replacements:Array[Dictionary]=[]
var next_actor_id:=0
const BOSS_FORMS := ["缺口潮轮","双翼剪潮","潮隙雨帘","逆旋花冠"]
const BOSS_HINTS := ["离开准星","侧让交点","跟住窄口","中途反旋"]
const BOSS_BEATS := [0.64,0.55,0.43,0.19]
const FORM_DURATION := 7.5
const FORM_WARNING := 1.0
const LOCK_BEATS := [[1,6],[2,7],[2,9],[5,22]]
const LOCK_WARNING := 0.70
const RAIN_LANES := 16
const RAIN_OPEN := 3
var boss_spell := -1
var boss_volley := 0
var lock_index := 0
var lock_active := false
var lock_at := Vector2.ZERO
var feedback:=CombatFX.new()
var visual_fx_low:=false:
	set(value):
		visual_fx_low=value
		feedback.quality(value)
		queue_redraw()
var running := false
var held := false
var t := 0.0
var time_in_phase := 0.0
var hp := 3
var escort_hp := 3
var hits := 0
var score := 0
var seal := false
var carried := false
var transfer := 0.0
var invuln := 0.0
var pulse_left := 0.0
var pulse_ring := 0.0
var pulse_at := Vector2.ZERO
var echo_this_phase:=false
var grazes:=0
var echo_boosts:=0
var phase_grazes:=0
var echo_banked:=false
var tilt := 0.0
var alert := ""
var alert_time := 0.0
var stage_message := 0.0
var wave_sent := 0
var next_wave := 0.32
var shot_in := 0.0
var hazard_in := 2.8
var hazard_seq := 0
var seal_sent := false
var drag_id := -100
var control_label := "相对拖动 / 自动发射"
var art

var cjk := SystemFont.new()
var has_magnet := false
var has_spread := false
var has_boat := false
var has_scan := false
var lead := "FW-04"
var paint := false
var pulse_period := 5.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	cjk.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","Noto Sans SC","Droid Sans Fallback","sans-serif"])
	art=Art.new()
	add_child(art)
	art.show_behind_parent=true
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE



func configure(data: Dictionary, lineup: Array) -> void:
	mission=data.duplicate(true)
	mission_id=str(mission.get("id","M01"))
	expanded=int(mission.get("chapter",1))>1
	squad=lineup.duplicate()
	if squad.is_empty(): squad.append("FW-04")
	lead=str(squad[0])
	has_magnet=lead.begins_with("MR-")
	has_spread=lead=="FW-02"
	has_boat=lead.begins_with("USV-")
	has_scan=lead=="EXP-04"
	for i in range(1,squad.size()):
		var sid=str(squad[i])
		has_magnet=has_magnet or sid.begins_with("MR-")
		has_spread=has_spread or sid.begins_with("FW-")
		has_boat=has_boat or sid.begins_with("USV-")
		has_scan=has_scan or sid.begins_with("EXP-")
	paint=bool(data.get("paint",false))
	pulse_period=4.2 if has_scan else 5.0
	escort_hp=4 if has_boat else 3
	pilot=Vector2(180,440);target=pilot;t=0.0;hp=3;score=0;hits=0;seal=false;seal_sent=false
	grazes=0;echo_boosts=0
	invuln=0.0;pulse_left=0.0;pulse_ring=0.0;shot_in=0.0;hazard_in=2.8;hazard_seq=0
	shots.clear();objects.clear();phase_log.clear();next_actor_id=0
	running=true;held=false;drag_id=-100;sortie_elapsed=0.0;drill_phase=-1;drill_form=-1;last_hit={}
	begin_phase(0)
	refresh_art()
	queue_redraw()

func begin_phase(n:int) -> void:
	feedback.reset()
	echo_this_phase=false
	phase_grazes=0;echo_banked=false
	phase_index=n;exit_pos=Vector2.ZERO;gate_dwell=0.0
	chain_deadlines.clear()
	phase_info=mission["phases"][n]
	phase_goal=int(phase_info["required"]);phase_count=0;time_in_phase=0.0;wave_sent=0;next_wave=0.32
	carried=false;transfer=0.0
	objects.clear();shots.clear()
	enemy_bullets.clear()
	curtain_wave=0
	curtain_wait=1.6
	boss_spell=0 if mode()=="boss_seal" and (mission_id=="M05" or CHAPTER_FORMS.has(mission_id)) else -1
	boss_volley=0;turn_beat=-1;turn_flash=0.0
	lock_index=0;lock_active=false
	replacements.clear()
	var roster:Array=EnemyPatterns.CAST[mission_id][n]
	field_models=roster[0];target_models=roster[1]
	for slot in field_models.size():spawn_field_shooter(slot)
	soundtrack_state.emit(int(mission.get("chapter",1)),boss_spell>=0,held)
	stage_message=1.85
	tell(str(phase_info.get("name","进入航段")),0.9)
	if n>0:
		cue.emit("phase")

func mode() -> String:
	return str(phase_info.get("objective","beacon"))

func clamp_player(p:Vector2)->Vector2:
	return Vector2(clampf(p.x,24.0,336.0),clampf(p.y,212.0,512.0))

func steer_to(p:Vector2)->void:
	if running and not held: target=clamp_player(p)

func escort_pos()->Vector2:
	if mission_id=="M03" or mission_id=="M04" or (mission_id=="M05" and mode()=="handoff"):
		return Vector2(180.0+sin(t*0.61)*57.0,337.0+sin(t*0.38)*13.0)
	if expanded and (mode() in ["handoff","light"] or mission.get("escort_enabled",false)):
		if mode()=="light":
			if mission_id=="M20":return Vector2(180,316)
			return Vector2([124.0,230.0,180.0][phase_count%3],350)
		if mission_id in ["M07","M19"]:return Vector2(180+sin(t*.30)*81,335)
		if mission_id=="M06":return Vector2(96+sin(t*.35)*22,358)
		return Vector2(180+sin(t*.42)*57,344+cos(t*.32)*15)
	return Vector2(-999,-999)

func boss_pos()->Vector2:
	if mission_id=="M05" and mode()=="boss_seal":
		return Vector2(180.0+sin(t*0.51)*28.0,183.0+cos(t*0.61)*8.0)
	if mode()=="boss_seal":
		match mission_id:
			"M10":return Vector2(180+sin(t*.39)*46,175+cos(t*.51)*10)
			"M15":return Vector2(180+sin(t*.31)*25,177+cos(t*.47)*6)
			"M20":return Vector2(180,177)
	return Vector2(-999,-999)

func section_duration()->float:
	return float(phase_info["end_s"])-float(phase_info["start_s"])

func set_hold(v:bool)->void:
	if not running or held==v: return
	held=v;drag_id=-100;target=pilot
	soundtrack_state.emit(int(mission.get("chapter",1)),boss_spell>=0,held)
	queue_redraw()

func set_fx_low(value:bool)->void:
	visual_fx_low=value

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		set_hold(true)

func _input(raw:InputEvent)->void:
	if not running or not is_visible_in_tree(): return
	# Menus keep touch→mouse compatibility, but flight must choose the native
	# finger exactly once. A synthetic mouse press can precede the real touch.
	var vp:=get_viewport()
	if vp==null:return
	if raw is InputEventMouse and raw.device==InputEvent.DEVICE_ID_EMULATION:
		vp.set_input_as_handled()
		return
	if raw is InputEventKey:
		if raw.pressed and not raw.echo:
			if raw.keycode==KEY_ESCAPE or raw.keycode==KEY_P:
				set_hold(not held);vp.set_input_as_handled()
			elif raw.keycode==KEY_SPACE and not held:
				pulse();vp.set_input_as_handled()
			elif raw.keycode==KEY_ENTER and held:
				set_hold(false);vp.set_input_as_handled()
		return
	var e=make_input_local(raw)
	if e is InputEventScreenTouch:
		vp.set_input_as_handled()
		if e.pressed: tap(e.position,e.index)
		elif drag_id==e.index: drag_id=-100;target=pilot
	elif e is InputEventScreenDrag and e.index==drag_id:
		steer_to(target+e.relative*float(DRAG_GAIN[drag_preset]));vp.set_input_as_handled()
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed: tap(e.position,-1)
		elif drag_id==-1: drag_id=-100;target=pilot
		vp.set_input_as_handled()
	elif e is InputEventMouseMotion and drag_id==-1:
		steer_to(target+e.relative*float(DRAG_GAIN[drag_preset]));vp.set_input_as_handled()

func tap(p:Vector2,finger:int)->void:
	if held:
		if RESUME_RECT.has_point(p): set_hold(false)
		elif EXIT_RECT.has_point(p):
			running=false;drag_id=-100;leave_requested.emit()
		return
	if PAUSE_RECT.has_point(p):set_hold(true);return
	if PULSE_RECT.has_point(p):pulse();return
	if p.y>83 and p.y<551 and drag_id==-100:drag_id=finger

func _process(dt:float)->void:
	if not running or held: return
	var d=minf(dt,0.08)
	var axis:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if axis.length_squared()>0.01:steer_keys(axis,d,Input.is_key_pressed(KEY_SHIFT))
	advance(d)

## Deterministic simulation shared by real input and replay QA. Does not bypass objectives.
func advance(step:float)->void:
	if not running or held or step<=0: return
	var remaining=minf(step,0.25)
	while remaining>0.000001 and running:
		var d=minf(remaining,1.0/60.0)
		sim_tick(d);remaining-=d
	refresh_art()
	queue_redraw()

func sim_tick(d:float)->void:
	t+=d;time_in_phase+=d;sortie_elapsed+=d
	var old_x:=pilot.x
	var speed:=500.0
	if lead.begins_with("MR-"):speed=420
	if lead.begins_with("USV-"):speed=450
	pilot=pilot.move_toward(target,speed*d)
	tilt=lerpf(tilt,clampf((pilot.x-old_x)/maxf(d,0.001)/430,-1,1),minf(1,d*10))
	invuln=maxf(0,invuln-d);pulse_left=maxf(0,pulse_left-d);pulse_ring=maxf(0,pulse_ring-d)
	stage_message=maxf(0,stage_message-d);alert_time=maxf(0,alert_time-d)
	var duration=section_duration()
	var n=int(phase_info["opportunities"])
	# Leave the last target a full traversal window, even in the 15 s opening stage.
	var interval=maxf(0.7,(duration-4.2)/maxf(1,float(n-1)))
	if drill_form<0 and wave_sent<n and time_in_phase>=next_wave:
		spawn_objective(wave_sent);wave_sent+=1;next_wave+=interval
	hazard_in-=d
	if hazard_in<=0:
		if drill_form<0 and not (mission_id=="M16" and phase_index==0):spawn_hazard()
		hazard_in=(2.28 if mission_id!="M01" else 3.2) - minf(0.4,phase_index*0.12)
		if expanded:hazard_in+=2.2 if boss_spell>=0 else 1.8
	var spec:Dictionary=mission.get("optional_flight_seal",{})
	if drill_form<0 and not seal_sent and t>=float(spec.get("absolute_gameplay_time_s",999.0)):
		seal_sent=true
		objects.append({"kind":"seal","pos":Vector2(360*float(spec.get("normalized_x",0.23)),119),"vel":Vector2(0,121),"age":0.0,"ttl":float(spec.get("display_seconds",4)),"src":-1})
	shot_in-=d
	if shot_in<=0:
		shot_in=0.24 if not lead.begins_with("MR-") else 0.28
		fire()
	update_things(d)
	if not running:return
	move_shots(d)
	if not running:return
	if clock_cleared():return
	update_transfer(d)
	step_curtain(d)
	if not running:return
	feedback.advance(d)
	if drill_form>=0 and time_in_phase+0.00001>=form_span():
		end_run(true,"已躲过完整一式。");return
	if exit_available():
		gate_dwell=gate_dwell+d if pilot.distance_to(exit_pos)<=17.0 else 0.0
		if gate_dwell>=0.32:
			finish_section(true);return
	if time_in_phase+0.00001>=duration:finish_section(false)

func finish_section(shortcut:bool)->void:
	phase_log.append({"name":phase_info["name"],"objective":mode(),"done":phase_count,"required":phase_goal,"shortcut":shortcut})
	if phase_count<phase_goal:
		end_run(false,"%s：完成 %d/%d。"%[phase_info.name,phase_count,phase_goal]);return
	if drill_phase>=0:
		end_run(true,"本航段目标已完成。");return
	if shortcut:
		t+=maxf(0.0,section_duration()-time_in_phase)
		# A skipped pickup window is not a free pickup in the next phase.
		if t>=float(mission.get("optional_flight_seal",{}).get("absolute_gameplay_time_s",999)):seal_sent=true
	if phase_index+1>=mission.phases.size():end_run(true,"航段全部完成，编队已返回港口。")
	else:begin_phase(phase_index+1)

func refresh_art()->void:
	if art==null or mission_id=="":return
	art.present({"id":mission_id,"t":t,"player":pilot,"tilt":tilt,"squad":squad,
		"boat":Vector2(-999,-999) if expanded and mode()=="light" else escort_pos(),"boss":boss_pos(),"invuln":invuln,"paint":paint,"fx_low":visual_fx_low})

func spawn_objective(idx:int)->void:
	var k=mode()
	var col:float=LANES[(idx+phase_index*2+int(mission_id.right(1)))%LANES.size()]
	var pos:=Vector2(col,115)
	var vel:=Vector2(0,153)
	var hp_obj:=1
	if k=="clear" or k=="escort_gate":
		vel.y=104 if k=="clear" else 112
		hp_obj=2 if k=="clear" else 3
		if mission_id=="M04":vel.y=96
	if k=="boss_seal":
		col=[-59.0,51.0,-22.0,63.0,-46.0,22.0][idx%6]
		pos=boss_pos()+Vector2(col,8);vel=Vector2.ZERO;hp_obj=3
	if k=="gate":vel.y=146 if mission_id=="M02" else 140
	if k=="light" or k=="handoff":
		pos.x=clampf(escort_pos().x+(-1 if idx%2==0 else 1)*(62+idx%3*13),53.0,307.0)
	if mission_id=="M12" and k=="escort_gate":pos.x=95 if idx%2==0 else 265
	if mission_id=="M15" and k=="handoff":pos.x=[76,180,284][idx%3]
	var obj:Dictionary={"kind":k,"pos":pos,"vel":vel,"age":0.0,"hp":hp_obj,"src":idx,"offset":col,"reveal":0.0}
	if expanded:
		if k=="chain":
			var middle:=clampf(col,95,265)
			for side in [-1,1]:
				var half:=obj.duplicate();half.pos=Vector2(middle+side*22,121+side*6);half.vel=Vector2(0,66);half.shape=3+idx%3
				objects.append(half)
			return
		if (mission_id=="M06" and k in ["beacon","gate"]) or (mission_id in ["M07","M11","M13"] and k=="beacon") or (mission_id=="M16" and k=="gate"):
			obj.alt_x=52.0 if pos.x>180 else 308.0
		if k=="boss_seal":
			match mission_id:
				"M10":obj.offset=-55.0 if idx%2==0 else 55.0;obj.dy=4.0
				"M15":obj.offset=[-42.0,0.0,42.0][mini(phase_count,2)];obj.shape=[3,4,0][mini(phase_count,2)];obj.dy=6.0
				"M20":
					var a:float=-PI/2+mini(phase_count,3)*PI/2;obj.offset=cos(a)*36;obj.dy=sin(a)*32
			obj.pos=boss_pos()+Vector2(obj.offset,obj.get("dy",8))
	if k in ["clear","escort_gate"] and not target_models.is_empty():
		setup_shooter(obj,str(target_models[idx%target_models.size()]),0.86)
	objects.append(obj)

func setup_shooter(o:Dictionary,model:String,wait:float)->void:
	assert(model in mission.opponent_models and EnemyPatterns.TITLES.has(model))
	next_actor_id+=1
	o.model=model;o.actor_id=next_actor_id;o.shot_wait=wait;o.salvo=0
	o.facing=1.0 if Vector2(o.pos).x<180 else -1.0
	if expanded:o.route_shots=RoutePatterns.volley(mission_id,model,0,float(o.facing),phase_index)

func spawn_field_shooter(slot:int)->void:
	var model:=str(field_models[slot])
	var x:float=([86.0,274.0][slot] if field_models.size()>1 else 142.0+28.0*(phase_index%2))
	var home:=Vector2(x,145.0+13.0*slot)
	var o:Dictionary={"kind":"raider","pos":home,"home":home,"vel":Vector2.ZERO,
		"age":0.0,"hp":4,"src":slot,"slot":slot,"reveal":0.0}
	setup_shooter(o,model,1.6+0.63*slot)
	objects.append(o)

func disable_field_shooter(o:Dictionary)->void:
	# Gives a real quiet interval; no goal credit and already fired rounds stay.
	replacements.append({"slot":o.slot,"wait":3.0})
	feedback.add(&"break",o.pos,CORAL)

func move_field_shooter(o:Dictionary)->void:
	var model:String=o.model
	var home:Vector2=o.home
	var age:float=o.age
	var amplitude:float=0.0 if model=="ES-01" else (31.0 if model=="EA-01" else 15.0)
	o.pos=home+Vector2(sin(age*(0.85 if model=="EA-01" else 0.46))*amplitude,
		sin(age*0.76)*5.0 if model in ["EA-01","EN-01"] else 0.0)

func step_enemy_cast(d:float)->void:
	for i in range(replacements.size()-1,-1,-1):
		var r:=replacements[i]
		r.wait=float(r.wait)-d
		if float(r.wait)<=0.0:
			spawn_field_shooter(int(r.slot));replacements.remove_at(i)
	var soonest:=999.0
	for o in objects:
		if not o.has("actor_id"):continue
		# Broken objectives are already removed by movement / fire / pulse; a
		# dark M04 target cannot fire invisibly or bank a shot while hidden.
		if not illuminated(o):continue
		var source:Vector2=o.pos
		o.shot_wait=float(o.shot_wait)-d
		if float(o.shot_wait)<=0.0:
			if source.y<365.0 and source.distance_to(pilot)>70.0:
				var model:String=o.model
				var salvo:int=o.salvo
				if expanded:
					for shot:Vector3 in o.route_shots:
						if enemy_bullets.size()>=CURTAIN_LIMIT:break
						var muzzle:=source+Vector2(shot.z,0)
						if muzzle.distance_squared_to(pilot)<=70.0*70.0:continue
						enemy_bullets.append({"pos":muzzle,"vel":Vector2(shot.x,shot.y),"lilac":false,
							"source_model":model,"source_actor":o.actor_id,"source_pos":muzzle,"volley":salvo})
				else:
					for v in EnemyPatterns.vectors(model,salvo,float(o.facing)):
						if enemy_bullets.size()>=CURTAIN_LIMIT:break
						enemy_bullets.append({"pos":source,"vel":v,"lilac":false,
							"source_model":model,"source_actor":o.actor_id,"source_pos":source,"volley":salvo})
				o.salvo=salvo+1;curtain_wave+=1
				if expanded:o.route_shots=RoutePatterns.volley(mission_id,model,int(o.salvo),float(o.facing),phase_index)
			o.shot_wait=EnemyPatterns.interval(str(o.model))*(1.18 if mission_id=="M01" else 1.0)
			if expanded:
				o.shot_wait=RoutePatterns.beat(mission_id,str(o.model),int(o.salvo),phase_index)
		soonest=minf(soonest,float(o.shot_wait))
	curtain_wait=soonest if soonest<999.0 else maxf(0.0,curtain_wait-d)

func spawn_hazard()->void:
	var col:float=LANES[(hazard_seq*3+int(mission_id.right(1))*2)%LANES.size()]
	hazard_seq+=1
	objects.append({"kind":"hazard","pos":Vector2(col,115),"vel":Vector2((1 if hazard_seq%2 else -1)*12.0,155+(hazard_seq%3)*13),"age":0.0,"hp":1,"src":hazard_seq})

func curtain_interval()->float:
	if expanded and boss_spell>=0:return BossScore.wait_for(mission_id,boss_spell,boss_volley)
	return float(BOSS_BEATS[boss_spell]) if boss_spell>=0 else 1.65

# A contiguous safe channel advances one lane per row, then doubles back.
func rain_gap()->int:
	var sweep:=boss_volley%18
	return 2+mini(sweep,18-sweep)

func rain_x(lane:float)->float:
	return 20.0+320.0*lane/float(RAIN_LANES-1)

# These are the very same origins used for the pre-fire rings and the rounds.
func curtain_origins()->PackedVector2Array:
	if boss_spell<0:return PackedVector2Array()
	var ship:=boss_pos()
	if expanded:return BossScore.ports(mission_id,boss_spell,boss_volley,ship)
	if boss_spell==1:return PackedVector2Array([ship+Vector2(-54,-4),ship+Vector2(54,-4)])
	if boss_spell==2:
		var emitters:=PackedVector2Array()
		var gap:=rain_gap()
		for lane in RAIN_LANES:
			if lane<gap or lane>=gap+RAIN_OPEN:emitters.append(Vector2(rain_x(lane),145))
		return emitters
	return PackedVector2Array([ship])

func curtain_round(start:Vector2, angle:float, speed:float, lilac:bool)->void:
	if enemy_bullets.size()>=(BOSS_CURTAIN_LIMIT if boss_spell>=0 else CURTAIN_LIMIT):return
	enemy_bullets.append({"pos":start,"vel":Vector2(sin(angle),cos(angle))*speed,"lilac":lilac,"source_spell":boss_spell,"volley":boss_volley})

func curtain_fan(start:Vector2, center:float, width:float, count:int, speed:float, lilac:bool)->void:
	for i in count:
		curtain_round(start,center+width*(float(i)/float(count-1)-0.5),speed,lilac)

func emit_boss_form(origins:PackedVector2Array)->void:
	var n:=float(boss_volley)
	if expanded:
		BossScore.emit(self,origins)
		boss_volley+=1;return
	var first_round:=enemy_bullets.size()
	match boss_spell:
		0:
			# 39 rays around three unchanged 30-degree openings. Rotate at the
			# original rate per second instead of speeding up the safe route.
			for i in 48:
				if i%16>=3:
					curtain_round(origins[0],TAU*i/48.0+n*0.0944,68.0 if i%2 else 85.0,i%2==0)
		1:
			# Two inward facing fans cross below the ship. The crossing shifts
			# laterally as the wings open. The ordinary fans never track.
			var lean:=0.46+0.20*sin(n*0.63)
			var sway:=0.20*sin(n*0.49)
			curtain_fan(origins[0],lean+sway,0.48,9,78.0,false)
			curtain_fan(origins[1],-lean+sway,0.48,9,90.0,true)
		2:
			for origin in origins:curtain_round(origin,0,98.0,boss_volley%2==1)
		3:
			# Repeated short salvos trace two counter-rotating six-arm spirals;
			# each individual round stays on its telegraphed straight path.
			# Both arms reverse together after volley 16. Existing bullets
			# keep their velocity; only the angles of new rounds change.
			var turn:float=(16.0-absf(n-16.0))*0.09025
			for i in 6:
				var arm:=TAU*i/6.0
				curtain_round(origins[0],arm+turn,72.0,false)
				curtain_round(origins[0],arm+TAU/12.0-turn,88.0,true)
	if lock_active and boss_volley==LOCK_BEATS[boss_spell][lock_index]:
		# Borrow up to three rounds from this very salvo, never a live bullet.
		# Reserve the centre shot first if a full field clipped the salvo.
		var added:=enemy_bullets.size()-first_round
		var count:=mini(3,added)
		var src:=boss_pos()
		var axis:Vector2=src.direction_to(lock_at)
		for i in count:
			var slot:=first_round+floori((i+0.5)*added/count)
			var shot:=enemy_bullets[slot]
			var angle:=0.0 if i==0 else (0.11 if i==1 else -0.11)
			shot.pos=src;shot.vel=axis.rotated(angle)*(176.0 if i==0 else 158.0)
			shot.lock_shot=true;shot.lock_center=i==0
		lock_active=false;lock_index+=1
	boss_volley+=1

func emit_curtain()->void:
	if boss_spell<0:return
	emit_boss_form(curtain_origins())
	curtain_wave+=1

func step_curtain(d:float)->void:
	if boss_spell>=0:
		var form:=clampi(floori((time_in_phase+0.000001)/FORM_DURATION),0,BOSS_FORMS.size()-1)
		if expanded:
			var total_forms:int=CHAPTER_FORMS[mission_id].size()
			# Finale 4 is visible before the fourth clock-seal window can end the fight.
			form=floori((time_in_phase+0.000001)/float(BossScore.FORM_TIME[mission_id]))%total_forms
		if drill_form>=0:form=drill_form
		if form!=boss_spell:
			# A breath between figures. Don't erase tasks, shots, the boss's
			# target or the previous success count, and don't award clear points.
			boss_spell=form;boss_volley=0;curtain_wait=FORM_WARNING;turn_beat=-1;turn_flash=0.0
			enemy_bullets.clear()
			lock_active=false;lock_index=0
		if not expanded and not lock_active and lock_index<LOCK_BEATS[boss_spell].size():
			var ahead:int=int(LOCK_BEATS[boss_spell][lock_index])-boss_volley
			# Predict the scheduled salvo across short beats. Capture position
			# ONCE so an actual sidestep after the marker appears is rewarded.
			if ahead>=0 and curtain_wait+ahead*curtain_interval()<=LOCK_WARNING:
				lock_active=true;lock_at=pilot
		turn_flash=maxf(0.0,turn_flash-d)
		if mission_id=="M20" and boss_volley>0 and turn_beat!=boss_volley and curtain_wait<=0.30:
			var x:=BossScore.gap_x(mission_id,boss_spell,boss_volley)
			var prev:=BossScore.gap_x(mission_id,boss_spell,boss_volley-1)
			var after:=BossScore.gap_x(mission_id,boss_spell,boss_volley+1)
			# Only call a turn when this volley AND the outbound volley fit.
			# A form change clears the curtain before a pending volley can fire.
			var span:=float(BossScore.FORM_TIME[mission_id])
			var boundary:=(floorf((time_in_phase+0.000001)/span)+1.0)*span
			var outbound:=time_in_phase+maxf(0.0,curtain_wait-d)+BossScore.wait_for(mission_id,boss_spell,boss_volley+1)
			if (x-prev)*(after-x)<0 and outbound<boundary-d:
				turn_beat=boss_volley;turn_flash=0.46;cue.emit("clock_turn")
		curtain_wait-=d
		if curtain_wait<=0.0:
			emit_curtain()
			curtain_wait+=curtain_interval()
	else:
		step_enemy_cast(d)
	var cleared:=0
	for i in range(enemy_bullets.size()-1,-1,-1):
		var b:=enemy_bullets[i]
		var p:Vector2=b.pos+b.vel*d
		b.pos=p
		var distance_sq:=pilot.distance_squared_to(p)
		if p.x<0 or p.x>360 or p.y<110 or p.y>546:
			enemy_bullets.remove_at(i)
		elif invuln<=0.0 and distance_sq<=ROUND_HIT*ROUND_HIT:
			enemy_bullets.remove_at(i)
			damage("bullet",b)
			if not running:return
		elif distance_sq<=GRAZE_RADIUS*GRAZE_RADIUS:
			# One round, one completed fly-by. Contact under invulnerability is ineligible.
			if invuln>0.0:b.graze=2
			elif not b.has("graze"):b.graze=1
		elif int(b.get("graze",0))==1:
			b.graze=2
			cleared+=1
	# Resolve after ALL hits, independent of bullet order: a hit on this tick wins.
	if cleared>0 and invuln<=0.0:finish_grazes(cleared)

func finish_grazes(count:int)->void:
	grazes+=count
	var last:=phase_grazes
	phase_grazes=mini(GRAZE_GOAL,phase_grazes+count)
	if last>=GRAZE_GOAL or phase_grazes<GRAZE_GOAL:return
	if pulse_left>0.01:
		pulse_left=maxf(0,pulse_left-ECHO_REBATE)
		echo_boosts+=1
	else:
		echo_banked=true
	cue.emit("graze_ready")

func draw_curtain()->void:
	var warning:=1.0-clampf(curtain_wait/0.55,0.0,1.0)
	for origin in curtain_origins():
		if boss_spell==2:
			draw_line(origin,origin+Vector2(0,4+10*warning),Color(ROUND_LILAC,0.36+0.55*warning),2.0,true)
		else:
			draw_arc(origin,7.0+4.0*warning,0,TAU,20,Color(ROUND_ROSE,0.32+0.58*warning),1.5,true)
			draw_circle(origin,2.0,ROUND_ROSE)
	if boss_spell>=0 and expanded:
		# A hollow bracket in the upper trim indicates this salvo's opening,
		# not a permanent lane through older live rounds.
		var gx:=BossScore.gap_x(mission_id,boss_spell,boss_volley)
		var w:float=BossScore.DEADBAND[mission_id]*0.45
		var tint:=Color(MINT,0.68+0.32*warning)
		for side in [-1.0,1.0]:
			var point:=Vector2(gx+float(side)*w,139)
			draw_line(point,point+Vector2(0,5),tint,1.6)
			draw_line(point,point-Vector2(float(side)*4,0),tint,1.6)
		if mission_id=="M20":
			var dir:=signf(BossScore.gap_x(mission_id,boss_spell,boss_volley+1)-gx)
			if turn_flash>0:
				draw_arc(Vector2(gx,140),8,0,TAU,16,AMBER,1.8,true)
				draw_string(cjk,Vector2(18,145),"换向",HORIZONTAL_ALIGNMENT_LEFT,55,12,AMBER)
			var end:=Vector2(gx+dir*7,140)
			draw_line(end-Vector2(dir*9,0),end,tint,1.6);draw_line(end,end-Vector2(dir*3,3),tint,1.6)
	if boss_spell==2 and not expanded:
		var gap_center:=rain_x(rain_gap()+(RAIN_OPEN-1)*0.5)
		draw_line(Vector2(gap_center-9,143),Vector2(gap_center,150),MINT,1.3,true)
		draw_line(Vector2(gap_center,150),Vector2(gap_center+9,143),MINT,1.3,true)
	if lock_active:
		var src:=boss_pos()
		draw_dashed_line(src,lock_at,Color(DARK,0.9),3.0,6.0)
		draw_dashed_line(src,lock_at,AMBER,1.3,6.0)
		draw_arc(lock_at,10,0,TAU,24,DARK,4)
		draw_arc(lock_at,10,0,TAU,24,AMBER,1.7)
		for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			draw_line(lock_at+axis*6.0,lock_at+axis*14.0,AMBER,1.7)
		lbl(Vector2(clampf(lock_at.x+14,12,270),lock_at.y-10),"锁点 · 横移",11,AMBER)
	for b in enemy_bullets:
		var p:Vector2=b.pos
		if b.has("source_model"):
			EnemyArt.draw_round(self,b.source_model,p,b.vel)
			continue
		var lilac:bool=b.lilac
		if b.get("lock_shot",false):
			var tail:Vector2=p-Vector2(b.vel).normalized()*9.0
			draw_line(tail,p,DARK,6.0);draw_line(tail,p,AMBER,3.8)
		draw_circle(p,4.7,DARK)
		draw_circle(p,3.8,AMBER if b.get("lock_shot",false) else (ROUND_LILAC if lilac else ROUND_ROSE))
		draw_circle(p,1.65,WHITE)

func fire()->void:
	shots.append({"pos":pilot+Vector2(0,-15),"vel":Vector2(0,-525),"side":false})
	if has_spread:
		for dx in [-92,92]:
			shots.append({"pos":pilot+Vector2(0,-10),"vel":Vector2(dx,-455),"side":true})

func illuminated(o:Dictionary)->bool:
	if mission_id not in ["M04","M14"] or str(o.kind)!="clear":return true
	if float(o.get("reveal",0))>0:return true
	var open:=1.45 if has_scan else 1.05
	return fposmod(float(o.age)-0.25,2.0)<open

func update_things(d:float)->void:
	for i in range(objects.size()-1,-1,-1):
		var o:Dictionary=objects[i]
		var k:String=o.kind
		o.age=float(o.age)+d
		o.reveal=maxf(0,float(o.get("reveal",0))-d)
		if k=="raider":move_field_shooter(o)
		elif k=="boss_seal":o.pos=boss_pos()+Vector2(o.offset,o.get("dy",8))
		elif k=="hazard" and float(o.age)<0.78:pass
		else:o.pos=Vector2(o.pos)+Vector2(o.vel)*d
		# Muddy convoy's second slalom has a gently drifting opening rather than
		# a second static flag drill; the paired guide ticks preview its motion.
		if k=="gate" and mission_id=="M02" and phase_index==1:
			o.pos=Vector2(float(o.offset)+sin(float(o.age)*1.6+float(o.src))*31.0,Vector2(o.pos).y)
		elif k=="gate" and mission_id in ["M14","M17","M18"]:
			var freq:=1.45 if mission_id=="M17" and phase_index==1 else 0.9
			o.pos.x=float(o.offset)+sin(float(o.age)*freq+float(o.src))*27.0
		var p:Vector2=o.pos
		var dist=pilot.distance_to(p)
		var alt:bool=o.has("alt_x") and absf(pilot.x-float(o.alt_x))<= (24.0 if k=="gate" else (36.0 if has_magnet else 26.0))
		if k=="gate" and (absf(pilot.x-p.x)<=35 or alt) and absf(pilot.y-p.y)<=17:
			count_goal(Vector2(o.alt_x,p.y) if alt else p,"穿门");objects.remove_at(i)
		elif k=="beacon" and alt and pilot.distance_to(Vector2(o.alt_x,p.y))<=(36 if has_magnet else 26):
			count_goal(Vector2(o.alt_x,p.y),"信标");objects.remove_at(i)
		elif (k=="beacon" or k=="light" or k=="handoff") and dist<=(36.0 if has_magnet else 26.0):
			if k=="beacon":
				count_goal(p,"信标");objects.remove_at(i)
			elif not carried:
				carried=true;transfer=0.0;feedback.add(&"pick",p,MINT);tell("已携带 · 送到灯座" if expanded and k=="light" else "已携带 · 靠近领航艇",1.1);cue.emit("pick");objects.remove_at(i)
		elif k=="seal" and dist<27:
			seal=true;score+=175;feedback.add(&"pick",p,AMBER);tell("航印 +175",1.0);cue.emit("pick");objects.remove_at(i)
		elif k=="hazard" and float(o.age)>=0.78 and dist<13:
			objects.remove_at(i);damage("hazard")
			if not running:return
		elif (k=="clear" or k=="escort_gate") and dist<15:
			objects.remove_at(i)
			if k=="escort_gate" and phase_count<phase_goal:escort_lost()
			if running:damage("contact",o)
			if not running:return
		elif p.y>543 or (k=="boss_seal" and float(o.age)>4.25) or (k=="seal" and float(o.age)>float(o.ttl)):
			objects.remove_at(i)
			if k=="escort_gate" and phase_count<phase_goal:
				escort_lost()
				if not running:return

func update_transfer(d:float)->void:
	if not carried:return
	var dst:=escort_pos()
	if pilot.distance_to(dst)<=(48 if has_boat else 38):
		transfer+=d
		var need:=0.0 if mode()=="light" else (0.60 if expanded else (0.35 if has_boat else 0.55))
		if transfer>=need:
			carried=false;transfer=0.0;count_goal(dst,"点亮灯火" if mode()=="light" else "接力成功")
	else:transfer=0.0

func move_shots(d:float)->void:
	for i in range(shots.size()-1,-1,-1):
		var q:Dictionary=shots[i]
		q.pos=Vector2(q.pos)+Vector2(q.vel)*d
		var p:Vector2=q.pos
		if p.y<89 or p.x<0 or p.x>360:shots.remove_at(i);continue
		for j in range(objects.size()-1,-1,-1):
			var o:Dictionary=objects[j]
			if not str(o.kind) in ["clear","escort_gate","boss_seal","chain","hazard","raider"]:continue
			if o.kind=="hazard" and float(o.age)<0.78:continue
			if not illuminated(o):continue
			var rad:=22.0 if o.kind=="boss_seal" else 18.0
			if p.distance_squared_to(o.pos)>rad*rad:continue
			o.hp=int(o.hp)-1;shots.remove_at(i)
			if int(o.hp)<=0:
				if o.kind=="hazard":
					score+=15;feedback.add(&"break",o.pos,CORAL)
				elif o.kind=="raider":disable_field_shooter(o)
				elif o.kind=="chain":chain_hit(o)
				else:count_goal(o.pos,"解除潮环" if o.kind=="boss_seal" else "拦截")
				objects.remove_at(j)
			else:
				# A genuine hit that did not remove the target. Score is untouched.
				feedback.add(&"chip",p,AMBER,Vector2(q.vel).angle())
			break

func pulse()->void:
	if not running or held or pulse_left>0.01:return
	pulse_left=pulse_period;pulse_ring=0.37;pulse_at=pilot
	if echo_banked:
		pulse_left=maxf(0,pulse_left-ECHO_REBATE)
		echo_banked=false;echo_boosts+=1
	echo_this_phase=true
	cue.emit("pulse")
	var radius:float=135 if has_magnet else 107
	for i in range(enemy_bullets.size()-1,-1,-1):
		if pilot.distance_squared_to(enemy_bullets[i].pos)<=radius*radius:
			enemy_bullets.remove_at(i)
	for i in range(objects.size()-1,-1,-1):
		var o:Dictionary=objects[i];var k:String=o.kind
		if k=="clear" and mission_id in ["M04","M14"]:o.reveal=2.0
		if k=="gate" and mission_id=="M08":o.reveal=2.0
		if pilot.distance_to(o.pos)>radius:continue
		if k=="hazard":
			objects.remove_at(i);feedback.add(&"break",o.pos,MINT);score+=15
		elif k=="raider":
			disable_field_shooter(o);objects.remove_at(i)
		elif k=="clear" or k=="escort_gate":
			objects.remove_at(i);count_goal(o.pos,"回声拦截")
		elif k=="chain":
			objects.remove_at(i);chain_hit(o)
		elif k=="boss_seal" and expanded:
			objects.remove_at(i);count_goal(o.pos,"解除光印")
	if clock_cleared():return
	tell("回声扩散",0.65);queue_redraw()

func chain_hit(o:Dictionary)->void:
	var key:int=o.src
	if not chain_deadlines.has(key):
		chain_deadlines[key]=t+2.0
		feedback.add(&"chip",o.pos,AMBER);tell("同形连锁 · 2 秒",0.8)
	elif t<=float(chain_deadlines[key])+0.00001:
		chain_deadlines.erase(key);count_goal(o.pos,"同形连锁")
	else:
		chain_deadlines.erase(key);tell("连锁已过时 · 等下一对",0.75)

func clock_cleared()->bool:
	if not running or drill_form>=0 or mission_id!="M20" or mode()!="boss_seal" or phase_count<phase_goal:return false
	phase_log.append({"name":phase_info["name"],"objective":mode(),"done":phase_count,"required":phase_goal})
	end_run(true,"第四枚光印熄灭，钟楼归零。");return true

func damage(cause:String="impact",source:Dictionary={})->void:
	if invuln>0:return
	var form:=int(source.get("source_spell",-1))
	var model:=str(source.get("source_model",source.get("model","")))
	var title:=""
	var names:=form_names(mission_id)
	if form>=0 and form<names.size():title=str(names[form])
	elif cause=="hazard":title="航道障碍"
	elif cause=="contact":title="敌机碰撞" if mode()!="escort_gate" else "拦截目标碰撞"
	elif cause=="bullet":title=RoutePatterns.title(mission_id) if expanded else str(EnemyPatterns.TITLES.get(model,"敌方弹幕"))
	else:title="碰撞"
	last_hit={"phase":phase_index,"form":form,"model":model,"title":title,"type":cause,"at":snappedf(sortie_elapsed,0.1)}
	hp-=1;hits+=1;invuln=1.15;feedback.add(&"shield",pilot,CORAL);cue.emit("hurt");tell("护盾受损",0.9)
	if hp<=0:end_run(false,"护盾耗尽。看机心穿过弹隙，或用回声清除近弹。")

func escort_lost()->void:
	escort_hp-=1;cue.emit("hurt");tell("护航编队被突破",0.95)
	if escort_hp<=0:end_run(false,"护航耐久耗尽：优先对准感叹号目标，或靠近后使用回声。")

func count_goal(p:Vector2,label:String)->void:
	var s:=100
	if phase_count>=phase_goal:s=40
	phase_count+=1;score+=s
	if mode() in ["light","handoff"]:feedback.add(&"relay",p,MINT)
	elif mode() in ["clear","escort_gate","boss_seal"]:feedback.add(&"break",p,AMBER)
	else:feedback.add(&"pick",p,MINT)
	if phase_count==phase_goal:
		if mission_id in ["M07","M08"] and drill_phase<0:
			exit_pos=Vector2(32 if pilot.x>=180 else 328,237)
			tell("边门已开 · 留下可继续冲分",1.8)
		else:tell("本段达标 · 继续冲分",0.95)
		cue.emit("phase")
	else:tell(label+"  +"+str(s),0.65);cue.emit("pick")

func end_run(win:bool,reason:String)->void:
	if not running:return
	running=false;held=false;drag_id=-100
	if win:score+=250+hp*50
	cue.emit("win" if win else "hurt");refresh_art();queue_redraw()
	finished.emit({"win":win,"score":score,"hits":hits,"seal":seal,"reason":reason,"mission_id":mission_id,
		"last_hit":last_hit.duplicate(),"phase_count":phase_count,"phase_goal":phase_goal,"phase_log":phase_log.duplicate(true),"elapsed":sortie_elapsed,"escort_hp":escort_hp,"phase_index":phase_index,
		"grazes":grazes,"echo_boosts":echo_boosts})

func tell(s:String,seconds:float)->void:
	alert=s;alert_time=seconds

func lbl(at:Vector2,s:String,size_px:int,col:Color=WHITE,w:float=-1.0,align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(cjk,at,s,align,w,size_px,col)

func polygon_ring(center:Vector2,n:int,r:float,angle:float,col:Color,width:float=2.0)->void:
	var pts:=PackedVector2Array()
	for j in n+1:pts.append(center+Vector2.from_angle(angle+TAU*j/n)*r)
	draw_polyline(pts,col,width,true)

func _draw()->void:
	if mission_id=="" or phase_info.is_empty():return
	# All decorative feedback is underneath live rounds, warnings and controls.
	if echo_this_phase:feedback.draw_echo(self,pulse_at,pulse_ring,135 if has_magnet else 107)
	feedback.draw_events(self,pilot)
	if invuln>0:
		draw_arc(pilot,23,0,TAU,28,Color(CORAL,0.50 if visual_fx_low else 0.56+0.12*sin(t*12)),1.6,true)
	var escort:=escort_pos()
	if escort.y>0 and (mode()=="light" or mode()=="handoff"):
		if expanded and mode()=="light":
			polygon_ring(escort,6,16,PI/6,DARK,5);polygon_ring(escort,6,14,PI/6,MINT,2)
			draw_circle(escort,5,WHITE if carried else DIM)
		draw_arc(escort,33,0,TAU,36,Color(MINT,0.42 if not carried else 0.93),2.1,true)
		if carried:
			draw_dashed_line(pilot,escort,Color(MINT,0.7),1.0,7.0)
			lbl(escort+Vector2(-29,-41),"交付光圈",12,MINT)
		if transfer>0:draw_arc(escort,36,-PI/2,-PI/2+TAU*clampf(transfer/(0.60 if expanded else (0.35 if has_boat else 0.55)),0,1),32,AMBER,3.0,true)
	if exit_available():
		var p:=exit_pos
		draw_circle(p,18,Color(DARK,0.86))
		draw_arc(p,17,0,TAU,24,MINT,1.5,true)
		if gate_dwell>0:draw_arc(p,20,-PI/2,-PI/2+TAU*minf(1,gate_dwell/.32),24,AMBER,2.5,true)
		draw_polyline(PackedVector2Array([p+Vector2(-6,4),p+Vector2(0,-3),p+Vector2(6,4)]),MINT,2.5,true)
		lbl(p+Vector2(-29,32),"转场门",11,MINT,58,HORIZONTAL_ALIGNMENT_CENTER)
	draw_curtain()
	for o in objects:draw_object(o)
	for q in shots:
		var p:Vector2=q.pos
		draw_line(p,p-Vector2(q.vel).normalized()*10,AMBER if q.side else MINT,2.5,true)
	if carried:
		polygon_ring(pilot+Vector2(19,-15),4,6,0,MINT,2.5)
	if paint:
		for j in 4:
			draw_line(pilot+Vector2(-4,19+j*5),pilot+Vector2(4,19+j*5),Color(0.84,0.57,0.98,0.82-float(j)*0.16),1.5)
	if Input.is_key_pressed(KEY_SHIFT):draw_arc(pilot,7.5,0,TAU,24,Color(MINT,0.8),1.0,true)
	draw_circle(pilot,4.2,DARK)
	draw_circle(pilot,2.3,MINT)
	# Instruments occupy fixed strips, not the flight field.
	draw_rect(Rect2(0,0,360,89),DARK)
	draw_rect(Rect2(0,87,360,2),Color("#37616a"))
	lbl(Vector2(13,17),"%s  /  幽灵蜂巢" % mission_id,10,MINT)
	lbl(Vector2(12,43),("演练 · " if drill_phase>=0 else "")+str(mission.get("name","")),21,WHITE)
	var seconds:=ceili(maxf(0,float(mission.get("duration_s",0))-t))
	if drill_phase>=0:seconds=ceili(maxf(0.0,(form_span() if drill_form>=0 else section_duration())-time_in_phase))
	lbl(Vector2(228,38),"%02d:%02d"%[int(seconds/60),seconds%60],19,WHITE,69,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(PAUSE_RECT,Color("#24434e"))
	draw_rect(Rect2(324,19,4,15),DIM);draw_rect(Rect2(334,19,4,15),DIM)
	lbl(Vector2(13,66),"%d/3  %s" % [phase_index+1,phase_info.get("name","")],13,WHITE)
	lbl(Vector2(209,66),"单式 / 生存" if drill_form>=0 else "%s  %02d / %02d"%["达标" if phase_count>=phase_goal else "目标",mini(99,phase_count),phase_goal],12,MINT if phase_count>=phase_goal else AMBER,137,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 3:
		var start:=13.0+i*113.0
		draw_rect(Rect2(start,76,108,3),Color("#36515a"))
		var pc:=1.0 if i<phase_index else (clampf(time_in_phase/section_duration(),0.0,1.0) if i==phase_index else 0.0)
		if pc>0:draw_rect(Rect2(start,76,108*pc,3),MINT)
	# Always show the action verb, rather than relying on a transient tutorial popup.
	draw_rect(Rect2(8,95,198,23),Color(DARK,0.86))
	var verb:String=VERBS.get(mode(),"完成任务")
	if expanded and mode()=="light":verb="拾取信标，送回六边灯座"
	if expanded and mode()=="boss_seal":verb="射击亮印三次，或贴近放回声"
	if drill_form>=0:verb="单招演练 · 存活至倒计时结束"
	if exit_available():verb="进边门停半拍转场 / 留场冲分"
	lbl(Vector2(14,111),verb,12,MINT)
	if boss_spell>=0:
		draw_rect(Rect2(204,95,148,23),Color(DARK,0.93))
		var form_hint:String=(str(CHAPTER_FORMS[mission_id][boss_spell])+" · "+str(BossScore.HINTS[mission_id][boss_spell])) if expanded else (str(BOSS_FORMS[boss_spell])+" · "+str(BOSS_HINTS[boss_spell]))
		lbl(Vector2(208,111),form_hint,12,ROUND_LILAC,140,HORIZONTAL_ALIGNMENT_CENTER)
	if mission.get("escort_enabled",false):
		draw_rect(Rect2(263,95,89,23),Color(DARK,0.86));lbl(Vector2(270,111),"护航盾  %d"%escort_hp,11,AMBER)
	if alert_time>0:
		draw_rect(Rect2(8,517,178,24),Color(DARK,0.82));lbl(Vector2(14,534),alert,12,WHITE)
	draw_rect(Rect2(0,550,360,90),DARK)
	draw_rect(Rect2(0,550,360,1),Color("#41646b"))
	lbl(Vector2(12,569),"SHIELD   /   SCORE",9,DIM)
	for i in 3:draw_rect(Rect2(13+i*16,576,12,5),MINT if i<hp else Color("#41515a"))
	var graze_text:="擦弹 %d/%d"%[phase_grazes,GRAZE_GOAL]
	if phase_grazes==GRAZE_GOAL:graze_text="回声预充就绪" if echo_banked else "本段加速已用"
	lbl(Vector2(68,582),graze_text,11,MINT if phase_grazes==GRAZE_GOAL else DIM,109,HORIZONTAL_ALIGNMENT_RIGHT)
	lbl(Vector2(12,606),"%06d"%score,18,WHITE)
	var support:="制式直射"
	if has_magnet:support="吸标支援"
	if has_spread:support="扇形支援"
	if has_boat:support="护航支援"
	if has_scan:support="显影支援"
	lbl(Vector2(12,625),lead+"   /   "+support,10,DIM)
	var available:=pulse_left<0.01
	draw_rect(PULSE_RECT,MINT if available else Color("#2c4b54"))
	lbl(Vector2(PULSE_RECT.position.x,586),"回声脉冲" if available else "脉冲充能",17,DARK if available else DIM,PULSE_RECT.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	lbl(Vector2(PULSE_RECT.position.x,608),"就绪   /   SPACE" if available else "%.1f 秒"%pulse_left,11,INK if available else MINT,PULSE_RECT.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	if held:
		draw_rect(Rect2(0,0,360,640),Color(0.015,0.07,0.10,0.87))
		lbl(Vector2(0,222),"航线暂停",26,WHITE,360,HORIZONTAL_ALIGNMENT_CENTER)
		lbl(Vector2(0,248),"计时、护盾与阶段目标均已冻结",12,DIM,360,HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(RESUME_RECT,MINT);lbl(Vector2(67,328),"继续飞行",18,DARK,226,HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(EXIT_RECT,Color("#2e4852"));lbl(Vector2(67,395),"结束本次演练" if drill_phase>=0 else "放弃并返回选关",15,WHITE,226,HORIZONTAL_ALIGNMENT_CENTER)

func draw_object(o:Dictionary)->void:
	var p:Vector2=o.pos;var k:String=o.kind
	if o.has("alt_x"):
		var other:=Vector2(o.alt_x,p.y)
		if k=="beacon":polygon_ring(other,4,9,0,DARK,5);polygon_ring(other,4,9,0,MINT,2.3);draw_circle(other,2,WHITE)
		else:
			for s in [-1,1]:
				draw_line(other+Vector2(s*24,-9),other+Vector2(s*24,9),WHITE,2.4)
			draw_dashed_line(other-Vector2(22,0),other+Vector2(22,0),MINT,1,6)
	match k:
		"gate":
			if mission_id=="M08" and float(o.get("reveal",0))<=0:
				var ghost:=Vector2(65 if p.x>180 else 295,p.y-10)
				for s in [-1,1]:draw_dashed_line(ghost+Vector2(24*s,-10),ghost+Vector2(24*s,8),Color(DIM,.38),1,3)
			# Only the center gap counts; these cyan gateposts are never a damage wall.
			for sign_dir in [-1,1]:
				var x:float=p.x+sign_dir*35
				draw_line(Vector2(x,p.y-10),Vector2(x,p.y+8),DARK,5)
				draw_line(Vector2(x,p.y-10),Vector2(x,p.y+8),WHITE,2)
				draw_line(Vector2(x,p.y-8),Vector2(x+sign_dir*9,p.y-8),MINT,3)
			draw_dashed_line(p+Vector2(-30,0),p+Vector2(30,0),Color(MINT,0.55),1.0,6.0)
			if mission_id=="M02" and phase_index==1:
				var future_x:=float(o.offset)+sin((float(o.age)+0.36)*1.6+float(o.src))*31.0
				var ahead:=Vector2(future_x,p.y+28)
				draw_dashed_line(p,ahead,Color(WHITE,0.62),1,4)
				draw_line(ahead-Vector2(4,0),ahead+Vector2(4,0),Color(WHITE,0.83),1.8)
		"beacon","light","handoff":
			polygon_ring(p,4,10,0,DARK,5);polygon_ring(p,4,9,0,MINT,2.3)
			draw_circle(p,2.3,WHITE)
			if k!="beacon":draw_line(p+Vector2(-4,13),p+Vector2(4,13),MINT,2)
		"clear","escort_gate","raider":
			var col:=CORAL if illuminated(o) else Color("#7e96a4")
			var charge:=1.0-clampf(float(o.shot_wait)/0.55,0.0,1.0)
			if expanded and charge>0.0 and illuminated(o) and p.y<365 and p.distance_squared_to(pilot)>70.0*70.0:
				# Short muzzle glints preview three actual launch directions without laying
				# a second, fake projectile field over gates, the player or the objectives.
				var forecast:Array=o.route_shots
				for sample in 3:
					var shot:Vector3=forecast[roundi((forecast.size()-1)*sample*.50)]
					var axis:=Vector2(shot.x,shot.y).normalized()
					var start:=p+Vector2(shot.z,0)+axis*17.0
					var tip:=start+axis*(3.0+5.0*charge)
					draw_line(start,tip,DARK,3.0);draw_line(start,tip,Color(AMBER,.62+.32*charge),1.4)
			EnemyArt.draw_unit(self,str(o.model),p,charge,not illuminated(o))
			if k=="raider":return # Optional reinforcements never wear an objective bracket.
			for dx in [-1,1]:
				draw_line(p+Vector2(dx*16,-12),p+Vector2(dx*16,-3),col,2)
				draw_line(p+Vector2(dx*16,-12),p+Vector2(dx*10,-12),col,2)
			if k=="escort_gate":lbl(p+Vector2(-3,-17),"!",13,AMBER)
			elif mission_id=="M04":draw_arc(p,18,-PI*0.7,-PI*0.3,10,col,2.0,true)
		"chain":
			var live:bool=chain_deadlines.has(o.src) and float(chain_deadlines[o.src])>=t
			var col:Color=[MINT,AMBER,ROUND_LILAC][int(o.src)%3]
			polygon_ring(p,int(o.shape),11,-PI/2,DARK,5);polygon_ring(p,int(o.shape),10,-PI/2,col,2.4)
			draw_circle(p,2.1,WHITE)
			if live:draw_arc(p,16,-PI/2,-PI/2+TAU*clampf((float(chain_deadlines[o.src])-t)/2,0,1),24,col,2,true)
		"boss_seal":
			var shape:int=o.get("shape",6)
			if shape>0:polygon_ring(p,shape,15,PI/6,DARK,5);polygon_ring(p,shape,14,PI/6,AMBER,2.6)
			else:draw_arc(p,14,0,TAU,24,DARK,5,true);draw_arc(p,14,0,TAU,24,AMBER,2.6,true)
			draw_circle(p,3+sin(t*6),AMBER)
		"hazard":
			if float(o.age)<0.78:
				draw_dashed_line(p,p+Vector2(0,92),Color(CORAL,0.58),1,6);lbl(p+Vector2(-3,3),"!",14,CORAL)
			else:
				polygon_ring(p,8,9,PI/8,DARK,5)
				polygon_ring(p,8,8,PI/8,CORAL,2.7)
				draw_circle(p,2.3,AMBER)
		"seal":
			var v:=PackedVector2Array()
			for i in 11:v.append(p+Vector2.from_angle(-PI/2+PI*i/5)*(11.0 if i%2==0 else 5.0))
			draw_polyline(v,DARK,5,true);draw_polyline(v,AMBER,2.6,true)

