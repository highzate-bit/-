extends RefCounted
# Ink layers stay below live rounds; HUD never crosses the playable field.
const Leaf=preload("res://moon/leaf.gd")
const Hull=preload("res://moon/star_hull.gd")
const ViewArt=preload("res://moon/vistas.gd")
const REWARD_MARK:=preload("res://moon/douyin_reward.svg")
const WING:=preload("res://moon/paperwing.svg")
const BELL:=preload("res://moon/bell.svg")
const SWALLOW:=preload("res://moon/pilot.svg")
const PINION:=preload("res://moon/swallow_wing.svg")
const PLUME:=preload("res://moon/plume.svg")
const ORBS:=[preload("res://moon/rose.svg"),preload("res://moon/iris.svg"),preload("res://moon/ember.svg")]
const PAPER:=Color("#f4ebd6")
const ICE:=Color("#acd7c8")
const INK:=Color("#112522")
const DARK:=Color("#213935")
const ASH:=Color("#afc1b6")
const RED:=Color("#df8c6d")
const GOLD:=Color("#ebc486")
const RULE:=Color("#3e5951")
const CENTER:=HORIZONTAL_ALIGNMENT_CENTER
const RIGHT:=HORIZONTAL_ALIGNMENT_RIGHT
var serif:Font = preload("res://fonts/ScarletSerif.ttf")
var code:Font = preload("res://fonts/ScarletSans.ttf")
var bold:Font = preload("res://fonts/ScarletSans.ttf")
var face:Font
var c:Control
var time:=0.0
var low:=false
var gallery:=preload("res://moon/bestiary.gd").new()

func text(p:Vector2,s:String,sz:int,tint:Color,f:Font=null,w:float=-1.,align:HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT)->void:
	c.draw_string(f if f else face,p,s,align,w,sz,tint)

func center(y:float,s:String,sz:int,tint:Color,f:Font=null)->void:
	text(Vector2(0,y),s,sz,tint,f,360,CENTER)

func line(a:Vector2,b:Vector2,col:Color,w:float=1.)->void:
	c.draw_line(a,b,col,w,true)

func diamond(p:Vector2,x:float,y:float,col:Color)->void:
	c.draw_colored_polygon(PackedVector2Array([p-Vector2(x,0),p-Vector2(0,y),p+Vector2(x,0),p+Vector2(0,y)]),col)

func star(p:Vector2,s:float,col:Color)->void:
	diamond(p,s*.18,s,col)
	diamond(p,s*.72,s*.15,col)

func rim(p:Vector2,r:float,col:Color,w:=1.)->void:
	c.draw_arc(p,r,0,TAU,80,col,w,true)


func butterfly(p:Vector2,k:float,lit:bool=false,silhouette:bool=false)->void:
	var beat:=.5+.5*sin(time*4.4+.72*sin(time*1.72))
	var fill:=Color(1.25,1.25,1.25) if lit else Color.WHITE
	if silhouette:fill=Color("#233337")
	for s in [-1.,1.]:
		c.draw_set_transform(p,s*(beat*.13-.07)+(.3 if silhouette else 0.),Vector2(s*(.66+.34*beat)*k,k))
		c.draw_texture_rect(WING,Rect2(-2,-53,108,104),false,fill)
		line(Vector2(0,-6),Vector2(10,-21),INK,1.45)
		line(Vector2(10,-21),Vector2(17,-25),INK,1.2)
	c.draw_set_transform(p,.3 if silhouette else 0.,Vector2.ONE*k)
	diamond(Vector2.ZERO,6.,24.,INK)
	c.draw_circle(Vector2(0,-12),4.,INK)
	if not silhouette:
		diamond(Vector2.ZERO,4.,10.,RED)
		diamond(Vector2.ZERO,2.,6.,PAPER)
	c.draw_set_transform(Vector2.ZERO)

func medusa(b,p:Vector2)->void:
	var pulse:=sin(b.time_in_phase*3.1)
	# The three weight-bearing feelers end exactly where each salvo starts.
	for i in range(-4,5):
		var points:=PackedVector2Array()
		var root:=p+Vector2(7.6*i,2.)
		for n in 16:
			var f:=n/15.
			var wiggle:=sin(b.time_in_phase*3.2+i*.5-f*5.)*6.*f
			points.append(root+Vector2(wiggle+i*1.2*f,f*(47+11*cos(2.1*time+i))))
		c.draw_polyline(points,Color(ICE,.30),1.,true)
	for i in [-1,0,1]:
		var q:Vector2=b.tentacle(i)
		var points:=PackedVector2Array()
		var root:=p+Vector2(i*29,1)
		for n in 18:
			var f:=n/17.
			points.append(root.lerp(q,f)+Vector2(sin(f*TAU+b.time_in_phase*3)*sin(PI*f)*7.,0))
		c.draw_polyline(points,INK,3.6,true)
		c.draw_polyline(points,ICE,1.55,true)
		c.draw_circle(q,4.7,INK,true,-1,true)
		c.draw_circle(q,3.1,PAPER if b.curtain_wait<.14 else ICE,true,-1,true)
	var size:=Vector2(109.+pulse*9.,60.-pulse*6.)
	c.draw_texture_rect(BELL,Rect2(p-size*Vector2(.5,.56),size),false,Color(1.20,1.15,1.09) if b.break_light>0 else Color.WHITE)

func eclipse(b,p:Vector2)->void:
	var u:float=b.time_in_phase
	# One fixed dark disk, two sliced rotating shells and three stone satellites.
	c.draw_circle(p,35.,Color("#09131c"),true,-1,true)
	rim(p,35.,Color("#98756b"),1.1)
	for i in 5:
		var a:=TAU*i/5.+u*.26
		c.draw_arc(p,39.,a,a+.99,21,Color("#101e26"),5.5,true)
		c.draw_arc(p,42.,a,a+1.12,21,Color("#a2b9b8"),1.,true)
	for i in 3:
		var a:=TAU*i/3.-u*.65
		c.draw_arc(p,25.,a,a+1.64,26,Color("#33404b"),4.,true)
		c.draw_arc(p,22.,a,a+1.45,26,RED,1.4,true)
	var open:=.44+.1*sin(u*3.)+(.43 if b.aim_delay>0 else 0.)
	c.draw_set_transform(p,0,Vector2(1,open))
	c.draw_circle(Vector2.ZERO,16.,Color("#f5a07a") if b.break_light>0 else RED,true,-1,true)
	c.draw_circle(Vector2.ZERO,9.,INK,true,-1,true)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(p,3.8,PAPER,true,-1,true)
	for j in 3:
		var q:Vector2=b.satellite(j)
		var a:float=(q-p).angle()
		c.draw_set_transform(q,a)
		diamond(Vector2.ZERO,9,13,Color("#08141b"))
		diamond(Vector2.ZERO,7,11,ASH)
		diamond(Vector2.ZERO,5.8,9.2,DARK)
		diamond(Vector2.ZERO,2.8,4.,GOLD if b.curtain_wait<.12 else RED)
	c.draw_set_transform(Vector2.ZERO)

func actor(b)->void:
	var p:Vector2=b.boss_pos()
	if b.middle:
		gallery.sentinel(b,p)
		return
	if b.journey_mode!=b.Mode.RUSH:
		match b.phase_index:
			0:butterfly(p,.79,b.break_light>0)
			2:medusa(b,p)
			18:eclipse(b,p)
			_:gallery.draw(b,p)
		return
	match b.phase_index:
		0:butterfly(p,.79,b.break_light>0)
		1:medusa(b,p)
		2:eclipse(b,p)

