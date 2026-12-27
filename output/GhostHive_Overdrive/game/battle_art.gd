extends Control

# The combat layer is authoritative; this layer never moves a hit box or changes a score.
const TERRAIN = {
	"M01":preload("res://art/M01_terrain.png"),"M02":preload("res://art/M02_terrain.png"),
	"M03":preload("res://art/M03_terrain.png"),"M04":preload("res://art/M04_terrain.png"),
	"M05":preload("res://art/M05_terrain.png"),
	"M06":preload("res://art/M06_terrain.png"),"M07":preload("res://art/M07_terrain.png"),
	"M08":preload("res://art/M08_terrain.png"),"M09":preload("res://art/M09_terrain.png"),
	"M10":preload("res://art/M10_terrain.png"),"M11":preload("res://art/M11_terrain.png"),
	"M12":preload("res://art/M12_terrain.png"),"M13":preload("res://art/M13_terrain.png"),
	"M14":preload("res://art/M14_terrain.png"),"M15":preload("res://art/M15_terrain.png"),
	"M16":preload("res://art/M16_terrain.png"),"M17":preload("res://art/M17_terrain.png"),
	"M18":preload("res://art/M18_terrain.png"),"M19":preload("res://art/M19_terrain.png"),
	"M20":preload("res://art/M20_terrain.png")
}
const LANDMARKS={
	"M01":preload("res://art/route_margin_1.svg"),"M02":preload("res://art/route_margin_2.svg"),
	"M03":preload("res://art/route_margin_3.svg"),"M04":preload("res://art/route_margin_4.svg"),
	"M05":preload("res://art/route_margin_5.svg")
}
const GLB = {
	"FW-04":preload("res://art/FW-04.glb"),"FW-02":preload("res://art/FW-02.glb"),
	"MR-01":preload("res://art/MR-01.glb"),"USV-01":preload("res://art/USV-01.glb"),
	"USV-02":preload("res://art/USV-02.glb"),"EXP-04":preload("res://art/EXP-04.glb"),
	"EN-02":preload("res://art/EN-02.glb"),
	"BOSS-01":preload("res://art/BOSS-01.glb"),"BOSS-02":preload("res://art/BOSS-02.glb"),"ES-01":preload("res://art/ES-01.glb"),
	"ES-02":preload("res://art/ES-02.glb"),"EXP-01":preload("res://art/EXP-01.glb"),"EXP-02":preload("res://art/EXP-02.glb"),
	"EXP-03":preload("res://art/EXP-03.glb"),"FW-01":preload("res://art/FW-01.glb"),"FW-03":preload("res://art/FW-03.glb"),
	"FW-05":preload("res://art/FW-05.glb"),"MR-02":preload("res://art/MR-02.glb"),"MR-03":preload("res://art/MR-03.glb"),
	"MR-04":preload("res://art/MR-04.glb"),"MR-05":preload("res://art/MR-05.glb"),"USV-03":preload("res://art/USV-03.glb"),
	"USV-04":preload("res://art/USV-04.glb")
}
const BOSS_ART:={"M05":"EN-02","M10":"BOSS-01","M15":"BOSS-02","M20":"assembled_citadel"}
const IVORY=Color("#f6ead0")
const CYAN=Color("#8af3da")
var mission_id: String=""
var lead_id: String=""
var jet_port: SubViewport
var boat_port: SubViewport
var boss_port: SubViewport
var pilot=Vector2(180,440)
var escort=Vector2(-999,-999)
var boss=Vector2(-999,-999)
var clock_t: float=0.0
var lean: float=0.0
var show_jet:=true
var livery_gold:=false
var headless:=false
var reduced_atmosphere:=false

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	headless=DisplayServer.get_name()=="headless"

func configure(id:String,squad:Array)->void:
	if id!=mission_id and is_instance_valid(boss_port):
		boss_port.queue_free()
		boss_port=null
	mission_id=id if TERRAIN.has(id) else "M01"
	var tag: String=str(squad[0]) if not squad.is_empty() else "FW-04"
	if not GLB.has(tag):tag="FW-04"
	if tag!=lead_id or not is_instance_valid(jet_port):
		if is_instance_valid(jet_port):jet_port.queue_free()
		lead_id=tag
		jet_port=_model_view(tag,76,0)
	queue_redraw()

