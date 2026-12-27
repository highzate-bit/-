extends Control

const ServiceScript = preload("res://services.gd")
const SoundScript = preload("res://sound.gd")
const CastView = preload("res://cast_view.gd")
const CastPatterns = preload("res://enemy_patterns.gd")
const RouteScore = preload("res://route_patterns.gd")
const BossScore = preload("res://boss_score.gd")
const FIELD_UNITS := {
	"EA-01":["蜂群僚机","五条弹线一起展开，下一轮偏向另一侧。看两条线之间的空隙，别追着最外侧的弹跑。"],
	"EG-05":["信标指挥车","每个慢环都缺一块。先找缺口再贴过去，别把这一圈的出口当成下一圈的出口。"],
	"EG-07":["补给车","快慢珠弹沿同一条斜线排开。让整串通过再切回，第一颗经过不代表这条路已经安全。"],
	"EG-01":["重装履带车","两条弹轨并进，中间留缝。认准内侧两颗，不必横穿整排弹。"],
	"EN-01":["巡逻艇","两层弹弧的速度不同。先看中间豁口，等第二层过去再转回任务航线。"],
	"ES-01":["岸防雷达站","三支弹针每轮都转一个角度。看清上一轮扫到哪边，再向下一处空隙挪一步。"],
	"EN-02":["黑曜旗舰","四式各有两次点名；金色准星锁定的是旧位置。准星一出现就侧移，别为追着舰身亮环又折回旧弹线上。"]
}
const INK := Color("#0e201f")
const BG := Color("#0c1f1c")
const PANEL := Color("#1a332f")
const EDGE := Color("#3b5851")
const TXT := Color("#f4ebd6")
const MUTED := Color("#afc1b6")
const MINT := Color("#acd7c8")
const GOLD := Color("#eac28a")
const UNITS := {"FW-04":["领航翼","高速直线"],"MR-01":["微光蜂","吸附信标"],"FW-02":["云剪","扇形副射"],"USV-01":["白沫","护航中继"],"EXP-04":["夜萤","夜色显影"],"USV-02":["深潜","接力增效"],
	"FW-01":["穿梭翼","固定翼"],"FW-03":["折光翼","固定翼"],"FW-05":["伴飞翼","固定翼"],"MR-02":["重旋","旋翼机"],"MR-03":["四旋","旋翼机"],"MR-04":["折线旋翼","旋翼机"],"MR-05":["疾旋","旋翼机"],
	"USV-03":["护灯艇","伴航艇"],"USV-04":["潮线艇","伴航艇"],"EXP-01":["接力翼","试验机"],"EXP-02":["蜂群翼","试验机"],"EXP-03":["潮汐艇","试验艇"]}
const PHASE_TASKS := {
	"gate":["穿旗门","让机心从两面旗之间穿过。"],
	"clear":["打标靶","对准带标记的目标，让自动火力击破它。"],
	"beacon":["收信标","优先飞向青色菱形；躲过弹线再取下一枚。"],
	"light":["送灯火","拿到信标后，留在友艇的光圈里点灯。"],
	"escort_gate":["拦截","先对准威胁友艇的叹号目标，不必追场外的敌人。"],
	"handoff":["交能量","取能量后，停在友艇的接力圈里完成交付。"],
	"chain":["连双靶","找相同形状的标靶，在两秒内连续击破一对。"],
	"boss_seal":["破潮环","对准舰身的金色空心环；准星锁定后先侧移。"]
}
var svc
var sound_bus
var page: Control
var screen := ""
var selected := "M01"
var selected_slot := 0
var squad: Array = []
var missions: Array = []
var chapters:Array=[]
var map_chapter:=0
var unit_page:=0
var school_id:="M05"
var school_phase:=2
var school_form:=0
var school_origin:="map"
var drill_return:="school"
var active_run := ""
var battle
const Social=preload("res://moon/social.gd")
var mini_runtime
var refill:Social

func campaign_credit()->bool:
	if mini_runtime==null or not mini_runtime.wechat:return true
	if is_instance_valid(refill) and refill.visible:return false
	if mini_runtime.spend():return true
	refill=Social.new(mini_runtime,true)
	page.add_child(refill)
	refill.energy()
	return false

func close_sheet()->bool:
	if screen=="overdrive" and is_instance_valid(battle.social) and battle.social.visible:
		battle.social.dismiss()
		return true
	if is_instance_valid(refill) and refill.visible:
		refill.dismiss()
		return true
	return false
var last: Dictionary = {}
var receipt: Dictionary = {}
var face:Font = preload("res://fonts/ScarletSans.ttf")
var mono:Font = preload("res://fonts/ScarletSans.ttf")
var display_face:Font = preload("res://fonts/ScarletSerif.ttf")
var settings_from_title := false
var expert_choice := false
var art_bank := {}
var note := ""
# Test harness may set a private temporary profile before adding this node to the tree.
var profile_path := "user://blacktide_chapter1/save"

func _ready() -> void:
	get_tree().quit_on_go_back=false
	get_window().title="绯月蝶舞"
	get_viewport().size_changed.connect(_fit_page)
	var catalog:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/chapter.json"))
	missions=catalog.missions;chapters=catalog.chapters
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
	if "--campaign" in OS.get_cmdline_user_args():show_map()
	else:show_overdrive()

