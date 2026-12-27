extends Node

signal state_changed
var state: Dictionary = {}
var file_base := ""
var generation := 0
var _ready_profile := false

func _defaults() -> Dictionary:
	return {"version":1,"settings":{"sound":true,"fx_low":false,"music":true,"drag":1}}

func open_profile(path: String = "user://flight_settings", read_only:bool=false) -> bool:
	if _ready_profile:
		return file_base == path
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