func present(s:Dictionary)->void:
	var plan:Array=s.get("squad",[])
	var id:String=str(s.get("id","M01"))
	var lid:String=str(plan[0]) if not plan.is_empty() else "FW-04"
	if mission_id!=id or lead_id!=lid:configure(id,plan)
	livery_gold=bool(s.get("paint",false))
	reduced_atmosphere=bool(s.get("fx_low",false))
	var iv:float=float(s.get("invuln",0))
	set_frame(float(s.get("t",0)),s.get("player",pilot),s.get("boat",Vector2(-999,-999)),s.get("boss",Vector2(-999,-999)),float(s.get("tilt",0)),iv<=0 or int(iv*10)%2==0)

func set_frame(t:float,p:Vector2,b:Vector2,flagship:Vector2,bank:float,visible_player:bool)->void:
	clock_t=t;pilot=p;escort=b;boss=flagship;lean=clampf(bank,-1,1);show_jet=visible_player
	if escort.x>0 and mission_id!="M06" and not is_instance_valid(boat_port):boat_port=_model_view("USV-01",64,0)
	if boss.x>0 and not is_instance_valid(boss_port):
		var model_id:String=BOSS_ART.get(mission_id,"EN-02")
		boss_port=_model_view(model_id,156 if mission_id!="M05" else 134,68.0 if model_id=="EN-02" else (-18.0 if model_id=="BOSS-02" else 0.0))
	queue_redraw()

func _model_view(id:String,resolution:int,yaw:float)->SubViewport:
	var vp:=SubViewport.new()
	vp.name="Model_"+id
	vp.size=Vector2i(resolution,resolution)
	vp.transparent_bg=true
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	vp.msaa_3d=Viewport.MSAA_DISABLED
	add_child(vp)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR;env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#c5d7dc");env.ambient_light_energy=0.78
	world.environment=env;vp.add_child(world)
	var pivot:=Node3D.new();vp.add_child(pivot)
	var model:Node3D=_citadel() if id=="assembled_citadel" else GLB[id].instantiate() as Node3D
	pivot.add_child(model)
	var bound:=AABB();var bound_ok:=false
	# The static portrait is one indexed, vertex-painted surface. Keep its
	# imported material shared, including when USV-01 appears in two viewports.
	for child in model.find_children("*","MeshInstance3D",true,false):
		var mi:=child as MeshInstance3D
		if mi.mesh==null:continue
		# glTF imports the COLOR_0 array but leaves this flag off on the
		# material. Enable the shared resource; no per-instance override.
		var paint:=mi.mesh.surface_get_material(0) as BaseMaterial3D
		if paint!=null and mi.mesh.surface_get_format(0)&Mesh.ARRAY_FORMAT_COLOR and not paint.vertex_color_use_as_albedo:
			paint.vertex_color_use_as_albedo=true
		var bb:AABB=mi.global_transform*mi.get_aabb()
		if not bound_ok:bound=bb;bound_ok=true
		else:bound=bound.merge(bb)
	if bound_ok:
		var extent:float=maxf(bound.size.x,maxf(bound.size.y,bound.size.z))
		var k:float=1.84/maxf(0.001,extent)
		model.scale*=k;model.position-=bound.get_center()*k
	pivot.rotation_degrees.y=yaw
	var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-54,-29,-8);key.light_color=Color("#fff1cf");key.light_energy=1.46;vp.add_child(key)
	var rim:=DirectionalLight3D.new();rim.rotation_degrees=Vector3(-22,151,10);rim.light_color=Color("#8cb7db");rim.light_energy=0.37;vp.add_child(rim)
	var cam:=Camera3D.new();vp.add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.12;cam.position=Vector3(0,5,7) if id=="assembled_citadel" else Vector3(0,9,4.0);cam.look_at(Vector3.ZERO,Vector3.UP);cam.current=true
	return vp

