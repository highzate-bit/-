extends SceneTree
# Power now scatters on hits. Check the actual power transferred rather
# than presuming the player always enters every level fully upgraded.
class Flight extends "res://moon/overdrive.gd":
	var xp_before_transition:=-1
	var transitions:=0
	func complete_stage()->void:
		xp_before_transition=shot_xp
		if phase_index<19:transitions+=1
		super.complete_stage()

var driver
var b
var bad:=0
const DT:=1./60.
func _initialize():call_deferred("run")
func check(test:bool,tag:String)->void:
	if not test:
		print("FAIL ",tag)
		bad+=1

func sail(hard:bool,low:bool)->int:
	b.to_title()
	b.expert=hard;b.set_fx_low(low)
	var k:=InputEventKey.new()
	k.keycode=KEY_ENTER;k.pressed=true
	b._input(k);b.focused=true
	var axis:=Vector2.ZERO
	var frame:=0
	var levels:=0
	var waves:=0
	var peak:=0
	var cleared_mid:=0
	var cleared_boss:=0
	var third_count:=0
	var mid_time:=0.
	var final_time:=0.
	while b.running and levels<20 and frame<60*4900:
		var n:int=b.phase_index
		var durations:=[]
		var kills:=[]
		var remains:=[]
		var watched:=0
		var complete:=true
		var stage_start:=frame
		if n>0:
			check(b.shot_xp==b.xp_before_transition and b.marker.shot_xp==b.shot_xp and b.marker.stage==n,"preserve power in next stage and save")
			if b.shot_xp!=100:print("POWER stage=",n+1," outgoing=",b.xp_before_transition," incoming=",b.shot_xp," saved=",b.marker.shot_xp)
		for leg in 4:
			if not b.running or b.leg!=leg or b.phase_index!=n:
				complete=false;break
			var start:=frame
			var total:=0
			var first:=0
			var second:=0
			var third:=0
			var killed:=0
			var seen:=false
			var left:=0
			var expected:float=b.time_limit()
			
			var last:=0
			while b.running and b.phase_index==n and b.leg==leg and frame-start<60*100:
				if frame%5==0:
					axis=driver.plan(b)
					if b.ship==1 and OS.get_cmdline_user_args().has("mixed"):
						# Use the outer rays when the boss moves off the centre line.
						b.focused=not axis.is_zero_approx() or b.road or absf(b.boss_pos().x-b.pilot.x)<28.
				b.steer_keys(axis,DT,b.focused)
				var late:bool=b.second
				var finale:bool=b.third
				if b.road:
					seen=b.river.warning
					total=b.river.index+1
					killed=b.river.kills
					last=b.river.scorecard.size()
				else:left=b.boss_hp
				b.advance(DT);frame+=1
				var live:int=b.enemy_bullets.size()
				peak=maxi(peak,live)
				if finale:third=maxi(third,live)
				elif late:second=maxi(second,live)
				else:first=maxi(first,live)
			var sec:float=(frame-start)*DT
			if leg%2==0:
				kills.append(killed)
				check(total==last and seen and killed>0 and first>0 and absf(sec-expected)<.025,"road "+str(n+1))
				waves+=total
			else:
				if not b.prev_result.ends_with("退去") and b.prev_result!="守住时限":left=0
				remains.append(left)
				if left<=0:
					if leg==1:cleared_mid+=1
					else:cleared_boss+=1
				check(first>0 and second>0 and sec<=expected+.025 and (left<=0 or absf(sec-expected)<.025),"both spells & finish "+str(n+1))
				if leg==3:
					check(third>0,"final form "+str(n+1))
					if third>0:third_count+=1
					final_time+=sec
				else:
					check(third==0,"no mid third")
					mid_time+=sec
				watched+=1
			durations.append(snapped(sec,.01))
		var elapsed:float=(frame-stage_start)*DT
		var cap:float=b.Book.duration(b.Book.STAGES[n].waves.size())+b.Book.duration(b.Book.STAGES[n].return_waves.size())+b.Book.limit(n)+b.Book.mid_limit(n)
		# 12 focused volleys/s, at most 96 (swallow) or 84 (star) damage/s at level four plus boundary volleys.
		var minimum:float=cap-b.Book.limit(n)-b.Book.mid_limit(n)+(b.Book.health(n)+b.Book.mid_health(n)-24)/(84.01 if b.ship else 96.01)
		print("STAGE %02d sec=%.2f legs="%[n+1,elapsed],durations," mobs=",kills," timeout_hp_before_last_tick=",remains," hp=",b.hp," bounds=%.2f..%.2f"%[minimum,cap+.08])
		check(complete and minimum>=120. and cap+.08<=240. and elapsed>=120. and elapsed<=240. and watched==2 and b.beaten(n),"duration and clear "+str(n+1))
		if not complete:break
		levels+=1
	check(b.transitions==19,"all 19 transitions")
	check(b.win and b.view==b.View.RESULT and levels==20 and waves==528 and peak<b.HARD_LIMIT,"end-to-end")
	print("FORMS 3=",third_count," mid_seconds=",snapped(mid_time,.01)," final_seconds=",snapped(final_time,.01)," journal=",b.folio.summary(b.difficulty())," bookmark_cleared=",b.marker.is_empty())
	check(third_count==20 and b.marker.is_empty() and b.folio.summary(b.difficulty())[0]==20,"all finales and cleared save")
	print("VOYAGE hard=",hard," low=",low," waves=",waves," cleared=",levels," win=",b.win," peak=",peak," hits=",b.hits," graze=",b.grazes," score=",b.score," time=",snapped(frame*DT,.01)," mid_ko=",cleared_mid," boss_ko=",cleared_boss)
	return b.score

func run():
	driver=load(get_script().resource_path.get_base_dir().path_join("driver.gd"))
	b=Flight.new()
	root.add_child(b);b.set_process(false)
	var args=OS.get_cmdline_user_args()
	if args.has("star"):
		var f:=InputEventKey.new()
		f.keycode=KEY_F;f.pressed=true
		b._input(f)
		check(b.ship==1,"select star")
	print("SHIP voyage=",b.ship)
	var score:=sail(args.has("hard"),args.has("low"))
	var cfg:=ConfigFile.new()
	check(cfg.load("user://moon_scores.cfg")==OK and cfg.get_value("clears",b.difficulty(),0)==1048575 and cfg.get_value("score",b.score_key(),0)>=score,"persistent route and score")
	b.free()
	await create_timer(.22).timeout
	print("VOYAGE failures=",bad)
	quit(bad)
