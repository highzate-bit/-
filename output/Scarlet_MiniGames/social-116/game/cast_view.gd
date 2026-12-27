extends Control
## Read-only field guide. Reuse the production volley generator and sprites;
## uniformly scale both space and speed to fit this small observation window.
const Pattern=preload("res://enemy_patterns.gd")
const Glyph=preload("res://enemy_art.gd")
const FRAME=Color("#142d38")
const GRID=Color("#213e49")
var model:="EA-01"
var age:=0.0
var next_salvo:=0.55
var seq:=0
var rounds:Array[Dictionary]=[]

func _ready()->void:
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _process(dt:float)->void:
	var d:=minf(dt,0.10)
	age+=d;next_salvo-=d
	if next_salvo<=0.0:
		for v in Pattern.vectors(model,seq):
			rounds.append({"p":origin(),"v":v})
		next_salvo+=Pattern.interval(model);seq+=1
	for i in range(rounds.size()-1,-1,-1):
		var q:Dictionary=rounds[i]
		q.p=Vector2(q.p)+Vector2(q.v)*d*0.68
		if not Rect2(Vector2(5,5),size-Vector2(10,10)).has_point(q.p):rounds.remove_at(i)
	queue_redraw()

func origin()->Vector2:
	return Vector2(size.x/2.0,41)

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),FRAME)
	for x in range(12,int(size.x),24):draw_line(Vector2(x,0),Vector2(x,size.y),GRID)
	for y in range(12,int(size.y),24):draw_line(Vector2(0,y),Vector2(size.x,y),GRID)
	for q in rounds:
		Glyph.draw_round(self,model,q.p,q.v)
	var warning:=1.0-clampf(next_salvo/0.55,0.0,1.0)
	Glyph.draw_unit(self,model,origin(),warning,false)
