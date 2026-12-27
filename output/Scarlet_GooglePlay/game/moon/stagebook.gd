extends RefCounted
# Each pair in the score is a formation (A-N) and a firing family (0-6).
const CHAPTERS := ["烟水","云阙","沧溟","绯月"]
const STAGES := [
	{title="芦汀初暖",boss="纸蝶",first="双丝回旋",second="反折春风",hint="沿花纹的空隙移动，换向时收翼",mid="青鸢",mid_first="牵线",mid_second="纸翼双弧",mid_hint="跟随扇面回摆，别停在两翼正下方",
		waves=["A0","B1","C2","F0","D1","I0","B4","G2","A1","F4","H0"],
		return_waves=["K0","C1","J2","E4","A0","I3","G0","D1","L4","F2","H3"],art="butterfly"},
	{title="雨过石滩",boss="丹鲤",first="涟漪",second="逆水跃鳞",hint="两道水纹交汇时，朝外侧绕开",mid="莲灯",mid_first="含苞",mid_second="并蒂涟漪",mid_hint="从两层花瓣的间隙斜穿",
		waves=["D1","C0","E1","B2","G0","A4","C2","I1","L0","D3","H1"],
		return_waves=["F0","J1","G2","A3","K4","D2","L1","E3","B4","I2","C5","H2"],art="carp"},
	{title="孤灯引渡",boss="潮灯",first="分流",second="骤雨垂帘",hint="看触须末端，先找弹列的空隙",mid="砂星",mid_first="星芒",mid_second="流沙五色",mid_hint="沿星臂外缘移动，留意反向旋转",
		waves=["C2","G0","A1","F2","J0","B4","E1","K2","A4","G3","H2"],
		return_waves=["I1","F4","C3","L2","G4","B0","J3","A2","E1","D5","I4","H1"],art="medusa"},
	{title="夜入槐林",boss="金蜂",first="蜂刺",second="六角群舞",hint="引开金色针束，再折返到中路",mid="流萤",mid_first="双灯",mid_second="引路焰",mid_hint="先诱导瞄准弹，再跨过交叉点",
		waves=["E0","B2","D1","G3","C1","F0","B5","J0","E2","K4","F3","H1"],
		return_waves=["G4","E2","A5","F3","L4","B1","C0","J4","I2","D1","K3","H0"],art="hornet"},
	{title="沉舟听涛",boss="玄鲸",first="长潮",second="鲸落",hint="跟随潮线的缺口，避开下落的水珠",mid="舵灵",mid_first="回港",mid_second="逆流舵轮",mid_hint="避开轮辐，向潮线的缺口靠拢",
		waves=["F1","A3","G1","D0","C3","B2","L4","I1","J3","E4","G5","H2"],
		return_waves=["K2","C1","F4","D3","A5","I2","H0","B3","L5","G0","E4","J2","H3"],art="whale"},
	{title="云中惊雷",boss="鸣鼓",first="错拍",second="八方雷阵",hint="两侧雷鼓交替响起，留意间拍",mid="雷雀",mid_first="短鸣",mid_second="霹雳三声",mid_hint="看到金色虚线，横移一段再回头",
		waves=["B2","E1","A0","C3","F2","K1","G4","B5","I0","J3","L1","H3"],
		return_waves=["D1","I4","E3","B2","M0","K5","G2","L4","C5","A1","F6","H4"],art="drum"},
	{title="断桥晨雾",boss="白鹤",first="展羽",second="折翼横江",hint="两翼落羽交错，向交点背后穿行",mid="风铃",mid_first="风摆",mid_second="钟声连波",mid_hint="钟摆换向时，往回收一步",
		waves=["G1","D0","C1","E2","A3","L1","I0","G5","B3","M2","F4","H0"],
		return_waves=["C4","J2","B5","L3","I2","F1","K4","D5","E0","G6","M1","A4","H3"],art="crane"},
	{title="余烬之庭",boss="烛狐",first="狐火",second="九尾流焰",hint="先诱导直射，再沿弧形火线移动",mid="鬼灯",mid_first="余火",mid_second="百鬼夜行",mid_hint="绕过火花中心，别追着快弹走",
		waves=["D2","B1","G0","F3","E0","K4","C3","J2","F1","M4","I3","H1"],
		return_waves=["L3","E1","F4","B6","G2","D5","H4","I1","J3","M2","C4","K5","H0"],art="fox"},
	{title="铁关叠影",boss="铠甲",first="合钳",second="千重锁",hint="观察两钳张合，穿过横列的缺口",mid="铁螯",mid_first="横行",mid_second="潮汐合钳",mid_hint="先看钳尖，再穿过横向弹列",
		waves=["A3","C2","F1","B3","D2","I1","M4","F3","L5","J2","K4","E1","H3"],
		return_waves=["I2","K5","B4","C6","G1","A4","H2","M1","F5","L3","E2","J6","H4"],art="beetle"},
	{title="悬空蜂城",boss="巢母",first="结晶",second="裂巢飞星",hint="绕开六角顶点发出的交叉弹列",mid="蜜卫",mid_first="六棱",mid_second="巢心分裂",mid_hint="围绕六角空隙小幅移动",
		waves=["F3","E2","B3","G1","C0","M2","J5","A4","K3","G6","D1","L4","H2"],
		return_waves=["I4","B3","E5","G4","L2","J6","H1","F2","C4","D3","M1","A5","K6","H3"],art="nest"},
	{title="薄月暗港",boss="霜狼",first="追月",second="夹击",hint="引开追击弹，留意两侧寒齿",mid="夜枭",mid_first="夜巡",mid_second="暗羽剪影",mid_hint="听提示音后侧移，避开锁定线",
		waves=["E2","G1","D3","A2","B0","F5","M3","K4","E1","I6","J2","L5","H1"],
		return_waves=["M1","C3","I4","E5","B1","D4","H3","G0","J6","L1","K3","A4","H2"],art="wolf"},
	{title="潮汐航道",boss="青鳐",first="浮波",second="剪水双弦",hint="跟着波面移动，不要停在两翼正下方",mid="银梭",mid_first="穿浪",mid_second="双鳍破水",mid_hint="看波峰前进方向，沿波谷移动",
		waves=["B1","F2","C0","D1","G2","L5","J1","E4","I2","M3","K6","B4","H3"],
		return_waves=["F2","M4","L3","G1","B5","J2","H4","I3","E6","K1","D5","C2","N0","H1"],art="manta"},
	{title="焚灯古渡",boss="焰塔",first="层灯",second="落烬千阶",hint="火雨自上而下，沿空列小步移动",mid="烛台",mid_first="灯芯",mid_second="烛泪成河",mid_hint="沿下落火雨的缺口走",
		waves=["C1","A3","G3","E2","F0","J4","N1","M2","E3","K5","I2","D6","H2"],
		return_waves=["L5","I3","N1","C6","K4","B2","H5","F3","J1","G4","D2","E6","A3","H4"],art="tower"},
	{title="天罗峡谷",boss="络蛛",first="结网",second="蛛丝牵引",hint="观察蛛足，向网格稀疏处转移",mid="丝蛾",mid_first="扑灯",mid_second="鳞粉折返",mid_hint="绕开两翼交点，再看回旋方向",
		waves=["G2","B3","E0","F1","A2","M6","I3","L4","C1","N2","D5","G4","K3","H2"],
		return_waves=["J3","M2","G5","I4","E6","B3","H4","F2","L5","C1","N4","K6","A2","H3"],art="spider"},
	{title="深海龙门",boss="苍龙",first="盘江",second="龙吟三叠",hint="穿过旋流，再躲开三重吐息",mid="夜珠",mid_first="贝光",mid_second="海市双月",mid_hint="沿珠光外圈向旋纹背面移动",
		waves=["D3","G0","A1","E3","B2","F1","N4","K3","J6","M2","L5","G3","I4","H2"],
		return_waves=["C4","I2","G3","N5","D6","A2","H1","B5","K4","L3","F6","M2","E5","J3","H4"],art="dragon"},
	{title="月下边庭",boss="玉兔",first="跳月",second="月轮连环",hint="落点处会绽开月轮，及时换边",mid="月桂",mid_first="落英",mid_second="月影林间",mid_hint="落叶之间留有空列，先找通路",
		waves=["E1","C3","B0","D2","A3","G2","N5","J3","M4","F2","L6","K1","I5","H1"],
		return_waves=["B3","L4","N2","A5","G1","M6","H3","C4","K2","I5","E3","F6","J4","H5"],art="hare"},
	{title="星河破晓",boss="星扇",first="扇骨",second="旋天流星",hint="沿扇骨间隙穿行，注意外圈的星雨",mid="星槎",mid_first="渡河",mid_second="星海潮头",mid_hint="避开横向交会的两道星桥",
		waves=["A2","F3","G1","E0","D3","C1","N6","I2","B4","M3","K5","L2","J6","H3"],
		return_waves=["G5","K2","F4","B6","I3","N5","H4","L1","J3","D6","E2","M5","C3","A4","H6"],art="fan"},
	{title="赤炉夜火",boss="傩面",first="双焰",second="熔金奔流",hint="眼下先射出双焰，换相后留意扇面",mid="炉心",mid_first="锻火",mid_second="赤轮溅金",mid_hint="留意炉心短暂停顿后的急射",
		waves=["B3","D2","F0","A3","C1","E2","J6","K4","M5","I3","G2","N4","L6","H3"],
		return_waves=["M4","I6","L3","K2","D5","A4","H2","C6","N3","B5","J4","E6","F3","G5","H4"],art="mask"},
	{title="无明天壁",boss="黑日",first="三轨交会",second="日蚀逆转",hint="先避开卫星交点，再看中心预警",mid="残月",mid_first="缺相",mid_second="双月蚀",mid_hint="沿弯月内侧移动，听声躲开急射",
		waves=["F2","G3","C0","B1","E3","A2","I4","N6","J3","L5","D2","K6","G4","M3","H2"],
		return_waves=["N4","E2","G5","K3","M6","I2","H5","F4","L3","B6","C5","J2","D4","A6","H3"],art="eclipse"},
	{title="绯月终章",boss="朱凰",first="百羽朝阳",second="浴火归巢",hint="双翼齐射后核心开花，留回声过密处",mid="赤翎",mid_first="振翅",mid_second="绯羽归心",mid_hint="远离双翼交点，留意正中弹束",
		waves=["G3","A2","E1","C3","F2","D3","B2","I6","M3","K5","J4","N2","L6","G5","H3"],
		return_waves=["K5","L2","M6","B4","J3","G6","H4","N5","E3","I6","A4","C5","D3","F6","G4","H6"],art="phoenix"}
]
# In denser routes cut the quiet gap between waves, not the final escort.
const BEAT:=4.65
const WARNING:=1.65
static func spacing(count:int)->float:
	return clampf(BEAT-.25*(count-11),3.65,BEAT)

