extends SceneTree

class TestProfile extends "res://services.gd":
	pass

var failures:=0
var checks:=0
var profile
var root_path:=""
func _init() -> void: call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok: failures+=1
	print(("PASS | " if ok else "FAIL | ")+label)
func run_data(mission:String,victory:bool=true,hits:int=0,seal:bool=true)->Dictionary:
	return {"mission_id":mission,"score":1200,"win":victory,"seal":seal,"hits":hits,"reason":"phase quota"}
func play(mission:String,victory:bool=true)->Dictionary:
	var key:String=profile.begin_run(mission)
	return profile.settle(key,run_data(mission,victory))
func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile="): root_path=arg.trim_prefix("--profile=")
	if root_path.is_empty():root_path="user://chapter1_qa/"+Crypto.new().generate_random_bytes(8).hex_encode()+"/profile"
	profile=TestProfile.new();root.add_child(profile)
	check(profile.open_profile(root_path),"fresh isolated dual-slot profile")
	check(profile.is_unlocked("M01") and not profile.is_unlocked("M02") and profile.state.parts==0,"only M01 unlocked; wallet empty")
	check(profile.set_squad("M01",["FW-04","MR-01"]) and not profile.set_squad("M01",["FW-04","USV-02"]),"legal M01 loan allowed; invalid loan rejected")
	check(profile.begin_run("M05")=="" and not profile.settle("unknown",run_data("M01")).ok,"locked mission and unknown run refused")
	var fail:Dictionary=play("M01",false)
	check(fail.parts==0 and not profile.is_unlocked("M02"),"failure: no payout or unlock")
	var a:Dictionary=play("M01")
	check(a.first and a.rank=="S" and a.parts==160 and a.new_unit=="MR-01" and profile.is_unlocked("M02"),"first clear pays 160, S-rank, loan becomes owned")
	var again:Dictionary=profile.settle(a.run_id,run_data("M01"))
	check(again==a and profile.state.parts==160,"duplicate settlement returns same immutable payout")
	check(not profile.has_paint("tide") and not profile.equip_paint("tide"),"locked cosmetic cannot be equipped early")
	for n in 2:
		var r:Dictionary=play("M01");check(r.parts==80 and not r.first,"repeat clear payout 80")
	for m in ["M02","M03","M04"]: play(m)
	check(not profile.has_paint("tide"),"four distinct clears do not unlock Tide")
	var finale:Dictionary=play("M05")
	check(finale.new_slots==3 and profile.state.slots==3 and profile.state.owned.has("EXP-04"),"five clears unlock third slot and all chapter rewards")
	var before_cosmetic:int=profile.state.parts
	check(profile.has_paint("tide") and profile.equip_paint("tide") and profile.active_paint()=="tide","fifth clear unlocks and equips Tide")
	check(profile.state.parts==before_cosmetic and not profile.has_method("request_ad") and profile.get_child_count()==0,"no payment, advertising service or SDK adapter")
	check(profile.set_squad("M05",["FW-04","FW-02","USV-02"]) and profile.squad_for("M05").size()==3,"three distinct operators, including mission-only loan")
	check(not profile.squad_for("M01").has("USV-02"),"loan not selectable outside its mission")
	var quiet:bool=profile.set_sound(false)
	var second=TestProfile.new();root.add_child(second)
	check(quiet and second.open_profile(root_path) and not second.state.settings.sound and second.state.slots==3 and second.state.cleared.size()==5 and second.active_paint()=="tide","process restart restores audio, chapter progress and slots")
	check(second.settle(finale.run_id,run_data("M05")).parts==160 and second.state.parts==960,"restart deduplicates settlement: five firsts + two repeats = 960")
	var old_parts:int=second.state.parts
	second.set_sound(true)
	var latest:String=root_path+"."+str(second.generation%2)
	var f=FileAccess.open(latest,FileAccess.WRITE);f.store_string("{corrupt");f.close()
	var recovered=TestProfile.new();root.add_child(recovered)
	check(recovered.open_profile(root_path) and recovered.state.parts==old_parts and not recovered.state.settings.sound,"one corrupt generation falls back to intact prior generation")
	print("SERVICES RESULT | checks=",checks," failures=",failures)
	quit(1 if failures else 0)
