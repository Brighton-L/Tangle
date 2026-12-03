extends Control
const Model=preload("res://scripts/editor_model.gd")
const Canvas=preload("res://scripts/editor_canvas.gd")
const Playtest=preload("res://scripts/editor_playtest.gd")
const RocketEngine=preload("res://scripts/rocket_engine.gd")
var model=Model.new()
var canvas
var status:Label
var properties:VBoxContainer
var tool:="Select"
var selection:Array=[]
var grid_enabled:=true
var snap_enabled:=true
var name_edit:LineEdit
var picker:OptionButton
var tool_picker:OptionButton
var window:ConfirmationDialog
var file_list:ItemList
var file_action:=""
var playtest
var tools:=["Select","Object","Connection Cap","Light","Heavy","Buoyant","Adjustable Buoyancy","Rocket Engine","Magnet","Sticky","Anchor","Target","Goal","Rope","Elastic","Breakable","Rigid link","Breakable Rigid Link","Extendable Rigid Link","Breakable Extendable Link","Stationary Rigid Link","Sliding Joint","Motorized Pivot","Wall","Ramp","Death Pit","Moving wall","Fan","Gravity zone","Adhesive","Slider","Rotor","Plate","Switch","Door","Gate","Connect"]

func _ready()->void:
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var outer:=VBoxContainer.new();outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);outer.add_theme_constant_override("separation",2);add_child(outer)
 var top:=HBoxContainer.new();outer.add_child(top)
 add_button(top,"Menu",func():get_tree().change_scene_to_file("res://scenes/menu.tscn"),"Return to main menu")
 add_button(top,"New",confirm_new,"Clear the current design")
 add_button(top,"Save",save_level,"Save current level")
 add_button(top,"Save As",save_as_dialog,"Save a separate copy")
 add_button(top,"Load",func():open_files("load"),"Load a custom level")
 add_button(top,"Files",func():open_files("manage"),"Duplicate, rename or delete a custom level")
 add_button(top,"Campaign copy",campaign_picker,"Import a campaign level as a separate copy")
 add_button(top,"Playtest",start_playtest,"Run the actual Tangle simulation")
 name_edit=LineEdit.new();name_edit.placeholder_text="Level name";name_edit.text="Untitled";name_edit.custom_minimum_size.x=95;name_edit.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(name_edit)
 var row:=HBoxContainer.new();outer.add_child(row)
 var label:=Label.new();label.text="Tool:";row.add_child(label)
 tool_picker=OptionButton.new();tool_picker.custom_minimum_size.x=128
 for t in tools:tool_picker.add_item(t)
 tool_picker.item_selected.connect(func(i):tool=tools[i];canvas.first_body=-1;canvas.pending_guide=-1;canvas.pending_pivot.clear();canvas.pending_trigger={};status.text="Tool: "+tool;canvas.queue_redraw())
 row.add_child(tool_picker)
 add_button(row,"Undo",func():model.undo();selection.clear();refresh(),"Cmd/Ctrl+Z")
 add_button(row,"Redo",func():model.redo();selection.clear();refresh(),"Cmd/Ctrl+Shift+Z")
 add_button(row,"Duplicate",duplicate_selection,"Cmd/Ctrl+D")
 add_button(row,"Delete",delete_selection,"Delete selection")
 var grid:=CheckBox.new();grid.text="Grid";grid.button_pressed=true;grid.toggled.connect(func(v):grid_enabled=v;canvas.queue_redraw());row.add_child(grid)
 var snapping:=CheckBox.new();snapping.text="Snap";snapping.button_pressed=true;snapping.toggled.connect(func(v):snap_enabled=v);row.add_child(snapping)
 add_button(row,"?",show_help,"Editor controls")
 var length_row:=HBoxContainer.new();outer.add_child(length_row)
 add_button(length_row,"refresh current selected and connected link and rope lengths",refresh_selected_connection_lengths,"Set selected connections and connections attached to selected objects to their current endpoint distance")
 var body:=HBoxContainer.new();body.size_flags_vertical=Control.SIZE_EXPAND_FILL;outer.add_child(body)
 canvas=Canvas.new();canvas.editor=self;canvas.size_flags_horizontal=Control.SIZE_EXPAND_FILL;canvas.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(canvas)
 var scroll:=ScrollContainer.new();scroll.custom_minimum_size.x=194;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;body.add_child(scroll)
 properties=VBoxContainer.new();properties.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(properties)
 status=Label.new();status.text="Place a target and goal. Press ? for controls.";status.clip_text=true;outer.add_child(status)
 refresh_properties()

func add_button(parent:Node,text:String,action:Callable,tip:String="")->Button:
 var b:=Button.new();b.text=text;b.tooltip_text=tip;b.pressed.connect(action);parent.add_child(b);return b
func refresh()->void:
 if canvas:canvas.queue_redraw()
 refresh_properties()
func items(kind:String)->Array:
 if kind in ["plates","switches","doors","gates"]:return model.data.mechanisms[kind]
 return model.data.get(kind,[])
func is_rect_kind(kind:String)->bool:return kind in ["walls","death_pits","adhesives","moving_walls","fans","gravity_zones","plates","switches","doors","gates"]
func item_rect(kind:String,index:int)->Rect2:
 var item:Variant=items(kind)[index];var a:Array=item if kind in ["walls","death_pits","adhesives"] else item.rect
 return Rect2(a[0],a[1],a[2],a[3])
func is_selected(kind:String,index:int)->bool:
 for s in selection:
  if s.kind==kind and s.index==index:return true
 return false
func select_item(hit:Dictionary,additive:bool)->void:
 if not additive and (hit.is_empty() or not is_selected(hit.kind,hit.index)):selection.clear()
 if not hit.is_empty():
  if is_selected(hit.kind,hit.index):
   if additive:
    for i in range(selection.size()-1,-1,-1):
     if selection[i]==hit:selection.remove_at(i)
  else:selection.append(hit)
 refresh()
func place(which:String,p:Vector2)->void:
 model.checkpoint()
 if which=="Goal":model.data.goal=[p.x,p.y,30];selection=[{"kind":"goal","index":0}]
 else:
  var b:Dictionary={"p":[p.x,p.y],"r":16,"mass":1.0}
  match which:
   "Connection Cap":b.cap=true;b.r=3;b.mass=1.0
   "Light":b.mass=0.5;b.r=12;b.light=true
   "Heavy":b.mass=5.0;b.r=20
   "Buoyant":b.buoyancy=1000.0
   "Adjustable Buoyancy":b.buoyancy=1000.0;b.adjustable_buoyancy=true;b.buoyancy_start=100.0;b.buoyancy_min=0.0;b.buoyancy_max=500.0;b.buoyancy_speed=100.0
   "Rocket Engine":b.rocket=true;b.thrust_max=3000.0;b.throttle_start=0.0;b.throttle_min=0.0;b.throttle_max=100.0;b.throttle_speed=100.0;b.thrust_reference=-1;b.thrust_mount_link=-1;b.thrust_start_angle=-PI/2.0;b.thrust_angle_offset=0.0;b.thrust_rotation_speed=PI/2.0
   "Magnet":b.magnet=true;b.magnetic=true;b.magnet_force=2500.0;b.magnet_range=180.0;b.magnet_start=100.0;b.magnet_min=0.0;b.magnet_max=100.0;b.magnet_speed=100.0;b.magnet_repulse=false
   "Sticky":b.sticky=true;b.sticky_strength=50000.0;b.sticky_strength_version=2
   "Anchor":b.fixed=true;b.r=8
   "Target":
    for obj in model.data.bodies:obj.erase("target")
    b.target=true
   "Slider":b.rail=[[p.x-100,p.y],[p.x+100,p.y]]
   "Rotor":b.rotor={"center":[p.x-40,p.y],"radius":40.0,"phase":0.0,"speed":1.0};b.fixed=true
  model.data.bodies.append(b);selection=[{"kind":"bodies","index":model.data.bodies.size()-1}]
 status.text="Placed "+which;refresh()