func shore()->void:
	# A single, drifting skiff with a long reflection in the title landscape.
	ViewArt.shore(c,time,low)
	var x:=139.+(0. if low else 12.*sin(time*.21))
	c.draw_set_transform(Vector2(x,259.+.6*sin(time*1.3)),0)
	var tone:=Color("#13272c")
	c.draw_colored_polygon(PackedVector2Array([Vector2(-22,-2),Vector2(-11,-.4),Vector2(16,-.4),Vector2(25,-3.5),Vector2(19,1.4),Vector2(-16,1.4)]),tone)
	c.draw_arc(Vector2(-4,-1),6.,PI,TAU,14,tone,2.8,true)
	c.draw_rect(Rect2(-11,-4,14,4),tone)
	for i in 4:line(Vector2(-9+i*3,-4),Vector2(-9+i*3,-1),Color("#c6b195"),.55)
	c.draw_circle(Vector2(11,-9),1.25,tone)
	line(Vector2(11,-8),Vector2(12,-1),tone,2.5)
	line(Vector2(8,-6),Vector2(14,-4),tone,1.)
	line(Vector2(6,-12),Vector2(20,4),tone,.76)
	for i in 6:
		var dx:=float(i*3)
		var off:=sin(i+time*.86)*5.
		line(Vector2(-20+off+dx,4+2*i),Vector2(19+off-dx,4+2*i),Color(INK,.38-i*.04),.8)
	c.draw_set_transform(Vector2.ZERO)
	if not low:
		for i in 44:
			var v:=Vector2(fposmod(23.+i*39.7+time*2.4,379.)-10,237.+fposmod(i*34.,56.))
			line(v,v+Vector2(4.+i%17,0),Color(PAPER,.1+.048*sin(i+time)),.69)
	
	Leaf.plum(c,Vector2(-4,225),1.12)
	Leaf.bamboo(c,Vector2(366,264),-.85,Color(INK,.82))

func seal(p:Vector2,word:String)->void:
	c.draw_set_transform(p,-.037)
	var cinnabar:=Color("#9e4633")
	c.draw_rect(Rect2(-9,-16,18,32),cinnabar)
	for j in 10:
		var y:float=(j*13)%32-16
		line(Vector2(-9,y),Vector2(-8.4+j%3,y-.2),Color(PAPER,.44),.63)
		line(Vector2(7.7,y-1),Vector2(9.2,y-1),Color(PAPER,.36),.55)
	c.draw_rect(Rect2(-7.6,-14.6,15.2,29.2),Color(PAPER,.86),false,.68,true)
	for i in 2:text(Vector2(-8,-2+i*13),word[i],12,PAPER,serif,16,CENTER)
	c.draw_set_transform(Vector2.ZERO)

func corners(r:Rect2,shade:Color)->void:
	for u in [-1.,1.]:
		for v in [-1.,1.]:
			var p:=r.get_center()+(r.size*.5-Vector2.ONE*4.)*Vector2(u,v)
			line(p,p-Vector2(u*6,0),shade,.78)
			line(p,p-Vector2(0,v*5),shade,.78)
			
func bar(y:float,x:float=44.,w:float=272.)->void:
	line(Vector2(x,y),Vector2(x+w,y),RULE,.77)

func button(b,r:Rect2,label:String,primary:bool=false)->void:
	var over:=r.has_point(b.mouse)
	var ink:=INK if primary else PAPER
	var color:Color=(Color.WHITE if over else PAPER) if primary else (RULE if over else DARK)
	Leaf.slip(c,r,color,1.03 if primary else .56)
	if primary:
		c.draw_rect(r.grow(-3.),Color("#998656"),false,.64,true)
		if r.size.x>215.:
			Leaf.bamboo(c,r.position+Vector2(5,r.size.y-8),.48,Color(INK,.19))
			Leaf.bamboo(c,r.end-Vector2(6,7),-.41,Color(INK,.18))
		corners(r,Color("#877042"))
	else:
		line(r.position,Vector2(r.end.x,r.position.y),Color(GOLD,.26),.65)
		if over:corners(r,Color(GOLD,.73))
	text(Vector2(r.position.x,r.get_center().y+5.5),label,18 if primary else 15,ink,serif,r.size.x,CENTER)

# The four characters have different pressure, baselines and counter-slants.
func inscription(word:String,at:Vector2,sz:int)->void:
	var widths:=[1.07,.91,1.04,1.02]
	var angles:=[-.083,.065,-.046,-.065]
	var rise:=[0.,-3.,1.,-1.]
	var x:=at.x
	for i in 4:
		var size:=roundi(sz*float(widths[i]))
		c.draw_set_transform(Vector2(x,at.y+float(rise[i])),angles[i])
		var pos:=Vector2(0,0)
		c.draw_string_outline(serif,pos,word[i],HORIZONTAL_ALIGNMENT_LEFT,-1.,size,1,Color(INK,.69))
		text(pos,word[i],size,INK,serif)
		x+=widths[i]*sz*.975
	c.draw_set_transform(Vector2.ZERO)

func identity(b)->void:
	shore()
	text(Vector2(29,37),"烟 水 画 卷" if b.mini_host!=null else "幽 灵 蜂 巢",13,INK,serif)
	if b.side_owned:
		Leaf.slip(c,Rect2(179,17,62,26),DARK,.65)
		text(Vector2(179,35),"归 燕",14,GOLD,serif,62,CENTER)
	Leaf.stroke(c,Vector2(106,32),Vector2(171,31),1.6,Color(INK,.73),.8)
	inscription("绯月蝶舞",Vector2(20,102),46)
	seal(Vector2(213,89),"蝶舞")
	text(Vector2(26,133),"云 岭 千 重    ·    星 槎 渡 汉" if b.ship else "云 岭 千 重    ·    一 燕 归 江",12,Color("#344e45"),serif)

func atlas(b)->void:
	c.draw_rect(Rect2(0,0,360,102),Color(PAPER,.37))
	c.draw_rect(Rect2(0,102,360,538),Color(INK,.955))
	Leaf.slip(c,Rect2(-6,101,372,16),INK)
	Leaf.bamboo(c,Vector2(363,550),-1.45,Color(ICE,.067))
	var part:int=b.chosen/5
	text(Vector2(24,31),b.SHIPS[b.ship]+"     /     "+("极速" if b.expert else "高速"),11,DARK,bold)
	text(Vector2(23,76),"关卡图录",28,INK,serif)
	seal(Vector2(151,64),"图录")
	actor(b)
	tabs(b,part)
	var toggle:Rect2=b.PRACTICE_SWITCH
	c.draw_rect(toggle,Color(RULE,.72) if toggle.has_point(b.mouse) else Color(DARK,.7))
	text(Vector2(34,170),"练习",12,ASH)
	var entry:="中二式 / 关底终式" if b.select_final else ("从二式开始" if b.select_tail else "完整挑战")
	text(Vector2(63,170),entry,12,ICE,bold,123,RIGHT)
	if b.mini_host==null:text(Vector2(200,170),"Q",12,PAPER,code)
	var level:Rect2=b.POWER_SWITCH
	c.draw_rect(level,RULE if level.has_point(b.mouse) else DARK)
	text(Vector2(237,170),"火力",12,ASH)
	text(Vector2(272,170),"Lv.%d"%b.practice_level,14,GOLD,code)
	if b.mini_host==null:text(Vector2(317,170),"L",12,PAPER,code)
	for j in 5:
		var n:=part*5+j
		var info:Dictionary=b.Book.STAGES[n]
		var y:=182.+55.*j
		var cell:=Rect2(24,y,312,55)
		var active:bool=b.chosen==n
		if active or cell.has_point(b.mouse):c.draw_rect(cell,DARK if active else Color(DARK,.47))
		if active:c.draw_rect(Rect2(24,y,2.5,55),RED)
		text(Vector2(36,y+36),"%02d"%(n+1),18,ICE if active else ASH,code)
		text(Vector2(76,y+25),info.title,16,PAPER,serif)
		if active:
			var mid_name:String=info.mid_second if b.select_tail else info.mid_first
			var boss_name:String=b.Finale.NAMES[n] if b.select_final else (info.second if b.select_tail else info.first)
			text(Vector2(76,y+45),("%s · %s     /     %s" if b.ads!=null else "M  %s · %s     /     X  %s")%[info.mid,mid_name,boss_name],11,ICE)
		else:text(Vector2(76,y+45),"%d 波  ·  中首领 %s   /   %s"%[b.Book.wave_count(n),info.mid,b.Book.preview(n,b.ship==b.Ship.STAR)],11,ASH)
		text(Vector2(264,y+25),info.boss,14,GOLD if active else PAPER,bold,59,RIGHT)
		text(Vector2(264,y+45),"已通过" if b.beaten(n) else "关底",10,ICE if b.beaten(n) else ASH,face,59,RIGHT)
		if not active:bar(y+55.,24.,312.)
	button(b,b.SAIL,"第 %02d 关出发"%(b.chosen+1),true)
	button(b,b.SPAR,"练中首领")
	button(b,b.DUEL,"练关底")
	button(b,b.RUSH_BTN,"三首领速战")
	button(b,b.EXIT_BOOK,"返回标题")
	var slot:Rect2=b.ATLAS_SHIP
	c.draw_rect(slot,RULE if slot.has_point(b.mouse) else DARK)
	ship_icon(b.ship,Vector2(47,597),.64,true)
	text(Vector2(69,602),b.SHIPS[b.ship],14,GOLD if b.ship else ICE,bold)
	text(Vector2(112,602),"列阵贯穿  /  聚焦光束" if b.ship else "追踪飞羽  /  聚焦收束",11,PAPER)
	text(Vector2(272,602),"换机" if b.ads!=null else "F  换机",12,ASH,bold)
	center(631,"点选关卡    ·    单关与练习不会覆盖旅程存档" if b.ads!=null else "方向键选关    Enter 出发    M 中首领    X 关底    B 速战",11,ASH)

