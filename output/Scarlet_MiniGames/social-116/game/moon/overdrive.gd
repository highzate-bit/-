extends "res://battle.gd"

# Reuse the campaign's fixed-step driver, input ownership, feedback and sound bus.
# This journey_mode never starts a campaign run and never settles its rewards.
const Ink = preload("res://moon/moon_ink.gd")
const SKY = preload("res://moon/sky.gdshader")
const SPELLS := ["纸蝶","潮灯","黑日"]
const ATTACKS := ["蝶丝翻结","珠帘滴漏","三曜钩月"]
const HINTS := ["绕过蝶丝交点，金线亮时侧移","从两帘相交处穿出，留意中路红穗","等弯钩展开再穿行，金线亮时让开"]
const VITAL := [650,740,865]
const LIMIT := 32.0
const HARD_LIMIT := 520
const FOCUS_SPEED := 97.0
const NORMAL_SPEED := 375.0
const REFILL := 24
const SHOT_STEPS:=[0,18,50,100]
const SHOT_NAMES:=["双羽","分翎","叠翼","穿云"]
enum Ship { SWALLOW, STAR }
const SHIPS:=["纸燕","星槎"]
const STAR_NAMES:=["引星","分光","列宿","贯辰"]
const SWALLOW_CARD:=Rect2(44,547,133,51)
const STAR_CARD:=Rect2(183,547,133,51)
const ATLAS_SHIP:=Rect2(24,580,312,34)
var ship:=Ship.SWALLOW

func power_name()->String:
	return (STAR_NAMES if ship==Ship.STAR else SHOT_NAMES)[shot_level-1]

var shot_xp:=0
var shot_level:int:
	get:return SHOT_STEPS.bsearch(shot_xp,false)
var shot_flash:=0.
var practice_level:=SHOT_STEPS.size()
signal settings_requested
const PRIMARY := Rect2(36,417,288,58)
const SECONDARY := Rect2(44,485,132,43)
const SETTINGS := Rect2(184,485,132,43)
const LEVEL := Rect2(44,365,272,40)
const BACK := Rect2(65,486,230,43)
const CONTINUE := Rect2(56,287,248,53)
const RETRY := Rect2(66,350,228,41)
const TITLE := Rect2(66,401,228,41)
const BOMB := Rect2(238,573,111,58)
const STOP := Rect2(311,7,44,44)
enum View { COVER, PLAY, RESULT, ATLAS, LOG, RESTART }
enum Mode { JOURNEY, DUEL, RUSH, MID }
enum Leg { OUTWARD, SENTINEL, INWARD, FINAL }
const Sentinel=preload("res://moon/sentinel.gd")
const Book=preload("res://moon/stagebook.gd")
const Guardian=preload("res://moon/guardian.gd")
const River=preload("res://moon/river.gd")
const ATLAS:=Rect2(44,282,136,39)
const VOLUMES:=Rect2(24,102,312,38)
const ROWS:=Rect2(24,182,312,275)
const SAIL:=Rect2(24,473,128,47)
const SPAR:=Rect2(158,473,86,47)
const DUEL:=Rect2(250,473,86,47)
const RUSH_BTN:=Rect2(24,531,152,41)
const EXIT_BOOK:=Rect2(183,531,153,41)
const LIFE_CAP:=5
var loot:=preload("res://moon/loot.gd").new()
var river:=River.new()
var journey_mode:=Mode.JOURNEY
var chosen:=0
var from_stage:=0
var leg:=Leg.OUTWARD
var stage_elapsed:=0.
var road:bool:
	get:return leg==Leg.OUTWARD or leg==Leg.INWARD
var middle:bool:
	get:return leg==Leg.SENTINEL
var practice:bool:
	get:return journey_mode==Mode.DUEL or journey_mode==Mode.MID
const Stroke=preload("res://moon/stroke.gd")
const Finale=preload("res://moon/finale.gd")
var second:=false
var third:=false
var form_banner:=0.
var select_final:=false
var training_final:=false
func practice_label()->String:
	if training_final:return "终式"
	return "二式" if training_tail else "完整"

var view := View.COVER
var ink := Ink.new()
var sky := ShaderMaterial.new()
var focused := false
var expert := false
var best := ConfigFile.new()
var boss_hp := 0
var wave := 0
var next_aim := 0.0
var aim_delay := 0.0
var aim_pos := Vector2.ZERO
var bombs := 2
var charge := 0
var combo := 0
var captured := 0
var clean := true
var win := false
var flash := 0.0
var flash_at := Vector2.ZERO
var break_light := 0.0
var skim_cd := 0.0
var volley_id := 0
var trails: Array[Vector2] = []
var motes: Array[Dictionary] = []
var mouse := Vector2(-1,-1)
var prev_result := ""
var graze_flash := 0.0
var result_age := 0.0
var record := false

const Folio=preload("res://moon/folio.gd")
const SEGMENTS:=["前段","中首领","后段","关底"]
const JOURNAL:=Rect2(186,282,130,39)
const FRESH:=Rect2(237,420,79,52)
const PRACTICE_SWITCH:=Rect2(24,149,201,32)
const POWER_SWITCH:=Rect2(229,149,107,32)
const LOG_BACK:=Rect2(24,560,135,44)
const LOG_TRY:=Rect2(165,560,171,44)
const VISION:=Rect2(66,213,228,40)
const REVIEW_BTN:=Rect2(66,538,228,42)
const Review:=preload("res://moon/review.gd")
var review:=Review.new()
var reviewing:=false
var folio:=Folio.new()
var fx:=preload("res://moon/polish_fx.gd").new()
var tracked:=false
var resuming:=false
var training_tail:=false
var select_tail:=false
var clarity:=false
var start_score:=0
var start_hits:=0
var start_grazes:=0
var stage_pulses:=0
var stage_kills:=0
var mid_down:=false
var recap:Dictionary={}
var marker:Dictionary:
	get:return folio.bookmark(difficulty())
var recoverable:bool:
	get:return tracked and not marker.is_empty()

# Touch controls also work when no ad unit is configured.
const MiniService=preload("res://moon/mini_service.gd")
signal mini_insets(top:float,bottom:float)
var mini_host:MiniService
const Social=preload("res://moon/social.gd")
var social:Social
var ranked_best:=0