func show_overdrive()->void:
	fresh("overdrive")
	battle=load("res://moon/overdrive.gd").new()
	page.add_child(battle)
	battle.set_drag_preset(int(svc.state.settings.drag))
	battle.set_fx_low(bool(svc.state.settings.get("fx_low",false)))
	battle.cue.connect(sound_bus.play)
	battle.soundtrack_state.connect(sound_bus.score)
	battle.expert=expert_choice
	battle.leave_requested.connect(_arcade_map)
	battle.settings_requested.connect(_arcade_settings)
	battle.mini_insets.connect(_set_insets)
	mini_runtime=battle.mini_host

func _arcade_map()->void:
	expert_choice=battle.expert
	show_map()

func _arcade_settings()->void:
	settings_from_title=true
	expert_choice=battle.expert
	show_settings()

func _close_settings()->void:
	if settings_from_title:
		settings_from_title=false
		show_overdrive()
	else:show_map()

func mc() -> Dictionary:
	for m in missions:
		if m.id==selected: return m
	return missions[0]

func open_school(origin:String,id:String,phase:int,form:int)->void:
	school_origin=origin
	school_select(id,phase,form)

func school_select(id:String,phase:int=0,form:int=-1)->void:
	school_id=id;school_phase=phase;school_form=form
	var m:Dictionary={}
	for row in missions:
		if row.id==id:m=row;break
	if m.is_empty():show_map();return
	fresh("school")
	heading("飞行训练","观察或上机   /   不结算、不解锁")
	button("Back",277,24,65,46,"返回",leave_school)
	for i in chapters.size():
		var first:String=missions[i*5].id
		button("SchoolChapter%d"%(i+1),18+82*i,103,77,36,"第%d章"%(i+1),school_select.bind(first),i+1==int(m.chapter))
	for i in 5:
		var dest:String=missions[(int(m.chapter)-1)*5+i].id
		button("Lab_"+dest,18+65*i,146,61,35,dest,school_select.bind(dest),dest==id)
	for i in 3:
		button("Section%d"%i,18+109*i,188,105,37,"0%d %s"%[i+1,m.phases[i].name],school_select.bind(id,i,-1),i==phase)
	var names:Array=load("res://battle.gd").form_names(id) if phase==2 else []
	var sample=load("res://pattern_preview.gd").new()
	page.add_child(sample);sample.name="PatternPreview";sample.position=Vector2(18,233);sample.size=Vector2(324,208)
	sample.setup(m,phase,form)
	label(204,243,132,22,"实战弹道  /  循环",13,MINT)
	label(204,270,132,70,"金点：发射口\n实心：最新一轮\n空心：在途旧弹",12,TXT,true)
	var tip:String=RouteScore.hint(id) if int(m.chapter)>1 else PHASE_TASKS.get(m.phases[phase].objective,["","观察弹隙再移动。"])[1]
	if id=="M20" and phase==2:tip="箭头指下一轮缺口。等旧弹穿过，再跟缺口反向。"
	elif form>=0:
		tip=str(BossScore.HINTS[id][form]) if BossScore.HINTS.has(id) else str(load("res://battle.gd").BOSS_HINTS[form])
	label(204,344,132,85,tip,13,GOLD,true)
	if not names.is_empty():
		var w:=floorf((324.0-(names.size()-1)*4.0)/names.size())
		for i in names.size():
			button("Form%d"%i,18+i*(w+4),452,w,42,str(names[i]),school_select.bind(id,phase,i),i==form)
	else:
		label(18,447,324,42,"道中弹式   /   "+(RouteScore.title(id) if int(m.chapter)>1 else "第一章基础射手"),15,MINT)
	var title:String=str(names[form]) if form>=0 else str(m.phases[phase].name)
	label(18,500,324,55,("单招「%s」：躲过完整一式即可。"%title) if form>=0 else ("航段「%s」：%s。"%[title,phase_task(m.phases[phase])]),14,TXT,true)
	button("FreezePreview",18,570,116,48,"暂停预览",func():
		sample.frozen=not sample.frozen
		page.get_node("FreezePreview").text="继续预览" if sample.frozen else "暂停预览")
	button("StartDrill",142,570,200,48,"练这一招" if form>=0 else "练这一段",start_drill.bind("school"),true)

func leave_school()->void:
	if school_origin=="hangar":show_hangar()
	elif school_origin=="guide":show_field_guide()
	else:show_map()

func practice_weak()->void:
	school_id=selected;school_phase=int(last.get("phase_index",0));school_form=weak_form()
	start_drill("result")

func weak_form()->int:
	var hit:Dictionary=last.get("last_hit",{})
	if str(last.get("reason","")).begins_with("护盾耗尽") and int(hit.get("phase",-1))==int(last.get("phase_index",0)):
		return int(hit.get("form",-1))
	return -1

