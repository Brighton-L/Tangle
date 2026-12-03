extends Control
const FanVisual = preload("res://scripts/fan_visual.gd")
const ObjectStyle = preload("res://scripts/object_style.gd")
const LinkVisual = preload("res://scripts/link_visual.gd")
const RocketEngine = preload("res://scripts/rocket_engine.gd")
const RocketVisual = preload("res://scripts/rocket_visual.gd")
const MagnetVisual = preload("res://scripts/magnet_visual.gd")
var fan_visual_phases: Array[float] = []
var editor
var zoom := 1.0
var pan := Vector2.ZERO
var drag_start := Vector2.ZERO
var last_pos := Vector2.ZERO
var dragging := false
var moved := false
var resizing := false
var panning := false
var rectangle_tool := false
var ramp_tool := false
var ramp_endpoint := -1
var rocket_handle := -1
var preview_end := Vector2.ZERO
var first_body := -1
var pending_guide := -1
var pending_pivot: Array = []
var pending_trigger := {}

func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_STOP
 clip_contents=true
 focus_mode=Control.FOCUS_ALL

# Trigger-connected fans preview their default untriggered (off) state.
func fan_preview_enabled(index:int)->bool:
 for binding in editor.model.data.mechanisms.get("bindings",[]):
  if binding.get("kind","")=="fan" and int(binding.get("index",-1))==index:return false
 return true

func _process(delta:float)->void:
 if not is_visible_in_tree() or editor==null:return
 var fans:Array=editor.model.data.fans
 while fan_visual_phases.size()<fans.size():fan_visual_phases.append(0.0)
 while fan_visual_phases.size()>fans.size():fan_visual_phases.pop_back()
 var animated:=false
 for i in fans.size():
  var force:=point(fans[i].force)
  if fan_preview_enabled(i) and FanVisual.angular_speed(force)>0:
   fan_visual_phases[i]=FanVisual.advance_phase(fan_visual_phases[i],force,delta,true)
   animated=true
 if animated:queue_redraw()

func scale_factor() -> float:return minf(size.x/800.0,size.y/450.0)*zoom
func to_world(p: Vector2) -> Vector2:return (p-pan)/scale_factor()
func to_screen(p: Vector2) -> Vector2:return p*scale_factor()+pan
func point(v: Array) -> Vector2:return Vector2(v[0],v[1])
func snap(p:Vector2)->Vector2:
 return p.snapped(Vector2(20,20)) if editor.snap_enabled else p

