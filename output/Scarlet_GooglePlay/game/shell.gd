extends Control

const ServiceScript = preload("res://services.gd")
const SoundScript = preload("res://sound.gd")
const INK := Color("#0e201f")
const BG := Color("#0c1f1c")
const PANEL := Color("#1a332f")
const EDGE := Color("#3b5851")
const TXT := Color("#f4ebd6")
const MUTED := Color("#afc1b6")
const MINT := Color("#acd7c8")
const GOLD := Color("#eac28a")
var svc
var sound_bus
var page: Control
var screen := ""
var battle
var face:Font = preload("res://fonts/ScarletSans.ttf")
var mono:Font = preload("res://fonts/ScarletSans.ttf")
var display_face:Font = preload("res://fonts/ScarletSerif.ttf")
var expert_choice := false
var profile_path := "user://flight_settings"

func _ready() -> void:
	get_tree().quit_on_go_back=false
	get_window().title="绯月蝶舞"
	svc=ServiceScript.new()
	add_child(svc)
	sound_bus=SoundScript.new()
	add_child(sound_bus)
	if not svc.open_profile(profile_path):
		fresh("storage_error")
		heading("存档暂不可用","为保护原有进度，本次没有覆盖存档。")
		label(22,200,315,124,"请确认设备有可写空间，然后重新打开游戏。若已有损坏的存档，请先备份。",16,TXT,true)
		return
	sound_bus.active=bool(svc.state.settings.get("sound",true))
	sound_bus.set_music_enabled(bool(svc.state.settings.music))
	show_overdrive()

func show_overdrive()->void:
	fresh("overdrive")
	battle=load("res://moon/overdrive.gd").new()
	page.add_child(battle)
	battle.set_drag_preset(int(svc.state.settings.drag))
	battle.set_fx_low(bool(svc.state.settings.get("fx_low",false)))
	battle.cue.connect(sound_bus.play)
	battle.soundtrack_state.connect(sound_bus.score)
	battle.expert=expert_choice
	battle.leave_requested.connect(ask_quit)
	battle.settings_requested.connect(_arcade_settings)
	battle.policy_requested.connect(show_policy)

func _arcade_settings()->void:
	expert_choice=battle.expert
	show_settings()

func _close_settings()->void:
	show_overdrive()

func fresh(id:String) -> void:
	if is_instance_valid(page):
		remove_child(page)
		page.queue_free()
	page=Control.new()
	page.name="Page"
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen=id
	var paper:=block(0,0,360,640,BG)
	if id!="overdrive":
		var wash:=ShaderMaterial.new()
		wash.shader=preload("res://moon/sky.gdshader")
		wash.set_shader_parameter("simple",true)
		paper.material=wash
		block(0,0,360,640,Color(BG,.45))

func block(x:float,y:float,w:float,h:float,color:Color,parent:Control=null) -> ColorRect:
	var p:=ColorRect.new()
	p.color=color
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	(parent if parent!=null else page).add_child(p)
	p.position=Vector2(x,y)
	p.size=Vector2(w,h)
	return p

func label(x:float,y:float,w:float,h:float,words:String,sz:int=14,col:Color=TXT,wrap:bool=false,parent:Control=null,align:int=0,code:bool=false) -> Label:
	var a:=Label.new()
	(parent if parent!=null else page).add_child(a)
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.text=words
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE
	a.horizontal_alignment=align as HorizontalAlignment
	a.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	a.add_theme_font_override("font",mono if code else (display_face if sz>=19 else face))
	a.add_theme_font_size_override("font_size",sz)
	a.add_theme_color_override("font_color",col)
	a.add_theme_constant_override("line_spacing",1)
	if wrap: a.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	a.clip_text=true
	return a

func style(c:Color,b:Color=Color.TRANSPARENT,n:int=0) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=c
	s.border_color=b
	s.set_border_width_all(n)
	s.set_corner_radius_all(1)
	s.content_margin_top=0;s.content_margin_bottom=0;s.content_margin_left=2;s.content_margin_right=2
	return s

func button(id:String,x:float,y:float,w:float,h:float,t:String,callable:Callable,accent:bool=false) -> Button:
	var b:=Button.new()
	b.name=id;page.add_child(b);b.position=Vector2(x,y);b.size=Vector2(w,h);b.text=t
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.focus_mode=Control.FOCUS_ALL
	b.add_theme_font_override("font",face);b.add_theme_font_size_override("font_size",14)
	b.add_theme_color_override("font_color",INK if accent else TXT)
	b.add_theme_color_override("font_hover_color",INK if accent else TXT)
	b.add_theme_color_override("font_pressed_color",INK if accent else TXT)
	b.add_theme_stylebox_override("normal",style(MINT if accent else PANEL,EDGE,0 if accent else 1))
	b.add_theme_stylebox_override("hover",style(Color("#dae9e2") if accent else Color("#253d43"),MINT,1))
	b.add_theme_stylebox_override("pressed",style(Color("#9cbdb6") if accent else Color("#314a4f"),MINT,1))
	b.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,GOLD,2))
	b.pressed.connect(func():sound_bus.play("tap");callable.call())
	return b

