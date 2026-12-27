extends SceneTree

const Battle = preload("res://battle.gd")
var checks := 0
var failures := 0
var b
var mission: Dictionary

func _initialize()->void:
	call_deferred("run")

func check(ok:bool, description:String)->void:
	checks+=1
	if not ok: failures+=1
	print("PASS | " if ok else "FAIL | ",description)

func fresh(lineup:Array)->void:
	b.configure(mission,lineup)
	b.set_process(false)

# Stationary rounds isolate the hitbox and pulse thresholds from camera timing.
func put(p:Vector2)->void:
	b.curtain_round(p,0.0,0.0,false)

func run()->void:
	var chapter:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/chapter.json"))
	mission=chapter.missions[2] # Real M03: independent player and escort health.
	b=Battle.new()
	root.add_child(b)
	fresh(["FW-04"])
	var p:Vector2=b.pilot
	put(p+Vector2(4.6,0))
	b.step_curtain(1.0/60)
	check(b.hp==3 and b.hits==0 and b.enemy_bullets.size()==1,"4.6-unit graze does not hit")
	b.enemy_bullets.clear()
	put(p+Vector2(4.4,0))
	b.step_curtain(1.0/60)
	check(b.hp==2 and b.hits==1 and b.enemy_bullets.is_empty(),"4.4-unit hit removes round and one shield")
	put(p)
	b.advance(0.20)
	check(b.hp==2 and b.hits==1,"overlap does not double-hit during recovery")
	for i in 6:b.advance(0.20)
	check(b.hp==1 and b.hits==2,"damage resumes after recovery")

	fresh(["FW-04"])
	put(b.escort_pos())
	b.step_curtain(1.0/60)
	check(b.escort_hp==3 and b.hp==3 and b.score==0 and b.phase_count==0,"contact at escort alone never changes health, score or quota")
	b.enemy_bullets.clear()
	put(p+Vector2(106,0))
	put(p+Vector2(108,0))
	b.pulse()
	check(b.enemy_bullets.size()==1 and b.enemy_bullets[0].pos==p+Vector2(108,0),"pulse cancels near rounds but not rounds beyond radius 107")
	check(b.score==0 and b.phase_count==0 and b.escort_hp==3,"cancel does not award points or change mission/escort")
	put(p+Vector2(45,0))
	b.pulse()
	check(b.enemy_bullets.size()==2,"pulse respects cooldown")
	fresh(["FW-04","MR-01"])
	put(p+Vector2(134,0))
	put(p+Vector2(136,0))
	b.pulse()
	check(b.enemy_bullets.size()==1 and b.enemy_bullets[0].pos==p+Vector2(136,0),"magnet support extends clear radius to 135")
	b.begin_phase(1)
	check(b.enemy_bullets.is_empty() and b.curtain_wave==0 and b.curtain_wait>1.0,"phase transition clears the field and restarts the warning")

	fresh(["FW-04"])
	b.curtain_round(p+Vector2(-55,-90),0.2,70,false)
	var initial:Vector2=b.enemy_bullets[0].pos
	var clock:float=b.curtain_wait
	b.set_hold(true)
	b.advance(0.24)
	check(b.enemy_bullets[0].pos==initial and is_equal_approx(b.curtain_wait,clock),"pause freezes both projectile motion and pattern clock")
	b.set_hold(false)
	b.advance(0.04)
	check(b.enemy_bullets[0].pos!=initial and b.curtain_wait<clock,"resume advances the same wave")
	fresh(["FW-04"])
	for i in 300:b.curtain_round(Vector2(30+i%100,135),0.0,72.0,i%2==0)
	check(b.enemy_bullets.size()==Battle.CURTAIN_LIMIT and Battle.CURTAIN_LIMIT>=120,"300 attempted rounds are bounded at "+str(Battle.CURTAIN_LIMIT))
	for i in 50:b.advance(1.0/60.0)
	check(b.enemy_bullets.size()==Battle.CURTAIN_LIMIT and b.hp==3,"full field of live rounds advances 50 ticks without extra collision")
	b.enemy_bullets.clear()
	b.curtain_round(Vector2(359,210),PI/2,120,false)
	b.advance(0.10)
	check(b.enemy_bullets.is_empty(),"off-screen rounds are culled")
	b.free()
	print("BARRAGE RULES | checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
