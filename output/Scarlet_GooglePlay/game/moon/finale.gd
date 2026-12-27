extends RefCounted
const Mist=preload("res://moon/mist.gd")
const Moon=preload("res://moon/moon_score.gd")
const G=preload("res://moon/guardian.gd")
const NAMES:=[
	"庄周梦蝶","锦鳞戏浪","灯影千帆","六出飞花","鲸涛叠嶂",
	"惊雷三叠","鹤唳云间","九尾流萤","金锁连环","琼楼玉宇",
	"霜牙逐影","双弦泛月","万家灯火","天罗地网","骊龙戏珠",
	"玉杵鸣秋","星河倒卷","傩舞流金","三星拱月","凤鸣九霄"]
const SECOND:=[
	"两道丝带折回，等交点过去再换边","绕过双浪，等红鳞回落再横移","沿垂帘内侧走，避开急雨","跟着六角缺口转，听声让针","等落珠穿过，顺潮口横移",
	"贴着雷隙，鼓停时换边","待两翼折回，贴着羽列背面过","让开中路，沿九束尾火的弧线走","两钳收拢后，穿过锁链缺口","六角裂开时，往两束之间移",
	"先让双牙合拢，再从外侧回中","追着双弦交点后的空档走","沿塔檐缺口挪动，避开直落余烬","先让拉丝交错，再穿网眼","吐息三重，最后一拍再转向",
	"等小月轮展开，从缺口换边","沿扇骨向里收，留意顶端落星","双眼换色后，沿火线边缘走","等三轨反向，再往弯钩背面穿","双翼合拢时离开中线，留意开花"]
const HINTS:=[
	"从蝶翼之间穿出，金线亮时侧移","双环错开时，贴着慢浪穿行","等中间快流过去，穿两侧帘隙","等六瓣张开，见线引开蜂针","随浪口移动，避开两侧泡沫",
	"三声一组，趁休止换位","等双翼交错，再穿羽隙","跟随尾火摆动，见线侧移","穿过钳口，提防落锁","躲开六角，沿内圈空隙走",
	"先让霜牙交错，再引开追击","看清双波快慢，贴波谷走","看清层灯，沿火雨缺口走","顺疏网斜移，等丝线散开","绕过龙珠，避开双须",
	"从双环间隙穿出，避开落叶","顺扇骨错位，留神星雨","趁面具换色，穿过火隙","让开三轨交点，留神中线","翼合时换边，花开时慢行"]

# Every attack uses its own score. Each gold figure shares the frozen
# marker, but its spacing and release are specific to its keeper.
static func warning(b,d:float,n:int,p:Vector2,form:int)->void:
	b.next_aim-=d
	if b.next_aim<=0.:
		b.aim_pos=b.pilot
		b.aim_delay=.68
		b.next_aim=3.85 if form==0 else (2.86 if form==2 and n>=10 else 3.05)
		b.cue.emit("clock_turn")
	elif b.aim_delay>0.:
		b.aim_delay-=d
		if b.aim_delay>0.:return
		var a:=atan2(b.aim_pos.x-p.x,b.aim_pos.y-p.y)
		var v:=218.+n*1.9+form*9.
		b.orb(p,a,v+64.,2)
		match n:
			0: # butterfly antennae
				for side in [-1,1]:
					for i in 3:b.orb(p,a+side*(.1+.092*i),v+60.-22.*i,2)
			3: # lance
				for i in 4:b.orb(p,a,v-42.+i*26.,2)
				for side in [-1,1]:b.orb(p,a+side*.108,v+21.,2)
			7: # two sparks peel away from the marked shot
				for side in [-1,1]:
					for i in 4:b.brush(p,a+side*.083,v-32.+i*22.,2,side*(.21+i*.094),.58,.09)
			10: # fangs, wider at the root
				for side in [-1,1]:
					for i in 4:b.orb(p,a+side*(.115+.038*i),v+56.-i*27.,2)
			14: # triple breath
				for i in 3:G.fan(b,p,a,3,.136+.066*i,v+38.-i*38.,2)
			17: # a folding fan
				for i in range(-4,5):b.orb(p,a+i*.126,v-25.+8.*absf(i),2)
			18: # flank the central shadow
				for side in [-1,1]:
					for i in 4:b.brush(p,a+side*(.32+.063*i),v+9.*i,2,-side*.44,.58,.08)
			19: # vane and quill
				for side in [-1,1]:
					for i in 5:b.orb(p,a+side*(.126+.072*i),v-31.+i*22.,2)
				b.orb(p,a,v-32.,2)

static func tick(b,d:float)->void:
	var n:int=b.phase_index
	var p:Vector2=b.boss_pos()
	var form:=2 if b.third else (1 if b.second else 0)
	if n in [0,3,7,10,14,17,18,19]:warning(b,d,n,p,form)
	b.curtain_wait-=d
	if b.curtain_wait>0.:return
	var dt:=Mist.phrase(b,n,form,b.wave,p) if n<10 else Moon.phrase(b,n,form,b.wave,p)
	b.curtain_wait+=dt*(.9 if b.expert else 1.)
	b.wave+=1