func body_base_type(body:Dictionary)->String:
 if body.get("magnet",false):return "Magnet"
 if body.get("rocket",false):return "Rocket Engine"
 if body.get("cap",false):return "Connection Cap"
 if body.has("rotor"):return "Rotor"
 if body.has("rail"):return "Slider"
 if body.get("fixed",false):return "Anchor"
 if body.get("light",false):return "Light"
 if float(body.get("mass",1.0))>1.00001:return "Heavy"
 return "Object"
func set_body_base_type(body:Dictionary,which:String)->void:
 body.erase("cap");body.erase("light");body.erase("fixed");body.erase("rail");body.erase("rotor")
 for field in ["rocket","thrust_max","throttle_start","throttle_min","throttle_max","throttle_speed","thrust_reference","thrust_mount_link","thrust_mount_cleared","thrust_start_angle","thrust_angle_offset","thrust_rotation_speed"]:body.erase(field)
 for field in ["magnet","magnet_force","magnet_range","magnet_start","magnet_min","magnet_max","magnet_speed","magnet_repulse"]:body.erase(field)
 body.r=16.0;body.mass=1.0
 match which:
  "Light":body.light=true;body.r=12.0;body.mass=0.5
  "Heavy":body.r=20.0;body.mass=5.0
  "Rocket Engine":body.rocket=true;body.thrust_max=3000.0;body.throttle_start=0.0;body.throttle_min=0.0;body.throttle_max=100.0;body.throttle_speed=100.0;body.thrust_reference=-1;body.thrust_mount_link=-1;body.thrust_start_angle=-PI/2.0;body.thrust_angle_offset=0.0;body.thrust_rotation_speed=PI/2.0
  "Magnet":body.magnet=true;body.magnetic=true;body.magnet_force=2500.0;body.magnet_range=180.0;body.magnet_start=100.0;body.magnet_min=0.0;body.magnet_max=100.0;body.magnet_speed=100.0;body.magnet_repulse=false
  "Connection Cap":body.cap=true;body.r=3.0;body.erase("target");body.erase("sticky");body.erase("buoyancy")
  "Anchor":body.fixed=true;body.r=8.0;body.erase("target")
  "Slider":body.rail=[[float(body.p[0])-100.0,float(body.p[1])],[float(body.p[0])+100.0,float(body.p[1])]]
  "Rotor":body.fixed=true;body.rotor={"center":[float(body.p[0])-40.0,float(body.p[1])],"radius":40.0,"phase":0.0,"speed":1.0};body.erase("target")
 if which in ["Anchor","Rotor","Connection Cap"]:
  body.erase("adjustable_buoyancy");body.erase("buoyancy_start");body.erase("buoyancy_min");body.erase("buoyancy_max");body.erase("buoyancy_speed")
 if which=="Connection Cap":body.erase("magnetic")
 if which in ["Anchor","Rotor"]:body.erase("sticky");body.erase("buoyancy")
func add_body_type_picker(bodies:Array)->void:
 label("OBJECT TYPE")
 var types:=["Object","Light","Heavy","Anchor","Connection Cap","Slider","Rotor","Rocket Engine","Magnet"]
 var picker:=OptionButton.new();properties.add_child(picker)
 for type in types:picker.add_item(type)
 var current:=body_base_type(bodies[0]);var same:=true
 for body in bodies:
  if body_base_type(body)!=current:same=false
 if same:picker.select(types.find(current))
 else:picker.select(-1)
 picker.item_selected.connect(func(index):
  model.checkpoint()
  for body in bodies:set_body_base_type(body,types[index])
  refresh();status.text="Changed %d object type(s) to %s." % [bodies.size(),types[index]])
func add_body_modifier_picker(bodies:Array)->void:
 label("OBJECT PROPERTIES")
 for property in ["buoyancy","adjustable_buoyancy","magnetic","sticky","target"]:
  var box:=CheckBox.new();box.text="Adjustable Buoyancy" if property=="adjustable_buoyancy" else property.capitalize();properties.add_child(box)
  var all_on:=true
  for body in bodies:
   if property=="buoyancy" and float(body.get("buoyancy",0.0))<=0:all_on=false
   if property!="buoyancy" and not body.get(property,false):all_on=false
  box.button_pressed=all_on
  box.toggled.connect(func(on):
   if on and property=="target" and bodies.size()!=1:
    status.text="Select one movable object for the target.";box.set_pressed_no_signal(false);return
   if property=="magnetic" and not on:
    for body in bodies:
     if body.get("magnet",false):status.text="Magnets are always magnetic targets.";box.set_pressed_no_signal(true);return
   if on:
    for body in bodies:
     if body.get("cap",false) or (body.get("fixed",false) and property!="magnetic"):
      status.text="Fixed anchors and caps cannot use this property.";box.set_pressed_no_signal(false);return
   model.checkpoint()
   if property=="target" and on:
    for other in model.data.bodies:other.erase("target")
   for body in bodies:
    if property=="buoyancy":
     body.buoyancy=1000.0 if on else 0.0
     if not on:body.adjustable_buoyancy=false
    elif property=="adjustable_buoyancy":
     body.adjustable_buoyancy=on
     if on:
      if float(body.get("buoyancy",0.0))<=0.0:body.buoyancy=1000.0
      body.buoyancy_start=float(body.get("buoyancy_start",100.0))
      body.buoyancy_min=float(body.get("buoyancy_min",0.0))
      body.buoyancy_max=float(body.get("buoyancy_max",500.0))
      body.buoyancy_speed=float(body.get("buoyancy_speed",100.0))
    elif property=="magnetic":body.magnetic=on
    elif property=="sticky":
     body.sticky=on
     if on:
      if not body.has("sticky_strength_version") and is_equal_approx(float(body.get("sticky_strength",0.0)),2000.0):body.sticky_strength=50000.0
      else:body.sticky_strength=float(body.get("sticky_strength",50000.0))
      body.sticky_strength_version=2
    else:body.target=on
   refresh())