func sync_best(current:int=0)->void:
	if mini_host==null or not mini_host.has_rank:return
	var old:=int(best.get_value("friends","journey",0))
	ranked_best=maxi(ranked_best,maxi(old,current))
	for category in ["normal","expert","normal_star","expert_star"]:
		ranked_best=maxi(ranked_best,int(best.get_value("score","journey17_0_"+category,0)))
	if ranked_best>old:
		best.set_value("friends","journey",ranked_best)
		if best.save("user://moon_scores.cfg")!=OK:push_warning("Friend score not persisted")
	if ranked_best>0:mini_host.host.submitScore(ranked_best)

func can_start()->bool:
	if mini_host==null or not mini_host.wechat:return true
	if social.visible:return false
	if mini_host.spend():return true
	if view==View.PLAY:set_hold(true)
	social.energy()
	return false

var mini_top:=-1.
var mini_bottom:=-1.
var side_panel:=false
var side_wait:=false
var side_message:=""
var side_owned:=false
const SIDE_BUTTON:=Rect2(44,601,272,38)

func attach_mini(host:Object)->void:
	if is_instance_valid(social):
		remove_child(social)
		social.queue_free()
	mini_host=MiniService.new(host)
	mini_host.poll()
	social=Social.new(mini_host)
	add_child(social)
	ads=mini_host
	side_owned=bool(folio.data.get_value("book","return_title",false))

func poll_mini()->void:
	mini_host.poll()
	if mini_top!=mini_host.top or mini_bottom!=mini_host.bottom:
		mini_top=mini_host.top
		mini_bottom=mini_host.bottom
		mini_insets.emit(mini_top,mini_bottom)
	if not mini_host.visible or mini_host.paused:set_hold(true)
	if not mini_host.side_available or view!=View.COVER or side_owned:
		side_wait=false
		side_panel=false
	elif side_wait and mini_host.visible and (mini_host.from_side or mini_host.side_error!=""):
		side_wait=false
		side_panel=true
		side_message="" if mini_host.from_side else "暂时无法跳转，请重试"

func side_input(key:int,at:Vector2)->void:
	if key==KEY_ESCAPE or RETRY.has_point(at):
		side_panel=false
	elif CONTINUE.has_point(at):
		if mini_host.from_side:
			# Only the saved title changes. No change to game balance or records.
			folio.data.set_value("book","return_title",true)
			folio.flush()
			if folio.saved:
				side_owned=true
				side_panel=false
				cue.emit("pick")
			else:
				folio.data.erase_section_key("book","return_title")
				side_message="存档失败，请重试"
		else:
			side_panel=false
			side_wait=mini_host.go_sidebar()
			if not side_wait:
				side_panel=true
				side_message="暂时无法跳转，请重试"
	_hover()
	queue_redraw()


const OFFER:=Rect2(44,583,272,52)
const POLICY:=Rect2(44,600,272,40)
const FOCUS_BTN:=Rect2(110,570,61,62)
var ads:Object
var ad_pending:=false
var ad_wait:=0.
var ad_hint:=""
var ad_hint_left:=0.
var assisted:=false
var aided_stage:=-1
var touch_focus:=false
var prior_mute:=false

func reward_slot()->bool:
	# The WeChat ad is a play credit, never a simultaneous bomb/retry reward.
	if mini_host!=null and mini_host.wechat:return false
	if mini_host!=null and not (mini_host.readyForReward() or ad_pending or ad_hint_left>0.):return false
	return ads!=null and view==View.RESULT and not win and not reviewing and recoverable \
		and journey_mode==Mode.JOURNEY and marker.stage==phase_index and marker.leg==leg \
		and aided_stage!=phase_index and int(marker.bombs)<3

func request_echo()->void:
	if ad_pending or ad_hint_left>0. or not reward_slot() or not ads.readyForReward():return
	ad_pending=true
	ad_wait=0.
	ad_hint_left=0.
	prior_mute=AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0,true)
	ads.presentReward()

func poll_reward(dt:float)->void:
	# Providers only report earned on confirmed, completed playback.
	var outcome:String=ads.takeResult()
	ad_wait+=dt
	if outcome=="" and ad_wait<120.:return
	var eligible:=reward_slot()
	ad_pending=false
	AudioServer.set_bus_mute(0,prior_mute)
	if outcome=="earned" and eligible:
		continue_run()
		assisted=true
		aided_stage=phase_index
		# Commit the spent slot, never the bonus: another free retry cannot duplicate it.
		var save:=marker.duplicate()
		save.assisted=true
		save.aided_stage=aided_stage
		folio.data.set_value("routes",difficulty(),save)
		folio.flush()
		bombs=mini(3,bombs+1)
		cue.emit("pick")
	else:
		ad_hint="未看完，不消耗次数" if outcome=="closed" else "广告暂不可用，可免费重试"
		ad_hint_left=3.
		result_age=0.
	queue_redraw()

func _exit_tree()->void:
	if ad_pending:AudioServer.set_bus_mute(0,prior_mute)



func embark()->void:
	if marker.is_empty():start_run(Mode.JOURNEY,0,true)
	else:continue_run()

func continue_run()->void:
	var save:=marker
	if save.is_empty():return
	resuming=true
	if not start_run(Mode.JOURNEY,save.stage,true):
		resuming=false
		return
	from_stage=0 # Title journeys keep the full-run record even after a later checkpoint.
	folio.restore(self,save)
	if save.leg==Leg.OUTWARD or save.leg==Leg.INWARD:start_road(save.leg==Leg.INWARD)
	else:start_spell(save.stage,save.leg==Leg.SENTINEL)
	resuming=false
	cue.emit("continue_run")

func logbook()->void:
	chosen=phase_index if view==View.RESULT else clampi(int(best.get_value("checkpoint",difficulty(),0)),0,19)
	if view==View.COVER and not folio.record_for(difficulty(),posmod(chosen-1,20)).is_empty():
		chosen=posmod(chosen-1,20)
	view=View.LOG
	_hover()
	cue.emit("tap")
	queue_redraw()