func start_drill(back:String)->void:
	drill_return=back
	var m:Dictionary={}
	for row in missions:
		if row.id==school_id:m=row.duplicate(true);break
	if m.is_empty() or not campaign_credit():return
	fresh("drill")
	battle=load("res://battle.gd").new();page.add_child(battle)
	battle.set_fx_low(bool(svc.state.settings.fx_low));battle.set_drag_preset(int(svc.state.settings.drag))
	m.paint=svc.active_paint()=="tide"
	var team:Array=squad.duplicate() if school_id==selected and not squad.is_empty() else ["FW-04","MR-01"]
	battle.configure_drill(m,team,school_phase,school_form)
	battle.cue.connect(_game_cue);battle.soundtrack_state.connect(sound_bus.score)
	sound_bus.score(int(m.chapter),battle.boss_spell>=0,false)
	battle.finished.connect(drill_done)
	battle.leave_requested.connect(func():drill_done({"win":false,"reason":"已结束本次演练。"}))

func drill_done(outcome:Dictionary)->void:
	if screen!="drill":return
	sound_bus.score(0,false,false)
	var title:String=battle.phase_info.name if school_form<0 else str(battle.form_names(school_id)[school_form])
	var hit:Dictionary=battle.last_hit.duplicate()
	var elapsed:float=battle.sortie_elapsed
	battle=null
	fresh("drill_result")
	heading("演练完成" if outcome.get("win",false) else "演练返航","训练记录   /   不写入战役")
	line_section(130,school_id+"   /   "+title,"TRAINING")
	label(19,170,322,65,str(outcome.get("reason","")),18,TXT,true)
	label(19,245,322,75,"演练时长 %.1f 秒\n最后受击：%s"%[elapsed,hit.get("title","无")],15,MUTED,true)
	button("Again",18,367,324,50,"重练同一招" if school_form>=0 else "重练同一段",start_drill.bind(drill_return),true)
	button("LeaveDrill",18,434,324,48,"返回战役结算" if drill_return=="result" else "返回训练选择",leave_drill)

func leave_drill()->void:
	if drill_return=="result":show_result()
	else:school_select(school_id,school_phase,school_form)

# The game is drawn in fixed 360 x 640 coordinates. Count letterbox bars
# against the device insets first. Scale the page, not the simulation.
var mini_edges:=Vector2.ZERO

func _set_insets(top:float,bottom:float)->void:
	mini_edges=Vector2(top,bottom)
	_fit_page()

func _fit_page()->void:
	if not is_instance_valid(page):return
	var pixels:=Vector2(get_window().size)
	if pixels.x<=0. or pixels.y<=0.:return
	var plane_height:=minf(pixels.y,pixels.x*640./360.)
	var bar:=(pixels.y-plane_height)*.5
	var inset_top:=maxf(0.,mini_edges.x*pixels.y-bar)*640./plane_height
	var inset_bottom:=maxf(0.,mini_edges.y*pixels.y-bar)*640./plane_height
	var factor:=clampf((640.-inset_top-inset_bottom)/640.,.2,1.)
	page.scale=Vector2.ONE*factor
	page.position=Vector2(180.*(1.-factor),inset_top)

func fresh(id:String) -> void:
	if is_instance_valid(page):
		remove_child(page)
		page.queue_free()
	page=Control.new()
	page.name="Page"
	add_child(page)
	page.size=Vector2(360,640)
	_fit_page()
	screen=id
	var paper:=block(0,0,360,640,BG)
	if id not in ["overdrive","battle","drill"]:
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

func tex(id:String,x:float,y:float,w:float,h:float,parent:Control=null,cover:bool=false) -> void:
	if not art_bank.has(id):
		var path:="res://art/"+id+".png"
		if not ResourceLoader.exists(path):return
		art_bank[id]=load(path)
	var tr:=TextureRect.new()
	(parent if parent!=null else page).add_child(tr)
	tr.position=Vector2(x,y);tr.size=Vector2(w,h);tr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	tr.texture=art_bank[id];tr.mouse_filter=Control.MOUSE_FILTER_IGNORE;tr.clip_contents=true

func heading(title:String, tag:String) -> void:
	block(18,18,3,10,GOLD)
	label(27,12,215,20,"幽 灵 蜂 巢   ·   绯 月 蝶 舞",11,MINT)
	label(17,33,270,42,title,29)
	label(18,77,325,22,tag,12,MUTED)

func line_section(y:int,txt:String,tag:String) -> void:
	label(18,y,185,21,txt,15,TXT)
	label(195,y+1,146,20,tag,10,MINT,false,null,2,true)
	block(18,y+23,324,1,EDGE)

