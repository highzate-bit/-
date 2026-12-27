extends Node

signal state_changed
var _ids:Array[String]=[]
var _catalog:Dictionary={}
var state: Dictionary = {}
var file_base := ""
var generation := 0
var _ready_profile := false

func _defaults() -> Dictionary:
	return {"version":1,"parts":0,"slots":2,"squad":["FW-04","MR-01"],
		"owned":["FW-04"],"cleared":{},"settings":{"sound":true,"fx_low":false,"music":true,"drag":1},
		"paints":["default"],"equipped_paint":"default","active":{},"receipts":{},"last_run":""}

func _id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

func open_profile(path: String = "user://blacktide_chapter1/save", read_only:bool=false) -> bool:
	if _ready_profile:
		return file_base == path
	# Browse, play, unlock and settle against the very same ordered manifest.
	var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/chapter.json"))
	if not manifest is Dictionary or not manifest.get("missions") is Array:return false
	_ids.clear();_catalog.clear()
	for m:Dictionary in manifest.missions:
		var id:=str(m.get("id",""))
		if id.is_empty() or _catalog.has(id):return false
		_ids.append(id);_catalog[id]=m
	if _ids.is_empty():return false
	file_base = path
	state = _defaults()
	var any_file := false
	for i in 2:
		var slot := path + "." + str(i)
		if not FileAccess.file_exists(slot):
			continue
		any_file = true
		var decoder:=JSON.new()
		if decoder.parse(FileAccess.get_file_as_string(slot))!=OK: continue
		var obj = decoder.data
		if typeof(obj) != TYPE_DICTIONARY or not obj.has("generation") or not obj.has("body"):
			continue
		var raw := str(obj.body)
		if raw.sha256_text() != str(obj.get("digest","")):
			continue
		if decoder.parse(raw)!=OK: continue
		var decoded = decoder.data
		if typeof(decoded) != TYPE_DICTIONARY or decoded.get("version",0) != 1 or int(obj.generation) <= generation:
			continue
		var compatible := true
		for k in state:
			if not decoded.has(k) or (typeof(decoded[k]) != typeof(state[k]) and not (typeof(decoded[k]) == TYPE_FLOAT and typeof(state[k])==TYPE_INT)):
				compatible = false
		if compatible:
			generation = int(obj.generation)
			# Accept compatible v1 saves, retaining only this edition's fields.
			for k in state.keys(): state[k] = decoded[k]
			state.settings = {"sound":bool(state.settings.get("sound",true)),"fx_low":bool(state.settings.get("fx_low",false)),"music":bool(state.settings.get("music",state.settings.get("sound",true))),"drag":clampi(int(state.settings.get("drag",1)),0,2)}
	if generation == 0:
		# Never overwrite both damaged copies silently. They remain available for recovery.
		if any_file:
			return false
		if not read_only and not _save():
			return false
	_ready_profile = not read_only
	return true

func _save() -> bool:
	var next := generation + 1
	var slot := ProjectSettings.globalize_path(file_base + "." + str(next % 2))
	var temp := slot + ".tmp"
	if DirAccess.make_dir_recursive_absolute(slot.get_base_dir()) != OK:
		return false
	var body := JSON.stringify(state)
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify({"generation":next,"body":body,"digest":body.sha256_text()}))
	file.flush()
	var err := file.get_error()
	file.close()
	if err != OK: return false
	if FileAccess.file_exists(slot) and DirAccess.remove_absolute(slot) != OK: return false
	if DirAccess.rename_absolute(temp,slot) != OK: return false
	generation = next
	return true

func _commit(previous: Dictionary) -> bool:
	if not _save():
		state = previous
		return false
	state_changed.emit()
	return true

func is_unlocked(id: String) -> bool:
	var index := _ids.find(id)
	return index == 0 or (index > 0 and state.cleared.has(_ids[index-1]))

func available_units(id: String) -> Array[String]:
	var list: Array[String] = []
	if not is_unlocked(id): return list
	for unit in state.owned + _catalog[id].get("free_loan_models",[]):
		if not list.has(str(unit)): list.append(str(unit))
	return list

func squad_for(id: String) -> Array:
	var result := []
	var valid := available_units(id)
	if valid.is_empty(): return result
	for unit in state.squad:
		if valid.has(str(unit)) and not result.has(unit) and result.size()<int(state.slots): result.append(unit)
	if result.is_empty(): result.append("FW-04")
	return result

func set_squad(id: String, squad: Array) -> bool:
	var valid := available_units(id)
	if squad.is_empty() or squad.size()>int(state.slots) or valid.is_empty(): return false
	var filter := []
	for unit in squad:
		if not valid.has(str(unit)) or filter.has(unit): return false
		filter.append(unit)
	var old := state.duplicate(true)
	state.squad = filter
	return _commit(old)