func page_turn(key:int,at:Vector2)->bool:
	if key in [KEY_LEFT,KEY_A]:chosen=posmod(chosen-5,20)
	elif key in [KEY_RIGHT,KEY_D]:chosen=posmod(chosen+5,20)
	elif key in [KEY_UP,KEY_W]:chosen=posmod(chosen-1,20)
	elif key in [KEY_DOWN,KEY_S]:chosen=posmod(chosen+1,20)
	elif VOLUMES.has_point(at):chosen=5*floori((at.x-24.)/78.)+chosen%5
	elif ROWS.has_point(at):chosen=chosen/5*5+floori((at.y-ROWS.position.y)/(ROWS.size.y/5.))
	else:return false
	return true

func log_input(key:int,at:Vector2)->bool:
	if key in [KEY_ESCAPE,KEY_J] or LOG_BACK.has_point(at):to_title()
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_TAB,KEY_Z] or LOG_TRY.has_point(at):
		var page:=chosen
		open_atlas()
		chosen=page;phase_index=page
	elif page_turn(key,at):cue.emit("tap")
	else:return false
	queue_redraw()
	return true

func change_clarity()->void:
	clarity=not clarity
	folio.data.set_value("book","clarity",clarity)
	folio.flush()
	cue.emit("tap")
	queue_redraw()

func earn_feathers(amount:int)->void:
	# One cumulative value for all four tiers, independent of the echo meter.
	if practice or shot_xp>=SHOT_STEPS.back():return
	var prior:=shot_level
	shot_xp=mini(shot_xp+amount,SHOT_STEPS.back())
	if shot_level>prior:
		shot_flash=1.65
		cue.emit("pick")

func defeat_enemy(p:Vector2,elite:bool,drop:int=-1)->void:
	stage_kills+=1
	if drop>=0 and road and journey_mode==Mode.JOURNEY:loot.release(p,drop)
	fx.shatter(p,1 if elite else 0)
	cue.emit("elite" if elite else "fold")

func _ready()->void:
	if Engine.has_singleton("ScarletAds"):
		ads=Engine.get_singleton("ScarletAds")
		ads.beginConsent()
	elif OS.has_feature("web"):
		attach_mini(JavaScriptBridge.get_interface("ScarletHost"))
	elif ProjectSettings.get_setting("scarlet/mini_preview",false):
		attach_mini(null)
	ship=Ship.STAR if folio.data.get_value("book","ship",0)==Ship.STAR else Ship.SWALLOW
	clarity=bool(folio.data.get_value("book","clarity",false))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var surface:=ColorRect.new()
	sky.shader=SKY
	surface.material=sky
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.show_behind_parent=true
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	best.load("user://moon_scores.cfg")
	sync_best()
	to_title()

# Keep the original keys intact. The second craft has its own routes, book
# and all score categories, including boss practice and rush.
func difficulty()->String:
	return ("expert" if expert else "normal")+("_star" if ship==Ship.STAR else "")

func select_ship(id:int)->void:
	if id==ship or view not in [View.COVER,View.ATLAS]:return
	ship=id
	folio.data.set_value("book","ship",ship)
	folio.flush()
	cue.emit("tap")
	queue_redraw()

func score_key()->String:
	if journey_mode==Mode.RUSH:return difficulty()
	if practice:
		# Level 1 is identical to the previous version. Keep those records.
		var category:=difficulty()+("_lv%d"%shot_level if shot_level>1 else "")
		if training_final:return "final19_%d_"%from_stage+category
		if training_tail:return "tail_%d_%d_"%[journey_mode,from_stage]+category
		if middle:return "mid_%d_"%from_stage+category
		return "duel17_%d_"%from_stage+category
	return "journey17_%d_"%(0 if view==View.COVER else from_stage)+difficulty()+("_aid" if assisted and view in [View.RESULT,View.PLAY] else "")

func best_score()->int:
	return int(best.get_value("score",score_key(),0))

func beaten(n:int)->bool:
	return (int(best.get_value("clears",difficulty(),0)) & (1<<n))!=0

func max_health()->int:
	if middle:return Book.mid_health(phase_index)
	return VITAL[phase_index] if journey_mode==Mode.RUSH else Book.health(phase_index)

func time_limit()->float:
	if road:return Book.duration(river.scorecard.size())
	if middle:return Book.mid_limit(phase_index)
	return LIMIT if journey_mode==Mode.RUSH else Book.limit(phase_index)

func guardian_name()->String:
	if middle or leg==Leg.OUTWARD:return Book.STAGES[phase_index].mid
	return SPELLS[phase_index] if journey_mode==Mode.RUSH else Book.STAGES[phase_index].boss

func shot_name()->String:
	if journey_mode==Mode.RUSH:return ATTACKS[phase_index]
	var level:Dictionary=Book.STAGES[phase_index]
	if middle:return level.mid_second if second else level.mid_first
	if third:return Finale.NAMES[phase_index]
	return level.second if second else level.first

func hint()->String:
	if middle or leg==Leg.OUTWARD:return Book.STAGES[phase_index].mid_hint
	if third:return Finale.HINTS[phase_index]
	if second:return Finale.SECOND[phase_index]
	return HINTS[phase_index] if journey_mode==Mode.RUSH else Book.STAGES[phase_index].hint

func music(frozen:bool)->void:
	soundtrack_state.emit(phase_index+2 if journey_mode==Mode.RUSH else 1+phase_index/5,not road,frozen)

func open_atlas()->void:
	chosen=phase_index if view==View.RESULT else clampi(int(best.get_value("checkpoint",difficulty(),0)),0,19)
	select_tail=false;select_final=false;third=false
	view=View.ATLAS;leg=Leg.FINAL;phase_index=chosen;journey_mode=Mode.JOURNEY;second=false
	_hover()
	cue.emit("tap")
	queue_redraw()