func show_map() -> void:
	fresh("map")
	var n:int=svc.state.cleared.size()
	var recommended:Dictionary={}
	for m in missions:
		if svc.is_unlocked(m.id) and not svc.state.cleared.has(m.id):
			recommended=m
			break
	if map_chapter==0:map_chapter=int(recommended.get("chapter",chapters.size()))
	heading("黑曜潮线","第 %d 章   /   %s"%[map_chapter,chapters[map_chapter-1].title])
	button("Overdrive",184,24,85,42,"绯月蝶舞",show_overdrive,true)
	button("Settings",277,24,65,42,"设置",show_settings)
	var card:Control
	if not recommended.is_empty():
		card=button("CampaignCard",18,109,324,86,"",pick_stage.bind(str(recommended.id)))
	else:
		card=block(18,109,324,86,PANEL)
	var color:=Color(str(recommended.get("color","#acd7c8")))
	tex(str(recommended.get("id",missions.back().id)),209,3,111,80,card,true)
	block(0,0,4,86,color,card)
	label(13,5,193,20,"推荐出击   /   "+str(recommended.id) if not recommended.is_empty() else "航线档案   /   COMPLETE",12,color,false,card)
	var rec:=label(13,27,193,30,str(recommended.get("name","全战役已完成")),22,TXT,false,card)
	rec.name="Recommendation"
	label(14,59,193,20,("已完成 %d/%d   ·   前往编队 →"%[n,missions.size()]) if not recommended.is_empty() else "全部航线均可自由复飞",12,MUTED,false,card)
	var tab_w:float=(324.0-4*(chapters.size()-1))/chapters.size()
	for j in chapters.size():
		var number:=int(chapters[j].id)
		button("Chapter_"+str(number),18+j*(tab_w+4),198,tab_w,32,"第%d章"%number,_change_chapter.bind(number),map_chapter==number)
	var i:=0
	for m:Dictionary in missions:
		if int(m.chapter)!=map_chapter:continue
		var id:=str(m.id)
		var open:bool=svc.is_unlocked(id)
		var cleared:bool=svc.state.cleared.has(id)
		var col:=Color(m.color) if open else Color("#889d9f")
		var item:=button("Stage_"+id,18,233+i*62,324,56,"",pick_stage.bind(id))
		tex(id,1,1,64,54,item,true)
		if not open:block(1,1,64,54,Color(0.08,0.05,0.12,.46),item)
		block(65,1,3,54,col,item)
		label(77,3,159,25,m.name,17,TXT if open else MUTED,false,item)
		label(78,29,160,21,"%s   /   %s"%[id,m.code],10,col,false,item,0,true)
		label(225,4,88,24,("%s 级"%str(svc.state.cleared[id].get("rank","B"))) if cleared else ("推荐" if id==recommended.get("id","") else ("可出击" if open else "未开放")),12,col,false,item,2)
		label(230,30,82,18,"%02d SEC"%int(m.duration_s),10,MUTED,false,item,2,true)
		i+=1
	block(18,555,324,1,EDGE)
	button("Career",18,565,78,44,"生涯航材",show_career)
	button("FieldGuide",100,565,78,44,"敌情图鉴",show_field_guide.bind("EA-01"))
	button("Cabin",182,565,78,44,"涂装工坊",show_cabin)
	button("FlightSchool",264,565,78,44,"飞行训练",open_school.bind("map","M05",2,0))
	label(18,612,324,20,note if not note.is_empty() else "想单独练某一招？在飞行训练中选章、选关、选招。",11,MUTED)
	note=""

func show_career()->void:
	fresh("career")
	heading("飞行生涯","累计航材   /   不消耗，不影响战力")
	button("Back",277,24,65,46,"海图",show_map)
	var c:Dictionary=svc.career_progress()
	block(18,113,324,124,PANEL)
	label(33,123,290,35,str(c.title),23,MINT)
	label(33,161,290,30,("累计 %d · 已获最高称号"%int(c.points)) if c.top else ("累计 %d · 距下一级还差 %d"%[int(c.points),int(c.next)-int(c.points)]),14,TXT)
	block(33,205,294,5,EDGE)
	var ratio:=1.0 if c.top else float(int(c.points)-int(c.floor))/maxf(1.0,float(int(c.next)-int(c.floor)))
	if ratio>0.0:block(33,205,294*ratio,5,MINT)
	line_section(264,"荣誉阶梯","FLIGHT RECORD")
	for i in svc.CAREER_MARKS.size():
		label(28,294+i*40,296,34,"%04d    /    %s%s"%[svc.CAREER_MARKS[i],svc.CAREER_NAMES[i],"   ◂ 当前" if i==int(c.tier) else ""],15,MINT if i==int(c.tier) else TXT)
	label(22,513,316,82,"首通 +160；再次通关 +80。失利不扣航材。旧航材自动计入称号，不用兑换，也不影响关卡解锁。",14,MUTED,true)

func _change_chapter(value:int)->void:
	map_chapter=value;show_map()

func show_field_guide(id:String="EA-01")->void:
	fresh("field_guide")
	var row:Array=FIELD_UNITS[id]
	heading("敌情图鉴","辨认发射者   /   观察弹形，再看躲法")
	button("Back",277,24,65,46,"海图",show_map)
	block(18,108,324,207,PANEL)
	label(30,111,196,31,str(row[0]),20,TXT)
	label(225,113,102,25,id,14,MINT,false,null,2,true)
	if id=="EN-02":
		tex(id,54,149,252,117)
	else:
		var sample:=CastView.new()
		sample.model=id
		page.add_child(sample);sample.position=Vector2(27,147);sample.size=Vector2(306,128)
	var stages:=PackedStringArray()
	for m in missions:
		if id in m.opponent_models:stages.append(str(m.id))
	var excerpt:PackedStringArray=stages.slice(0,5)
	label(30,281,300,26,"出没航线   "+" · ".join(excerpt)+(" 等%d关"%stages.size() if stages.size()>5 else ""),12,MUTED)
	label(18,320,324,28,str(CastPatterns.TITLES.get(id,"旗舰四式 · 终局点名")),18,MINT)
	label(18,349,324,57,str(row[1]),14,TXT,true)
	line_section(410,"选择敌人","FIELD INDEX   /   07")
	var keys:=FIELD_UNITS.keys()
	for i in keys.size():
		var unit:=str(keys[i])
		var w:int=324 if i==6 else 104
		button("Info_"+unit,18+110*(i%3),437+50*floori(i/3.0),w,44,str(FIELD_UNITS[unit][0]),show_field_guide.bind(unit),unit==id)
	button("PatternAtlas",18,584,324,45,"航线弹道图鉴   /   预览与演练",open_school.bind("guide","M06",0,-1))