func tabs(b,part:int)->void:
	for k in 4:
		var r:=Rect2(24+k*78,102,78,38)
		if k==part:
			Leaf.slip(c,r,Color("#305048"),.52)
			Leaf.stroke(c,Vector2(r.position.x,138),Vector2(r.end.x,137),3.9,GOLD)
		text(Vector2(r.position.x,126),["壹","贰","叁","肆"][k]+"  "+b.Book.CHAPTERS[k],13,PAPER if k==part or r.has_point(b.mouse) else ASH,serif,78,CENTER)

func front_links(b)->void:
	if b.mini_host!=null and b.mini_host.has_rank:
		for i in 3:
			var rect:Rect2=[b.atlas_link,b.log_link,b.Social.RANK][i]
			Leaf.slip(c,rect,RULE if rect.has_point(b.mouse) else Color(DARK,.96),.67)
			line(rect.position+Vector2(1,2),rect.position+Vector2(37,2),Color(GOLD,.72),.7)
			if i==2:
				for j in 3:
					var h:float=[8.,15.,11.][j]
					line(rect.position+Vector2(11+j*4,26),rect.position+Vector2(11+j*4,26-h),GOLD,2.3)
				text(rect.position+Vector2(28,25),"好友榜",15,GOLD,serif)
			else:text(rect.position+Vector2(0,25),"关卡图录" if i==0 else "飞行手账",15,PAPER,serif,rect.size.x,CENTER)
		return
	for r in [b.ATLAS,b.JOURNAL]:
		var rect:Rect2=r
		var left:bool=rect==b.ATLAS
		Leaf.slip(c,rect,RULE if rect.has_point(b.mouse) else Color(DARK,.96),.67)
		line(rect.position+Vector2(1,2),rect.position+Vector2(51,1),Color(GOLD,.72),.7)
		text(rect.position+Vector2(11,25),"关卡图录" if left else "飞行手账",16,PAPER,serif)
		text(rect.position+Vector2(74,24),">" if b.ads!=null else ("Tab" if left else "J"),12,ICE,code,rect.size.x-86,RIGHT)

func stamp(p:Vector2,rank:int)->void:
	var hue:Color=[RULE,ASH,ICE,GOLD,RED][rank]
	c.draw_set_transform(p,-.075)
	if rank==4:c.draw_rect(Rect2(-13,-13,26,26),Color("#a54837"))
	c.draw_rect(Rect2(-13,-13,26,26),hue,false,1.2,true)
	if rank>2:c.draw_rect(Rect2(-10.5,-10.5,21,21),Color(hue,.65),false,.7,true)
	text(Vector2(-13,6),c.Folio.GRADES[rank],16,PAPER if rank==4 else hue,code,26,CENTER)
	c.draw_set_transform(Vector2.ZERO)

func ledger(b)->void:
	c.draw_rect(Rect2(0,0,360,102),Color(PAPER,.5))
	c.draw_rect(Rect2(0,102,360,538),Color(INK,.955))
	Leaf.slip(c,Rect2(-6,101,372,16),INK)
	Leaf.bamboo(c,Vector2(363,550),-1.45,Color(ICE,.067))
	var part:int=b.chosen/5
	var sums:Array=b.folio.summary(b.difficulty())
	text(Vector2(24,31),b.SHIPS[b.ship]+"     /     "+("极速" if b.expert else "高速"),11,DARK,bold)
	text(Vector2(23,76),"飞行手账",28,INK,serif)
	seal(Vector2(151,64),"手记")
	text(Vector2(169,40),"已记  %02d / 20     S  %02d"%[sums[0],sums[1]],12,DARK,bold,164,RIGHT)
	text(Vector2(165,74),"%08d"%sums[2],24,INK,code,168,RIGHT)
	tabs(b,part)
	text(Vector2(32,166),"关卡",11,ASH)
	text(Vector2(147,166),"最高分",11,ASH,face,76,RIGHT)
	text(Vector2(224,166),"最快",11,ASH,face,54,RIGHT)
	text(Vector2(289,166),"评级",11,ASH,face,44,CENTER)
	for j in 5:
		var n:=part*5+j
		var a:Dictionary=b.folio.record_for(b.difficulty(),n)
		var y:=182.+55.*j
		var r:=Rect2(24,y,312,55)
		if b.chosen==n or r.has_point(b.mouse):
			c.draw_rect(r,DARK if n==b.chosen else Color(DARK,.52))
			if n==b.chosen:c.draw_rect(Rect2(24,y,2,55),RED)
		text(Vector2(34,y+32),"%02d"%(n+1),14,ICE,code)
		text(Vector2(61,y+32),b.Book.STAGES[n].title,14,PAPER,serif)
		text(Vector2(131,y+32),"—" if a.is_empty() else "%07d"%a.score,14,ASH if a.is_empty() else PAPER,code,92,RIGHT)
		text(Vector2(225,y+32),"—" if a.is_empty() else b.Book.clock(a.seconds),13,ASH,code,53,RIGHT)
		stamp(Vector2(311,y+26),a.get("rank",0))
		bar(y+55.,24.,312.)
	var stats:Dictionary=b.folio.record_for(b.difficulty(),b.chosen)
	var note:="完成一关后，在这里查看个人纪录"
	if not stats.is_empty():note="通关 %d 次     /     单关最多擦弹 %d"%[stats.visits,stats.graze]
	elif b.beaten(b.chosen):note="旧版已通关，重玩后记录成绩"
	center(481,note,12,ICE)
	center(515,"C  守到时限        B  击破关底",11,ASH)
	center(535,"A  全关无伤并击破两位首领     S  再加全程不用回声",11,ASH)
	button(b,b.LOG_BACK,"返回标题")
	button(b,b.LOG_TRY,"选关   ·   %02d"%(b.chosen+1),true)
	center(627,"右上角为各关最高分之和，练习不计入手账",10,ASH)

func reset_question(b)->void:
	c.draw_rect(Rect2(0,0,360,640),Color(INK,.92))
	center(184,"另启旅程",20,PAPER,serif)
	center(222,"仅替换%s在当前难度的续行进度"%b.SHIPS[b.ship],13,PAPER)
	center(249,"关卡通关标记、手账与最高分保留",12,ASH)
	button(b,b.CONTINUE,"保留进度  ·  返回",true)
	button(b,b.RETRY,"从第一关重新开始" if b.ads!=null else "从第一关重新开始    N")
	center(535,"取消不会改变已有进度" if b.ads!=null else "Esc  返回标题",12,ASH)

func recap_line(b,y:float)->void:
	var stat:Dictionary=b.recap
	stamp(Vector2(65,y-4),stat.rank)
	text(Vector2(91,y),"第 %02d 关    %s    +%d"%[stat.n+1,b.Book.clock(stat.seconds),stat.score],13,PAPER,bold)
	text(Vector2(256,y),"新纪录" if stat.improved else "通过",11,GOLD if stat.improved else ICE,face,54,RIGHT)