func atlas_input(key:int,at:Vector2)->bool:
	if key==KEY_ESCAPE or key==KEY_TAB or EXIT_BOOK.has_point(at):to_title()
	elif key==KEY_B or RUSH_BTN.has_point(at):start_run(Mode.RUSH)
	elif key==KEY_M or SPAR.has_point(at):start_run(Mode.MID,chosen,false,select_tail)
	elif key==KEY_X or DUEL.has_point(at):start_run(Mode.DUEL,chosen,false,select_tail,select_final)
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_Z] or SAIL.has_point(at):start_run(Mode.JOURNEY,chosen)
	elif key==KEY_L or POWER_SWITCH.has_point(at):
		practice_level=practice_level%SHOT_STEPS.size()+1
	elif key==KEY_Q or PRACTICE_SWITCH.has_point(at):
		if select_final:select_tail=false;select_final=false
		elif select_tail:select_final=true
		else:select_tail=true
	elif not page_turn(key,at):return false
	if view==View.ATLAS:
		phase_index=chosen;cue.emit("tap")
	queue_redraw()
	return true
func to_title()->void:
	loot.reset()
	assisted=false;aided_stage=-1;touch_focus=false
	reviewing=false
	view=View.COVER;journey_mode=Mode.JOURNEY;leg=Leg.FINAL;river.reset()
	_hover()
	t=0;running=false;held=false;drag_id=-100;focused=false
	flash=0;break_light=0;phase_index=0
	soundtrack_state.emit(0,false,false)
	queue_redraw()

func start_stage(n:int)->void:
	phase_index=n
	stage_elapsed=0.
	start_score=score;start_hits=hits;start_grazes=grazes
	stage_kills=0;stage_pulses=0;mid_down=false
	if practice:
		start_spell(n,journey_mode==Mode.MID)
	else:
		start_road(false)

func start_road(after_mid:bool)->void:
	leg=Leg.INWARD if after_mid else Leg.OUTWARD
	second=false;third=false;form_banner=0.;time_in_phase=0.;aim_delay=0.;next_aim=0.;boss_hp=0;wave=0
	var level:Dictionary=Book.STAGES[phase_index]
	river.reset(level.return_waves if after_mid else level.waves,after_mid)
	shots.clear();enemy_bullets.clear()
	if not resuming:
		if after_mid:cue.emit("mid_clear")
		elif not recap.is_empty():cue.emit("perfect_stage" if recap.rank==4 else "stage_clear")
		else:cue.emit("phase")
		folio.checkpoint(self)
	music(false)

func finish_mid()->void:
	cancel_all(boss_pos())
	invuln=maxf(invuln,.75)
	mid_down=boss_hp<=0
	prev_result=guardian_name()+"退去"
	if boss_hp<=0:
		earn_feathers(12)
		var reward:=9000+roundi(maxf(0.,time_limit()-time_in_phase)*500.)
		if clean:reward+=10000
		score+=reward
		if practice and clean:captured+=1
		prev_result="击破"+guardian_name()+"   +%d"%reward
		if not practice:
			if hp<4:hp+=1
			bombs=mini(3,bombs+1)
	if practice:finish_arcade(true)
	else:start_road(true)

func complete_stage()->void:
	if practice:
		finish_arcade(true)
		return
	recap=folio.complete(self)
	if journey_mode==Mode.JOURNEY and from_stage==0 and not assisted:sync_best(score)
	var section:=difficulty()
	var clear_mask:=int(best.get_value("clears",section,0))|(1<<phase_index)
	best.set_value("clears",section,clear_mask)
	best.set_value("checkpoint",section,(phase_index+1)%20)
	if best.save("user://moon_scores.cfg")!=OK:push_warning("Checkpoint not persisted")
	if phase_index==19:
		finish_arcade(true)
		return
	if hp<4:hp=mini(4,hp+(2 if phase_index%5==4 else 1))
	bombs=mini(3,bombs+1)
	start_stage(phase_index+1)

func retry_stage()->void:
	if recoverable:continue_run()
	else:start_run(journey_mode,0 if journey_mode==Mode.RUSH else phase_index,false,training_tail,training_final)

func start_run(which:int=Mode.JOURNEY,n:int=0,autosave:bool=false,tail:bool=false,last_form:bool=false)->bool:
	if not can_start():return false
	assisted=false;aided_stage=-1;touch_focus=false;ad_hint_left=0.
	loot.reset()
	tracked=autosave and which==Mode.JOURNEY
	training_final=last_form and which==Mode.DUEL
	training_tail=training_final or (tail and which in [Mode.DUEL,Mode.MID])
	recap={};fx.reset();review=Review.new();reviewing=false
	journey_mode=which;from_stage=clampi(n,0,19);leg=Leg.FINAL;second=false;river.reset()
	win=false;stage_elapsed=0.

	running=true;held=false;view=View.PLAY
	_hover()
	t=0;sortie_elapsed=0;hp=4;score=0;grazes=0;hits=0;combo=0;record=false
	bombs=2;charge=0;captured=0;invuln=0;skim_cd=0;graze_flash=0;prev_result=""
	pilot=Vector2(180,485);target=pilot;tilt=0;drag_id=-100;focused=false;_drag_pending=false
	shot_xp=SHOT_STEPS[practice_level-1] if practice else 0
	shot_flash=0.
	shot_in=0.02;volley_id=0;pulse_left=0;flash=0;break_light=0
	enemy_bullets.clear();trails.clear();motes.clear();feedback.reset()
	if resuming:phase_index=from_stage
	elif journey_mode==Mode.RUSH:start_spell(0)
	else:start_stage(from_stage)
	queue_redraw()
	return true

func start_spell(n:int,as_mid:bool=false)->void:
	leg=Leg.SENTINEL if as_mid else Leg.FINAL
	second=false;third=false;form_banner=0.;river.pack.clear()
	phase_index=n;time_in_phase=0;wave=0;boss_hp=max_health()
	curtain_wait=0.85;next_aim=3.1;aim_delay=0;clean=true
	shots.clear()
	if training_tail:
		second=true;third=training_final
		var skip:=.5 if middle else (2./3. if third else 1./3.)
		time_in_phase=time_limit()*skip
		boss_hp=ceili(max_health()*(1.-skip));next_aim=2.6
	if not resuming:
		cue.emit("phase")
		folio.checkpoint(self)
	music(false)