func pick_stage(id:String) -> void:
	if not svc.is_unlocked(id):
		note="先完成前一条航线即可开放本关。"
		show_map()
		return
	selected=id;map_chapter=int(mc().chapter);selected_slot=0;unit_page=0;squad=svc.squad_for(id).duplicate()
	show_hangar()

func phase_task(p:Dictionary)->String:
	return "%s ×%d"%[PHASE_TASKS.get(p.objective,["完成",""])[0],int(p.required)]

func show_hangar() -> void:
	fresh("hangar")
	var m:=mc()
	if int(m.chapter)>1:
		label(18,10,253,18,"%s   /   第 %d 章   ·   %s"%[m.id,int(m.chapter),m.tag],12,MUTED)
		label(17,27,248,35,"出击编队",25)
		label(18,61,325,18,"道中弹式   /   "+RouteScore.title(selected),12,MINT).name="RoutePattern"
		label(18,80,325,23,RouteScore.hint(selected),13,TXT).name="RouteAdvice"
	else:
		heading("出击编队","%s    /    %s"%[m.id,m.tag])
	button("Back",277,24,65,46,"海图",show_map)
	var accent:=Color(str(m.color))
	block(18,107,324,120,PANEL)
	block(18,107,4,41,accent)
	tex(selected,269,109,71,37,null,true)
	label(29,109,151,35,m.name,20)
	label(162,113,99,26,"航段任务   /   03",12,accent)
	for i in m.phases.size():
		var phase:Dictionary=m.phases[i]
		var x:int=23+106*i
		block(x,151,102,70,INK)
		label(x+6,153,29,18,"0%d"%(i+1),11,accent,false,null,0,true)
		label(x+31,153,64,18,"%d–%d s"%[int(phase.start_s),int(phase.end_s)],10,MUTED,false,null,2,true)
		label(x+6,173,92,21,str(phase.name),12,MUTED).name="BriefName%d"%i
		label(x+6,194,92,24,phase_task(phase),14,TXT).name="BriefAction%d"%i
	line_section(240,"选择编队槽","FORMATION  /  %d"%int(svc.state.slots))
	var count:=int(svc.state.slots)
	var width:float=(324.0-6.0*(count-1))/count
	for j in range(count):
		var id:=str(squad[j]) if j<squad.size() else ""
		var card:=button("Slot_"+str(j),18+j*(width+6),268,width,81,"",slot_click.bind(j))
		if j==selected_slot:block(0,0,width,3,MINT,card)
		var role:String=["主机","支援","后备"][j]
		label(7,4,width-12,17,role+"  /  0"+str(j+1),11,MINT if j==selected_slot else MUTED,false,card)
		if not id.is_empty():tex(id,2,19,width-4,37,card)
		label(4,57,width-8,20,id if id else "留空",12,TXT,false,card,1,true if id else false)
	var units:Array=svc.available_units(selected)
	var pages:=maxi(1,ceili(units.size()/6.0))
	unit_page=clampi(unit_page,0,pages-1)
	if pages==1:line_section(360,"点机体装入高亮槽","AVAILABLE UNITS")
	else:
		label(18,357,155,27,"可选机体  %d / %d"%[unit_page+1,pages],15,TXT)
		button("PrevUnits",192,351,72,34,"上一页",_unit_page.bind(-1)).disabled=unit_page==0
		button("NextUnits",270,351,72,34,"下一页",_unit_page.bind(1)).disabled=unit_page==pages-1
	for i in mini(6,units.size()-6*unit_page):
		var id:=str(units[i+6*unit_page]);var b:=button("Unit_"+id,18+(i%3)*110,389+floori(i/3.0)*54,104,48,"",unit_click.bind(id))
		label(7,2,90,23,str(UNITS.get(id,[id,""])[0]),14,TXT,false,b)
		var suffix:=" · 借" if not svc.state.owned.has(id) else ""
		label(7,25,91,19,id+suffix,10,GOLD if not suffix.is_empty() else MUTED,false,b)
	var status:="主机改变手感；支援机改变副射、吸附或护航。"
	if selected_slot<squad.size():
		var sid:=str(squad[selected_slot])
		status="%s  /  %s   ·   %s"%[sid,str(UNITS[sid][0]),str(UNITS[sid][1])]
	label(18,500,222,40,status,12,MUTED,true)
	if selected_slot>0:button("ClearSlot",250,499,92,43,"卸下",clear_slot)
	button("Preview",18,555,98,54,"弹道预览",open_school.bind("hangar",selected,0,-1))
	button("Launch",124,555,218,54,"开始飞行  /  %d 秒"%int(m.duration_s),launch,true)
	if BossScore.BRIEFS.has(selected):
		label(18,607,324,33,"首领战  /  "+str(BossScore.BRIEFS[selected]),12,GOLD,true).name="BossAdvice"
	else:
		label(18,608,324,24,"每航段限一次：擦过 3 枚不同敌弹，回声少等 2 秒。",12,MUTED,false,null,1).name="GrazeBrief"

