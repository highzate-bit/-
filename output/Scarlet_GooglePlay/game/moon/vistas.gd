extends RefCounted
const Garden=preload("res://moon/garden.gd")
const UMBER:=Color("#233b38")
const DEEP:=Color("#102522")
const FOG:=Color("#d9d7c4")
# A shoal built of short strokes and two broken, slanting slabs.
static func ledge(c:Control,p:Vector2,k:float,hue:Color)->void:
	c.draw_set_transform(p,0.,Vector2(k,absf(k)))
	for layer in 2:
		var hull:=PackedVector2Array()
		var last:=Vector2(-68,20)
		for j in 27:
			var x:=float(-66+5*j)
			var y:=minf(19.,maxf(0.,absf(x)-16.)*.44)+sin(j*1.25+layer)*1.8+sin(j*4.1)*1.3
			var v:=Vector2(x,minf(23.25,y+layer*4.))
			hull.append(v)
			if j>0:c.draw_line(last,v,hue,.88,true)
			last=v
		hull.append(Vector2(72,25))
		hull.append(Vector2(-74,25))
		c.draw_colored_polygon(hull,Color(hue,hue.a*(.58+.3*layer)))
	for j in 28:
		var x:=-45.+j*3.4
		var y:=12.+6.*sin(j*1.83)
		c.draw_line(Vector2(x,y),Vector2(x-8.,y+4.),Color(FOG,.044*hue.a),.77,true)
	for j in 10:
		var off:=Vector2(0,26.+1.57*j)
		var w:=55.-j*4.
		c.draw_line(off+Vector2(-w+8.*cos(j),0),off+Vector2(w+7.*sin(j),0),Color(hue,hue.a*(.49-.041*j)),1.,true)
	c.draw_set_transform(Vector2.ZERO)

static func shore(c:Control,clock:float,low:bool)->void:
	var t:=0. if low else clock
	ledge(c,Vector2(257,211),.95,UMBER)
	Garden.pavilion(c,Vector2(256,212),1.1,DEEP)
	ledge(c,Vector2(382,179),2.24,DEEP)
	Garden.pine(c,Vector2(358,183),1.23,DEEP)
	Garden.pine(c,Vector2(323,205),.48,UMBER)
	ledge(c,Vector2(-5,221),-.64,UMBER)
	Garden.crane(c,Vector2(226.-8.*sin(.24*t),47.+3.*sin(t*.7)),1.15,DEEP,t)
	Garden.crane(c,Vector2(268.-6.*sin(.24*t),32.+3.*sin(t*.54)),.67,UMBER,t+1.83)
	Garden.crane(c,Vector2(188.-8.*sin(.24*t),46.+2.*sin(t*.87)),.56,UMBER,t+.92)

const Scroll=preload("res://moon/scroll.gd")
static func banks(b)->void:
	Scroll.banks(b)

# Bristle ends under the intro caption, never over the projectile pass.
static func stroke(c:Control,y:float,height:float,alpha:float)->void:
	var dye:=Color("#081916",alpha*.92)
	var hull:=PackedVector2Array()
	for j in 57:
		hull.append(Vector2(j*6.5-2.,y+sin(j*.24)*2.+sin(j*5.1)*1.1-j*.072))
	for j in range(56,-1,-1):
		hull.append(Vector2(j*6.5-2.,y+height+sin(j*.31)*1.4+sin(j*4.1)-j*.075))
	c.draw_colored_polygon(hull,dye)
	for i in 24:
		var x:=float((i*83)%360)
		var pos:=Vector2(x,y+(height+1. if i%2==1 else -1.)-x*.011+sin(i*2.32)*3.)
		c.draw_line(pos,pos+Vector2(41.+i%5*11.,-1.2),Color(dye,alpha*.42),.7+i%4*.35,true)