func begin_run(id: String) -> String:
	if not _ready_profile or not is_unlocked(id): return ""
	var old := state.duplicate(true)
	var key := _id()
	state.active = {"id":key,"mission_id":id}
	return key if _commit(old) else ""

func settle(key: String, result: Dictionary) -> Dictionary:
	if key.is_empty() or not _ready_profile: return {"ok":false}
	if state.receipts.has(key): return state.receipts[key].duplicate(true)
	if str(state.active.get("id","")) != key or state.active.get("mission_id","") != result.get("mission_id",""): return {"ok":false}
	var id := str(state.active.mission_id)
	var win := bool(result.get("win",false))
	var first:bool = win and not state.cleared.has(id)
	var seal := bool(result.get("seal",false))
	var hits := maxi(0,int(result.get("hits",1)))
	var stars := 0
	if win: stars = 1 + int(seal) + int(hits==0)
	var rank := str(["—","B","A","S"][stars])
	var earned := (160 if first else 80) if win else 0
	var score := maxi(0,int(result.get("score",0)))
	var award:Dictionary=_catalog[id].first_clear.award
	var unit:=str(award.get("model","")) if first and award.type=="permanent_hangar_unlock" else ""
	var slots:int=int(award.get("slot_count",0)) if first and award.type=="formation_slot" else 0
	var old := state.duplicate(true)
	var rec := {"ok":true,"run_id":key,"mission_id":id,"win":win,"first":first,"parts":earned,"rank":rank,"stars":stars,
		"score":score,"new_unit":unit,"new_slots":slots,"hits":hits,"seal":seal,
		"reason":str(result.get("reason",""))}
	if win:
		var prev: Dictionary = state.cleared.get(id,{})
		var best_stars := maxi(stars,int(prev.get("stars",0)))
		state.cleared[id]={"stars":best_stars,"rank":["—","B","A","S"][best_stars],"score":maxi(score,int(prev.get("score",0))),
			"clears":int(prev.get("clears",0))+1,"seal":bool(prev.get("seal",false)) or seal}
		state.parts = int(state.parts)+earned
		if not unit.is_empty() and not state.owned.has(unit): state.owned.append(unit)
		if slots>0:state.slots=maxi(int(state.slots),slots)
	state.active={}
	state.receipts[key]=rec
	state.last_run=key
	# Keep a bounded local replay ledger. Missing old IDs cannot settle unless currently active.
	if state.receipts.size()>128:
		for prior in state.receipts.keys():
			if prior!=key:
				state.receipts.erase(prior)
				break
	return rec.duplicate(true) if _commit(old) else {"ok":false}

func has_paint(id: String) -> bool:
	# Tide remains a Chapter 1 reward for all v1 profiles, including ones
	# that unlocked it before this campaign expansion and never equipped it.
	if state.paints.has(id): return true
	if id!="tide": return false
	for mission in _ids:
		if int(_catalog[mission].chapter)==1 and not state.cleared.has(mission):return false
	return not _ids.is_empty()

func active_paint() -> String:
	var id:=str(state.equipped_paint)
	return id if has_paint(id) else "default"

func equip_paint(id: String) -> bool:
	if not has_paint(id): return false
	var old:=state.duplicate(true)
	state.equipped_paint=id
	return _commit(old)

func set_sound(value: bool) -> bool:
	if not _ready_profile: return false
	var old:=state.duplicate(true)
	state.settings.sound=value
	return _commit(old)

func set_fx_low(value:bool)->bool:
	if not _ready_profile:return false
	var old:=state.duplicate(true)
	state.settings.fx_low=value
	return _commit(old)


func set_music(value:bool)->bool:
	if not _ready_profile:return false
	var old:=state.duplicate(true)
	state.settings.music=value
	return _commit(old)

func set_drag_preset(index:int)->bool:
	if not _ready_profile:return false
	var old:=state.duplicate(true)
	state.settings.drag=clampi(index,0,2)
	return _commit(old)

const CAREER_NAMES:=["见习飞行员","领航员","编队长","航线指挥","荣誉领航"]
const CAREER_MARKS:=[0,800,1600,2400,3200]
func career_progress()->Dictionary:
	var points:=maxi(0,int(state.parts))
	var tier:=0
	for i in range(1,CAREER_MARKS.size()):
		if points>=CAREER_MARKS[i]:tier=i
	var top:=tier==CAREER_MARKS.size()-1
	return {"title":CAREER_NAMES[tier],"tier":tier,"points":points,"floor":CAREER_MARKS[tier],
		"next":CAREER_MARKS[mini(tier+1,CAREER_MARKS.size()-1)],"top":top}