# The fourth chapter culminates in a fixed clock tower built out of the same
# radar and bunker pieces visible along the campaign; this is not another hull.
func _citadel()->Node3D:
	var tower:=Node3D.new();tower.name="ClockCourt"
	for side in [-1,1]:
		_citadel_module(tower,"ES-02",Vector3(side*.61,.03,.13),.61)
		_citadel_module(tower,"ES-01",Vector3(side*.54,.24,-.19),.39)
	_citadel_box(tower,Vector3(0,0,0),Vector3(1.7,.15,.66),Color("#504a5d"))
	_citadel_box(tower,Vector3(0,.27,0),Vector3(.51,.57,.53),Color("#9a7779"))
	_citadel_box(tower,Vector3(0,.62,0),Vector3(.45,.25,.49),Color("#514653"))
	_citadel_box(tower,Vector3(0,.49,.005),Vector3(.55,.055,.56),Color("#cead88"))
	_citadel_box(tower,Vector3(0,.78,0),Vector3(.56,.07,.61),Color("#bc7969"))
	for i in 4:
		_citadel_box(tower,Vector3(0,.84+.065*i,0),Vector3(.45-.1*i,.085,.45-.1*i),Color("#86545d"))
	var dial:=MeshInstance3D.new();var drum:=CylinderMesh.new()
	drum.radial_segments=12;drum.top_radius=.166;drum.bottom_radius=.166;drum.height=.035;dial.mesh=drum
	var brass:=StandardMaterial3D.new();brass.albedo_color=Color("#e2ba86");dial.material_override=brass
	dial.rotation.x=PI/2;dial.position=Vector3(0,.62,.27);tower.add_child(dial)
	_citadel_box(tower,Vector3(.037,.651,.296),Vector3(.021,.116,.018),Color("#4e3e49")).rotation.z=-.66
	_citadel_box(tower,Vector3(-.052,.634,.296),Vector3(.113,.023,.018),Color("#4e3e49")).rotation.z=-.18
	return tower

func _citadel_box(parent:Node3D,at:Vector3,extent:Vector3,tint:Color)->MeshInstance3D:
	var part:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=extent;part.mesh=box
	var mat:=StandardMaterial3D.new();mat.albedo_color=tint;part.material_override=mat
	parent.add_child(part);part.position=at;return part

func _citadel_module(parent:Node3D,id:String,at:Vector3,span:float)->void:
	var module:Node3D=GLB[id].instantiate()
	var bound:=AABB();var found:=false
	for child in module.find_children("*","MeshInstance3D",true,false):
		var mesh:=child as MeshInstance3D
		if not mesh.mesh:continue
		var transform_to_module:=mesh.transform
		var node:Node=mesh.get_parent()
		while node is Node3D and node!=module:
			transform_to_module=(node as Node3D).transform*transform_to_module;node=node.get_parent()
		var part:AABB=transform_to_module*mesh.get_aabb()
		bound=bound.merge(part) if found else part;found=true
	parent.add_child(module)
	var k:=span/maxf(.001,bound.get_longest_axis_size());module.scale=Vector3.ONE*k
	module.position=at-k*Vector3(bound.get_center().x,bound.position.y,bound.get_center().z)