func heading(title:String, tag:String) -> void:
	block(18,18,3,10,GOLD)
	label(27,12,215,20,"绯 月 蝶 舞",11,MINT)
	label(17,33,270,42,title,29)
	label(18,77,325,22,tag,12,MUTED)

func line_section(y:int,txt:String,tag:String) -> void:
	label(18,y,185,21,txt,15,TXT)
	label(195,y+1,146,20,tag,10,MINT,false,null,2,true)
	block(18,y+23,324,1,EDGE)

func setting_row(id:String,y:int,title:String,desc:String,value:String,active:bool,action:Callable)->void:
	var row:=button(id,18,y,324,57,"",action)
	label(14,4,210,25,title,15,TXT,false,row)
	label(14,27,230,22,desc,11,MUTED,false,row)
	block(231,13,1,31,EDGE,row)
	if id in ["Sound","Music"]:
		var rail:=Panel.new()
		var track:=style(Color("#9ac3be") if active else Color("#475b61"))
		track.set_corner_radius_all(12)
		rail.add_theme_stylebox_override("panel",track)
		rail.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(rail);rail.position=Vector2(256,17);rail.size=Vector2(44,23)
		var dot:=Panel.new()
		var knob:=style(BG if active else MUTED)
		knob.set_corner_radius_all(9)
		dot.add_theme_stylebox_override("panel",knob)
		dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		rail.add_child(dot);dot.position=Vector2(24 if active else 3,3);dot.size=Vector2(17,17)
		row.tooltip_text=title+" · "+value
	else:label(236,12,78,33,value+"  ›",14,MINT,false,row,1)

func show_settings() -> void:
	fresh("settings")
	heading("飞行设置","设置自动保存在本机")
	button("Back",277,24,65,42,"返回",_close_settings)
	line_section(113,"声音与画面","声 色")
	setting_row("Sound",149,"提示音效","按键、擦弹与招式预警","开启" if sound_bus.active else "关闭",sound_bus.active,toggle_sound)
	setting_row("Music",212,"战斗音乐","跟随战斗阶段切换曲目","开启" if svc.state.settings.music else "关闭",svc.state.settings.music,toggle_music)
	setting_row("FxLevel",275,"战斗特效","精简模式保留弹体和机心","精简" if svc.state.settings.fx_low else "标准",true,toggle_fx)
	setting_row("DragGain",338,"拖动灵敏度","调整滑动距离与自机位移的比例",["精细","标准","灵敏"][int(svc.state.settings.drag)],true,cycle_drag)
	line_section(422,"飞行操作","操 作")
	var keys:=["拖动","常速","回声","暂停"]
	var actions:=["在场内滑动移动，自机自动射击","点按切换聚焦，低速穿过弹隙","点按消除敌弹，擦弹补充回声","点按右上角或使用系统返回键"]
	for i in 4:
		var y:=464+38*i
		block(19,y,68,27,PANEL)
		label(19,y,68,27,keys[i],12,MINT,false,null,1,false)
		label(101,y,240,27,actions[i],13,TXT)

func toggle_music()->void:
	var enabled:=not bool(svc.state.settings.music)
	if svc.set_music(enabled):sound_bus.set_music_enabled(enabled)
	show_settings()

func cycle_drag()->void:
	svc.set_drag_preset((int(svc.state.settings.drag)+1)%3)
	show_settings()

func toggle_sound() -> void:
	var target:=not bool(sound_bus.active)
	if svc.set_sound(target):sound_bus.active=target
	show_settings()

func toggle_fx()->void:
	svc.set_fx_low(not bool(svc.state.settings.get("fx_low",false)))
	show_settings()

func show_policy()->void:
	expert_choice=battle.expert
	fresh("policy")
	heading("隐私政策","绯月蝶舞   /   Google Play   ·   1.16.0")
	button("Back",277,24,65,44,"返回",show_overdrive)
	line_section(117,"离线游玩","01")
	label(18,150,324,65,"游戏无需联网或注册账号。游戏不会收集、上传或分享你的个人信息。",14,TXT,true)
	line_section(226,"本机存档","02")
	label(18,260,324,76,"进度、成绩和设置只保存在本机。在系统设置中清除本应用的数据或卸载游戏，即可删除存档。删除后无法恢复。",14,TXT,true)
	line_section(350,"购买与付款","03")
	label(18,385,324,65,"购买和付款由 Google Play 按其隐私政策处理。游戏不读取付款资料。",14,TXT,true)
	line_section(464,"联系我们","04")
	label(18,498,324,59,"如有隐私问题，请通过 Google Play 商店页的开发者联系方式与我们联系。",14,TXT,true)
	button("Done",18,573,324,46,"返回标题",show_overdrive,true)

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		if screen in ["settings","quit","policy"]:show_overdrive()
		elif screen=="overdrive" and is_instance_valid(battle):battle.android_back()
		elif screen=="storage_error":get_tree().quit()

func _unhandled_key_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		if screen in ["settings","quit","policy"]:
			get_viewport().set_input_as_handled()
			show_overdrive()

func ask_quit()->void:
	expert_choice=battle.expert
	fresh("quit")
	heading("退出游戏？","下次可从已保存的航段继续旅程。")
	button("Stay",18,278,324,49,"返回标题",show_overdrive,true).grab_focus()
	button("Quit",18,343,324,49,"退出游戏",get_tree().quit)