func add_connection(a:int,b:int)->void:
 var distance:float=canvas.point(model.data.bodies[a].p).distance_to(canvas.point(model.data.bodies[b].p))
 if tool in ["Extendable Rigid Link","Breakable Extendable Link","Stationary Rigid Link"] and distance<1.0:
  status.text="Actuator endpoints must be at least 1 unit apart.";return
 model.checkpoint()
 if tool not in ["Extendable Rigid Link","Breakable Extendable Link","Stationary Rigid Link"]:distance=maxf(10,distance)
 var kind:="links" if tool in ["Rigid link","Breakable Rigid Link","Extendable Rigid Link","Breakable Extendable Link","Stationary Rigid Link"] else "ropes"
 if kind=="links":
  var link:Dictionary={"a":a,"b":b,"length":distance,"breakable":tool in ["Breakable Rigid Link","Breakable Extendable Link"]}
  if tool in ["Extendable Rigid Link","Breakable Extendable Link"]:link.merge({"type":"actuator","min":distance*0.4,"max":distance*1.5,"speed":100.0,"force":8750.0},true)
  if tool=="Stationary Rigid Link":
   var offset:Vector2=canvas.point(model.data.bodies[b].p)-canvas.point(model.data.bodies[a].p)
   link.merge({"type":"stationary","offset":[offset.x,offset.y]},true)
  var modifiers:Array=[]
  if link.breakable:modifiers.append("breakable")
  if link.get("type","")=="actuator":modifiers.append("extendable")
  if link.get("type","")=="stationary":modifiers.append("stationary")
  link.modifiers=modifiers
  model.data.links.append(link)
  var new_link:int=model.data.links.size()-1
  for engine_index in [a,b]:
   var engine:Dictionary=model.data.bodies[engine_index]
   if engine.get("rocket",false) and int(engine.get("thrust_mount_link",-1))<0 and int(engine.get("thrust_reference",-1))<0 and not engine.get("thrust_mount_cleared",false):
    RocketEngine.set_definition_mount(model.data.bodies,model.data.links,engine_index,new_link)
 else:
  var r:Dictionary={"a":a,"b":b,"length":distance,"min":maxf(5,distance*0.4),"max":distance*1.5}
  if tool=="Elastic":r.type="elastic";r.compliance=0.0003
  if tool=="Breakable":r.type="breakable"
  model.data.ropes.append(r)
 selection=[{"kind":kind,"index":model.data[kind].size()-1}];status.text="Connection created.";refresh()
func add_sliding_joint(guide:int,body:int)->void:
 if guide<0 or guide>=model.data.links.size() or body<0 or body>=model.data.bodies.size():return
 var link:Dictionary=model.data.links[guide]
 if body==int(link.a) or body==int(link.b):status.text="Choose a body other than the guide endpoints.";return
 for joint in model.data.sliding_joints:
  if joint.guide==guide and joint.body==body:status.text="This slider is already attached to that guide.";return
 model.checkpoint()
 model.data.sliding_joints.append({"guide":guide,"body":body})
 selection=[{"kind":"sliding_joints","index":model.data.sliding_joints.size()-1}];status.text="Sliding joint created.";refresh()
func add_pivot(center:int,a:int,b:int)->void:
 if center==a or center==b or a==b:status.text="Choose three different objects.";return
 var cp:Vector2=canvas.point(model.data.bodies[center].p)
 var av:Vector2=canvas.point(model.data.bodies[a].p)-cp
 var bv:Vector2=canvas.point(model.data.bodies[b].p)-cp
 if av.length_squared()<1 or bv.length_squared()<1:status.text="Pivot arms need length.";return
 model.checkpoint()
 model.data.pivots.append({"a":a,"p":center,"b":b,"angle":atan2(av.cross(bv),av.dot(bv)),"speed":1.0,"torque":1000000.0,"torque_version":2,"min":-PI,"max":PI,"limits":false,"passive":false,"breakable":false,"invert_rotation":false})
 selection=[{"kind":"pivots","index":model.data.pivots.size()-1}]
 status.text="Both references are in one rigid assembly. Choose one on the chassis and one on the moving arm." if model.pivot_references_share_rigid_arm(model.data.pivots[-1]) else "Pivot created. Add links from center to both arm objects to keep their lengths fixed."
 refresh()
func place_rect(which:String,r:Rect2)->void:
 model.checkpoint();var a:=[r.position.x,r.position.y,r.size.x,r.size.y];var kind:=""
 match which:
  "Wall":kind="walls";model.data.walls.append(a)
  "Death Pit":kind="death_pits";model.data.death_pits.append(a)
  "Adhesive":kind="adhesives";model.data.get_or_add("adhesives",[]).append(a)
  "Moving wall":kind="moving_walls";model.data.moving_walls.append({"rect":a,"offset":[100,0],"speed":0.25})
  "Fan":kind="fans";model.data.fans.append({"rect":a,"force":[0,-500]})
  "Gravity zone":kind="gravity_zones";model.data.gravity_zones.append({"rect":a,"gravity":[450,0]})
  "Plate":kind="plates";items(kind).append({"id":"plate_%d" % Time.get_ticks_usec(),"rect":a,"threshold":1.0})
  "Switch":kind="switches";items(kind).append({"id":"switch_%d" % Time.get_ticks_usec(),"rect":a,"mode":"toggle"})
  "Door":kind="doors";items(kind).append({"id":"door_%d" % Time.get_ticks_usec(),"source":"","rect":a,"offset":[0,-100],"speed":100})
  "Gate":kind="gates";items(kind).append({"rect":a,"direction":[1,0]})
 selection=[{"kind":kind,"index":items(kind).size()-1}];status.text="Placed "+which;refresh()
func place_ramp(a:Vector2,b:Vector2)->void:
 if absf(a.x-b.x)<1 or absf(a.y-b.y)<1:
  status.text="Drag diagonally to define both ramp endpoints.";return
 model.checkpoint();model.data.ramps.append({"a":[a.x,a.y],"b":[b.x,b.y]})
 selection=[{"kind":"ramps","index":model.data.ramps.size()-1}];status.text="Ramp placed. Drag its endpoint handles to change the slope.";refresh()
func resize_ramp(endpoint:int,p:Vector2)->void:
 if selection.size()!=1 or selection[0].kind!="ramps":return
 var ramp:Dictionary=model.data.ramps[selection[0].index]
 var other:Array=ramp.b if endpoint==0 else ramp.a
 if absf(p.x-float(other[0]))<1 or absf(p.y-float(other[1]))<1:return
 var dest:Array=ramp.a if endpoint==0 else ramp.b
 dest[0]=p.x;dest[1]=p.y
func connect_signal(source:Dictionary,dest:Dictionary)->void:
 if not source.get("kind","") in ["plates","switches"]:return
 var destination:String=dest.get("kind","")
 if destination=="bodies" and model.data.bodies[dest.index].has("rotor"):destination="rotor"
 if not destination in ["doors","fans","rotor"]:status.text="Connect to a door, fan or rotor.";return
 model.checkpoint();var id:String=items(source.kind)[source.index].id
 if destination=="doors":items("doors")[dest.index].source=id
 else:
  var binding_kind:="rotor" if destination=="rotor" else "fan"
  var bindings:Array=model.data.mechanisms.bindings
  for i in range(bindings.size()-1,-1,-1):
   if bindings[i].get("kind","")==binding_kind and int(bindings[i].get("index",-1))==dest.index:bindings.remove_at(i)
  bindings.append({"kind":binding_kind,"index":dest.index,"source":id})
 status.text="Signal linked.";refresh()
