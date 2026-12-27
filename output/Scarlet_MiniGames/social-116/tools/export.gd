extends SceneTree
const Exporter = preload("res://addons/godot_mini_game/exporter.gd")
func _initialize():
	call_deferred("run")
func run():
	var dest:=OS.get_cmdline_user_args()[0]
	var img:=Image.new()
	var err:=img.load_svg_from_string(FileAccess.get_file_as_string("res://moon/pilot.svg"))
	if err!=OK or img.save_png("res://addons/godot_mini_game/templates/common/images/logo.png")!=OK:
		quit(4)
		return
	for platform in ["wechat","douyin"]:
		var builder=Exporter.new()
		builder.log_callback=func(msg):print(msg)
		var result=await builder.export_mini_game(platform,OS.get_environment("SCARLET_"+platform.to_upper()),"portrait","MiniGame",dest.path_join(platform))
		if result!=OK:
			push_error("Export failed: "+platform+" "+error_string(result))
			quit(2)
			return
		print("EXPORT_OK ",platform)
	quit(0)
