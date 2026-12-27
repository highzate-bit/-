extends Control
## A silent spectator of the real battle object. The plot changes scale, not
## projectile velocities, emission timings or intersections.
const Battle=preload("res://battle.gd")
var sim
var spec:Dictionary
var section:int
var form:int
var clock:=0.0
var accumulator:=0.0
var period:=8.0
var frozen:=false
var last_emitted:Dictionary={}
const MINT:=Color("#8df2cd")
const GOLD:=Color("#ffca82")
const OLD:=Color("#cfabe9")
const GRID:=Color("#294650")
const ORIGIN:=Vector2(10,-40)
const SCALE:=0.46

func setup(m:Dictionary,p:int,f:int)->void:
	spec=m;section=p;form=f
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	sim=Battle.new();add_child(sim);sim.visible=false
	sim.set_process(false);sim.set_process_input(false)
	restart()

func restart()->void:
	clock=0.0;accumulator=0.0
	last_emitted.clear()
	sim.configure_drill(spec,["FW-04","MR-01"],section,form)
	period=sim.form_span() if form>=0 else 9.0
	# Spectator collision immunity is local to this private, non-interactive view.
	sim.invuln=99
	queue_redraw()

func _process(delta:float)->void:
	if frozen or sim==null:return
	accumulator+=minf(delta,0.08)
	while accumulator>=1.0/60.0:
		accumulator-=1.0/60.0;clock+=1.0/60.0
		if clock>period+0.55:restart();break
		if clock<=period:sim.advance(1.0/60.0)
	queue_redraw()

func point(p:Vector2)->Vector2:return ORIGIN+p*SCALE

func _draw()->void:
	if sim==null:return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#112b35"))
	for i in 7:draw_line(Vector2(10+i*27,9),Vector2(10+i*27,size.y-8),GRID,1)
	for i in 8:draw_line(Vector2(10,9+i*24),Vector2(176,9+i*24),GRID,1)
	var row:=point(Vector2(0,395)).y
	draw_dashed_line(Vector2(10,row),Vector2(176,row),GRID,1,4)
	if sim.boss_spell>=0:
		for p:Vector2 in sim.curtain_origins():draw_circle(point(p),3.0,GOLD)
	else:
		for o in sim.objects:
			if o.has("actor_id"):draw_circle(point(o.pos),2.8,GOLD)
	for o in sim.objects:
		if o.has("actor_id"):last_emitted[int(o.actor_id)]=int(o.salvo)-1
	if sim.boss_spell>=0:last_emitted[-1]=sim.boss_volley-1
	for b in sim.enemy_bullets:
		var key:int=int(b.get("source_actor",-1))
		last_emitted[key]=maxi(int(last_emitted.get(key,-1)),int(b.get("volley",0)))
	for b in sim.enemy_bullets:
		var pos:=point(Vector2(b.pos))
		if pos.y<5 or pos.y>size.y-4:continue
		if int(b.get("volley",0))==last_emitted[int(b.get("source_actor",-1))]:draw_circle(pos,2.1,MINT)
		else:draw_arc(pos,2.3,0,TAU,10,OLD,1.1,true)
	if spec.id=="M20" and sim.boss_spell>=0:
		var x:=Battle.BossScore.gap_x("M20",sim.boss_spell,sim.boss_volley)
		var direction:=signf(Battle.BossScore.gap_x("M20",sim.boss_spell,sim.boss_volley+1)-x)
		var p:=point(Vector2(x,139))
		draw_line(p,p+Vector2(direction*10,0),GOLD,1.8)
		draw_line(p+Vector2(direction*10,0),p+Vector2(direction*6,-3),GOLD,1.8)
		if sim.turn_flash>0:draw_arc(p,7,0,TAU,16,GOLD,1.8,true)
	draw_rect(Rect2(10,size.y-4,166*minf(1,clock/period),2),MINT)