func move_selected(delta:Vector2)->void:
 for s in selection:
  var kind:String=s.kind;var i:int=s.index
  if kind=="bodies":
   var b:Dictionary=model.data.bodies[i];b.p[0]+=delta.x;b.p[1]+=delta.y
   if b.has("rail"):
    for end in b.rail:end[0]+=delta.x;end[1]+=delta.y
   if b.has("rotor"):b.rotor.center[0]+=delta.x;b.rotor.center[1]+=delta.y
  elif kind=="goal":model.data.goal[0]+=delta.x;model.data.goal[1]+=delta.y
  elif kind=="ramps":
   for endpoint in [model.data.ramps[i].a,model.data.ramps[i].b]:endpoint[0]+=delta.x;endpoint[1]+=delta.y
  elif is_rect_kind(kind):
   var item:Variant=items(kind)[i];var rect:Array=item if kind in ["walls","death_pits","adhesives"] else item.rect
   rect[0]+=delta.x;rect[1]+=delta.y
func refresh_selected_connection_lengths()->void:
 var selected_bodies:Dictionary={}
 var selected_connections:Dictionary={}
 for item in selection:
  if item.kind=="bodies":selected_bodies[int(item.index)]=true
  elif item.kind in ["ropes","links"]:selected_connections["%s:%d" % [item.kind,int(item.index)]]=true
 var changed:=0
 var skipped:=0
 var outside_limits:=0
 for kind in ["ropes","links"]:
  for index in range(model.data[kind].size()):
   var connection:Dictionary=model.data[kind][index]
   var a:=int(connection.a)
   var b:=int(connection.b)
   if not selected_connections.has("%s:%d" % [kind,index]) and not selected_bodies.has(a) and not selected_bodies.has(b):continue
   if a<0 or b<0 or a>=model.data.bodies.size() or b>=model.data.bodies.size():skipped+=1;continue
   var distance:float=canvas.point(model.data.bodies[b].p).distance_to(canvas.point(model.data.bodies[a].p))
   if distance<1.0 or (kind=="ropes" and distance>3000.0):skipped+=1;continue
   if is_equal_approx(float(connection.get("length",0)),distance):continue
   if changed==0:model.checkpoint()
   connection.length=distance
   if connection.has("min") and connection.has("max") and (distance<float(connection.min) or distance>float(connection.max)):outside_limits+=1
   changed+=1
 status.text="Refreshed %d connection length(s)." % changed
 if skipped>0:status.text+=" Skipped %d invalid or coincident connection(s)." % skipped
 if outside_limits>0:status.text+=" %d length(s) outside existing min/max; adjust limits manually before playtest." % outside_limits
 refresh()
func resize_selected(p:Vector2)->void:
 if selection.size()!=1:return
 var s:Dictionary=selection[0]
 if not is_rect_kind(s.kind):return
 var item:Variant=items(s.kind)[s.index];var rect:Array=item if s.kind in ["walls","death_pits","adhesives"] else item.rect
 rect[2]=maxf(8,p.x-rect[0]);rect[3]=maxf(8,p.y-rect[1])
func delete_selection()->void:
 if selection.is_empty():return
 model.checkpoint();var bodies:Array=[]
 var other:Array=selection.duplicate(true);other.sort_custom(func(a,b):return int(a.index)>int(b.index))
 for s in other:
  if s.kind=="bodies":bodies.append(s.index)
  elif s.kind=="goal":model.data.goal=[]
  elif s.index<items(s.kind).size():
   if s.kind in ["plates","switches"]:
    var id:String=items(s.kind)[s.index].id
    for door in model.data.mechanisms.doors:
     if door.get("source","")==id:door.source=""
    var remaining:Array=[]
    for binding in model.data.mechanisms.bindings:
     if binding.get("source","")!=id:remaining.append(binding)
    model.data.mechanisms.bindings=remaining
   if s.kind=="fans":
    var remaining:Array=[]
    for binding in model.data.mechanisms.bindings:
     if binding.get("kind","")=="fan":
      if int(binding.index)==s.index:continue
      if int(binding.index)>s.index:binding.index-=1
     remaining.append(binding)
    model.data.mechanisms.bindings=remaining
   if s.kind=="links":
    for engine_index in model.data.bodies.size():
     var engine:Dictionary=model.data.bodies[engine_index]
     if not engine.get("rocket",false):continue
     var mount:int=int(engine.get("thrust_mount_link",-1))
     if mount==s.index:RocketEngine.set_definition_mount(model.data.bodies,model.data.links,engine_index,-1)
     elif mount>s.index:engine.thrust_mount_link=mount-1
    var kept:Array=[]
    for joint in model.data.sliding_joints:
     if int(joint.guide)==s.index:continue
     if int(joint.guide)>s.index:joint.guide-=1
     kept.append(joint)
    model.data.sliding_joints=kept
   items(s.kind).remove_at(s.index)
 model.remove_bodies(bodies);selection.clear();status.text="Deleted selection; connected ropes removed.";refresh()

func duplicate_selection()->void:
 if selection.is_empty():return
 model.checkpoint();var newsel:Array=[];var mapping:={}
 for s in selection:
  if s.kind=="bodies":
   var b:Dictionary=model.data.bodies[s.index].duplicate(true);b.p[0]+=20;b.p[1]+=20;b.erase("target")
   if b.has("rail"):
    for e in b.rail:e[0]+=20;e[1]+=20
   if b.has("rotor"):b.rotor.center[0]+=20;b.rotor.center[1]+=20
   mapping[s.index]=model.data.bodies.size();model.data.bodies.append(b);newsel.append({"kind":"bodies","index":model.data.bodies.size()-1})
  elif s.kind=="ramps":
   var copy:Dictionary=model.data.ramps[s.index].duplicate(true)
   for endpoint in [copy.a,copy.b]:endpoint[0]+=20;endpoint[1]+=20
   model.data.ramps.append(copy);newsel.append({"kind":"ramps","index":model.data.ramps.size()-1})
  elif is_rect_kind(s.kind):
   var copy:Variant=items(s.kind)[s.index].duplicate(true);var r:Array=copy if s.kind in ["walls","death_pits","adhesives"] else copy.rect;r[0]+=20;r[1]+=20
   if copy is Dictionary and copy.has("id"):copy.id=str(copy.id)+"_copy_"+str(Time.get_ticks_usec())
   items(s.kind).append(copy);newsel.append({"kind":s.kind,"index":items(s.kind).size()-1})
 for new_index in mapping.values():
  var duplicate:Dictionary=model.data.bodies[int(new_index)]
  if duplicate.get("rocket",false) and mapping.has(int(duplicate.get("thrust_reference",-1))):duplicate.thrust_reference=mapping[int(duplicate.thrust_reference)]
  if duplicate.get("rocket",false):duplicate.thrust_mount_link=-1
 for kind in ["ropes","links"]:
  var existing:Array=model.data[kind].duplicate(true)
  for old_index in existing.size():
   var con:Dictionary=existing[old_index]
   if mapping.has(int(con.a)) and mapping.has(int(con.b)):
    con.a=mapping[int(con.a)];con.b=mapping[int(con.b)];model.data[kind].append(con)
    if kind=="links":
     for endpoint in [int(con.a),int(con.b)]:
      var engine:Dictionary=model.data.bodies[endpoint]
      var original:int=int(mapping.find_key(endpoint))
      if engine.get("rocket",false) and int(model.data.bodies[original].get("thrust_mount_link",-1))==old_index:
       RocketEngine.set_definition_mount(model.data.bodies,model.data.links,endpoint,model.data.links.size()-1)
 var existing_pivots:Array=model.data.pivots.duplicate(true)
 for pivot in existing_pivots:
  if mapping.has(int(pivot.a)) and mapping.has(int(pivot.p)) and mapping.has(int(pivot.b)):
   pivot.a=mapping[int(pivot.a)];pivot.p=mapping[int(pivot.p)];pivot.b=mapping[int(pivot.b)];model.data.pivots.append(pivot)
 selection=newsel;refresh()
