extends RefCounted
# 星槎，画舫正面。檐角、窗棂和船舷沿龙骨镜绘；中心留给战斗层的白点。
const INK:=Color("#0b2023")
const TILE:=Color("#205354")
const GLAZE:=Color("#6eb0a1")
const JADE:=Color("#afe1c6")
const BONE:=Color("#fff0cd")
const GILT:=Color("#efbd72")
const WOOD:=Color("#81412b")
const SILK:=Color("#dc7650")

static func path(coords:Array)->PackedVector2Array:
	var pts:=PackedVector2Array()
	for j in range(0,coords.size(),2):pts.append(Vector2(coords[j],coords[j+1]))
	return pts

static func wash(c:CanvasItem,coords:Array,col:Color,alpha:float)->void:
	c.draw_colored_polygon(path(coords),Color(col,alpha))

static func pen(c:CanvasItem,coords:Array,col:Color,width:float,alpha:float)->void:
	c.draw_polyline(path(coords),Color(col,alpha),width,true)

# Each half of the roof turns up like a swallowtail. The raised ridge stays
# bright at game size; individual tile ribs also read on the larger menu model.
static func eave(c:CanvasItem,a:float,level:int)->void:
	wash(c,[0,-16,5,-13,10,-10,16,-8,21,-8,26,-11,29,-15,28,-8,24,-3,15,0,0,-1],INK,a)
	wash(c,[0,-14.8,5,-11.5,11,-8.5,18,-7,23,-7.8,27,-10.5,23,-5.2,16,-3.5,0,-4.5],GLAZE,a)
	wash(c,[0,-12,5,-10,13,-7,21,-6,24,-7,20,-5,14,-4.3,0,-4.9],TILE,a)
	for j in 4:
		var x:=float(j)*3.8
		pen(c,[2+x*.72,-12+x*.42,4+x,-5.4+x*.10],JADE,.57,a*.76)
	pen(c,[0,-15.5,7,-11,13,-8.4,19,-7.6,24,-8.7,28.4,-13.4],BONE,1.25,a)
	pen(c,[0,-3.5,10,-2.6,17,-2.8,23,-4.1,27,-8.6],GILT,1.45,a)
	pen(c,[0,-1.6,13,-.8,21,-2.2],WOOD,1.3,a)
	if level>=2:
		pen(c,[21,-8.2,24,-11.6,23.6,-14,26.6,-15],GILT,1.05,a)

static func pennant(c:CanvasItem,x:float,y:float,t:float,side:float,a:float,focus:bool)->void:
	var l:=17. if focus else 23.
	var wave:=sin(t*4.1+side*.45)
	pen(c,[x,y,x,y+4.],GILT,.92,a)
	var cord:=PackedVector2Array()
	var dyes:=PackedColorArray()
	for i in 9:
		var v:=i*.125
		cord.append(Vector2(x+v*(1.1+4.2*sin(5.*v-t*4.+side*.6)),y+4.+v*l))
		dyes.append(Color(SILK if i<6 else GILT,a*(1.-.86*v)))
	c.draw_polyline_colors(cord,dyes,2.,true)
	wash(c,[x-1.7,y+5.,x,y+2.,x+1.7,y+5.,x+.8+wave,y+10.,x-1.+wave,y+10.],SILK,a)
	pen(c,[x-1.7,y+4.,x+1.7,y+4.],GILT,1.,a)

static func draw(c:CanvasItem,p:Vector2,k:float,t:float,focus:bool,tilt:float,level:int,fade:float)->void:
	var a:=fade
	var roll:=tilt*.075
	var width:=(.72 if focus else 1.)*(1.-.08*absf(tilt))
	for side in [-1.,1.]:
		c.draw_set_transform(p,roll,Vector2(side*width,1.)*k)
		pennant(c,21.,-3.,t,side,a,focus)
		# Cabin, posts and the raised prow.
		wash(c,[0,-7,16,-6,14,6,18,5,13,12,7,16,0,21],INK,a)
		wash(c,[5,-2,14,-2,12,6,5,7],WOOD,a)
		for x in [7.,10.,13.]:
			pen(c,[x,-1.3,x-.7,5.7],BONE,1.45,a)
		pen(c,[6,2,13,1],GILT,.66,a)
		pen(c,[15,-3,13,7],SILK,1.6,a)
		wash(c,[0,7,9,7,15,6,20,2,17,9,12,13,0,19],TILE,a)
		wash(c,[0,10,8,10,15,8,10,12,0,16],GLAZE,a)
		pen(c,[0,8,9,8,15,6,19,3],BONE,1.5,a)
		pen(c,[0,17,11,13,15,10],GILT,1.2,a)
		if level>=3:
			# A small hooked cloud on either side of the keel.
			pen(c,[5,14,9,16,13,16,15,14,15,11,12,11,12,13],GILT,1.,a)
			pen(c,[15,14,18,13,21,14],JADE,.78,a)
		eave(c,a,level)
		# Second storey, flying corners and gilded finial.
		wash(c,[0,-22,5,-17,11,-15,16,-17,13,-12,8,-11,0,-12],INK,a)
		wash(c,[0,-20,5,-16,10,-14,14,-15,11,-12.8,0,-13.7],GLAZE,a)
		pen(c,[0,-21,5,-17,10,-15,13,-15,16,-17.2],BONE,1.,a)
		pen(c,[0,-12.7,9,-12.3,13,-13.2],GILT,1.,a)
		if level==4:pen(c,[15,-16,17,-19,19,-18.6],GILT,.9,a)
	c.draw_set_transform(p,roll,Vector2.ONE*k)
	pen(c,[0,-20,0,-25],INK,2.4,a)
	wash(c,[0,-26,2,-22,0,-19,-2,-22],GILT,a)
	# Carved jade pendant, knot and two tassels below the keel.
	var tail:=sin(t*3.2)*1.5-tilt*3.
	pen(c,[0,16,0,22,tail,28],GILT,1.35,a)
	wash(c,[0,17,3,20,0,24,-3,20],SILK,a)
	pen(c,[-1,23,tail-1,29],SILK,1.,a*.78)
	pen(c,[1,23,tail+1,28],BONE,1.,a*.76)
	wash(c,[0,-12,5,-5,8,0,5,7,0,14,-5,7,-8,0,-5,-5],INK,a)
	wash(c,[0,-10,5,-3,6,2,0,12,-6,2,-5,-3],JADE,a)
	c.draw_circle(Vector2.ZERO,6.,Color(INK,a),true,-1,true)
	c.draw_arc(Vector2.ZERO,5.4,0.,TAU,32,Color(GILT,a),1.,true)
	c.draw_circle(Vector2.ZERO,3.6,Color(TILE,a),true,-1,true)
	c.draw_circle(Vector2.ZERO,1.8,Color(BONE,a),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)