func finish_arcade(victory:bool)->void:
	running=false;held=false;win=victory;view=View.RESULT;result_age=0
	_hover()
	drag_id=-100
	if win:score+=hp*10000+bombs*5000
	record=score>best_score()
	if record:
		best.set_value("score",score_key(),score)
		if best.save("user://moon_scores.cfg")!=OK:push_warning("Score only available in this session")
	if journey_mode==Mode.JOURNEY and from_stage==0 and not assisted:sync_best(score)
	soundtrack_state.emit(0,false,false)
	cue.emit("win" if victory else "lose")
	queue_redraw()

func set_hold(value:bool)->void:
	if view!=View.PLAY or held==value:return
	held=value;drag_id=-100;target=pilot;_drag_pending=false
	_hover()
	music(value)
	queue_redraw()

func clamp_player(p:Vector2)->Vector2:
	return p.clamp(Vector2(10,222),Vector2(350,551))

func steer_keys(axis:Vector2,d:float,focus:bool)->void:
	steer_to(pilot+axis.limit_length()*(FOCUS_SPEED if focus else NORMAL_SPEED)*d)

var atlas_link:Rect2:
	get:return Social.ATLAS if mini_host!=null and mini_host.has_rank else ATLAS
var log_link:Rect2:
	get:return Social.LOG if mini_host!=null and mini_host.has_rank else JOURNAL

func _hover()->void:
	var buttons:Array
	if view==View.COVER:buttons=[PRIMARY,SECONDARY,LEVEL,SETTINGS,atlas_link,log_link,SWALLOW_CARD,STAR_CARD]
	elif view==View.LOG:buttons=[VOLUMES,ROWS,LOG_TRY,LOG_BACK]
	elif view==View.RESTART:buttons=[CONTINUE,RETRY]
	elif view==View.ATLAS:buttons=[VOLUMES,ROWS,PRACTICE_SWITCH,POWER_SWITCH,SAIL,SPAR,DUEL,RUSH_BTN,EXIT_BOOK,ATLAS_SHIP]
	elif view==View.RESULT:buttons=[PRIMARY,BACK,atlas_link,log_link]
	elif held:buttons=[CONTINUE,RETRY,TITLE,VISION]
	else:buttons=[STOP,BOMB]
	if view in [View.COVER,View.RESULT] and mini_host!=null:
		if mini_host.has_rank:buttons.append(Social.RANK)
		if view==View.COVER and mini_host.wechat:buttons.append(Social.STAMINA)
	if side_panel:buttons=[CONTINUE,RETRY]
	elif view==View.COVER and mini_host!=null and mini_host.side_available and not side_owned:buttons.append(SIDE_BUTTON)
	if reviewing:buttons=[REVIEW_BTN]
	elif (held or view==View.RESULT) and review.ready:buttons.append(REVIEW_BTN)
	mouse_default_cursor_shape=Control.CURSOR_ARROW
	for rect:Rect2 in buttons:
		if rect.has_point(mouse):
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			break
	if held:queue_redraw()

func _input(raw:InputEvent)->void:
	if not is_visible_in_tree():return
	var vp:=get_viewport()
	if ad_pending or (mini_host!=null and (not mini_host.visible or social.visible)):
		vp.set_input_as_handled()
		return
	var key:=0
	var at:=Vector2(-1,-1)
	if raw is InputEventKey and raw.pressed and not raw.echo:key=raw.keycode
	elif raw is InputEventMouse:
		if raw.device==InputEvent.DEVICE_ID_EMULATION:return
		mouse=make_input_local(raw).position
		_hover()
		if raw is InputEventMouseButton and raw.pressed and raw.button_index==MOUSE_BUTTON_LEFT:at=mouse
	elif raw is InputEventScreenTouch and raw.pressed:at=make_input_local(raw).position
	if side_panel:
		side_input(key,at)
	elif view==View.COVER and mini_host!=null and mini_host.wechat and Social.STAMINA.has_point(at):
		social.energy()
	elif mini_host!=null and view==View.COVER and mini_host.side_available and not side_owned and SIDE_BUTTON.has_point(at):
		side_panel=true
		side_wait=false
		side_message=""
		_hover()
		cue.emit("tap")
		queue_redraw()
	elif mini_host==null and ads!=null and view==View.COVER and POLICY.has_point(at):
		ads.openPrivacy()
	elif result_age>=.45 and OFFER.has_point(at) and reward_slot():request_echo()
	elif reviewing:
		if key in [KEY_V,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER] or REVIEW_BTN.has_point(at):
			reviewing=false;_hover();queue_redraw()
		else:return
	elif review.ready and (view==View.PLAY or (view==View.RESULT and result_age>=.45)) and (key==KEY_V or ((held or view==View.RESULT) and REVIEW_BTN.has_point(at))):
		if view==View.PLAY:set_hold(true)
		review.clock=0.;reviewing=true;_hover();queue_redraw()
	elif key==KEY_F2:change_clarity()
	elif view in [View.COVER,View.ATLAS] and (key==KEY_F or (view==View.ATLAS and ATLAS_SHIP.has_point(at))):
		select_ship(Ship.SWALLOW if ship==Ship.STAR else Ship.STAR)
	elif view==View.COVER and (SWALLOW_CARD.has_point(at) or STAR_CARD.has_point(at)):
		select_ship(Ship.STAR if STAR_CARD.has_point(at) else Ship.SWALLOW)
	elif view==View.LOG:
		if not log_input(key,at):return
	elif view==View.RESTART:
		if key in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER] or CONTINUE.has_point(at):to_title()
		elif key==KEY_N or RETRY.has_point(at):start_run(Mode.JOURNEY,0,true)
		else:return
	elif view==View.ATLAS:
		if not atlas_input(key,at):return
	elif view==View.PLAY:
		if key==KEY_X and not held:pulse()
		elif key==KEY_R and (held or practice):retry_stage()
		elif key==KEY_ESCAPE and held:to_title()
		else:
			super._input(raw)
			return
	else:
		if view==View.RESULT and result_age<0.45:return
		if mini_host!=null and mini_host.has_rank and Social.RANK.has_point(at):
			sync_best()
			social.rank(ranked_best)
		elif key==KEY_J or log_link.has_point(at):logbook()
		elif key==KEY_TAB or atlas_link.has_point(at):open_atlas()
		elif view==View.COVER and not marker.is_empty() and (key==KEY_N or FRESH.has_point(at)):
			view=View.RESTART;_hover();cue.emit("tap")
		elif view==View.COVER and key==KEY_B:start_run(Mode.RUSH)
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_Z,KEY_SPACE,KEY_R] or PRIMARY.has_point(at):
			if view==View.RESULT:
				if win:start_run(journey_mode,from_stage,tracked,training_tail,training_final)
				else:retry_stage()
			else:embark()
		elif view==View.COVER and (key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D] or LEVEL.has_point(at)):
			expert=at.x>=LEVEL.get_center().x if LEVEL.has_point(at) else not expert
			cue.emit("tap")
		elif view==View.COVER and (key==KEY_F1 or SETTINGS.has_point(at)):
			cue.emit("tap")
			settings_requested.emit()
		elif key==KEY_ESCAPE or key==KEY_C or (BACK if view==View.RESULT else SECONDARY).has_point(at):
			cue.emit("tap")
			if view==View.RESULT:to_title()
			else:leave_requested.emit()
		else:return
	vp.set_input_as_handled()