func label(text:String)->void:
 var l:=Label.new();l.text=text;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;properties.add_child(l)
func number_field(title:String,obj:Variant,key:Variant,default:float,minimum:float,maximum:float,step:float=1.0)->void:
 var row:=HBoxContainer.new();properties.add_child(row)
 var l:=Label.new();l.text=title;l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(l)
 var spin:=SpinBox.new();spin.custom_minimum_size.x=88;spin.min_value=minimum;spin.max_value=maximum;spin.step=step;spin.allow_greater=false;spin.allow_lesser=false
 var value:Variant=obj[key] if obj is Array else obj.get(key,default)
 spin.value=float(value);row.add_child(spin)
 spin.value_changed.connect(func(v):model.checkpoint();obj[key]=v;canvas.queue_redraw())
func angle_field(title:String,obj:Dictionary,key:String)->void:
 var row:=HBoxContainer.new();properties.add_child(row)
 var l:=Label.new();l.text=title+" °";l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(l)
 var spin:=SpinBox.new();spin.custom_minimum_size.x=88;spin.min_value=-3600;spin.max_value=3600;spin.step=1;spin.value=rad_to_deg(float(obj.get(key,-PI/2.0 if key=="thrust_start_angle" else PI/2.0 if key=="thrust_rotation_speed" else 0.0)));row.add_child(spin)
 spin.value_changed.connect(func(v):model.checkpoint();obj[key]=deg_to_rad(v);canvas.queue_redraw())