func sight(b,x:float)->void:
	var color:=Color(GOLD if b.middle else ICE,.88)
	line(Vector2(x-9,566),Vector2(x+9,566),color,1.7)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x-4,572),Vector2(x,567),Vector2(x+4,572)]),color)

func menu(b)->void:
	if b.view==b.View.LOG:
		ledger(b)
		return
	if b.view==b.View.RESTART:
		reset_question(b)
		return
	if b.view==b.View.ATLAS:
		atlas(b)
		return
	if b.view==b.View.RESULT:
		result(b)
		return
	identity(b)
	front_links(b)
	if b.mini_host!=null and b.mini_host.wechat:
		stamina(b)
		text(Vector2(185,346),"最高分",11,ASH)
		text(Vector2(220,347),"%08d"%b.best_score(),17,PAPER,code,96,RIGHT)
	else:
		text(Vector2(44,339),b.SHIPS[b.ship]+"    /    最高分",12,ASH)
		text(Vector2(144,341),"%08d"%b.best_score(),19,PAPER,code,172,RIGHT)
	var row:Rect2=b.LEVEL
	Leaf.slip(c,row,Color(DARK,.72),.81)
	for i in 2:
		var active:bool=i==int(b.expert)
		var r:=Rect2(row.position+Vector2(i*136,0),Vector2(136,40))
		var color:=PAPER if active else ASH
		if r.has_point(b.mouse):color=Color.WHITE
		if active:
			Leaf.slip(c,r,Color("#35554b"),.85)
			Leaf.stroke(c,Vector2(r.position.x,r.end.y-2),Vector2(r.end.x,r.end.y-3),3.4,GOLD,.44)
		var p:=r.position+Vector2(21,26)
		text(p,"极速" if i else "高速",16,color,serif)
		text(p+Vector2(44,-1),"破浪" if i else "行云",12,GOLD if active else ASH,face)
		line(p+Vector2(37,-10),p+Vector2(37,-2),Color(color,.53),.78)
	var save:Dictionary=b.marker
	if save.is_empty():
		button(b,b.PRIMARY.grow_individual(-8,-3,-8,-3),"开始旅程    ·    第一关",true)
	else:
		var go:=Rect2(44,420,187,52)
		Leaf.slip(c,go,Color.WHITE if go.has_point(b.mouse) else PAPER)
		corners(go,Color("#877042"))
		text(Vector2(57,442),"继续  ·  %02d  %s"%[save.stage+1,b.SEGMENTS[save.leg]],15,INK,bold)
		var saved_level:="   /   Lv.%d"%b.SHOT_STEPS.bsearch(save.shot_xp,false) if save.has("shot_xp") else ""
		text(Vector2(57,460),"%08d   /   %s%s"%[save.score,b.Book.clock(save.sortie_elapsed),saved_level],11,DARK,code)
		button(b,b.FRESH,"新旅程")
	if not b.folio.saved:center(354,"未能写入磁盘，进度暂存于本次游戏",10,GOLD)
	elif b.folio.recovered:center(354,"已从备用存档恢复",10,GOLD)
	for i in 2:
		var r:Rect2=b.SETTINGS if i else b.SECONDARY
		text(Vector2(r.position.x,r.get_center().y+5),"飞行设置" if i else "经典战役",15,ICE if r.has_point(b.mouse) else PAPER,serif,r.size.x,CENTER)
	line(Vector2(180,500),Vector2(180,514),RULE)
	bar(536,44,87)
	bar(536,229,87)
	center(540,"轻触切换自机" if b.ads!=null else "F   切换自机",11,ASH,bold)
	for i in 2:
		var card:Rect2=b.STAR_CARD if i else b.SWALLOW_CARD
		var selected:bool=i==b.ship
		var tint:=GOLD if i else ICE
		var over:=card.has_point(b.mouse)
		Leaf.slip(c,card,Color("#2a443d") if selected else Color("#172e2b"),.62)
		c.draw_rect(card,Color(tint,1. if selected else (.5 if over else .13)),false,1.,true)
		if selected:corners(card,tint)
		var pos:=card.position
		ship_icon(i,pos+Vector2(27,25),.83 if i else .84,selected or over)
		text(pos+Vector2(53,22),b.SHIPS[i],16,tint if selected else PAPER,serif)
		text(pos+Vector2(53,39),"贯穿光束" if i else "追踪飞羽",11,PAPER if selected else ASH)
		if selected:
			c.draw_rect(Rect2(pos+Vector2(109,8),Vector2(16,17)),Leaf.CLAY)
			text(pos+Vector2(111,21),"御",12,PAPER,serif)
	if b.mini_host!=null:return_gift(b)
	elif b.ads!=null:
		center(623,"隐私政策与广告选择"+("   ·   测试版" if b.ads.isTestBuild() else ""),12,ICE)
	else:center(622,"方向键 移动     Shift 聚焦     Space 消弹     F2 弹幕优先"+(" · 开" if b.clarity else ""),11,ASH)

func stamina(b)->void:
	var svc=b.mini_host
	var r:Rect2=b.Social.STAMINA
	var at:=r.position+Vector2(2,20)
	text(at+Vector2(0,5),"体力",13,PAPER,serif)
	for i in 3:
		diamond(at+Vector2(37+11*i,0),3.8,6.5,ICE if i<svc.energy else RULE)
	var info:="已满" if svc.energy==3 else "%02d:%02d"%[svc.wait_seconds/60,svc.wait_seconds%60]
	if svc.storage_error:info="重试"
	text(at+Vector2(66,4),info,12,GOLD,code,42,CENTER)
	var ring:=at+Vector2(119,0)
	c.draw_circle(ring,7.,GOLD if r.has_point(b.mouse) else Color(GOLD,.68),false,.9,true)
	line(ring-Vector2(3.4,0),ring+Vector2(3.4,0),GOLD,1.)
	line(ring-Vector2(0,3.4),ring+Vector2(0,3.4),GOLD,1.)
	line(at+Vector2(131,-7),at+Vector2(131,7),RULE)

func return_gift(b)->void:
	if b.side_owned:
		center(623,"「归燕」题签已佩戴",12,GOLD,bold)
		return
	if not b.mini_host.side_available:
		center(623,"拖动移动  ·  点按常速切换聚焦  ·  回声消弹",11,ASH)
		return
	var r:Rect2=b.SIDE_BUTTON
	Leaf.slip(c,r,RULE if r.has_point(b.mouse) else Color(DARK,.86),.6)
	var tint:=GOLD if b.mini_host.from_side else ICE
	corners(r,tint)
	var p:=Vector2(73,620)
	c.draw_rect(Rect2(p+Vector2(-8,-3),Vector2(16,11)),tint)
	c.draw_rect(Rect2(p+Vector2(-10,-6),Vector2(20,4)),tint)
	for s in [-1,1]:
		diamond(p+Vector2(4*s,-8),3.,3.,tint)
	line(p+Vector2(0,-6),p+Vector2(0,8),DARK,2.)
	text(Vector2(91,625),"侧边栏礼包   ·   领取奖励" if b.mini_host.from_side else "侧边栏礼包   ·   解锁永久题签",13,tint,bold)
	if b.side_panel:
		c.draw_rect(Rect2(0,0,360,640),Color(INK,.97))
		center(168,"侧边栏礼包",23,PAPER,serif)
		center(211,"解锁永久题签「归燕」",17,GOLD,serif)
		center(237,"仅改变标题外观，不影响成绩",12,ICE)
		var tip:="点击领取奖励" if b.mini_host.from_side else "从首页侧边栏点击游戏图标返回"
		if b.side_message!="":tip=b.side_message
		center(269,tip,12,PAPER)
		button(b,b.CONTINUE,"领取奖励" if b.mini_host.from_side else "前往侧边栏",true)
		button(b,b.RETRY,"返回标题")


func ship_icon(which:int,p:Vector2,k:float,active:bool)->void:
	var clock:=time if active and not low else 0.
	var alpha:=1. if active else .76
	if which==1:
		Hull.draw(c,p,k,clock,false,0.,4,alpha)
		return
	var tint:=Color(Color.WHITE,alpha)
	for side in [-1.,1.]:
		c.draw_set_transform(p,side*(-.15+.065*sin(clock*4.)),Vector2(side*k,k))
		c.draw_texture_rect(PINION,Rect2(-1,-13,27,27),false,tint)
	c.draw_set_transform(p,0.,Vector2.ONE*k)
	c.draw_texture_rect(SWALLOW,Rect2(-12,-18,24,42),false,tint)
	c.draw_set_transform(Vector2.ZERO)