func slot_click(j:int) -> void:
	selected_slot=j
	show_hangar()

func _unit_page(step:int)->void:
	unit_page+=step;show_hangar()

func unit_click(id:String) -> void:
	var next:=squad.duplicate()
	var pos:=mini(selected_slot,next.size())
	var old:=next.find(id)
	if old>=0 and old!=pos:
		if pos<next.size():
			var tmp=next[pos];next[pos]=id;next[old]=tmp
		else:
			# Selecting an already assigned unit in an empty slot just selects its current slot.
			selected_slot=old
			show_hangar()
			return
	elif old<0:
		if pos<next.size():next[pos]=id
		else:next.append(id)
	if svc.set_squad(selected,next):squad=next;selected_slot=pos
	show_hangar()

func clear_slot() -> void:
	if selected_slot>0 and selected_slot<squad.size():
		var next:=squad.duplicate()
		next.remove_at(selected_slot)
		if svc.set_squad(selected,next):squad=next
	show_hangar()

func launch() -> void:
	if screen!="hangar":return
	_start_sortie()

func _retry_same_squad()->void:
	if screen=="result" and not bool(last.get("win",true)) and bool(receipt.get("ok",false)):
		_start_sortie()

func _start_sortie()->void:
	if not svc.set_squad(selected,squad) or not campaign_credit():return
	active_run=svc.begin_run(selected)
	if active_run.is_empty():
		if mini_runtime!=null and mini_runtime.wechat:mini_runtime.host.undoStart()
		note="无法建立本次记录，请重新选关。"
		show_map()
		return
	fresh("battle")
	battle=load("res://battle.gd").new()
	page.add_child(battle)
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battle.finished.connect(_settle)
	battle.leave_requested.connect(_abandon)
	battle.cue.connect(_game_cue)
	battle.soundtrack_state.connect(sound_bus.score)
	battle.set_drag_preset(int(svc.state.settings.drag))
	var m:=mc().duplicate(true)
	m["paint"]=str(svc.active_paint())=="tide"
	battle.set_fx_low(bool(svc.state.settings.get("fx_low",false)))
	battle.configure(m,squad.duplicate())

func _abandon() -> void:
	if screen!="battle":return
	_settle({"mission_id":selected,"win":false,"reason":"已主动返航","hits":battle.hits,"seal":battle.seal,"score":battle.score,"phase_log":battle.phase_log.duplicate(true)})

func _settle(result:Dictionary) -> void:
	if screen!="battle":return
	sound_bus.score(0,false,false)
	last=result.duplicate(true)
	last["phase_index"]=int(battle.phase_index)
	last["phase_count"]=int(battle.phase_count)
	last["phase_goal"]=int(battle.phase_goal)
	last["last_hit"]=battle.last_hit.duplicate()
	last["grazes"]=int(battle.grazes)
	last["echo_boosts"]=int(battle.echo_boosts)
	receipt=svc.settle(active_run,last)
	sound_bus.play("win" if last.win else "lose")
	battle=null
	if not receipt.get("ok",false):
		storage_retry()
		return
	show_result()

func _next_stage() -> void:
	for i in range(missions.size()-1):
		if missions[i].id==selected:pick_stage(missions[i+1].id);return
	show_archive()

func _flight_hint(win:bool)->String:
	if win:
		var next=mc().first_clear.next_mission
		for m in missions:
			if m.id==next:return "下一关「%s」先%s。"%[m.name,phase_task(m.phases[0])]
		return "四章二十条航线已全部完成，编队正在返港。可在航线档案中重读尾声。"
	var phases:Array=mc().phases
	var i:=clampi(int(last.get("phase_index",0)),0,phases.size()-1)
	var p:Dictionary=phases[i]
	var tip:String=PHASE_TASKS.get(p.objective,["","先完成本段目标。"])[1]
	if p.objective=="clear" and selected=="M04":tip="等扫描线照出蜂群再射击；回声也能让它们显形。"
	var reason:=str(last.get("reason",""))
	if reason.begins_with("护盾耗尽"):tip="先留一条退路，贴近的子弹用回声清掉，不必追求擦弹。"
	elif reason.begins_with("护航耐久"):tip="优先拦截正逼近友艇的叹号目标，别被侧面的射手引开。"
	var deficit:=maxi(0,int(p.required)-int(last.get("phase_count",0)))
	var prefix:="第%d段「%s」"%[i+1,p.name]
	var hit:Dictionary=last.get("last_hit",{})
	if reason.begins_with("护盾耗尽") and not hit.is_empty():
		var tactic:=tip
		var form:=int(hit.get("form",-1))
		if form>=0:
			tactic=str(BossScore.HINTS[selected][form]) if BossScore.HINTS.has(selected) else str(load("res://battle.gd").BOSS_HINTS[form])
		elif hit.type=="bullet" and RouteScore.SCORE.has(selected):tactic=RouteScore.hint(selected)
		return "%s · 最后受击：%s。%s"%[prefix,hit.title,tactic]
	if reason.begins_with("护航耐久"):return "%s · 护航艇失守。%s"%[prefix,tip]
	if reason.begins_with("已主动"):return "%s · 主动返航，未记为受击失败。"%prefix
	return "%s · %s还差 %d 次。%s"%[prefix,PHASE_TASKS.get(p.objective,["任务"])[0],deficit,tip]