func refresh_properties()->void:
 if not properties:return
 for child in properties.get_children():child.queue_free()
 if selection.is_empty():
  label("LEVEL")
  label("Select an item to edit its properties. Place exactly one target and a goal before playtesting.")
  label("Physics: Snappy")
  label("Rope density and thickness are fixed by the existing solver.")
  return
 if selection.size()>1:
  label("%d items selected" % selection.size())
  var links_only:=true
  for item in selection:
   if item.kind!="links":links_only=false
  var bodies_only:=true
  var selected_objects:Array=[]
  for item in selection:
   if item.kind!="bodies":bodies_only=false
   else:selected_objects.append(model.data.bodies[item.index])
  if bodies_only:
   add_body_type_picker(selected_objects)
   add_body_modifier_picker(selected_objects)
  if links_only:
   label("Apply modifiers to all selected links")
   for modifier in ["breakable","extendable","stationary","collide_with_objects","passive"]:
    var box:=CheckBox.new();box.text=modifier.capitalize();properties.add_child(box)
    box.toggled.connect(func(on):
     if modifier=="passive" and on:
      for item in selection:
       var link:Dictionary=model.data.links[item.index]
       if not link.get("modifiers",[]).has("extendable"):
        status.text="Enable Extendable on every selected link first.";box.set_pressed_no_signal(false);return
     model.checkpoint()
     for item in selection:
      var link:Dictionary=model.data.links[item.index]
      var mods:Array=link.get("modifiers",[]).duplicate()
      if not link.has("modifiers"):
       if link.get("breakable",false):mods.append("breakable")
       if link.get("type","")=="actuator":mods.append("extendable")
       if link.get("type","")=="stationary":mods.append("stationary")
      if modifier=="extendable" and not on and mods.has("passive"):continue
      if on and not mods.has(modifier):mods.append(modifier)
      if not on:mods.erase(modifier)
      link.modifiers=mods
      if modifier=="breakable":link.breakable=on
      if modifier=="extendable" and on:
       link.min=float(link.get("min",maxf(1,link.length*0.4)));link.max=float(link.get("max",link.length*1.5));link.speed=float(link.get("speed",100));link.force=float(link.get("force",8750))
      if modifier=="stationary" and on:
       var offset:Vector2=canvas.point(model.data.bodies[int(link.b)].p)-canvas.point(model.data.bodies[int(link.a)].p)
       link.offset=[offset.x,offset.y]
     refresh_properties();canvas.queue_redraw())
  return
 var s:Dictionary=selection[0];var k:String=s.kind;var i:int=s.index;label(k.to_upper()+"  "+str(i+1))
 if k=="ramps":
  label("Drag either endpoint handle to change the incline.")
  return
 if k=="pivots":
  var pivot:Dictionary=model.data.pivots[i]
  label("Center: object %d · arms: %d and %d" % [int(pivot.p)+1,int(pivot.a)+1,int(pivot.b)+1])
  if model.pivot_references_share_rigid_arm(pivot):label("⚠ Both references are linked in one rigid assembly. This pivot cannot rotate that whole assembly relative to the chassis. Choose one reference on the chassis and one on the moving arm.")
  label("Use rigid links from center to each arm to preserve arm lengths. Select any pivot object and hold Q/E to turn.")
  angle_field("Start angle",pivot,"angle")
  number_field("Speed (rad/s)",pivot,"speed",1.0,0.01,12.0,0.05)
  number_field("Torque",pivot,"torque",1000000.0,1.0,10000000.0,1000.0)
  for option in ["limits","passive","breakable","invert_rotation"]:
   var box:=CheckBox.new();box.text="Angle limits" if option=="limits" else "Passive (no motor)" if option=="passive" else "Breakable with L" if option=="breakable" else "Invert rotation direction";box.button_pressed=bool(pivot.get(option,false));properties.add_child(box)
   box.toggled.connect(func(on):
    model.checkpoint();pivot[option]=on
    if option=="passive" and on:pivot.automatic=false
    refresh_properties();canvas.queue_redraw())
  var automatic:=CheckBox.new();automatic.text="Automatic rotation";automatic.button_pressed=bool(pivot.get("automatic",false));properties.add_child(automatic)
  automatic.toggled.connect(func(on):
   model.checkpoint();pivot.automatic=on
   if on:
    pivot.passive=false
    pivot.rotation_start=float(pivot.get("rotation_start",1.0));pivot.rotation_cw_max=float(pivot.get("rotation_cw_max",3.0));pivot.rotation_ccw_max=float(pivot.get("rotation_ccw_max",3.0));pivot.rotation_accel=float(pivot.get("rotation_accel",1.0))
   refresh_properties();canvas.queue_redraw())
  if pivot.get("automatic",false):
   label("Positive speed: clockwise, unless inverted. Q/E adjust speed in playtest.")
   label("Angle limits are saved but inactive in Automatic mode.")
   angle_field("Start speed (deg/s)",pivot,"rotation_start")
   angle_field("Clockwise max (deg/s)",pivot,"rotation_cw_max")
   angle_field("Counterclockwise max (deg/s)",pivot,"rotation_ccw_max")
   angle_field("Speed change (deg/s²)",pivot,"rotation_accel")
  if pivot.limits:
   angle_field("Minimum",pivot,"min")
   angle_field("Maximum",pivot,"max")
  return
 if k=="goal":number_field("Radius",model.data.goal,2,30,5,150);return
 if k=="bodies":
  var b:Dictionary=model.data.bodies[i]
  add_body_type_picker([b])
  add_body_modifier_picker([b])
  if b.get("cap",false):label("Cap has no collision, gravity or player push; its constraint weight is fixed.")
  else:number_field("Radius",b,"r",8,3,100);number_field("Mass",b,"mass",1,0.05,100,0.05)
  if not b.get("fixed",false) and not b.get("cap",false):
   number_field("Gravity scale",b,"gravity_scale",1,-5,5,0.1);number_field("Buoyancy",b,"buoyancy",0,0,5000,25)
   if b.get("adjustable_buoyancy",false):
    label("100% equals the Buoyancy force above.")
    number_field("Start %",b,"buoyancy_start",100,0,2000,5)
    number_field("Minimum %",b,"buoyancy_min",0,0,2000,5)
    number_field("Maximum %",b,"buoyancy_max",500,0,2000,5)
    number_field("Speed %/s",b,"buoyancy_speed",100,1,2000,1)
   if b.get("rocket",false):
    label("ROCKET ENGINE · 100% uses Maximum thrust")
    number_field("Maximum thrust",b,"thrust_max",3000,1,20000,50)
    number_field("Start throttle %",b,"throttle_start",0,0,500,1)
    number_field("Minimum throttle %",b,"throttle_min",0,0,500,1)
    number_field("Maximum throttle %",b,"throttle_max",100,0,500,1)
    number_field("Throttle speed %/s",b,"throttle_speed",100,1,2000,1)
    angle_field("Starting world angle",b,"thrust_start_angle")
    angle_field("Rotation speed",b,"thrust_rotation_speed")
    angle_field("Thrust offset",b,"thrust_angle_offset")
    label("Drag the orange arrow tip to aim. F/G rotate during playtest.")
    var mount_picker:=OptionButton.new();properties.add_child(mount_picker)
    mount_picker.add_item("Mount: None (world angle)",0)
    for li in model.data.links.size():
     var link:Dictionary=model.data.links[li]
     if int(link.a)==i or int(link.b)==i:mount_picker.add_item("Mount: Link %d" % (li+1),li+1)
    var current_mount:int=int(b.get("thrust_mount_link",-1))
    for option in mount_picker.item_count:
     if mount_picker.get_item_id(option)==current_mount+1:mount_picker.select(option)
    mount_picker.item_selected.connect(func(option):
     model.checkpoint()
     var mount:int=mount_picker.get_item_id(option)-1
     RocketEngine.set_definition_mount(model.data.bodies,model.data.links,i,mount)
     b.thrust_mount_cleared=mount<0
     refresh())
    var reference_picker:=OptionButton.new();properties.add_child(reference_picker)
    reference_picker.add_item("Orientation reference (legacy): None",0)
    for candidate in model.data.bodies.size():
     if candidate!=i:reference_picker.add_item("Orientation reference (legacy): Object %d" % [candidate+1],candidate+1)
    var current_reference:int=int(b.get("thrust_reference",-1))
    for option in reference_picker.item_count:
     if reference_picker.get_item_id(option)==current_reference+1:reference_picker.select(option)
    reference_picker.item_selected.connect(func(option):
     model.checkpoint()
     var reference:int=reference_picker.get_item_id(option)-1
     RocketEngine.set_definition_mount(model.data.bodies,model.data.links,i,-1,reference)
     b.thrust_mount_cleared=reference<0
     refresh())
    if current_mount>=0:label("Mounted angle follows the chosen link; Starting world angle is fallback.")
    elif current_reference>=0:label("Legacy direction follows the reference object. Clearing it retains the current angle.")
    else:label("Standalone direction uses Starting world angle.")
   if b.get("magnet",false):
    label("MAGNET · B switches attraction and repulsion")
    number_field("Maximum magnetic force",b,"magnet_force",2500,1,20000,50)
    number_field("Interaction range",b,"magnet_range",180,1,800,5)
    number_field("Start power %",b,"magnet_start",100,0,100,1)
    number_field("Minimum power %",b,"magnet_min",0,0,100,1)
    number_field("Maximum power %",b,"magnet_max",100,0,100,1)
    number_field("Power speed %/s",b,"magnet_speed",100,1,2000,1)
    var mode:=CheckBox.new();mode.text="Start in Repulsion mode";mode.button_pressed=bool(b.get("magnet_repulse",false));properties.add_child(mode)
    mode.toggled.connect(func(on):model.checkpoint();b.magnet_repulse=on;canvas.queue_redraw())
   number_field("Initial vx",b,"velocity_x",0,-2000,2000,10);number_field("Initial vy",b,"velocity_y",0,-2000,2000,10)
   if b.get("sticky",false):number_field("Stick force",b,"sticky_strength",50000,0,200000,1000)
  if b.has("rail"):
   label("TRACK ENDPOINTS")
   number_field("Start X",b.rail[0],0,0,-1000,1800);number_field("Start Y",b.rail[0],1,0,-1000,1400)
   number_field("End X",b.rail[1],0,0,-1000,1800);number_field("End Y",b.rail[1],1,0,-1000,1400)
  if b.has("rotor"):
   number_field("Rotor radius",b.rotor,"radius",40,1,400);number_field("Rotor speed",b.rotor,"speed",1,-10,10,0.1)
 elif k in ["ropes","links"]:
  var r:Dictionary=model.data[k][i]
  if r.get("type","")!="stationary":number_field("Length",r,"length",100,1,1600)
  else:label("Angle and length are captured when created.")
  if k=="links":
   var mods:Array=r.get("modifiers",[]).duplicate()
   if not r.has("modifiers"):
    if r.get("breakable",false):mods.append("breakable")
    if r.get("type","")=="actuator":mods.append("extendable")
    if r.get("type","")=="stationary":mods.append("stationary")
   label("LINK MODIFIERS")
   for modifier in ["breakable","extendable","stationary","collide_with_objects","passive"]:
    var box:=CheckBox.new();box.text="Breakable with L" if modifier=="breakable" else "Collide with objects" if modifier=="collide_with_objects" else modifier.capitalize();box.button_pressed=mods.has(modifier);properties.add_child(box)
    box.toggled.connect(func(on):
     if modifier=="passive" and on and not mods.has("extendable"):
      status.text="Passive requires Extendable.";box.set_pressed_no_signal(false);return
     if modifier=="extendable" and not on and mods.has("passive"):
      status.text="Turn off Passive before Extendable.";box.set_pressed_no_signal(true);return
     model.checkpoint()
     if on and not mods.has(modifier):mods.append(modifier)
     if not on:mods.erase(modifier)
     if modifier=="sliding" and not on:
      var kept:Array=[]
      for joint in model.data.sliding_joints:
       if int(joint.guide)!=i:kept.append(joint)
      model.data.sliding_joints=kept
      status.text="Sliding attachments removed; Undo restores them."
     r.modifiers=mods.duplicate()
     if modifier=="breakable":r.breakable=on
     if modifier=="extendable" and on:
      r.min=maxf(1.0,float(r.get("min",r.length*0.4)));r.max=maxf(float(r.length),float(r.get("max",r.length*1.5)));r.speed=float(r.get("speed",100));r.force=float(r.get("force",8750))
     if modifier=="stationary" and on:
      var offset:Vector2=canvas.point(model.data.bodies[int(r.b)].p)-canvas.point(model.data.bodies[int(r.a)].p)
      r.offset=[offset.x,offset.y]
     refresh_properties();canvas.queue_redraw())
   if mods.has("extendable"):
    number_field("Minimum",r,"min",40,1,1600)
    number_field("Maximum",r,"max",150,1,3000)
    if not mods.has("passive"):
     number_field("Actuation speed",r,"speed",100,1,1000)
     number_field("Maximum force",r,"force",8750,1,50000,50)
   if mods.has("stationary"):label("Direction captured when Stationary was enabled.")
  if k=="ropes":
   var types:=["ordinary","elastic","breakable"]
   var choose:=OptionButton.new()
   for type in types:choose.add_item(type.capitalize())
   choose.select(maxi(0,types.find(r.get("type","ordinary"))));properties.add_child(choose)
   choose.item_selected.connect(func(index):model.checkpoint();r.type=types[index];refresh_properties();canvas.queue_redraw())
   number_field("Minimum",r,"min",10,1,1600);number_field("Maximum",r,"max",300,1,1600)
   number_field("Reel speed",r,"reel_speed",200,0,1000);number_field("Reel force",r,"reel_force",8750,50,50000,50)
   if r.get("type","")=="elastic":
    label("Higher compliance makes the rope stretchier.")
    number_field("Compliance",r,"compliance",0.0003,0,0.1,0.00001)
    add_button(properties,"Use stretchy default",func():model.checkpoint();r.compliance=0.0003;refresh_properties();canvas.queue_redraw(),"Set the selected rope to the new default elasticity")
   if r.get("type","")=="breakable":label("Breaks only when you select an endpoint and press L.")
   label("Density and thickness: solver-wide; not editable.")
 elif k=="sliding_joints":
  var joint:Dictionary=model.data.sliding_joints[i]
  label("GUIDE LINK")
  var guides:=OptionButton.new();properties.add_child(guides)
  for gi in model.data.links.size():guides.add_item("Link %d" % (gi+1))
  guides.select(int(joint.guide))
  guides.item_selected.connect(func(index):
   var guide:Dictionary=model.data.links[index]
   if int(joint.body) in [int(guide.a),int(guide.b)]:status.text="Slider must differ from the guide endpoints.";guides.select(int(joint.guide));return
   model.checkpoint();joint.guide=index;canvas.queue_redraw())
  label("SLIDING OBJECT")
  var bodies:=OptionButton.new();properties.add_child(bodies)
  for bi in model.data.bodies.size():bodies.add_item("Object %d" % (bi+1))
  bodies.select(int(joint.body))
  bodies.item_selected.connect(func(index):
   var guide:Dictionary=model.data.links[int(joint.guide)]
   if index in [int(guide.a),int(guide.b)]:status.text="Slider must differ from the guide endpoints.";bodies.select(int(joint.body));return
   model.checkpoint();joint.body=index;canvas.queue_redraw())
 elif is_rect_kind(k):
  var v:Variant=items(k)[i];var r:Array=v if k in ["walls","death_pits","adhesives"] else v.rect
  number_field("Width",r,2,50,8,1600);number_field("Height",r,3,50,8,1000)
  if k in ["fans","gravity_zones"]:
   if k=="fans":label("Fan icon and airflow region are non-solid.")
   var vec:Array=v.force if k=="fans" else v.gravity
   number_field("Force X" if k=="fans" else "Gravity X",vec,0,0,-5000,5000,25)
   number_field("Force Y" if k=="fans" else "Gravity Y",vec,1,0,-5000,5000,25)
  if k in ["moving_walls","doors"]:
   number_field("Path X",v.offset,0,0,-1000,1000);number_field("Path Y",v.offset,1,0,-1000,1000)
   number_field("Speed",v,"speed",0.25,0.01,1000,0.05)
  if k=="plates":number_field("Threshold",v,"threshold",1,0.05,100,0.05)
  if k=="switches":
   var modes:=["toggle","once"];var mode:=OptionButton.new()
   mode.add_item("Toggle");mode.add_item("Once");mode.select(maxi(0,modes.find(v.get("mode","toggle"))));properties.add_child(mode)
   mode.item_selected.connect(func(index):model.checkpoint();v.mode=modes[index])
  if k=="gates":number_field("Direction X",v.direction,0,1,-1,1,1);number_field("Direction Y",v.direction,1,0,-1,1,1)
  if k=="doors":label("Source: "+str(v.get("source","none"))+". Use Connect tool.")