func result(b)->void:
	shore()
	text(Vector2(29,47),b.SHIPS[b.ship]+"    /    "+("极速" if b.expert else "高速"),13,INK,bold)
	line(Vector2(121,42),Vector2(156,42),Color(INK,.55),.8)
	seal(Vector2(204,90),"归舟" if b.win else "再会")
	inscription(("全程通关" if b.journey_mode==b.Mode.JOURNEY and b.from_stage==0 else "挑战完成") if b.win else "挑战结束",Vector2(25,108),40)
	text(Vector2(30,140),("三首领速战完成" if b.journey_mode==b.Mode.RUSH else (b.practice_label()+"练习   ·   "+b.guardian_name() if b.practice else "第 %02d 至 20 关已完成   ·   %s"%[b.from_stage+1,"星槎归港" if b.ship else "纸燕归汀"])) if b.win else "止步于  %02d   %s"%[b.phase_index+1,b.Book.STAGES[b.phase_index].title+" · 道中" if b.road else b.guardian_name()],13,INK)
	front_links(b)
	text(Vector2(44,349),"助力得分" if b.assisted else ("新纪录" if b.record else "本局得分"),13,RED if b.record else ASH)
	text(Vector2(118,351),"%08d"%roundi(float(b.score)*(1. if low else smoothstep(0.,.54,b.result_age))),28,PAPER,code,198,RIGHT)
	bar(361)
	for i in 3:
		var x:=67.+i*113.
		text(Vector2(x-38,380),["擦弹","完美收取","用时"][i],11,ASH,face,76,CENTER)
		text(Vector2(x-38,402),[str(b.grazes),"%d / %d"%[b.captured,3 if b.journey_mode==b.Mode.RUSH else (1 if b.practice else 20-b.from_stage)],b.Book.clock(b.sortie_elapsed)][i],18,PAPER,code,76,CENTER)
	button(b,b.PRIMARY.grow_individual(-8,-3,-8,-3),"再战一局" if b.win or b.journey_mode!=b.Mode.JOURNEY else (("免费重试  ·  " if b.ads!=null and (b.mini_host==null or not b.mini_host.wechat) else "从本段重试  ·  ")+b.SEGMENTS[b.leg] if b.recoverable else "重试第 %02d 关"%(b.phase_index+1)),true)
	button(b,b.BACK,"返回标题")
	if b.review.ready and not b.win:button(b,b.REVIEW_BTN,"中弹回看" if b.ads!=null else "中弹回看       V")
	elif b.win and not b.recap.is_empty():recap_line(b,563)
	elif b.practice:center(563,(b.practice_label()+"练习")+"     /     最高分   %08d"%b.best_score(),12,ICE)
	else:center(568,"最高分   %08d"%b.best_score(),13,ASH)
	if b.reward_slot():
		var ready:bool=b.ads.readyForReward()
		var label:="看广告重试   ·   本段回声 +1" if ready else "暂无广告   ·   可直接免费重试"
		if b.ad_pending:label="正在打开广告…"
		elif b.ad_hint_left>0.:label=b.ad_hint
		var tint:=GOLD if ready and not b.ad_pending else ASH
		c.draw_rect(b.OFFER,Color(tint,.07))
		corners(b.OFFER,tint)
		if ready and not b.ad_pending and b.ad_hint_left<=0.:
			# Platform video mark: 40% of the button height, snapped to 4 px.
			var width:=bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
			var mark_w:=20.0*38.0/28.0
			var left:float=b.OFFER.get_center().x-(mark_w+7.0+width)*0.5
			c.draw_texture_rect(REWARD_MARK,Rect2(left,588,mark_w,20),false,tint)
			text(Vector2(left+mark_w+7.0,604),label,14,tint,bold)
		else:center(604,label,14,tint,bold)
		center(622,"自愿观看   /   每关一次   /   助力分单列",11,PAPER)
	elif b.mini_host!=null and b.mini_host.wechat:
		center(610,"剩余体力  %d / 3     ·     再战消耗 1 次"%b.mini_host.energy,13,GOLD)
	elif b.ads!=null:center(610,"助力旅程  ·  分数单独记录" if b.assisted else "关底无伤无回声可完美收取",12,ASH)
	else:center(610,"Tab 打开关卡图录    ·    关底无伤无回声可完美收取",11,ASH)

# 四珍：同一卷绢上的宫灯、折扇、风铃、葫芦。保持敌弹和自机判定点在最上层。
const CHARMS:=preload("res://moon/charms.svg")
const CHARM_LABELS:=["火力","得分","回声","命数"]
const CHARM_DYES:=[Color("#f3a477"),GOLD,Color("#a1d6dc"),Color("#acdfac")]

func carrier(m:Dictionary)->void:
	# A small braided knot rather than a second collectible over the enemy.
	var p:Vector2=m.pos-Vector2(0,30 if m.elite else 19)
	var dye:Color=CHARM_DYES[m.drop]
	for side in [-1.,1.]:
		var end:=p+Vector2(8.2*side,-3.6)
		Leaf.stroke(c,p+Vector2(0,1.3),end,5.7,INK,side*.8)
		Leaf.stroke(c,p,end,3.1,dye,side*.88)
	diamond(p,4.2,5.8,INK)
	diamond(p,3.,4.3,dye)
	diamond(p,1.3,1.9,DARK)
	line(p+Vector2(0,3),p+Vector2(0,5.6),GOLD,1.)

func pickup_charm(p:Vector2,kind:int,size:float,roll:=0.)->void:
	var cell:=float(CHARMS.get_height())
	var src:=Rect2(cell*kind,0,cell,cell)
	c.draw_set_transform(p,roll)
	c.draw_texture_rect_region(CHARMS,Rect2(Vector2.ONE*(-size*.5),Vector2.ONE*size),src)
	c.draw_set_transform(Vector2.ZERO)

func pickups(b)->void:
	var still:bool=low or b.clarity
	for item in b.loot.items:
		var p:Vector2=item.pos
		var sway:=0. if still else sin(item.age*3.6+item.kind*1.7)
		if item.salvage:
			# Two pale silk ties mark recoverable firepower even in clarity mode.
			for side in [-1.,1.]:
				var end:=p+Vector2(7.5*side+2.*sway,-17.)
				Leaf.stroke(c,p+Vector2(0,-7),end,3.7,INK,side*1.6)
				Leaf.stroke(c,p+Vector2(0,-8),end,2.2,PAPER,side*1.6)
		var roll:float=[0.,-.16,.07,.23][item.kind]
		pickup_charm(p,item.kind,29. if item.salvage else 31.,roll+sway*.095)

func pickup_guide()->void:
	for j in 4:
		var x:=82.5+65.*j
		if j>0:line(Vector2(x-32.5,455),Vector2(x-32.5,474),RULE,.75)
		pickup_charm(Vector2(x-14,464),j,31.)
		text(Vector2(x+2,469),CHARM_LABELS[j],13,PAPER,serif)
	center(493,"靠近拾取   ·   满级火力折分   ·   失机可捡回火力",11,ICE)