func _draw() -> void:
 draw_rect(Rect2(Vector2.ZERO,size),Color("111a20"))
 var sc:=scale_factor()
 if sc<=0:return
 var data:Dictionary=editor.model.data
 var area:=Rect2(to_screen(Vector2.ZERO),Vector2(800,420)*sc)
 draw_rect(area,Color("1b2931"))
 if editor.grid_enabled:
  for x in range(0,801,20):draw_line(to_screen(Vector2(x,0)),to_screen(Vector2(x,420)),Color(0.6,0.8,0.8,0.08),1)
  for y in range(0,421,20):draw_line(to_screen(Vector2(0,y)),to_screen(Vector2(800,y)),Color(0.6,0.8,0.8,0.08),1)
 # Draw the actual default floor pieces so pit gaps are visible in edit mode.
 draw_line(to_screen(Vector2(0,0)),to_screen(Vector2(0,450)),Color("586c76"),1)
 draw_line(to_screen(Vector2(800,0)),to_screen(Vector2(800,450)),Color("586c76"),1)
 for wall in editor.model.Levels.base_walls(data.death_pits):
  if wall.position.y==420:draw_rect(Rect2(to_screen(wall.position),wall.size*sc),Color("35414d"))
 for ramp in data.ramps:
  var a:=point(ramp.a);var b:=point(ramp.b)
  var poly:PackedVector2Array=editor.model.Levels.WorldTerrain.ramp_polygon(a,b)
  var screen:=PackedVector2Array()
  for vertex in poly:screen.append(to_screen(vertex))
  draw_colored_polygon(screen,Color("35414d"));draw_polyline(PackedVector2Array([screen[0],screen[1],screen[2],screen[0]]),Color("8299a1"),1,true)
  var idx:int=data.ramps.find(ramp)
  if editor.is_selected("ramps",idx):
   draw_circle(to_screen(a),5,Color.WHITE);draw_circle(to_screen(b),5,Color.WHITE)
 for kind in ["death_pits","gravity_zones","fans","walls","adhesives","moving_walls","plates","switches","doors","gates"]:
  var items:Array=editor.items(kind)
  for i in items.size():
   var raw:Variant=items[i];var a:Array=raw if kind in ["walls","death_pits","adhesives"] else raw.rect
   var r:=Rect2(to_screen(Vector2(a[0],a[1])),Vector2(a[2],a[3])*sc)
   var color:=Color("536575")
   match kind:
    "death_pits":color=Color(0.8,0.2,0.25,0.35)
    "gravity_zones": color=Color(0.55,0.42,0.86,0.24)
    "fans": color=Color(0.2,0.75,0.85,0.25)
    "moving_walls":color=Color("927b65")
    "adhesives":color=Color("d288a6")
    "plates":color=Color("a98865")
    "switches":color=Color("e5a85e")
    "doors":color=Color("719ead")
    "gates":color=Color(0.5,0.8,0.9,0.5)
   if kind=="fans":
    var phase:float=fan_visual_phases[i] if i<fan_visual_phases.size() else 0.0
    FanVisual.draw(self,r,point(raw.force),phase,fan_preview_enabled(i))
   else:
    draw_rect(r,color);draw_rect(r,Color("a4bdc4"),false,1)
   if kind=="gravity_zones":
    var v:=point(raw.gravity).normalized()
    draw_line(r.get_center()-v*12,r.get_center()+v*12,Color.WHITE,2)
    draw_line(r.get_center()+v*12,r.get_center()+v*5+v.orthogonal()*5,Color.WHITE,2)
   if kind=="moving_walls" or kind=="doors":
    draw_line(r.get_center(),r.get_center()+point(raw.offset)*sc,Color("f1d280"),2)
   if editor.is_selected(kind,i):draw_rect(r.grow(3),Color.WHITE,false,2);draw_rect(Rect2(r.end-Vector2(7,7),Vector2(7,7)),Color.WHITE)
   draw_string(ThemeDB.fallback_font,r.position+Vector2(3,12),kind.trim_suffix("s"),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color.WHITE)
 for kind in ["ropes","links"]:
  for i in data[kind].size():
   var rope:Dictionary=data[kind][i]
   if int(rope.a)>=data.bodies.size() or int(rope.b)>=data.bodies.size():continue
   var a:=to_screen(point(data.bodies[int(rope.a)].p));var b:=to_screen(point(data.bodies[int(rope.b)].p))
   var color:=Color("bb9ee5") if kind=="links" or rope.get("type","")=="elastic" else Color("e99c6b") if rope.get("type","")=="breakable" else Color("71d9a0")
   if editor.is_selected(kind,i):draw_line(a,b,Color.WHITE,7,true)
   draw_line(a,b,color,3 if kind=="ropes" else 5,true)
   if kind=="links" and ("extendable" in rope.get("modifiers",[]) or rope.get("type","")=="actuator"):LinkVisual.draw_actuator(self,a,b)
   if kind=="links" and ("stationary" in rope.get("modifiers",[]) or rope.get("type","")=="stationary"):LinkVisual.draw_stationary(self,a,b)
   if kind=="links" and ("breakable" in rope.get("modifiers",[]) or rope.get("breakable",false)):LinkVisual.draw_markings(self,a,b)
   var link_label:="stationary" if kind=="links" and ("stationary" in rope.get("modifiers",[]) or rope.get("type","")=="stationary") else "actuator" if kind=="links" and ("extendable" in rope.get("modifiers",[]) or rope.get("type","")=="actuator") else "breakable link" if kind=="links" and ("breakable" in rope.get("modifiers",[]) or rope.get("breakable",false)) else "link" if kind=="links" else "rope"
   draw_string(ThemeDB.fallback_font,(a+b)*0.5+Vector2(4,-8),"%s %d" % [link_label,i+1],HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color.WHITE)
 for i in data.sliding_joints.size():
  var joint:Dictionary=data.sliding_joints[i]
  if int(joint.body)>=data.bodies.size() or int(joint.guide)>=data.links.size():continue
  var body:Dictionary=data.bodies[int(joint.body)]
  var marker:=to_screen(point(body.p))+Vector2(0,-float(body.get("r",8))*sc-10)
  draw_line(to_screen(point(body.p)),marker,Color("66e2e4"),1.5)
  draw_circle(marker,5,Color.WHITE if editor.is_selected("sliding_joints",i) else Color("66e2e4"))
 for i in data.pivots.size():
  var pivot:Dictionary=data.pivots[i]
  var center:=to_screen(point(data.bodies[int(pivot.p)].p))
  var a:=to_screen(point(data.bodies[int(pivot.a)].p))
  var b:=to_screen(point(data.bodies[int(pivot.b)].p))
  var color:=Color.WHITE if editor.is_selected("pivots",i) else Color("f37676") if editor.model.pivot_references_share_rigid_arm(pivot) else Color("7fe0d8") if pivot.get("automatic",false) else Color("faad73")
  draw_line(center,a,color,1.5,true);draw_line(center,b,color,1.5,true)
  if pivot.get("limits",false) and not pivot.get("automatic",false):
   var base:float=(a-center).angle()
   draw_arc(center,23,base+float(pivot.min),base+float(pivot.max),32,Color(0.98,0.67,0.45,0.55),2,true)
  var marker:=center+Vector2(0,-float(data.bodies[int(pivot.p)].get("r",8))*sc-20)
  draw_line(center,marker,color,1.5,true);draw_circle(marker,6,color)
  draw_string(ThemeDB.fallback_font,marker+Vector2(8,-4),"A%d" % (i+1) if pivot.get("automatic",false) else "P%d" % (i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,10,color)
 if data.goal.size()==3:
  var p:=to_screen(Vector2(data.goal[0],data.goal[1]));var radius:float=data.goal[2]*sc
  draw_circle(p,radius,Color(0.35,0.85,0.72,0.12));draw_arc(p,radius,0,TAU,40,Color("70dfbd"),2,true)
  if editor.is_selected("goal",0):draw_arc(p,radius+4,0,TAU,40,Color.WHITE,2,true)
 for i in data.bodies.size():
  var body:Dictionary=data.bodies[i];var p:=to_screen(point(body.p));var rad:float=body.get("r",8)*sc
  if body.has("rail"):
   draw_line(to_screen(point(body.rail[0])),to_screen(point(body.rail[1])),Color("a7a5ce"),3)
  if body.has("rotor"):
   draw_arc(to_screen(point(body.rotor.center)),float(body.rotor.radius)*sc,0,TAU,40,Color("756d94"),1)
  if editor.is_selected("bodies",i):draw_arc(p,rad+5,0,TAU,32,Color.WHITE,2,true)
  var color:=Color("d4c2fa") if body.get("cap",false) else ObjectStyle.definition_color(body)
  if body.get("target",false):draw_arc(p,rad+3,0,TAU,32,ObjectStyle.TARGET,1.5,true)
  draw_circle(p,maxf(3,rad),color)
  if body.get("rocket",false):
   var rocket_axis:Vector2=RocketEngine.definition_direction(data.bodies,i,data.links)
   RocketVisual.draw(self,p,rad,rocket_axis,float(body.get("throttle_start",0.0)),true)
   if editor.is_selected("bodies",i):draw_circle(p+rocket_axis*(rad+26.0/scale_factor()),5.0,Color("ffcc87"))
  if body.get("magnet",false):MagnetVisual.draw(self,p,rad,float(body.get("magnet_range",180))*sc,float(body.get("magnet_start",100)),bool(body.get("magnet_repulse",false)),editor.is_selected("bodies",i))
  elif body.get("magnetic",false):MagnetVisual.draw_magnetic_marker(self,p,rad)
  if body.get("adjustable_buoyancy",false):draw_circle(p+Vector2(rad*0.62,-rad*0.62),3.0,Color("d8f9f2"))
  draw_string(ThemeDB.fallback_font,p+Vector2(6,-6),"%s%d" % ["T" if body.get("target",false) else "A" if body.get("fixed",false) else "O",i+1],HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color.WHITE)
 for door in data.mechanisms.get("doors",[]):
  for kind in ["plates","switches"]:
   for trigger in data.mechanisms.get(kind,[]):
    if door.get("source","")==trigger.get("id",""):
     var a:Array=trigger.rect;var b:Array=door.rect
     draw_dashed_line(to_screen(Vector2(a[0]+a[2]/2,a[1]+a[3]/2)),to_screen(Vector2(b[0]+b[2]/2,b[1]+b[3]/2)),Color("f6c979"),1,4)
 for binding in data.mechanisms.get("bindings",[]):
  for kind in ["plates","switches"]:
   for trigger in data.mechanisms.get(kind,[]):
    if trigger.get("id","")!=binding.get("source",""):continue
    var a:Array=trigger.rect
    var endpoint:=Vector2.ZERO
    var index:int=int(binding.get("index",-1))
    if binding.get("kind","")=="fan" and index>=0 and index<data.fans.size():
     var r:Array=data.fans[index].rect;endpoint=Vector2(r[0]+r[2]/2,r[1]+r[3]/2)
    elif binding.get("kind","")=="rotor" and index>=0 and index<data.bodies.size():endpoint=point(data.bodies[index].p)
    else:continue
    draw_dashed_line(to_screen(Vector2(a[0]+a[2]/2,a[1]+a[3]/2)),to_screen(endpoint),Color("f6c979"),1,4)
 if first_body>=0 and first_body<data.bodies.size():draw_line(to_screen(point(data.bodies[first_body].p)),get_local_mouse_position(),Color.WHITE,2)
 if ramp_tool and dragging and absf(preview_end.x-drag_start.x)>=1 and absf(preview_end.y-drag_start.y)>=1:
  var poly:PackedVector2Array=editor.model.Levels.WorldTerrain.ramp_polygon(drag_start,preview_end)
  var screen:=PackedVector2Array()
  for vertex in poly:screen.append(to_screen(vertex))
  draw_colored_polygon(screen,Color(0.6,0.9,0.8,0.2));draw_line(screen[0],screen[1],Color.WHITE,2)
 if rectangle_tool and dragging:
  var rr:=Rect2(to_screen(drag_start),to_screen(preview_end)-to_screen(drag_start)).abs()
  draw_rect(rr,Color(0.6,0.9,0.8,0.2));draw_rect(rr,Color.WHITE,false,1)

func _gui_input(event:InputEvent)->void:
 if event is InputEventMouseButton:
  if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
   var before:=to_world(event.position)
   zoom=clampf(zoom*(1.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.1),0.5,3.0)
   pan=event.position-before*scale_factor();queue_redraw();accept_event();return
  if event.button_index==MOUSE_BUTTON_MIDDLE or (event.button_index==MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SPACE)):
   panning=event.pressed;last_pos=event.position;accept_event();return
  if event.button_index!=MOUSE_BUTTON_LEFT:return
  grab_focus()
  var world:=snap(to_world(event.position))
  if event.pressed:
   drag_start=world;preview_end=world;last_pos=world;dragging=true;moved=false;resizing=false;ramp_endpoint=-1;rocket_handle=-1
   if editor.tool=="Ramp":
    ramp_tool=true;accept_event();return
   if editor.tool in ["Wall","Death Pit","Adhesive","Moving wall","Fan","Gravity zone","Plate","Switch","Door","Gate"]:
    rectangle_tool=true;accept_event();return
   if editor.tool in ["Rope","Elastic","Breakable","Rigid link","Breakable Rigid Link","Extendable Rigid Link","Breakable Extendable Link","Stationary Rigid Link"]:
    var hit:=hit_body(to_world(event.position))
    if hit>=0:
     if first_body<0:first_body=hit;editor.status.text="Choose the second endpoint."
     elif hit!=first_body:editor.add_connection(first_body,hit);first_body=-1
     else:editor.status.text="Choose a different endpoint."
    dragging=false;queue_redraw();accept_event();return
   if editor.tool=="Sliding Joint":
    if pending_guide<0:
     var hit:=hit_item(to_world(event.position))
     if hit.get("kind","")=="links":pending_guide=hit.index;editor.status.text="Choose the sliding object."
     else:editor.status.text="Choose a rigid link as the guide."
    else:
     var body:=hit_body(to_world(event.position))
     if body>=0:editor.add_sliding_joint(pending_guide,body);pending_guide=-1
    dragging=false;queue_redraw();accept_event();return
   if editor.tool=="Motorized Pivot":
    var body:=hit_body(to_world(event.position))
    if body>=0:
     if pending_pivot.has(body):editor.status.text="Choose a different object."
     else:
      pending_pivot.append(body)
      if pending_pivot.size()==3:
       editor.add_pivot(pending_pivot[0],pending_pivot[1],pending_pivot[2]);pending_pivot.clear()
      else:editor.status.text="Choose %s arm object." % ("first" if pending_pivot.size()==1 else "second")
    dragging=false;queue_redraw();accept_event();return
   if editor.tool=="Connect":
    var hit:=hit_item(to_world(event.position))
    if pending_trigger.is_empty() and hit.get("kind","") in ["plates","switches"]:pending_trigger=hit;editor.status.text="Choose a door, fan or rotor."
    elif not pending_trigger.is_empty():editor.connect_signal(pending_trigger,hit);pending_trigger={}
    dragging=false;queue_redraw();accept_event();return
   if editor.tool!="Select":editor.place(editor.tool,world);dragging=false;accept_event();return
   var rawpos:=to_world(event.position)
   if editor.selection.size()==1:
    var sel:Dictionary=editor.selection[0]
    if sel.kind=="bodies" and editor.model.data.bodies[sel.index].get("rocket",false):
     var rocket:Dictionary=editor.model.data.bodies[sel.index]
     var axis:Vector2=RocketEngine.definition_direction(editor.model.data.bodies,sel.index,editor.model.data.links)
     var handle:Vector2=point(rocket.p)+axis*(float(rocket.get("r",16))+26.0/scale_factor())
     if rawpos.distance_to(handle)<12.0/scale_factor():rocket_handle=sel.index
    if sel.kind=="ramps":
     var ramp:Dictionary=editor.model.data.ramps[sel.index]
     if rawpos.distance_to(point(ramp.a))<12.0/scale_factor():resizing=true;ramp_endpoint=0
     elif rawpos.distance_to(point(ramp.b))<12.0/scale_factor():resizing=true;ramp_endpoint=1
    if editor.is_rect_kind(sel.kind):
     var rect:Rect2=editor.item_rect(sel.kind,sel.index)
     if rawpos.distance_to(rect.end)<12.0/scale_factor():resizing=true
   if not resizing:
    var hit:=hit_item(rawpos)
    editor.select_item(hit,event.shift_pressed)
   accept_event()
  else:
   if ramp_tool:editor.place_ramp(drag_start,world)
   if rectangle_tool:
    var rect:=Rect2(drag_start,world-drag_start).abs()
    if rect.size.x>=8 and rect.size.y>=8:editor.place_rect(editor.tool,rect)
    else:editor.status.text="Drag to draw a larger rectangle."
   if moved:editor.refresh_properties()
   dragging=false;rectangle_tool=false;ramp_tool=false;resizing=false;rocket_handle=-1;queue_redraw();accept_event()
 elif event is InputEventMouseMotion:
  if panning:pan+=event.position-last_pos;last_pos=event.position;queue_redraw();accept_event();return
  if dragging:
   var now:=snap(to_world(event.position));preview_end=now
   if not rectangle_tool and not ramp_tool and (now-last_pos).length_squared()>0:
    if not moved:editor.model.checkpoint();moved=true
    if rocket_handle>=0:
     var rocket:Dictionary=editor.model.data.bodies[rocket_handle]
     var center:Vector2=point(rocket.p)
     if now.distance_squared_to(center)>1.0:
      var desired:float=(now-center).angle()
      var mount:int=int(rocket.get("thrust_mount_link",-1))
      var base:float=RocketEngine.link_angle(editor.model.data.bodies,editor.model.data.links,mount,rocket_handle)
      if is_finite(base):rocket.thrust_angle_offset=desired-base;rocket.thrust_start_angle=desired
      else:
       var reference:int=int(rocket.get("thrust_reference",-1))
       if reference>=0 and reference<editor.model.data.bodies.size():
        var delta_ref:Vector2=center-point(editor.model.data.bodies[reference].p)
        if delta_ref.length_squared()>=0.000001:base=delta_ref.angle()
       if is_finite(base):rocket.thrust_angle_offset=desired-base
       rocket.thrust_start_angle=desired
    elif resizing and ramp_endpoint>=0:editor.resize_ramp(ramp_endpoint,now)
    elif resizing:editor.resize_selected(now)
    else:editor.move_selected(now-last_pos)
    last_pos=now
   queue_redraw();accept_event()
 elif event is InputEventMagnifyGesture:
  zoom=clampf(zoom*event.factor,0.5,3.0);queue_redraw();accept_event()