func tap(p:Vector2,finger:int)->void:
	if held:
		if VISION.has_point(p):change_clarity()
		elif CONTINUE.has_point(p):set_hold(false)
		elif RETRY.has_point(p):retry_stage()
		elif TITLE.has_point(p):to_title()
	elif STOP.has_point(p):set_hold(true)
	elif ads!=null and FOCUS_BTN.has_point(p):touch_focus=not touch_focus
	elif BOMB.has_point(p):pulse()
	elif p.y>61 and p.y<565 and drag_id==-100:_begin_drag(p,finger)

func _process(dt:float)->void:
	if mini_host!=null:
		poll_mini()
		if not mini_host.visible:return
		if social.visible:
			queue_redraw()
			return
	if ad_pending:
		poll_reward(dt)
		return
	ad_hint_left=maxf(0.,ad_hint_left-dt)
	if reviewing:
		review.clock+=minf(dt,.08)
		queue_redraw()
		return
	if held:return
	var d:=minf(dt,.08)
	if view!=View.PLAY:
		t+=d;result_age+=d
		if view==View.RESULT and result_age<.58:
			fx.tick(d)
			flash=maxf(0.,flash-d)
			for item in motes:item.age=minf(.48,item.age+d)
		if view==View.ATLAS:time_in_phase+=d
		queue_redraw()
		return
	var slow:=touch_focus or Input.is_key_pressed(KEY_SHIFT)
	if slow and not focused:cue.emit("focus")
	focused=slow
	var axis:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	axis+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if axis.length_squared()>.01:steer_keys(axis,d,focused)
	elif drag_id==-100 and not _drag_pending:target=pilot
	advance(d)

# The renderer and emitter share the same anchors in design units.
func boss_pos()->Vector2:
	if view==View.ATLAS:return Vector2(268,50)
	if road:return river.target_at(pilot) if not river.pack.is_empty() else Vector2(180,135)
	if middle:return Sentinel.center(phase_index,time_in_phase)
	if journey_mode!=Mode.RUSH:return Guardian.center(phase_index,time_in_phase)
	var u:=time_in_phase
	match phase_index:
		0:
			var sweep:=smoothstep(3.6,4.8,u)*sin((u-3.6)*1.64)*29.
			return Vector2(180+sin(u*.82)*23.+sweep,146+9*cos(u*1.34))
		1:
			return Vector2(180+49*sin(u*.65),126+12*cos(u*3.1)+4*sin(u*.84))
		_:
			return Vector2(180,136)

func tentacle(index:int)->Vector2:
	var u:=time_in_phase
	var spread:=46.+7.*sin(u*3.1)
	return boss_pos()+Vector2(index*spread+8.*sin(u*2.3+index),41.+9.*cos(u*2.7+index*1.8))

func satellite(index:int)->Vector2:
	var u:=time_in_phase
	var a:=index*TAU/3.+u*.96+.5*sin(u*1.6)
	return boss_pos()+Vector2(cos(a)*69.,sin(a)*44.)

func sim_tick(d:float)->void:
	t+=d;time_in_phase+=d;sortie_elapsed+=d;stage_elapsed+=d
	var previous:=pilot
	pilot=pilot.move_toward(target,d*(FOCUS_SPEED if focused else 560.0))
	tilt=lerpf(tilt,clampf((pilot.x-previous.x)/(d*NORMAL_SPEED),-1,1),minf(1,d*15))
	trails.push_front(pilot)
	if trails.size()>9:trails.pop_back()
	shot_flash=maxf(0.,shot_flash-d)
	graze_flash=maxf(0,graze_flash-d)
	invuln=maxf(0,invuln-d);pulse_left=maxf(0,pulse_left-d)
	flash=maxf(0,flash-d);break_light=maxf(0,break_light-d);skim_cd=maxf(0,skim_cd-d)
	feedback.advance(d)
	fx.tick(d)
	loot.tick(self,d)
	for i in range(motes.size()-1,-1,-1):
		var m:=motes[i]
		m.age+=d
		if m.age>.48:motes.remove_at(i)
	if road:
		river.tick(self,d)
		if not road or river.warning:return
	shot_in-=d
	if shot_in<=0:
		shot_in+=.08333
		fire()
	move_shots(d)
	if road:
		step_orbs(d,previous)
		return
	form_banner=maxf(0.,form_banner-d)
	if journey_mode!=Mode.RUSH and not third and (not second or not middle):
		var boundary:=.5 if middle else (2./3. if second else 1./3.)
		if boss_hp<=max_health()*(1.-boundary) or time_in_phase>=time_limit()*boundary:
			third=second;second=true;wave=0;next_aim=2.6
			cancel_all(boss_pos());curtain_wait=.78
			form_banner=1.08
			cue.emit("phase")
	if boss_hp<=0 or time_in_phase>=time_limit():
		fx.shatter(boss_pos(),2 if middle else 3,boss_hp<=0)
		if middle:
			finish_mid()
			return
		prev_result="守住时限"
		if boss_hp<=0:
			earn_feathers(18)
			prev_result="完美收取  +35000" if clean else "击破"+guardian_name()
			score+=15000+roundi(maxf(0,time_limit()-time_in_phase)*1000)
			if clean:captured+=1;score+=35000
		cancel_all(boss_pos())
		invuln=maxf(invuln,.75)
		if journey_mode==Mode.RUSH:
			if phase_index==2:finish_arcade(true)
			else:start_spell(phase_index+1)
		else:
			complete_stage()
		return
	if journey_mode==Mode.RUSH:emit_pattern(d)
	elif middle:Sentinel.tick(self,d)
	else:Finale.tick(self,d)
	step_orbs(d,previous)