func pause_menu(b)->void:
	c.draw_rect(Rect2(0,0,360,640),Color(INK,.76))
	var show_guide:bool=b.journey_mode==b.Mode.JOURNEY
	var panel:=Rect2(36,75,288,453 if show_guide else 437)
	c.draw_rect(panel,INK)
	corners(panel.grow(-3.),GOLD)
	Leaf.panel(c,Rect2(43,82,274,118))
	Leaf.bamboo(c,Vector2(315,151),-.92,Color(INK,.17))
	ship_icon(b.ship,Vector2(84,119),1.04,true)
	text(Vector2(133,124),"战斗暂停",24,INK,serif)
	seal(Vector2(249,114),"小憩")
	center(149,"%02d  /  %02d     %s     ·     %s"%[b.phase_index+1,3 if b.journey_mode==b.Mode.RUSH else 20,b.Book.STAGES[b.phase_index].title if b.road else b.guardian_name(),"极速" if b.expert else "高速"],12,DARK)
	var lv:int=b.shot_level
	var detail:="已满级" if lv==b.SHOT_STEPS.size() else "%d / %d"%( [b.shot_xp,b.SHOT_STEPS[lv]] )
	if b.practice:detail="练习锁定"
	center(171,"%s Lv.%d   ·   %s      %s"%[b.SHIPS[b.ship],lv,b.power_name(),detail],14,Color("#704522"),bold)
	var tip:String="击破头顶带绳结的敌人，靠近拾取" if b.road else b.shot_name()+"  ·  "+b.hint()
	center(190,tip,11,DARK)
	button(b,b.VISION,"弹幕优先   /   "+("开" if b.clarity else "关")+("" if b.ads!=null else "      F2"))
	if b.tracked:center(272,("已自动保存到本段起点" if b.folio.saved else "暂存于内存，请勿关闭游戏"),11,ICE if b.folio.saved else GOLD)
	elif b.practice:center(272,b.practice_label()+("练习   ·   可随时重试" if b.ads!=null else "练习   ·   R 快速重试"),11,ASH)
	else:center(272,"独立挑战  ·  不覆盖旅程存档",11,ASH)
	button(b,b.CONTINUE.grow_individual(-10,0,-10,0),"继续飞行",true)
	button(b,b.RETRY,"从本段起点重试" if b.recoverable else ("重开本关 · 分数清零" if b.journey_mode==b.Mode.JOURNEY else "重新挑战"))
	button(b,b.TITLE,"返回标题")
	if show_guide:pickup_guide()
	center(514 if show_guide else 479,"拖动移动  ·  点按常速切换聚焦  ·  回声消弹" if b.ads!=null else "Enter 继续     ·     R 重开     ·     Esc 返回",11,ASH)
	if b.review.ready:button(b,b.REVIEW_BTN,"中弹回看" if b.ads!=null else "中弹回看       V")

func hud(b)->void:
	c.draw_rect(Rect2(0,0,360,60),INK)
	Leaf.bamboo(c,Vector2(360,55),-1.16,Color(ICE,.085))
	Leaf.stroke(c,Vector2(4,58),Vector2(358,58),2.1,Color(GOLD,.39))
	var legacy:bool=b.journey_mode==b.Mode.RUSH
	var stage:Dictionary=b.Book.STAGES[b.phase_index]
	var label:String=["前段","中首领","后段","关底"][b.leg]
	if legacy:label="速战"
	if b.practice:label=(b.practice_label()+" · " if b.training_tail else "练习 · ")+label
	var seq:="  %02d  /  %02d"%[b.phase_index+1,3 if legacy else 20]
	if b.journey_mode==b.Mode.JOURNEY:
		Leaf.slip(c,Rect2(14,6,31,17),Color("#8f4636"),.35)
		text(Vector2(17,19),label,12,PAPER,serif)
		text(Vector2(45,20),seq,11,ASH,code)
	else:text(Vector2(15,20),label+seq,11,ASH)
	var picked:bool=b.loot.notice_left>0.
	if picked:
		var fade:=smoothstep(0.,.21,b.loot.notice_left)
		var tone:Color=CHARM_DYES[b.loot.notice_kind]
		var left:=131.
		pickup_charm(Vector2(119,15),b.loot.notice_kind,22.)
		if b.shot_flash>0.:
			text(Vector2(left,20),"Lv.%d"%b.shot_level,12,GOLD,code)
			left+=34.
		text(Vector2(left,20),b.loot.notice,12,Color(tone,fade),bold,307.-left)
	elif b.shot_flash>0.:
		var fade:=smoothstep(0.,.24,b.shot_flash)
		text(Vector2(112,20),"火力提升   Lv.%d   %s"%[b.shot_level,b.power_name()],12,Color(GOLD,fade),bold)
	elif b.journey_mode==b.Mode.JOURNEY:
		for j in 4:
			var current:bool=j==b.leg
			var x:=112.+18.*j
			c.draw_rect(Rect2(x,13,14,3),GOLD if current else (ICE if j<b.leg else RULE))
		text(Vector2(199,20),b.Book.clock(b.stage_elapsed),11,ASH,code)
	if b.road:
		text(Vector2(15,44),stage.title,17,PAPER,serif)
		text(Vector2(102,43),("中首领将至" if b.leg==b.Leg.OUTWARD else "关底将至") if b.river.warning else "第 %d / %d 波"%[maxi(1,b.river.index+1),b.river.scorecard.size()],11,GOLD if b.river.warning else ICE)
	else:
		text(Vector2(15,44),b.guardian_name(),17,PAPER,serif)
		text(Vector2(62,43),("" if legacy else ("终式  " if b.third else ("二式  " if b.second else "一式  ")))+b.shot_name(),11,GOLD if b.second else ASH)
	var remain:=maxf(0.,b.time_limit()-b.time_in_phase)
	if not picked and b.shot_flash<=0.:text(Vector2(166,21),b.SHIPS[b.ship]+"  /  "+("极速" if b.expert else "高速"),10,ASH,face,133,RIGHT)
	text(Vector2(165,44),"%05.2f"%remain,21,RED if remain<5. else PAPER,code,134,RIGHT)
	for j in 2:c.draw_rect(Rect2(327+j*6,22,2,14),ICE if b.STOP.has_point(b.mouse) else PAPER)
	c.draw_rect(Rect2(15,53,330,2.4),RULE)
	var pct:float=b.time_in_phase/b.time_limit() if b.road else clampf(float(b.boss_hp)/b.max_health(),0.,1.)
	c.draw_rect(Rect2(15,53,330.*pct,2.4),ICE if b.road else (GOLD if b.middle else RED))
	if not b.road and not legacy:
		var parts:=2 if b.middle else 3
		for i in range(1,parts):
			var x:=15.+330.*i/parts
			c.draw_rect(Rect2(x-1.5,52,3,5),INK)
			diamond(Vector2(x,54),1.1,2.45,GOLD)
	c.draw_rect(Rect2(0,566,360,74),INK)
	Leaf.bamboo(c,Vector2(0,642),1.25,Color(ICE,.082))
	Leaf.bamboo(c,Vector2(363,643),-.78,Color(ICE,.08))
	bar(566,15,330)
	text(Vector2(15,590),"助力" if b.assisted else "得分",11,GOLD if b.assisted else ASH)
	for i in b.LIFE_CAP:
		var p0:=Vector2(51+12*i,586)
		var tint:=ICE if i<b.hp else RULE
		c.draw_colored_polygon(PackedVector2Array([p0+Vector2(-5,-4),p0+Vector2(0,-1),p0+Vector2(5,-4),p0+Vector2(0,4)]),tint)
	text(Vector2(14,618),"%08d"%b.score,19,PAPER,code)
	if b.ads!=null:
		c.draw_rect(b.FOCUS_BTN,Color(ICE,.14 if b.focused else .045))
		corners(b.FOCUS_BTN,ICE if b.focused else RULE)
		text(Vector2(110,593),"聚焦" if b.focused else "常速",14,ICE if b.focused else PAPER,bold,61,CENTER)
		text(Vector2(110,616),"点按切换",11,ASH,face,61,CENTER)
	else:
		text(Vector2(119,590),"擦弹",11,ASH)
		text(Vector2(118,618),"%04d"%b.grazes,17,ICE if b.graze_flash>0 else PAPER,code)
	fire_gauge(b)
	var ready:bool=b.bombs>0 and b.pulse_left<=0 and not (b.road and b.river.warning)
	var meter:float=1. if b.bombs>=3 else float(b.charge)/b.REFILL
	var p:=Vector2(269,604)
	rim(p,17.,RULE,1.8)
	for side in [-1.,1.]:
		Leaf.stroke(c,p+Vector2(20*side,1),p+Vector2(11*side,-17),2.8,Color(GOLD,.55),3.*side)
		Leaf.stroke(c,p+Vector2(21*side,-5),p+Vector2(12*side,17),1.8,Color(ICE,.77),-3.*side)
	if meter>0:c.draw_arc(p,17.,-PI/2,TAU*meter-PI/2,45,ICE,1.9,true)
	text(Vector2(252,610),str(b.bombs),17,PAPER,code,34,CENTER)
	text(Vector2(300,600),"回声",15,ICE if ready else ASH,serif)
	text(Vector2(300,619),("点按" if b.ads!=null else "SPACE") if ready else ("冷却" if b.bombs>0 else "充能"),10,ASH,code if ready and b.ads==null else face)