func _map_pass()->void:
	var terrain:Texture2D=TERRAIN.get(mission_id,TERRAIN["M01"])
	var speed:float=50.0 if mission_id in ["M01","M02"] else 37.0
	var scroll:float=2.0*roundf(fposmod(clock_t*speed,768.0)/2.0)
	draw_texture_rect(terrain,Rect2(0,scroll-768,360,768),false)
	draw_texture_rect(terrain,Rect2(0,scroll,360,768),false)
	var marks:Texture2D=LANDMARKS.get(mission_id)
	if marks!=null:
		draw_texture_rect(marks,Rect2(0,scroll-768,360,768),false)
		draw_texture_rect(marks,Rect2(0,scroll,360,768),false)
		if not reduced_atmosphere:_weather_at_landmarks(scroll)
	if mission_id=="M04":
		for i in 3:
			var v:=Vector2(8.0 if i%2==0 else 352.0, fposmod(74.0+i*254.0+clock_t*speed,768.0)-38)
			var axis:=Vector2(1.0 if i%2==0 else -1.0,0).rotated(0.32*sin(clock_t*.8+i))
			var side:=axis.orthogonal()
			draw_colored_polygon(PackedVector2Array([v,v+axis*95+side*13,v+axis*95-side*13]),Color(.72,.82,.74,.095))
	elif mission_id=="M01":
		for i in 12:
			var x:float=fposmod(19.0+i*63.0-clock_t*20,381.0)-9.0
			var y:float=fposmod(33.0+i*97.0+clock_t*98,679.0)-16.0
			draw_line(Vector2(x,y),Vector2(x-2,y+7),Color(.85,.89,.80,.24),1)
	elif mission_id=="M05":
		for i in 28:
			var x:float=fposmod(i*47.0-clock_t*16,398.0)-20.0
			var y:float=fposmod(i*123.0+clock_t*96,727.0)-40.0
			draw_line(Vector2(x,y),Vector2(x-2,y+5),Color(.77,.85,.91,.19),1)
	if mission_id in ["M02","M03","M05"]:
		for i in 3:
			var x:float=fposmod(16.0+i*166+clock_t*3.0,430.0)-50
			var y:float=fposmod(78.0+i*241+clock_t*14.0,740.0)-40
			var pp:=PackedVector2Array([Vector2(x-17,y),Vector2(x-5,y-4),Vector2(x+26,y-3),Vector2(x+32,y+1),Vector2(x+14,y+6),Vector2(x-18,y+5)])
			draw_colored_polygon(pp,Color(.63,.74,.75,.075))

# Decorative motion is bound to the exact same ground coordinates as the
# painted tile. No enemies, physics, timers, or random streams in this layer.
func _weather_at_landmarks(scroll:float)->void:
	for side in 2:
		var anchor:=Vector2.ZERO
		match mission_id:
			"M01":anchor=Vector2(31,111) if side==0 else Vector2(149,319)
			"M02":anchor=Vector2(7,282) if side==0 else Vector2(175,102)
			"M03":anchor=Vector2(24,56) if side==0 else Vector2(154,155)
			"M04":anchor=Vector2(31,15) if side==0 else Vector2(149,113)
			"M05":anchor=Vector2(23,105) if side==0 else Vector2(158,300)
			_:return
		var p:=Vector2(anchor.x*2,fposmod(anchor.y*2+scroll+48,768)-48).round()
		if p.y<80 or p.y>570:continue
		var flip:=1 if side==0 else -1
		var w:=sin(clock_t*1.35+side*2.7)
		draw_set_transform(p,0,Vector2(flip,1))
		match mission_id:
			"M01": # Loose strip at the very end of a ground-mounted windsock.
				var tip:=Vector2(13,roundf(3*w))
				draw_line(Vector2.ZERO,Vector2(6,2),Color("#b19876"),2)
				draw_line(Vector2(6,2),tip,Color("#c5ae8a"),1)
			"M02": # Dust caught on the leeward side of the farm crossing.
				var x:=roundf(5*w)
				draw_colored_polygon(PackedVector2Array([Vector2(x-8,0),Vector2(x+9,-3),Vector2(x+29,-1),Vector2(x+34,1),Vector2(x+4,3)]),Color(.70,.64,.48,.28))
			"M03","M05": # Thin scalloped foam against timber or wreckage.
				var z:=roundf(2*w)
				var foam:=Color(.67,.80,.80,.44) if mission_id=="M03" else Color(.60,.66,.72,.48)
				draw_polyline(PackedVector2Array([Vector2(-13,z),Vector2(-6,z+3),Vector2(8,z+4),Vector2(16,z+1)]),foam,2)
			"M04": # Low, short beam from the harbour crane; never crosses the lane.
				var y:=roundf(9*w)
				draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(22,9+y),Vector2(17,21+y)]),Color(.73,.65,.43,.13))
		draw_set_transform(Vector2.ZERO,0)

func _wake(p:Vector2,k:float)->void:
	for n in 6:
		var phase:float=fposmod(clock_t*14+n*5,32)
		var dx:float=(3+phase*.39)*k
		var y:float=p.y+(17+phase)*k
		var color:=Color(.65,.87,.86,.55*(1-phase/38.0))
		draw_line(Vector2(p.x-dx,y),Vector2(p.x-dx-3*k,y+3*k),color,2)
		draw_line(Vector2(p.x+dx,y),Vector2(p.x+dx+3*k,y+3*k),color,2)