func hit_body(p:Vector2)->int:
 var bodies:Array=editor.model.data.bodies
 for i in range(bodies.size()-1,-1,-1):
  if p.distance_to(point(bodies[i].p))<=float(bodies[i].get("r",8))+8:return i
 return -1
func hit_item(p:Vector2)->Dictionary:
 var data:Dictionary=editor.model.data
 for i in range(data.pivots.size()-1,-1,-1):
  var pivot:Dictionary=data.pivots[i]
  var center:=point(data.bodies[int(pivot.p)].p)
  var marker:=center+Vector2(0,-float(data.bodies[int(pivot.p)].get("r",8))-20.0/scale_factor())
  if p.distance_to(marker)<8.0/scale_factor():return {"kind":"pivots","index":i}
 for i in range(data.sliding_joints.size()-1,-1,-1):
  var joint:Dictionary=data.sliding_joints[i]
  if int(joint.body)>=data.bodies.size():continue
  var body:Dictionary=data.bodies[int(joint.body)]
  var marker:=point(body.p)+Vector2(0,-float(body.get("r",8))-10.0/scale_factor())
  if p.distance_to(marker)<8.0/scale_factor():return {"kind":"sliding_joints","index":i}
 var index:=hit_body(p)
 if index>=0:return {"kind":"bodies","index":index}
 if data.goal.size()==3 and p.distance_to(Vector2(data.goal[0],data.goal[1]))<=float(data.goal[2])+5:return {"kind":"goal","index":0}
 for kind in ["ropes","links"]:
  for i in range(data[kind].size()-1,-1,-1):
   var rope:Dictionary=data[kind][i];var a:=point(data.bodies[int(rope.a)].p);var b:=point(data.bodies[int(rope.b)].p)
   if Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)<7.0/scale_factor():return {"kind":kind,"index":i}
 for i in range(data.ramps.size()-1,-1,-1):
  var ramp:Dictionary=data.ramps[i]
  if Geometry2D.is_point_in_polygon(p,editor.model.Levels.WorldTerrain.ramp_polygon(point(ramp.a),point(ramp.b))):return {"kind":"ramps","index":i}
 for kind in ["switches","plates","doors","gates","death_pits","fans","gravity_zones","moving_walls","adhesives","walls"]:
  var arr:Array=editor.items(kind)
  for i in range(arr.size()-1,-1,-1):
   if editor.item_rect(kind,i).has_point(p):return {"kind":kind,"index":i}
 return {}