func fire_gauge(b)->void:
	var lv:int=b.shot_level
	var ink:=PAPER if b.shot_flash>.85 else GOLD
	text(Vector2(178,590),"火力",11,ASH)
	text(Vector2(177,618),"Lv.%d"%lv,18,ink,code)
	for j in 4:
		var p:=Vector2(207.+j*6.,586.)
		line(p+Vector2(-1.4,3.2),p+Vector2(1.4,-3.2),ink if j<lv else RULE,2.4)
	var progress:=1.
	if lv<b.SHOT_STEPS.size():
		progress=inverse_lerp(b.SHOT_STEPS[lv-1],b.SHOT_STEPS[lv],b.shot_xp)
	c.draw_rect(Rect2(178,625,51,2),RULE)
	if progress>0:c.draw_rect(Rect2(178,625,51.*progress,2),ink)

# The paper model is purely visual. The white centre and bullet simulation
# still use b.pilot; neither the wings nor the streamers are hit surfaces.
var tuck:=0.0
var last_pose:=-1.0

func feather_shot(q:Dictionary)->void:
	var guided:bool=q.guided
	var w:=2.7 if guided else 3.7
	var h:=13. if guided else 18.
	var shade:=Color.WHITE
	var alpha:=.62 if guided else .79
	var kind:int=q.get("quill",0)
	if kind==1:
		w=4.25;h=23.;shade=Color("#ace8cb");alpha=.8
	elif kind==2:
		w=5.65;h=33.;shade=Color("#ffce78");alpha=.94
	c.draw_set_transform(q.pos,Vector2(q.vel).angle()+PI*.5)
	if kind and not low and not c.clarity:
		line(Vector2(0,h*.5),Vector2(0,h+9.),Color(shade,.24),.85)
	c.draw_texture_rect(PLUME,Rect2(-w*.5,0,w,h),false,Color(shade,alpha*(.33 if c.clarity else 1.)))
	c.draw_set_transform(Vector2.ZERO)

func slipstream(b,side:float,bank:float)->void:
	# Taper two hairlines along the actual movement history. No engine glow.
	var path:=PackedVector2Array([b.pilot+Vector2(8.*side,18.).rotated(bank)])
	var colors:=PackedColorArray([Color(ICE,.4-.23*tuck)])
	for i in b.trails.size():
		var u:float=(i+1.)/float(b.trails.size())
		var base:Vector2=b.trails[i]
		var drift:=Vector2(side*(8.0+sin(u*3.7)*2.8)+sin(time*3.-u*3.)*1.7*u,18.+u*22.)
		var tip:=base+drift.rotated(bank*(1.-u))
		path.append(tip)
		colors.append(Color(ICE,(1.-u)*(.4-.23*tuck)))
	if path.size()>1:c.draw_polyline_colors(path,colors,1.08,true)

func paper_swallow(b)->void:
	var p:Vector2=b.pilot
	var lean:float=b.tilt
	var desired:=1. if b.focused else 0.
	if last_pose<0. or time<last_pose or low:
		tuck=desired
	else:
		tuck=move_toward(tuck,desired,10.*(time-last_pose))
	last_pose=time
	var beat:=0. if low else sin(time*6.2+.65*sin(time*1.8))
	var bank:=lean*.16
	if not low and not b.clarity:
		for side in [-1.,1.]:slipstream(b,side,bank)
	if b.focused:rim(p,b.GRAZE_RADIUS,Color(ICE,.67),.96)
	for side in [-1.,1.]:
		var flap:=-.112+.48*tuck+beat*(.10-.067*tuck)
		var span:=(1.05-.41*tuck)*(1.-.15*absf(lean))*(.95+.05*beat)
		c.draw_set_transform(p,bank+side*flap,Vector2(side*span,1.))
		c.draw_texture_rect(PINION,Rect2(-1,-13,27,27),false)
	c.draw_set_transform(p,bank,Vector2.ONE)
	c.draw_texture_rect(SWALLOW,Rect2(-12,-18,24,42),false)
	c.draw_set_transform(Vector2.ZERO)
	# The two feathers tuck against the graze circle when focusing.
	for side in [-1.,1.]:
		var pos:=p+Vector2(side*lerpf(28.,15.8,tuck),1.+1.15*beat-1.4*tuck)
		c.draw_set_transform(pos,side*(.35-.55*tuck)+bank*.32,Vector2.ONE*(1.-.25*tuck))
		var tier:int=b.shot_level
		var tint:=GOLD if tier==4 else ICE
		var height:=12. if tier==1 else 18.
		c.draw_texture_rect(PLUME,Rect2(-2.6,-height*.55,5.2,height),false,Color(tint,.96))
		if tier>=3 and not b.clarity:
			c.draw_set_transform(pos+Vector2(side*(5.5-1.5*tuck),4.),side*(.66-.48*tuck),Vector2.ONE*(1.-.25*tuck))
			c.draw_texture_rect(PLUME,Rect2(-2.2,-6,4.4,14),false,Color(ICE,.84))
	c.draw_set_transform(Vector2.ZERO)

# Keep all player light below live rounds, and leave the white hit point free.
func painted_barge(b)->void:
	var p:Vector2=b.pilot
	if b.focused:rim(p,b.GRAZE_RADIUS,Color(ICE,.68),.95)
	if not low and not b.clarity:
		for side in [-1.,1.]:
			var pts:=PackedVector2Array([p+Vector2(6.*side,10.)])
			var colors:=PackedColorArray([Color(GOLD,.65)])
			for j in b.trails.size():
				var u:float=float(j+1)/b.trails.size()
				pts.append(b.trails[j]+Vector2(side*(6.+3.*sin(u*4.))+u*2.*sin(time*5.-u*4.),11.+u*25.))
				colors.append(Color(GOLD,.60*(1.-u)))
			if pts.size()>1:c.draw_polyline_colors(pts,colors,1.1,true)
	Hull.draw(c,p,1.,0. if low else time,b.focused,b.tilt,b.shot_level,1.)

func flight_status(b)->void:
	var p:Vector2=b.pilot
	if b.shot_flash>1.0 and not low and not b.clarity:
		var u:float=1.-(b.shot_flash-1.)/.65
		for side in [-1.,1.]:
			for i in 3:
				var q:=p+Vector2(side*(12.+u*18.+i*4.),9.+i*5.-18.*u)
				line(q,q+Vector2(side*5.,-6.),Color(GOLD,(1.-u)*.83),1.3)
	if b.invuln>0:
		for j in 4:
			var a:=j*TAU/4+time*5
			c.draw_arc(p,23.,a,a+1.20,12,Color(ICE,.90),2.,true)

func burst(b)->void:
	if b.flash>0:
		var u:float=b.flash/.54
		var r:float=460.*(1-u*u)
		Leaf.ripple(c,b.flash_at,r,u,low)
	for m in b.motes:
		var f:float=1.-m.age/.48
		if f<.09:continue # Avoid degenerate diamonds in the final sub-pixel frame.
		var p:Vector2=m.p+m.dir*(1.-f*f)*27.
		Leaf.stroke(c,p-m.dir*5.*f,p+m.dir*6.*f,3.8*f,Color(ICE,f),1.1*f)
		if not low:line(p,p-m.dir*7*f,Color(ICE,f*.62))

