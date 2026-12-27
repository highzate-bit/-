extends RefCounted
# Resume points are written only at empty-field boundaries. Two rotating
# snapshots mean an interrupted write leaves the last valid version intact.
const FILES:=["user://scarlet_log_a.dat","user://scarlet_log_b.dat"]
const GRADES:=["—","C","B","A","S"]
const FIELDS:=["score","hp","hits","grazes","combo","captured","bombs","charge","t",
	"sortie_elapsed","stage_elapsed","pilot","shot_in","volley_id","invuln","pulse_left",
	"start_score","start_hits","start_grazes","stage_pulses","stage_kills","mid_down"]
var data:=ConfigFile.new()
var generation:=0
var active:=-1
var saved:=true
var recovered:=false

func _init()->void:
	for i in FILES.size():
		if not FileAccess.file_exists(FILES[i]):continue
		var entry:=read_slot(i)
		if not entry:
			recovered=true
			continue
		var epoch:int=entry.get_value("book","generation",0)
		if epoch>generation:
			generation=epoch;active=i;data=entry

func read_slot(index:int)->ConfigFile:
	var f:=FileAccess.open(FILES[index],FileAccess.READ)
	if not f or f.get_length()>524288:return null
	var digest:=f.get_line()
	var content:=f.get_buffer(f.get_length()-f.get_position()).get_string_from_utf8()
	f.close()
	if content.sha256_text()!=digest:return null
	var cfg:=ConfigFile.new()
	if cfg.parse(content)!=OK or cfg.get_value("book","format",0)!=1:return null
	return cfg

func flush()->void:
	var slot:=0 if active==1 else 1
	data.set_value("book","format",1)
	data.set_value("book","generation",generation+1)
	var content:=data.encode_to_text()
	var f:=FileAccess.open(FILES[slot],FileAccess.WRITE)
	saved=false
	if f:
		f.store_line(content.sha256_text())
		f.store_string(content)
		f.close()
		var verify:=read_slot(slot)
		if verify and verify.get_value("book","generation",0)==generation+1:
			generation+=1;active=slot;saved=true;recovered=false
	if not saved:push_warning("Flight log available for this session only")

func bookmark(difficulty:String)->Dictionary:
	return data.get_value("routes",difficulty,{})

func checkpoint(b)->void:
	if b.tracked:
		var mark:={"stage":b.phase_index,"leg":b.leg,"shot_xp":b.shot_xp,"assisted":b.assisted,"aided_stage":b.aided_stage}
		# A late carrier can fall just before the boss warning. Save its
		# flight at the boundary, never a reference to the live items.
		if not b.loot.items.is_empty():mark["seals"]=b.loot.items.duplicate(true)
		for field in FIELDS:mark[field]=b.get(field)
		data.set_value("routes",b.difficulty(),mark)
		flush()

func restore(b,mark:Dictionary)->void:
	b.assisted=bool(mark.get("assisted",false))
	b.aided_stage=int(mark.get("aided_stage",-1))
	for field in FIELDS:b.set(field,mark[field])
	# A v1.9 marker has no feather counter. Reconstruct from its recorded play.
	var cap:int=b.SHOT_STEPS.back()
	var prior:int=cap if mark.stage>0 else b.stage_kills+b.grazes+(12 if b.mid_down else 0)
	b.shot_xp=clampi(int(mark.get("shot_xp",prior)),0,cap)
	b.loot.items.assign(mark.get("seals",[]).duplicate(true))
	b.pilot=b.clamp_player(b.pilot)
	b.target=b.pilot

func record_for(difficulty:String,n:int)->Dictionary:
	return data.get_value(difficulty,str(n),{})

func complete(b)->Dictionary:
	var section:String=b.difficulty()+("_aid" if b.assisted else "")
	var prev:=record_for(section,b.phase_index)
	var hits:int=b.hits-b.start_hits
	var net:int=b.score-b.start_score
	var both:bool=b.mid_down and b.boss_hp<=0
	var tier:=1
	if b.boss_hp<=0:tier=2
	if both and hits==0:tier=3
	if tier==3 and b.stage_pulses==0:tier=4
	var best:={"rank":maxi(tier,prev.get("rank",0)),"score":maxi(net,prev.get("score",0)),
		"seconds":minf(b.stage_elapsed,prev.get("seconds",INF)),"visits":prev.get("visits",0)+1,
		"graze":maxi(b.grazes-b.start_grazes,prev.get("graze",0))}
	data.set_value(section,str(b.phase_index),best)
	if b.tracked and b.phase_index==19:data.erase_section_key("routes",b.difficulty())
	# For a tracked journey the next start_road writes record and gate together.
	if not b.tracked or b.phase_index==19:flush()
	return {"n":b.phase_index,"rank":tier,"score":net,"hits":hits,"kills":b.stage_kills,
		"seconds":b.stage_elapsed,"improved":net>int(prev.get("score",0))}

func summary(difficulty:String)->Array:
	var totals:=[0,0,0]
	for n in 20:
		var result:=record_for(difficulty,n)
		if result.is_empty():continue
		totals[0]+=1
		if result.rank==4:totals[1]+=1
		totals[2]+=int(result.score)
	return totals