func show_result() -> void:
	fresh("result")
	var win:=bool(last.get("win",false))
	var col:=MINT if win else GOLD
	heading("航线完成" if win else "本次返航","%s   /   %s    ·    %s"%[selected,mc().name,"航行记录" if win else "未达成任务"])
	block(18,107,324,110,PANEL)
	block(18,107,4,110,col)
	label(31,114,142,23,"战 绩",12,col)
	label(31,135,156,64,str(receipt.get("rank","—")) if win else "—",49,col,false,null,0,true)
	label(163,124,160,31,"%06d  分"%int(last.get("score",0)),19)
	label(163,154,165,26,"受击 %d 次   ·   航印%s"%[int(last.get("hits",0)),"已获" if last.get("seal",false) else "未获"],12,MUTED)
	label(163,181,173,24,"擦弹 %d   ·   加速 %d 次"%[int(last.get("grazes",0)),int(last.get("echo_boosts",0))],12,MINT).name="GrazeReport"
	line_section(231,"飞行记录","DEBRIEF")
	var logstage:Array=last.get("phase_log",[])
	for i in 3:
		var p:Dictionary=mc().phases[i]
		var entry=logstage[i] if i<logstage.size() else null
		var info:="未完成"
		if typeof(entry)==TYPE_DICTIONARY:info="%d / %d"%[int(entry.get("done",0)),int(entry.get("required",p.required))]
		elif win:info="已完成"
		elif i==last.get("phase_index",0):info="%d / %d"%[int(last.get("phase_count",0)),int(p.required)]
		else:info="未抵达"
		var suffix:="  ·  经转场门" if entry is Dictionary and entry.get("shortcut",false) else ""
		label(20,262+i*29,230,26,"0%d    %s%s"%[i+1,p.name,suffix],14,TXT)
		label(241,262+i*29,98,26,info,13,col if entry!=null else MUTED,false,null,2)
		block(19,289+i*29,322,1,EDGE)
	var pay:=int(receipt.get("parts",0))
	var desc:=str(last.get("reason","飞行结束"))
	if win and receipt.get("first",false):
		var extra:=str(receipt.get("new_unit",""))
		if not extra.is_empty():desc="首次通关 · 新机体 "+extra
		elif int(receipt.get("new_slots",0))>0:desc="首章完成 · 永久开放第三个编队槽"
		elif mc().first_clear.award.type=="profile_badge":desc="首次通关 · 获得「锻炉」纪念徽记"
		elif mc().first_clear.award.type=="epilogue":desc="全战役通关 · 已收录返航尾声"
		else:desc="首次通关 · 航线记录已归档"
	block(18,359,324,64,PANEL)
	label(29,361,305,25,desc,13,TXT,false)
	label(29,388,300,25,"航材 +%d   /   累计 %d · %s"%[pay,int(svc.state.parts),svc.career_progress().title],13,col)
	line_section(435,"下一步" if win else "复飞提示","NEXT SORTIE" if win else "FLIGHT COACH")
	label(20,461,320,58,_flight_hint(win),14,TXT,true).name="NextHint"
	if win:
		var title:="下一关   →"
		var next=mc().first_clear.next_mission
		if next==null:title="全战役通关   /   阅读尾声"
		else:
			for m in missions:
				if m.id==next and int(m.chapter)>map_chapter:title="进入第 %d 章   →"%int(m.chapter);break
		button("Next",18,536,324,46,title,_next_stage,true)
		button("Replay",18,591,157,39,"重新编队",pick_stage.bind(selected))
		button("Map",185,591,157,39,"回到海图",show_map)
	else:
		button("PracticeWeak",18,536,157,46,"练这一招" if weak_form()>=0 else "练这一段",practice_weak,true)
		button("QuickRetry",185,536,157,46,"原编队重飞",_retry_same_squad)
		button("Replay",18,591,157,39,"调整编队",pick_stage.bind(selected))
		button("Map",185,591,157,39,"回到海图",show_map)
	note=""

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
	setting_row("DragGain",338,"拖动灵敏度","仅影响鼠标和触屏拖动",["精细","标准","灵敏"][int(svc.state.settings.drag)],true,cycle_drag)
	line_section(422,"飞行操作","操 作")
	var keys:=["方向键","Shift","Space","Esc"]
	var actions:=["移动 · 也可按住鼠标左键拖动","按住低速穿弹，自动射击","释放回声，消除敌弹","暂停战斗"]
	for i in 4:
		var y:=464+38*i
		block(19,y,68,27,PANEL)
		label(19,y,68,27,keys[i],12,MINT,false,null,1,i>0)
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