# Four-beat pattern: always retain the original paired shots and homing feathers.
# Extra quills fan out in flight, then converge when the wings are tucked.
func fire()->void:
	volley_id+=1
	if ship==Ship.STAR:
		star_fire()
		return
	var tier:=shot_level
	var spread:=tier>=2 and volley_id%(2 if tier>=3 else 4)==0
	var crown:=tier==4 and volley_id%4==0
	for side in [-1,1]:
		var a:=pilot+Vector2(side*(4 if focused else 9),-12)
		shots.append({"pos":a,"vel":Vector2(side*(0 if focused else 24),-895),"guided":false,"power":2 if focused else 1})
		if volley_id%2==1:
			var o:=pilot+Vector2(side*(13 if focused else 26),1)
			shots.append({"pos":o,"vel":o.direction_to(boss_pos())*765,"guided":true,"power":2})
		if spread:
			wing_shot(side,11. if focused else 16.,-9. if focused else 153.,-7.)
		if crown:
			wing_shot(side,18. if focused else 24.,-14. if focused else 290.,-1.)
	if crown:
		shots.append({"pos":pilot+Vector2(0,-20),"vel":Vector2(0,-1040),
			"guided":false,"power":2,"quill":2})

func wing_shot(side:int,offset:float,speed_x:float,dy:float)->void:
	shots.append({"pos":pilot+Vector2(side*offset,dy),"vel":Vector2(side*speed_x,-805),
		"guided":false,"power":1,"quill":1})

# The star compass projects vertical rays. A pulse can cross multiple
# bodies, but a large target intersecting two rays only receives one hit.
const RAYS:=[[0.,-29.,29.],[0.,-35.,35.],[0.,-33.,33.,-66.,66.],[0.,-36.,36.,-72.,72.]]
const AXIS:=[0.]
func star_lanes()->Array:
	return AXIS if focused else RAYS[shot_level-1]

func star_radius()->float:
	return 3.+shot_level if focused else 3.

func ray_power(point:Vector2,radius:float,lanes:Array,tier:int)->int:
	if point.y<70. or point.y>pilot.y:return 0
	for offset:float in lanes:
		var x:=pilot.x+offset
		if x<0. or x>360. or absf(point.x-x)>radius:continue
		if focused:return 3+tier
		if offset==0.:return [3,4,4,5][tier-1]
		return [2,2,3,3][tier-1]
	return 0

func star_fire()->void:
	var lanes:=star_lanes()
	var margin:=star_radius()
	var tier:=shot_level
	if road:
		for i in range(river.pack.size()-1,-1,-1):
			var m:Dictionary=river.pack[i]
			var hit:=ray_power(m.pos,margin+(22. if m.elite else 13.),lanes,tier)
			if hit>0:river.damage_at(self,i,hit)
	else:
		var boss:=boss_pos()
		var hit:=ray_power(boss,margin+23.,lanes,tier)
		if hit>0:
			boss_hp-=hit
			score+=2*(30+mini(combo,40))
			feedback.add(&"chip",boss,Color("#eac28a"),-PI/2)
			break_light=.045

func move_shots(d:float)->void:
	if ship==Ship.STAR:return
	var src:=boss_pos()
	for i in range(shots.size()-1,-1,-1):
		var q:Dictionary=shots[i]
		if q.guided:
			var aim:Vector2=river.target_at(q.pos) if road else src
			q.vel=Vector2(q.pos).direction_to(aim)*765
		q.pos+=q.vel*d
		if q.pos.x< -20. or q.pos.x>380.:
			shots.remove_at(i)
		elif road:
			if q.pos.y<40 or river.strike(self,q):shots.remove_at(i)
		elif src.distance_squared_to(q.pos)<23*23:
			boss_hp-=int(q.power);score+=30+mini(combo,40)
			if break_light<=0:feedback.add(&"chip",q.pos,MINT,-PI/2)
			break_light=.034
			shots.remove_at(i)
		elif q.pos.y<35:shots.remove_at(i)

func orb(p:Vector2,a:float,speed:float,type:int)->void:
	if enemy_bullets.size()>=HARD_LIMIT:return
	enemy_bullets.append({"pos":p,"origin":p,"vel":Vector2(sin(a),cos(a))*speed*(1.19 if expert else 1.0),
		"type":type,"angle":-a,"near":false,"spent":false})

# Scale time along with speed: high speed shortens the tell-to-impact
# window, but the gaps in a curved formation stay in the same places.
func brush(p:Vector2,a:float,speed:float,tint:int,turn:float,span:float,delay:float=0.,ratio:float=1.)->void:
	if enemy_bullets.size()>=HARD_LIMIT:return
	orb(p,a,speed,tint)
	var q:Dictionary=enemy_bullets.back()
	var rate:=1.19 if expert else 1.
	q.stroke=Stroke.new(p,q.vel,turn,span/rate,delay/rate,ratio)
	q.age=0.

