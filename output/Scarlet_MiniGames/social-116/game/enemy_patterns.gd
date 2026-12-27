extends RefCounted

# The encyclopedia and the actual shooters use these exact launch vectors.
# Zero angle = straight down the portrait canvas. No pattern tracks after firing.
const TITLES := {"EA-01":"五羽扇","EG-05":"缺口信环","EG-07":"斜行珠链",
	"EG-01":"双轨夹缝","EN-01":"双层潮弧","ES-01":"三针轮扫","EG-02":"阶梯双扇","EG-03":"长短梭","EG-04":"错位花瓣","ES-02":"间歇栅格"}
const PERIODS := {"EA-01":1.12,"EG-05":1.82,"EG-07":0.94,
	"EG-01":1.42,"EN-01":1.32,"ES-01":0.68,"EG-02":1.55,"EG-03":1.9,"EG-04":1.78,"ES-02":1.68}

# Each row is a phase; 'field' are optional shooters and 'targets' the real
# intercept objectives. The flagship has no extra cast. ID selection is checked
# against the mission's opponent_models by the battle, not inferred from artwork.
const CAST := {
	"M01":[[["EA-01"],[]],[["EG-05"],["EA-01"]],[["EG-05","EA-01"],[]]],
	"M02":[[["EG-07"],[]],[["EG-07","EG-01"],[]],[["EG-01","EA-01"],[]]],
	"M03":[[["EN-01"],[]],[["EN-01","EA-01"],[]],[["EN-01"],["EA-01","EN-01"]]],
	"M04":[[["ES-01"],[]],[["ES-01"],["EA-01"]],[["EA-01"],["EA-01","ES-01"]]],
	"M05":[[["EA-01","EA-01"],[]],[["EN-01","EA-01"],[]],[[],[]]],
	"M06":[[["EG-07"],[]],[["EG-07"],["EG-02"]],[["EG-02"],[]]],
	"M07":[[["EN-01"],[]],[["ES-01"],[]],[["EN-01","ES-01"],[]]],
	"M08":[[["EG-04"],[]],[["ES-02"],[]],[["EG-04","ES-02"],[]]],
	"M09":[[["EG-02"],["EG-01"]],[["EG-01"],[]],[["EG-02"],["EA-01","EG-01"]]],
	"M10":[[["EA-01"],[]],[["EA-01"],["EA-01"]],[[],[]]],
	"M11":[[["ES-01"],[]],[["EN-01"],[]],[["EN-01","ES-01"],[]]],
	"M12":[[["EA-01"],[]],[["EN-01"],["EA-01","EN-01"]],[["EA-01"],[]]],
	"M13":[[["EG-07"],["ES-02"]],[["ES-02"],[]],[["EG-07"],[]]],
	"M14":[[["EG-04"],[]],[["EG-05"],["EA-01"]],[["EA-01","EG-04"],[]]],
	"M15":[[["EN-01"],[]],[["EA-01","EN-01"],[]],[[],[]]],
	"M16":[[["EG-05"],[]],[["ES-01"],[]],[["EG-05"],[]]],
	"M17":[[["EG-03"],[]],[["EG-04"],[]],[["EG-03","EG-04"],[]]],
	"M18":[[["EG-02"],[]],[["ES-02"],[]],[["EG-02"],["EA-01","ES-02"]]],
	"M19":[[["ES-02"],["EN-01","EG-01"]],[["EN-01"],[]],[["EG-01","ES-02"],[]]],
	"M20":[[["ES-01","EG-01"],[]],[["ES-02","EA-01"],[]],[[],[]]]
}

static func interval(model:String)->float:
	return float(PERIODS[model])

static func ray(angle:float,speed:float)->Vector2:
	return Vector2(sin(angle),cos(angle))*speed

static func vectors(model:String,salvo:int,facing:float=1.0)->Array[Vector2]:
	var result:Array[Vector2]=[]
	var flank:=1.0 if facing>=0.0 else -1.0
	var alt:=1.0 if salvo%2==0 else -1.0
	match model:
		"EA-01":
			for n in range(-2,3):result.append(ray(n*0.21+alt*0.11,86))
		"EG-05":
			# Omit three adjacent directions; one conspicuous notch travels round.
			for n in range(3,16):result.append(ray(TAU*n/16.0-0.42+salvo*0.22,69))
		"EG-07":
			for speed in [61,75,89,103]:result.append(ray(flank*alt*0.31,speed))
		"EG-01":
			for sign_dir in [-1,1]:
				for speed in [62,80,98]:result.append(ray(sign_dir*0.29, speed))
		"EN-01":
			# Both arcs have an open centre. Keep this channel useful for delivery.
			for sign_dir in [-1,1]:
				for n in 3:
					result.append(ray(sign_dir*(0.31+0.18*n)+0.06*alt,91))
				for n in 2:
					result.append(ray(sign_dir*(0.42+0.22*n)+0.06*alt,63))
		"ES-01":
			for arm in 3:
				for speed in [64,99]:result.append(ray(TAU*arm/3.0+salvo*0.36, speed))
		"EG-02":
			for wing in [-1,1]:
				for n in 3:result.append(ray(wing*(0.30+n*0.16)+alt*0.10,68+n*7))
		"EG-03":
			for arm in 3:
				for speed in [64,94]:result.append(ray((arm-1)*0.43+alt*0.10,speed))
		"EG-04":
			for n in 8:result.append(ray(TAU*n/8+alt*0.20,70 if n%2 else 86))
		"ES-02":
			for n in range(-4,5):
				if n!=int(salvo%5)-2:result.append(ray(n*0.20,74))
	return result