func show_cabin() -> void:
	fresh("cabin")
	heading("涂装工坊","纯外观   /   不改变移动、护盾或伤害")
	button("Back",277,24,65,46,"海图",show_map)
	var garment:=str(svc.active_paint())
	block(18,112,324,160,PANEL)
	block(32,126,35,3,MINT if garment=="default" else GOLD)
	tex("FW-04",65,127,230,116)
	label(28,245,300,19,"FW-04     /     "+("VALDIA" if garment=="default" else "TIDELIGHT"),11,MINT,false,null,1,true)
	label(18,290,320,32,"航线进度    %d / %d"%[svc.state.cleared.size(),missions.size()],18)
	label(18,331,320,42,"完成第一章的五条航线，即可装备「潮光」飞行尾迹。",13,MUTED,true)
	button("DefaultPaint",18,395,324,47,("已装备    " if garment=="default" else "装备    ")+"制式涂装",wear.bind("default"))
	if svc.has_paint("tide"):
		button("Tide",18,452,324,47,("已装备    " if garment=="tide" else "装备    ")+"潮光尾迹",wear.bind("tide"),true)
	else:
		label(18,452,324,47,"潮光尾迹 · 通关第一章后解锁",14,MUTED,false,null,1)
	if svc.state.cleared.has("M18"):
		button("Archive",18,517,324,47,"航线档案    /    徽记与返航记录",show_archive)
	else:label(18,520,324,53,note if not note.is_empty() else "尾迹仅改变外观，不影响飞行性能。",12,MUTED,true)
	note=""
	button("Return",18,583,324,44,"返回航线",show_map)

func show_archive()->void:
	fresh("archive")
	var finale:bool=svc.state.cleared.has("M20")
	heading("航线档案","编队保管室   /   永久纪念物")
	button("ArchiveMap",277,24,65,46,"海图",show_map)
	block(18,113,324,140,PANEL);block(18,113,4,140,GOLD)
	label(30,121,290,24,"M18   /   FORGE MARK",12,GOLD,false,null,0,true)
	label(30,151,290,34,"锻炉纪念徽记",23,TXT)
	label(30,189,292,52,"齿轮环里嵌着两块同形的铜片。那天在兵工熔炉上空，每次连锁都要靠编队认出同一对标记。",13,MUTED,true)
	block(18,278,324,240,INK);block(18,278,4,240,MINT)
	label(30,288,290,24,"M20   /   HOMEWARD",12,MINT,false,null,0,true)
	label(30,322,290,33,"尾声 · 返港" if finale else "尚未归港",22,TXT).name="EpilogueTitle"
	var story:="通关「猩红终章」后，返港记录将在这里归档。"
	if finale:story="最后一枚潮环熄灭时，耳机里没有欢呼。领航翼先点了一下灯，海面上的护航艇跟着闪了两下。\n\n归航线绕过最初的跑道。风向袋仍朝着海面，这次，编队里的每一个呼号都答了到。"
	label(30,365,286,136,story,15,TXT,true).name="EpilogueText"
	button("Back",18,558,324,52,"返回海图",show_map,true)

func wear(id:String) -> void:
	if svc.equip_paint(id):note="已装备，下一次出击可见。"
	show_cabin()

func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		if close_sheet():return
		if screen in ["battle","drill","overdrive"] and is_instance_valid(battle):
			battle.set_hold(true)
		elif screen=="settings":_close_settings()
		elif screen=="school":leave_school()
		elif screen=="drill_result":leave_drill()
		elif screen=="map": ask_quit()
		elif screen not in ["storage_error","unwritten"]: show_map()

func _unhandled_key_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE and screen not in ["battle","drill","overdrive"]:
		if screen=="settings":_close_settings()
		elif screen=="school":leave_school()
		elif screen=="drill_result":leave_drill()
		elif screen=="map":ask_quit()
		elif screen not in ["storage_error","unwritten"]:show_map()
		get_viewport().set_input_as_handled()

func ask_quit() -> void:
	fresh("quit")
	heading("结束飞行？","已结算的航材、编队和关卡进度均已保存。")
	button("Stay",18,278,324,49,"继续游戏",show_map,true)
	button("Quit",18,343,324,49,"退出",get_tree().quit)


func _game_cue(kind:String) -> void:
	if kind in ["tap","pick","hurt","phase","pulse","graze_ready","clock_turn"]: sound_bus.play(kind)

func storage_retry() -> void:
	fresh("unwritten")
	heading("结算尚未保存","未显示到账，也不会重复发放。")
	label(20,197,320,115,"设备暂时无法写入进度。保留此页面，释放一些存储空间后重试保存。",16,TXT,true)
	button("RetrySave",18,407,324,52,"重试保存本次结果",retry_settlement,true)

func retry_settlement() -> void:
	receipt=svc.settle(active_run,last)
	if receipt.get("ok",false): show_result()
	else: storage_retry()