static func downbeat(i:int,count:int)->float:
	if i>=count:return (count-1)*spacing(count)+BEAT
	var sync:float=0. if i==count-1 and count>11 else [0.,-.36,-.68,.12][i%4]
	return i*spacing(count)+sync

static func duration(count:int)->float:
	return downbeat(count,count)+WARNING

static func health(n:int)->int:
	# The highly mobile guardians spend more time away from the central lane.
	var mobile:=n in [3,10,11,13,15]
	return 1940+42*n+(245 if n%5==4 else 0)-(115 if mobile else 0)

static func mid_health(n:int)->int:
	return 830+16*n+(75 if n%5==4 else 0)

static func limit(n:int)->float:
	var duration_s:=60.+floorf(n/5.)*4.+(6. if n%5==4 else 0.)
	if n==15:return 84.
	if n in [1,3,6,10,11,13]:return duration_s+8.
	return duration_s

static func mid_limit(n:int)->float:
	return 30.+floorf(n/5.)*2.+(3. if n%5==4 or n==18 else 0.)

static func wave_count(n:int)->int:
	return STAGES[n].waves.size()+STAGES[n].return_waves.size()

static func clock(seconds:float)->String:
	var s:=floori(seconds)
	return "%02d:%02d"%[s/60,s%60]

static func preview(n:int,star:bool=false)->String:
	var fixed:=duration(STAGES[n].waves.size())+duration(STAGES[n].return_waves.size())
	return clock(fixed+(mid_health(n)+health(n))/(84. if star else 96.))+" – "+clock(ceilf(fixed+mid_limit(n)+limit(n)+.08))
