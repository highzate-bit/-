extends SceneTree

# Standalone practice entry. The battle scene is the real one in Chapter1.pck.
# Reads existing settings without creating a profile or settling a mission.
var battle
var audio
var prefs:Dictionary={}
var menu: Control
var attempt := 0
const ENCOUNTERS:=[ "M05", "M10", "M15", "M20" ]
var chosen:="M05"
var title:=""
var closing:=false

func _initialize() -> void:
	auto_accept_quit=false
	root.close_requested.connect(close_round)
	for arg in OS.get_cmdline_user_args():
		if ENCOUNTERS.has(arg.to_upper()):chosen=arg.to_upper()
	call_deferred("start_round")

func start_round() -> void:
	if is_instance_valid(menu):
		menu.queue_free()
		menu=null
	if is_instance_valid(battle):
		battle.queue_free()
	var chapter:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/chapter.json"))
	var m:Dictionary={}
	for item in chapter.missions:
		if item.id==chosen:m=item;break
	if m.is_empty():
		push_error("Missing encounter "+chosen+" in the active game pack")
		quit(1)
		return
	battle=load("res://battle.gd").new()
	root.add_child(battle)
	if not is_instance_valid(audio):
		audio=load("res://sound.gd").new()
		root.add_child(audio)
		var reader=load("res://services.gd").new()
		if reader.open_profile("user://blacktide_chapter1/save",true):prefs=reader.state.settings.duplicate()
		reader.free()
		audio.active=bool(prefs.get("sound",true))
		audio.set_music_enabled(bool(prefs.get("music",true)))
	battle.set_drag_preset(int(prefs.get("drag",1)))
	battle.set_fx_low(bool(prefs.get("fx_low",false)))
	title=str(m.name)
	battle.configure(m,["FW-04","USV-02"] if chosen=="M05" else ["FW-04","MR-01","FW-02"])
	battle.soundtrack_state.connect(audio.score)
	battle.cue.connect(audio.play)
	battle.t=float(m.phases[2].start_s)
	battle.seal_sent=true # This pickup belongs to a preceding section.
	battle.begin_phase(2)
	battle.refresh_art()
	battle.finished.connect(finish_round)
	battle.leave_requested.connect(close_round)
	attempt+=1
	print("PRACTICE START | ",chosen," / boss_seal | attempt=",attempt," | time=",battle.t," | no campaign writes")
	if "--check-practice" in OS.get_cmdline_user_args():
		await process_frame
		battle.tap(battle.PAUSE_RECT.get_center(),0)
		battle.tap(battle.EXIT_RECT.get_center(),0)

func close_round()->void:
	if closing:return
	closing=true
	if is_instance_valid(audio):
		audio.score(0,false,false)
		audio.queue_free()
	if is_instance_valid(battle):battle.queue_free()
	if is_instance_valid(menu):menu.queue_free()
	# Give the mixer a final block to release the loop before closing the tree.
	await create_timer(0.24).timeout
	print("PRACTICE EXIT | no settlement")
	quit(0)

func next_encounter()->void:
	chosen=ENCOUNTERS[(ENCOUNTERS.find(chosen)+1)%ENCOUNTERS.size()]
	start_round()

func finish_round(result:Dictionary) -> void:
	audio.score(0,false,false)
	print("PRACTICE RESULT | win=",result.win," | hits=",result.hits," | ",result.reason)
	menu=ColorRect.new()
	menu.color=Color("#102630")
	root.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var font:=SystemFont.new()
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","sans-serif"])
	var text:=Label.new()
	menu.add_child(text);text.position=Vector2(24,178);text.size=Vector2(312,126)
	text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	text.text=title+(" · 演练完成" if result.win else " · 本次返航")+"\n主机受击 %d 次   ·   擦弹 %d 枚\n回声加速 %d 次   /   练习不存档"%[int(result.hits),int(result.get("grazes",0)),int(result.get("echo_boosts",0))]
	text.add_theme_font_override("font",font);text.add_theme_font_size_override("font_size",19)
	for idx in 3:
		var b:=Button.new()
		menu.add_child(b);b.position=Vector2(66,322+idx*69);b.size=Vector2(228,50)
		b.add_theme_font_override("font",font)
		b.text=["再练一次","下一场章末战","退出演练"][idx]
		if idx==0:b.pressed.connect(start_round,CONNECT_DEFERRED|CONNECT_ONE_SHOT)
		elif idx==1:b.pressed.connect(next_encounter,CONNECT_DEFERRED|CONNECT_ONE_SHOT)
		else:b.pressed.connect(close_round)