# Three short arrangements for rush mode. The puppets have independent
# starting positions, lives and clocks here; don't address them by stage ID.
func emit_pattern(d:float)->void:
	var src:=boss_pos()
	curtain_wait-=d
	if curtain_wait<=0.:
		var interval:=.14
		match phase_index:
			0: # A pair of loose silk coils; turn the next pair inside out.
				var sign_x:=1. if wave%20<10 else -1.
				for side in [-1,1]:
					for j in 8:
						var a:float=j*TAU/8.+side*(.11*(wave%10)-.46)
						brush(src,a,163.+12.*side,(side+1)/2,side*.59*sign_x,.68,.11,1.14)
				if wave%10==9:interval=.38
			1: # Blue curtain, then a descending vermilion tassel.
				var beat:=wave%12
				interval=.155
				for arm in [-1,1]:
					var q:=tentacle(arm)
					for j in range(-2,3):
						brush(q,arm*.47+j*.262+.23*sin(wave*.44),159.,1,-arm*.76,.85,.18,1.1)
				if beat>=7:
					var swing:=sin(wave*.45)
					for j in range(-2,3):
						orb(tentacle(0),swing*.34+j*.151,240.-absf(j)*22.,0)
				if beat==11:interval=.38
			2: # Three orbiting shuttles throw hooks in opposing directions.
				var beat:=wave%15
				interval=.136
				for node in 3:
					var q:=satellite(node)
					var arc:=sin(beat*.27+node*TAU/3.)
					for j in range(-2,3):
						brush(q,.86*arc+j*.284,166.+node*9.,int(node==1),-1.36*arc,.86,.13,1.23)
				if beat==14:interval=.44
		curtain_wait+=interval*(.88 if expert else 1.)
		wave+=1
	if phase_index==1:return
	next_aim-=d
	if next_aim<=0:
		aim_pos=pilot
		aim_delay=.63
		next_aim=3.45 if phase_index==0 else 3.14
		cue.emit("clock_turn")
	elif aim_delay>0:
		aim_delay-=d
		if aim_delay<=0:
			var a:=Vector2.DOWN.angle_to(aim_pos-src)
			if phase_index==0:
				for i in range(-3,4):
					for v in [261,302,345]:orb(src,-a+i*.168,v,2)
			else:
				for j in range(-2,3):
					for v in [210,239,274,316,350]:orb(src,-a+j*.225,v,2)

# Closest approach on the relative segment; fast darts cannot tunnel through a moving core.
func step_orbs(d:float,previous:Vector2)->void:
	review.watch(t-d,previous)
	for i in range(enemy_bullets.size()-1,-1,-1):
		var b:=enemy_bullets[i]
		var a:Vector2=b.pos-previous
		if b.has("stroke"):
			var curve:Stroke=b.stroke
			b.age+=d
			var to_pos:=curve.at(b.age)
			b.vel=(to_pos-b.pos)/d
			b.angle=b.vel.angle()-PI*.5
			b.pos=to_pos
		else:b.pos+=b.vel*d
		var rel:Vector2=b.pos-pilot
		var delta:=rel-a
		var u:=clampf(-a.dot(delta)/maxf(.00001,delta.length_squared()),0,1)
		var closest:=(a+delta*u).length_squared()
		if closest<=ROUND_HIT*ROUND_HIT and invuln<=0:
			var offset:float=d*(1.-u)
			var label:="%02d   /   %s"%[phase_index+1,SEGMENTS[leg] if road else guardian_name()]
			review.capture(t-offset,previous.lerp(pilot,u),b.pos-b.vel*offset,b,label,offset)
			hp-=1;hits+=1;combo=0;invuln=1.75;clean=false
			loot.scatter(self)
			cancel_all(pilot);cue.emit("hurt")
			feedback.add(&"shield",pilot,CORAL)
			if hp<=0:finish_arcade(false)
			return
		if not b.spent and closest<=GRAZE_RADIUS*GRAZE_RADIUS:
			if invuln>0:b.spent=true
			else:b.near=true
		if b.near and not b.spent and rel.length_squared()>GRAZE_RADIUS*GRAZE_RADIUS:
			b.spent=true
			if invuln<=0:award_graze(b.pos)
		if b.pos.y>579 or b.pos.y<36 or b.pos.x< -12 or b.pos.x>372:
			enemy_bullets.remove_at(i)

func award_graze(p:Vector2)->void:
	grazes+=1;combo+=1;graze_flash=.18
	earn_feathers(1)
	score+=200+mini(combo,40)*20
	fx.skim(p,pilot)
	if skim_cd<=0:cue.emit("skim");skim_cd=.10
	if bombs<3:
		charge+=1
		if charge>=REFILL:
			charge=0;bombs+=1;cue.emit("graze_ready")

func cancel_all(origin:Vector2)->void:
	flash=.54;flash_at=origin
	if road:river.muted=.48
	for i in range(0,enemy_bullets.size(),2):
		if motes.size()>=(14 if visual_fx_low else 110):break
		var p:Vector2=enemy_bullets[i].pos
		motes.append({"p":p,"dir":origin.direction_to(p),"age":0.0})
	enemy_bullets.clear()
	aim_delay=0
	curtain_wait=maxf(curtain_wait,.48)

func pulse()->void:
	if not running or held or bombs==0 or pulse_left>0 or (road and river.warning):return
	stage_pulses+=1
	bombs-=1;pulse_left=1;invuln=maxf(invuln,1.42);clean=false
	score+=enemy_bullets.size()*25
	cancel_all(pilot)
	cue.emit("burst")

func _draw()->void:
	sky.set_shader_parameter("clock_s",t)
	sky.set_shader_parameter("simple",visual_fx_low)
	sky.set_shader_parameter("flare",flash if view==View.PLAY and not visual_fx_low else 0.)
	sky.set_shader_parameter("cover",0. if view==View.PLAY or outro() else 1.)
	sky.set_shader_parameter("dusk",float(phase_index) if journey_mode==Mode.RUSH else floorf(phase_index/5.))
	sky.set_shader_parameter("edition",3.77 if view==View.RESULT else 0.)
	sky.set_shader_parameter("route",float(phase_index) if journey_mode!=Mode.RUSH else 0.)
	var chapter_light:=0.
	if view==View.PLAY and journey_mode!=Mode.RUSH:
		if leg==Leg.INWARD:chapter_light=smoothstep(0.,3.,time_in_phase)*.66
		if leg==Leg.FINAL:chapter_light=.66+.34*smoothstep(0.,2.,time_in_phase)
	sky.set_shader_parameter("nightfall",chapter_light)
	ink.render(self)

func outro()->bool:
	return view==View.RESULT and win and result_age<.43 and not visual_fx_low
