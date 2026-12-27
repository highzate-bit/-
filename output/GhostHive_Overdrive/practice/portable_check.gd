extends SceneTree
# An opt-in install check. Never opens or resets the player's campaign profile.
func _initialize()->void:call_deferred("run")
func run()->void:
	var app=load("res://main.tscn").instantiate()
	app.profile_path=OS.get_temp_dir().path_join("ghost-hive-install-%s-%s/save"%[Time.get_ticks_usec(),randi()])
	root.add_child(app);await process_frame
	if app.screen=="overdrive":app.battle.leave_requested.emit()
	if app.screen!="map":quit(1);return
	var generation:int=app.svc.generation
	app.page.get_node("FlightSchool").pressed.emit()
	app.page.get_node("SchoolChapter4").pressed.emit();app.page.get_node("Lab_M20").pressed.emit()
	app.page.get_node("Section2").pressed.emit();app.page.get_node("Form2").pressed.emit()
	app.page.get_node("StartDrill").pressed.emit()
	if app.screen!="drill" or app.battle.boss_spell!=2:quit(4);return
	app.battle.set_hold(true);app.battle.tap(app.battle.EXIT_RECT.get_center(),0)
	app.page.get_node("LeaveDrill").pressed.emit();app.page.get_node("Back").pressed.emit()
	if app.screen!="map" or app.svc.generation!=generation:quit(5);return
	print("PORTABLE SCHOOL | M20 single form 3 > return without campaign writes")
	app.page.get_node("Settings").pressed.emit()
	app.page.get_node("DragGain").pressed.emit()
	app.page.get_node("Back").pressed.emit()
	app.page.get_node("Stage_M01").pressed.emit();app.page.get_node("Launch").pressed.emit()
	if app.screen!="battle" or app.battle.drag_preset!=2 or app.sound_bus.loaded_track!="res://music/ch1_flight.wav":quit(2);return
	app.battle.set_hold(true)
	app._abandon()
	var reader=load("res://services.gd").new()
	var ok:bool=app.screen=="result" and reader.open_profile(app.profile_path) and reader.state.settings.drag==2 and reader.state.receipts.size()==1
	reader.free();app.free()
	print("PORTABLE | map > settings > M01 > return > reopen temporary save | ",ok)
	await create_timer(0.24).timeout;quit(0 if ok else 3)