func game(b)->void:
	var boss:Vector2=b.boss_pos()
	ViewArt.banks(b)
	if b.clarity:c.draw_rect(Rect2(0,60,360,506),Color(INK,.63))
	if b.road:
		for m in b.river.pack:
			if m.pos.y>40:gallery.minion(b,m)
			if m.get("drop",-1)>=0 and m.pos.y>70:carrier(m)
	elif not b.outro():actor(b)
	if b.aim_delay>0:
		var at:Vector2=b.aim_pos
		c.draw_dashed_line(boss,at,Color(GOLD,.80),1.1,6.)
		rim(at,10.+b.aim_delay*14.,GOLD,1.25)
		for j in 4:
			var v:=Vector2.from_angle(j*PI/2)
			line(at+v*8.,at+v*17.,GOLD,1.4)
	if b.ship==b.Ship.STAR:
		if not b.outro() and not (b.road and b.river.warning) and b.volley_id>0:Leaf.loom(b,time)
	else:
		for q in b.shots:feather_shot(q)
	if not b.clarity:burst(b)
	if not b.clarity or b.outro():b.fx.paint(b)
	var intro:float=b.sortie_elapsed if b.training_tail else b.time_in_phase
	var signal_boss:bool=b.road and b.river.warning
	if signal_boss:intro=b.Book.WARNING-b.time_limit()+b.time_in_phase
	if not b.outro() and intro<1.42 and (b.road or b.journey_mode!=b.Mode.JOURNEY):
		var a:=clampf((1.42-intro)*3.,0.,1.)
		var stage:Dictionary=b.Book.STAGES[b.phase_index]
		var travel:bool=b.road and not signal_boss
		var early:bool=b.leg==b.Leg.OUTWARD or b.middle
		var title:String=stage.title if travel else b.guardian_name()
		var lead:="中首领    " if early else "关底    "
		var desc:String=b.hint()
		if travel:
			lead="%02d    "%(b.phase_index+1)
			desc="%s   ·   %s %d 波     /     %s"%[b.Book.CHAPTERS[b.phase_index/5],"前段" if early else "后段",b.river.scorecard.size(),("中首领 " if early else "关底 ")+b.guardian_name()]
		elif signal_boss:desc="击破 %d   ·   "%b.river.kills+desc
		elif b.journey_mode==b.Mode.RUSH:lead="%02d    "%(b.phase_index+1)
		ViewArt.stroke(c,249,86,a)
		center(287,lead+title,23,Color(PAPER,a),serif)
		if travel and not low and a>.2:
			Leaf.bamboo(c,Vector2(354,329),-1.23,Color(ICE,a*.14))
			Leaf.stroke(c,Vector2(94,294),Vector2(269,293),1.3,Color(GOLD,a*.48),.64)
		center(314,desc,12,Color(ASH,a))
		if not signal_boss and early and travel and not b.recap.is_empty() and a>.4:
			c.draw_rect(Rect2(0,331,360,39),Color(INK,.84))
			recap_line(b,354)
		elif not signal_boss and not b.prev_result.is_empty():center(353,b.prev_result,13,Color(ICE,a))
		elif b.training_tail:center(353,b.practice_label()+("练习" if b.ads!=null else "练习   /   R  重试"),13,Color(ICE,a))
	if b.form_banner>0 and not b.road and not b.outro():
		var a:=smoothstep(0.,.42,b.form_banner)
		ViewArt.stroke(c,235,58,a)
		center(260,("终式  ·  " if b.third else "二式  ·  ")+b.shot_name(),18,Color(PAPER,a),serif)
		center(281,b.hint(),12,Color(ICE,a))
	b.feedback.draw_events(c,b.pilot)
	pickups(b)
	if b.ship==b.Ship.STAR:painted_barge(b)
	else:paper_swallow(b)
	flight_status(b)
	# No flashes, foreground particles or user fire above live hostile rounds.
	for shot in b.enemy_bullets:
		# A small fade-in at the muzzle keeps the boss visible. It ends well
		# before the highest legal player position (y = 222).
		var scale_factor:=1.
		if not b.road and b.journey_mode!=b.Mode.RUSH and shot.pos.y<210:
			var proximity:=smoothstep(9.,52.,boss.distance_to(shot.pos))
			scale_factor=maxf(.23+.77*proximity,smoothstep(165.,210.,shot.pos.y))
		elif not b.road and shot.pos.y<202 and b.phase_index==0:
			scale_factor=smoothstep(8.,47.,boss.distance_to(shot.pos))
		elif not b.road and shot.pos.y<186 and (b.phase_index==2 if b.journey_mode==b.Mode.RUSH else b.phase_index==18):
			scale_factor=.22+.78*smoothstep(12.,42.,boss.distance_to(shot.pos))
		c.draw_set_transform(shot.pos,shot.angle,Vector2.ONE*(.5+.5*scale_factor))
		c.draw_texture_rect(ORBS[shot.type],Rect2(-12,-12,24,24),false,Color(Color.WHITE,scale_factor))
	c.draw_set_transform(Vector2.ZERO)
	var p:Vector2=b.pilot
	c.draw_circle(p,4.5,INK,true,-1,true)
	c.draw_circle(p,2.85,ICE,true,-1,true)
	c.draw_circle(p,1.95,Color.WHITE,true,-1,true)
	hud(b)
	if not b.road and not b.outro():sight(b,boss.x)
	if b.held:pause_menu(b)

func render(b)->void:
	c=b
	face=b.cjk
	time=b.t
	low=b.visual_fx_low
	if b.reviewing:review_page(b)
	elif b.view==b.View.PLAY or b.outro():game(b)
	else:menu(b)

func review_page(b)->void:
	var r=b.review
	var elapsed:=minf(fmod(r.clock,r.duration*4.+1.15)*.25,r.duration)
	var impact:bool=elapsed>=r.duration
	var p:Vector2=r.at_time(elapsed)
	var h:Vector2=r.project(r.hit)
	var q:Vector2=r.project(r.round_at(elapsed))
	c.draw_rect(Rect2(0,0,360,640),Color(INK,.97))
	text(Vector2(24,47),"中弹回看",24,PAPER,serif)
	text(Vector2(158,45),r.section,13,ICE,face,178,RIGHT)
	text(Vector2(25,74),"慢放  ×0.25    /    仅显示命中弹",12,ASH)
	text(Vector2(227,74),"命中" if impact else "−%.2f s"%(r.duration-elapsed),14,GOLD,face,108,RIGHT)
	c.draw_rect(Rect2(18,95,324,358),Color(DARK,.7))
	for i in 9:
		var x:=36.+i*36.
		line(Vector2(x,95),Vector2(x,453),Color(RULE,.24))
		var y:=130.+i*36.
		line(Vector2(18,y),Vector2(342,y),Color(RULE,.24))
	var last:Vector2=r.at_time(0.)
	for i in range(1,50):
		var s:float=r.duration*i/49.
		var point:Vector2=r.at_time(s)
		if last.distance_squared_to(point)>.001:line(last,point,Color(ICE,.9 if s<=elapsed else .24),1.8)
		last=point
	for i in 21:
		var pos:Vector2=r.project(r.round_at(i*.05*r.duration))
		c.draw_circle(pos,1.2,Color(GOLD,.65 if i*.05*r.duration<=elapsed else .22))
	var radius:float=b.ROUND_HIT*r.zoom
	rim(h,radius,Color(GOLD,.75 if impact else .32),1.2)
	var tangent:Vector2=r.round_at(minf(elapsed+.01,r.duration))-r.round_at(maxf(0.,elapsed-.01))
	line(q,q-tangent.normalized()*18.,Color(GOLD,.72),2.)
	c.draw_texture_rect(ORBS[r.kind],Rect2(q-Vector2.ONE*15,Vector2.ONE*30),false)
	rim(q,7,GOLD,1.3)
	rim(p,10,ICE,1.5)
	c.draw_circle(p,5.,INK)
	c.draw_circle(p,3.3,Color.WHITE)
	if impact:rim(h,radius+8.,Color(GOLD,.65))
	var x:float=18.+324.*elapsed/r.duration
	line(Vector2(18,453),Vector2(x,453),ICE,2.)
	diamond(Vector2(x,453),3.,5.,PAPER)
	rim(Vector2(70,485),6,ICE)
	c.draw_circle(Vector2(70,485),2.,Color.WHITE)
	text(Vector2(84,490),"自机白点",13,PAPER)
	rim(Vector2(210,485),6,GOLD)
	text(Vector2(224,490),"命中弹",13,GOLD)
	button(b,b.REVIEW_BTN,"返回结算" if b.view==b.View.RESULT else "返回暂停",true)
	center(609,"点按按钮返回   ·   回看不会改变战局" if b.ads!=null else "V  /  Esc  返回    ·    回看不会改变战局",12,ASH)