func _craft(vp:SubViewport,p:Vector2,side:float,bank:float=0,modulation:Color=Color.WHITE,shadow:Vector2=Vector2(5,7))->void:
	if not is_instance_valid(vp) or headless:return
	var tex:=vp.get_texture()
	if tex==null:return
	var rect:=Rect2(Vector2(-side/2,-side/2),Vector2(side,side))
	draw_set_transform((p+shadow).round(),bank)
	draw_texture_rect(tex,rect,false,Color(.07,.14,.18,.36))
	draw_set_transform(p.round(),bank)
	draw_texture_rect(tex,rect,false,modulation)
	draw_set_transform(Vector2.ZERO,0)

func _switch_track(y:float)->float:
	return 96.0+22.0*sin((clock_t-(y-358.0)/37.0)*.35)

func _rail_escort()->void:
	# A switching siding scrolls at the terrain speed. Its tangent and couplers
	# put both carriages on the same line as the authoritative escort position.
	var tie_offset:=fposmod(clock_t*37.0,8.0)
	for k in range(82):
		var y:=tie_offset+k*8.0;var x:=roundf(_switch_track(y))
		draw_rect(Rect2(x-8,roundf(y),16,2),Color("#675e50"))
	for side in [-5.0,5.0]:
		var rail:=PackedVector2Array()
		for k in 42:
			var y:=k*16.0
			rail.append(Vector2(roundf(_switch_track(y)+side),y))
		draw_polyline(rail,Color("#92866d"),1.5)
	for idx in 2:
		var y:float=escort.y+idx*24.0
		var x:float=_switch_track(y)+escort.x-_switch_track(escort.y)
		var yaw:=-atan((_switch_track(y+1)-_switch_track(y-1))*.5)
		draw_set_transform(Vector2(x,y).round(),yaw)
		draw_rect(Rect2(-8,-9,17,22),Color("#453f3a"))
		draw_rect(Rect2(-7,-10,14,21),Color("#414d4c"))
		draw_rect(Rect2(-4,10,8,4),Color("#48474a"))
		if idx==0:
			draw_colored_polygon(PackedVector2Array([Vector2(-7,9),Vector2(-7,-8),Vector2(-4,-13),Vector2(4,-13),Vector2(7,-8),Vector2(7,9)]),Color("#d4bb8e"))
			draw_rect(Rect2(-5,-8,10,4),Color("#4f6966"))
			draw_rect(Rect2(-5,-3,10,9),Color("#718e87"))
			draw_rect(Rect2(-3,0,6,2),Color("#adbb9a"))
			draw_rect(Rect2(-6,7,12,2),Color("#a78356"))
		else:
			draw_rect(Rect2(-6,-9,12,19),Color("#a98f6c"))
			for j in 3:
				draw_rect(Rect2(-5,-7+j*6,10,4),Color("#d0b58a"))
				draw_rect(Rect2(-3,-7+j*6,2,4),Color("#746d58"))
	draw_set_transform(Vector2.ZERO,0)

func _draw()->void:
	_map_pass()
	if boss.x>0:
		_craft(boss_port,boss,139 if mission_id=="M05" else 160,0,Color.WHITE,Vector2(3,5))
	if escort.x>0:
		if mission_id=="M06":_rail_escort()
		else:
			_wake(escort,.85);_craft(boat_port,escort,52,0,Color.WHITE,Vector2(2,2))
	if show_jet and mission_id!="":
		if lead_id.begins_with("USV"):_wake(pilot,.8)
		else:
			for i in 4:
				var offset:=int(fposmod(clock_t*30+i*5,20))
				var tone:=Color(.80,.91,.83,.63-float(offset)*.025)
				draw_rect(Rect2(roundf(pilot.x-2.0+lean*offset*.22),roundf(pilot.y+15+offset),3,3),tone)
		var gold:=Color(1,.87,.62) if livery_gold else Color.WHITE
		_craft(jet_port,pilot,60,lean*.105,gold)
		# Only this 5 px cross/diamond is the player collision center.
		draw_circle(pilot,3.5,Color("#152d34"));draw_circle(pilot,2,CYAN)