func _unhandled_key_input(event:InputEvent)->void:
 if not event is InputEventKey or not event.pressed or event.echo:return
 if event.keycode==KEY_ESCAPE:
  canvas.first_body=-1;canvas.pending_guide=-1;canvas.pending_pivot.clear();canvas.pending_trigger={};selection.clear();tool_picker.select(0);tool="Select";refresh();return
 if event.keycode==KEY_DELETE or event.keycode==KEY_BACKSPACE:delete_selection();get_viewport().set_input_as_handled();return
 if event.meta_pressed or event.ctrl_pressed:
  if event.keycode==KEY_Z:
   if event.shift_pressed:model.redo()
   else:model.undo()
   selection.clear();refresh();get_viewport().set_input_as_handled()
  elif event.keycode==KEY_D:duplicate_selection();get_viewport().set_input_as_handled()

func save_level()->void:
 var title:String=name_edit.text.strip_edges()
 var changed_name:bool=not model.filename.is_empty() and title!=model.saved_title
 var name:String=model.safe_name(title) if model.filename.is_empty() or changed_name else model.filename
 if (model.filename.is_empty() or changed_name) and (name==model.filename or FileAccess.file_exists(model.directory+"/"+name+".json")):
  status.text="That file exists; choose a different level name.";return
 model.data.title=title
 var error:String=model.save_as(name)
 status.text="Saved to custom levels: "+model.filename if error.is_empty() else error

func save_as_dialog()->void:
 var d:=ConfirmationDialog.new();d.title="Save a custom level as";add_child(d)
 var field:=LineEdit.new();field.text=name_edit.text;field.custom_minimum_size.x=280;d.add_child(field)
 d.confirmed.connect(func():
  var name:String=model.safe_name(field.text)
  if FileAccess.file_exists(model.directory+"/"+name+".json"):
   status.text="That file exists; choose a new name.";return
  model.data.title=name_edit.text.strip_edges()
  var error:String=model.save_as(name)
  status.text="Saved as "+model.filename if error.is_empty() else error)
 d.popup_centered()

func confirm_new()->void:
 var d:=ConfirmationDialog.new();d.title="New level";d.dialog_text="Discard the current editor state and create a blank level?";add_child(d)
 d.confirmed.connect(func():model.reset();name_edit.text="Untitled";selection.clear();refresh();status.text="New blank level.")
 d.close_requested.connect(d.queue_free);d.popup_centered()

func campaign_picker()->void:
 var d:=ConfirmationDialog.new();d.title="Open level as copy";d.dialog_text="Choose a campaign or experimental level. This replaces the current editor state, never the original.";add_child(d)
 var list:=ItemList.new();list.custom_minimum_size=Vector2(400,260)
 var sources:Array=[]
 for level in Model.Levels.all():sources.append(level);list.add_item("Campaign · "+str(level.title))
 var f:=FileAccess.open("res://levels/experiments.json",FileAccess.READ)
 if f:
  var extras:Variant=JSON.parse_string(f.get_as_text())
  if extras is Array:
   for level in extras:
    if level.get("title","")=="Pulse":continue
    sources.append(level);list.add_item("Experiment · "+str(level.title))
 d.add_child(list);d.confirmed.connect(func():
  var selected:=list.get_selected_items()
  if selected.is_empty():return
  model.data=model.normalize(sources[selected[0]]);model.filename="";model.undo_stack.clear();model.redo_stack.clear();name_edit.text=str(model.data.title)+" copy";selection.clear();refresh();status.text="Level copy opened; save under a custom name.")
 d.close_requested.connect(d.queue_free);d.popup_centered()

func open_files(action:String)->void:
 file_action=action;window=ConfirmationDialog.new();window.title="Load custom level" if action=="load" else "Manage custom levels";window.dialog_text="Select a custom level.";add_child(window)
 var v:=VBoxContainer.new();window.add_child(v)
 file_list=ItemList.new();file_list.custom_minimum_size=Vector2(350,220);v.add_child(file_list)
 for name in model.names():file_list.add_item(name)
 if action=="manage":
  var h:=HBoxContainer.new();v.add_child(h)
  add_button(h,"Rename",func():file_name_dialog("rename"))
  add_button(h,"Duplicate",func():file_name_dialog("duplicate"))
  add_button(h,"Delete",delete_file_prompt)
  window.get_ok_button().text="Close"
 window.confirmed.connect(func():
  if action!="load":return
  var indexes:=file_list.get_selected_items()
  if indexes.is_empty():return
  var name:=file_list.get_item_text(indexes[0]);var error:String=model.load_named(name)
  if error.is_empty():name_edit.text=str(model.data.get("title",name));selection.clear();refresh();status.text="Loaded "+name
  else:status.text=error)
 window.close_requested.connect(window.queue_free);window.popup_centered()
func file_name_dialog(action:String)->void:
 var indexes:=file_list.get_selected_items()
 if indexes.is_empty():status.text="Choose a file first.";return
 var source:=file_list.get_item_text(indexes[0]);var d:=ConfirmationDialog.new();d.title=action.capitalize()+" custom level";add_child(d)
 var field:=LineEdit.new();field.text=source+"_copy";field.custom_minimum_size.x=280;d.add_child(field)
 d.confirmed.connect(func():
  var dest:String=model.safe_name(field.text)
  if dest.is_empty() or FileAccess.file_exists(Model.DIRECTORY+"/"+dest+".json"):status.text="Name is empty or already exists.";return
  var old:=ProjectSettings.globalize_path(Model.DIRECTORY+"/"+source+".json");var new:=ProjectSettings.globalize_path(Model.DIRECTORY+"/"+dest+".json")
  var err:=DirAccess.rename_absolute(old,new) if action=="rename" else DirAccess.copy_absolute(old,new)
  if err==OK:
   if action=="rename" and model.filename==source:model.filename=dest
   status.text=action.capitalize()+"d "+dest;window.hide()
  else:status.text="File operation failed.")
 d.popup_centered()
func delete_file_prompt()->void:
 var indexes:=file_list.get_selected_items()
 if indexes.is_empty():status.text="Choose a file first.";return
 var name:=file_list.get_item_text(indexes[0]);var d:=ConfirmationDialog.new();d.title="Delete custom level?";d.dialog_text="Permanently delete "+name+"?";add_child(d)
 d.confirmed.connect(func():
  var error:=DirAccess.remove_absolute(ProjectSettings.globalize_path(Model.DIRECTORY+"/"+name+".json"))
  if error==OK:
   if model.filename==name:model.filename=""
   status.text="Deleted "+name;window.hide()
  else:status.text="Could not delete file.")
 d.popup_centered()
func show_help()->void:
 var d:=AcceptDialog.new();d.title="Level editor help";d.dialog_text="Select a tool, then click the canvas. Drag rectangles to create them.\nSelect and drag to move; drag a rectangle's bottom-right corner to resize. Shift-click adds to selection.\nRope/link: click two objects. Sliding Joint: click a link, then a different object. Motorized Pivot: click center, first arm, second arm. Add links to hold the arm lengths. Connect: click a plate/switch, then a door/fan/rotor.\nWheel or trackpad pinch zooms; middle-drag or Space-drag pans.\nDelete removes; Cmd/Ctrl+Z undo; Shift+Cmd/Ctrl+Z redo; Cmd/Ctrl+D duplicates. Esc cancels.\nRefresh lengths updates selected ropes/links and connections attached to selected objects using their current endpoint distance.\nRocket Engine: standalone points up. The first rigid link auto-mounts; choose or clear Mount in the inspector. Drag the orange arrow tip to aim. F/G rotate thrust; Z/X change throttle; C balances vertical force; V resets throttle.\nMagnetic marks cargo. A Magnet attracts or repels it; Z/X change power, B switches mode, V resets. Select a magnet to see its range.\nAutomatic on a Motorized Pivot drives continuous rotation; Q/E change signed target speed. Invert rotation direction reverses motor output. Passive and Automatic exclude each other.\nRamp: drag between endpoints; drag its handles to adjust the slope. Death Pit: draw a rectangle; pits crossing the floor cut a gap.\nPlaytest uses real physics; L breaks attached breakable connections; P unsticks selected sticky objects; return restores the unsimulated design.\nDensity, thickness and custom boundaries are unavailable in the current editor.";add_child(d);d.popup_centered()
func start_playtest()->void:
 var error:String=model.validation(model.data,true)
 if not error.is_empty():status.text=error;return
 playtest=Playtest.new();playtest.design=model.data.duplicate(true);playtest.returned.connect(end_playtest)
 get_parent().add_child(playtest);hide();playtest.start()
func end_playtest()->void:
 playtest.queue_free();playtest=null;show();refresh();status.text="Returned to the unchanged editor design."
