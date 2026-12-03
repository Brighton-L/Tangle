extends RefCounted

const Levels = preload("res://scripts/levels.gd")
const AdjustableBuoyancy = preload("res://scripts/adjustable_buoyancy.gd")
const RocketEngine = preload("res://scripts/rocket_engine.gd")
const Magnet = preload("res://scripts/magnet.gd")
const DIRECTORY := "user://custom_levels"
const VERSION := 1
var data: Dictionary = blank()
var undo_stack: Array = []
var redo_stack: Array = []
var filename := ""
var saved_title := ""
var directory := DIRECTORY

static func blank() -> Dictionary:
 return {"title":"Untitled", "description":"Custom level", "hint":"", "preset":"Snappy", "bodies":[], "ropes":[], "links":[], "sliding_joints":[], "pivots":[], "walls":[], "ramps":[], "death_pits":[], "adhesives":[], "fans":[], "gravity_zones":[], "moving_walls":[], "goal":[], "mechanisms":{"plates":[],"switches":[],"doors":[],"gates":[],"bindings":[]}}

func checkpoint() -> void:
 undo_stack.append(data.duplicate(true))
 if undo_stack.size()>100: undo_stack.pop_front()
 redo_stack.clear()

func undo() -> void:
 if undo_stack.is_empty(): return
 redo_stack.append(data.duplicate(true)); data=undo_stack.pop_back()

func redo() -> void:
 if redo_stack.is_empty(): return
 undo_stack.append(data.duplicate(true)); data=redo_stack.pop_back()

func reset() -> void:
 data=blank(); filename=""; saved_title=""; undo_stack.clear(); redo_stack.clear()

func normalize(level: Dictionary) -> Dictionary:
 var result:=blank()
 result.merge(level.duplicate(true),true)
 result.preset="Snappy"
 for key in ["bodies","ropes","links","sliding_joints","pivots","walls","ramps","death_pits","adhesives","fans","gravity_zones","moving_walls"]:
  if not result.get(key) is Array: result[key]=[]
 if not result.get("mechanisms") is Dictionary: result.mechanisms={}
 for key in ["plates","switches","doors","gates","bindings"]:
  if not result.mechanisms.get(key) is Array: result.mechanisms[key]=[]
 for body in result.bodies:
  if body is Dictionary and body.get("sticky",false) and not body.has("sticky_strength_version") and is_equal_approx(float(body.get("sticky_strength",0.0)),2000.0):
   body.sticky_strength=50000.0;body.sticky_strength_version=2
 for pivot in result.pivots:
  if pivot is Dictionary and not pivot.has("torque_version") and is_equal_approx(float(pivot.get("torque",0.0)),20000.0):
   pivot.torque=1000000.0;pivot.torque_version=2
 return result

func validation(level: Variant, playable := false) -> String:
 if not level is Dictionary: return "Level must be an object."
 for key in ["bodies","ropes"]:
  if not level.get(key) is Array: return "Missing or invalid " + key
 if level.bodies.size()>300 or level.ropes.size()>400: return "Level is too large."
 var targets:=0
 for body_index in level.bodies.size():
  var body:Variant=level.bodies[body_index]
  if not body is Dictionary or not pair(body.get("p")): return "Invalid object position."
  if body.has("cap") and not body.cap is bool:return "Invalid connection cap flag."
  if body.has("light") and not body.light is bool:return "Invalid light object flag."
  if body.get("fixed",false) and body.get("target",false): return "Target must be movable."
  if body.get("target",false): targets+=1
  if not number(body.get("r",8)) or not number(body.get("mass",1)) or float(body.get("r",8))<=0 or float(body.get("mass",1))<=0: return "Objects need a positive radius and mass."
  for field in ["gravity_scale","buoyancy","sticky_strength","velocity_x","velocity_y"]:
   if body.has(field) and not number(body[field]):return "Invalid object property: "+field
  if body.has("adjustable_buoyancy") and not body.adjustable_buoyancy is bool:return "Invalid adjustable buoyancy flag."
  if body.get("adjustable_buoyancy",false):
   if body.get("fixed",false) or body.get("cap",false) or body.has("rotor"):return "Fixed objects and caps cannot adjust buoyancy."
   var base:Variant=body.get("buoyancy",1000.0)
   if not number(base) or float(base)<=0.0 or float(base)>5000.0:return "Adjustable buoyancy base must be between 0 and 5000."
   for field in ["buoyancy_start","buoyancy_min","buoyancy_max","buoyancy_speed"]:
    if not number(body.get(field)):return "Invalid adjustable buoyancy setting: "+field
   if body.buoyancy_min<0.0 or body.buoyancy_max>AdjustableBuoyancy.MAX_PERCENT or body.buoyancy_min>body.buoyancy_max or body.buoyancy_start<body.buoyancy_min or body.buoyancy_start>body.buoyancy_max or body.buoyancy_speed<=0.0 or body.buoyancy_speed>AdjustableBuoyancy.MAX_SPEED:return "Adjustable buoyancy limits or speed are invalid."
  if body.has("rocket") and not body.rocket is bool:return "Invalid rocket flag."
  if body.get("rocket",false):
   if body.get("fixed",false) or body.get("cap",false) or body.has("rotor"):return "Rocket engine must be movable."
   for field in ["thrust_max","throttle_start","throttle_min","throttle_max","throttle_speed"]:
    if not number(body.get(field)):return "Invalid rocket setting: "+field
   for field in ["thrust_angle_offset","thrust_start_angle","thrust_rotation_speed","thrust_reference","thrust_mount_link"]:
    if body.has(field) and not number(body[field]):return "Invalid rocket setting: "+field
   if float(body.get("thrust_rotation_speed",RocketEngine.DEFAULT_ROTATION_SPEED))<=0.0 or float(body.get("thrust_rotation_speed",RocketEngine.DEFAULT_ROTATION_SPEED))>TAU*10.0:return "Rocket rotation speed is invalid."
   if float(body.thrust_max)<=0.0 or float(body.thrust_max)>RocketEngine.MAX_THRUST or float(body.throttle_min)<0.0 or float(body.throttle_max)>RocketEngine.MAX_PERCENT or float(body.throttle_min)>float(body.throttle_max) or float(body.throttle_start)<float(body.throttle_min) or float(body.throttle_start)>float(body.throttle_max) or float(body.throttle_speed)<=0.0 or float(body.throttle_speed)>RocketEngine.MAX_SPEED:return "Rocket thrust or throttle limits are invalid."
   var reference:int=int(body.get("thrust_reference",-1))
   if float(reference)!=float(body.get("thrust_reference",-1)) or reference < -1 or reference>=level.bodies.size() or reference==body_index:return "Invalid rocket orientation reference."
   if reference>=0:
    if not level.bodies[reference] is Dictionary or not pair(level.bodies[reference].get("p")):return "Invalid rocket orientation reference."
   var mount:int=int(body.get("thrust_mount_link",-1))
   if float(mount)!=float(body.get("thrust_mount_link",-1)) or mount < -1 or mount>=level.get("links",[]).size():return "Invalid rocket mounting link."
   if mount>=0:
    var link:Dictionary=level.links[mount]
    if int(link.a)!=body_index and int(link.b)!=body_index:return "Rocket mount must touch engine."
  if body.has("magnetic") and not body.magnetic is bool:return "Invalid Magnetic modifier."
  if body.get("magnetic",false) and body.get("cap",false):return "Connection Caps cannot be magnetic."
  if body.has("magnet") and not body.magnet is bool:return "Invalid Magnet type."
  if body.get("magnet",false):
   if body.get("fixed",false) or body.get("cap",false) or body.has("rotor"):return "Magnet must be movable."
   for field in ["magnet_force","magnet_range","magnet_start","magnet_min","magnet_max","magnet_speed"]:
    if not number(body.get(field)):return "Invalid magnet setting: "+field
   if body.has("magnet_repulse") and not body.magnet_repulse is bool:return "Invalid magnet mode."
   if body.magnet_force<=0.0 or body.magnet_force>Magnet.MAX_FORCE or body.magnet_range<=0.0 or body.magnet_range>Magnet.MAX_RANGE or body.magnet_min<0.0 or body.magnet_max>100.0 or body.magnet_min>body.magnet_max or body.magnet_start<body.magnet_min or body.magnet_start>body.magnet_max or body.magnet_speed<=0.0 or body.magnet_speed>2000.0:return "Magnet force, range or power limits are invalid."
  if body.has("rail") and (not body.rail is Array or body.rail.size()!=2 or not pair(body.rail[0]) or not pair(body.rail[1])):return "Invalid track."
  if body.has("rotor"):
   var rotor:Variant=body.rotor
   if not rotor is Dictionary or not pair(rotor.get("center")) or not number(rotor.get("radius")) or float(rotor.radius)<=0 or not number(rotor.get("speed",1)) or not number(rotor.get("phase",0)):return "Invalid rotor."
 for key in ["ropes","links"]:
  var connections:Variant=level.get(key,[])
  if not connections is Array: return "Invalid connections."
  for rope in connections:
   if not rope is Dictionary or not rope.has("a") or not rope.has("b"): return "Invalid connection."
   if not number(rope.a) or not number(rope.b): return "Invalid connection endpoint."
   if int(rope.a)!=rope.a or int(rope.b)!=rope.b or rope.a<0 or rope.b<0 or rope.a>=level.bodies.size() or rope.b>=level.bodies.size() or rope.a==rope.b: return "Connection has invalid endpoints."
   if key=="ropes" and (not number(rope.get("length")) or not number(rope.get("min")) or not number(rope.get("max")) or float(rope.min)<=0 or float(rope.max)<float(rope.min) or float(rope.length)<float(rope.min) or float(rope.length)>float(rope.max) or float(rope.max)>3000): return "Invalid rope lengths."
   if key=="links" and (not number(rope.get("length")) or float(rope.get("length",0))<=0): return "Invalid link length."
   if key=="links" and rope.has("modifiers"):
    if not rope.modifiers is Array:return "Invalid link modifiers."
    for modifier in rope.modifiers:
     if not modifier in ["breakable","extendable","stationary","sliding","collide_with_objects","passive"]:return "Unknown link modifier."
    if rope.modifiers.has("passive") and not rope.modifiers.has("extendable"):return "Passive requires Extendable."
    if rope.modifiers.has("extendable"):
     for field in ["min","max","speed","force"]:
      if not number(rope.get(field)) or float(rope[field])<=0:return "Invalid link motor settings."
     if rope.min>rope.length or rope.length>rope.max:return "Link length is outside travel limits."
    if rope.modifiers.has("stationary") and (not pair(rope.get("offset")) or Vector2(rope.offset[0],rope.offset[1]).length()<0.001):return "Invalid stationary offset."
   if key=="links" and rope.has("type") and not rope.type in ["actuator","stationary"]: return "Unsupported link type."
   if key=="links" and rope.get("type","")=="actuator":
    for field in ["min","max","speed","force"]:
     if not number(rope.get(field)) or float(rope[field])<=0: return "Actuator limits, speed and force must be positive."
    if rope.min>rope.length or rope.length>rope.max: return "Actuator initial length must be within its limits."
   if key=="links" and rope.get("type","")=="stationary":
    if not pair(rope.get("offset")) or Vector2(rope.offset[0],rope.offset[1]).length()<0.001: return "Invalid stationary link offset."
    if rope.get("breakable",false) and not rope.has("modifiers"):return "Stationary links cannot be breakable."
   if key=="links" and rope.has("breakable") and not rope.breakable is bool: return "Invalid link breakable flag."
   if key=="ropes":
    if not rope.get("type","ordinary") in ["ordinary","elastic","breakable"]:return "Unsupported rope type."
    for field in ["reel_speed","reel_force","compliance","break_force","break_delay"]:
     if rope.has(field) and (not number(rope[field]) or rope[field]<0):return "Invalid rope property: "+field
 var joints:Variant=level.get("sliding_joints",[])
 if not joints is Array:return "Invalid sliding joints."
 for joint in joints:
  if not joint is Dictionary or not number(joint.get("guide")) or not number(joint.get("body")):return "Invalid sliding joint."
  if int(joint.guide)!=joint.guide or int(joint.body)!=joint.body or joint.guide<0 or joint.guide>=level.get("links",[]).size() or joint.body<0 or joint.body>=level.bodies.size():return "Invalid sliding joint reference."
  var guide:Dictionary=level.links[int(joint.guide)]
  if int(joint.body)==int(guide.a) or int(joint.body)==int(guide.b):return "A slider must be distinct from the guide endpoints."
 var pivots:Variant=level.get("pivots",[])
 if not pivots is Array or pivots.size()>200:return "Invalid motorized pivots."
 for pivot in pivots:
  if not pivot is Dictionary:return "Invalid motorized pivot."
  for endpoint in ["a","p","b"]:
   if not number(pivot.get(endpoint)) or int(pivot[endpoint])!=pivot[endpoint] or int(pivot[endpoint])<0 or int(pivot[endpoint])>=level.bodies.size():return "Invalid pivot endpoint."
  if pivot.a==pivot.p or pivot.b==pivot.p or pivot.a==pivot.b:return "Pivot needs three distinct objects."
  var center:Vector2=Vector2(level.bodies[int(pivot.p)].p[0],level.bodies[int(pivot.p)].p[1])
  for endpoint in ["a","b"]:
   var arm:Vector2=Vector2(level.bodies[int(pivot[endpoint])].p[0],level.bodies[int(pivot[endpoint])].p[1])-center
   if arm.length_squared()<1.0:return "Pivot arms must have length."
  for field in ["angle","speed","torque","min","max"]:
   if not number(pivot.get(field)):return "Invalid pivot setting: "+field
  if float(pivot.speed)<=0 or float(pivot.torque)<=0 or float(pivot.min)>float(pivot.max):return "Invalid pivot motor or angle limits."
  for field in ["limits","passive","breakable"]:
   if not pivot.get(field) is bool:return "Invalid pivot option: "+field
  if pivot.has("invert_rotation") and not pivot.invert_rotation is bool:return "Invalid pivot inversion option."
  if pivot.has("automatic") and not pivot.automatic is bool:return "Invalid Automatic pivot option."
  if pivot.get("automatic",false):
   if pivot.passive:return "Automatic and Passive cannot both be enabled."
   for field in ["rotation_start","rotation_cw_max","rotation_ccw_max","rotation_accel"]:
    if not number(pivot.get(field)):return "Invalid automatic pivot setting: "+field
   if pivot.rotation_cw_max<=0.0 or pivot.rotation_ccw_max<=0.0 or pivot.rotation_accel<=0.0 or pivot.rotation_start < -pivot.rotation_ccw_max or pivot.rotation_start>pivot.rotation_cw_max:return "Automatic pivot speed limits are invalid."
 for key in ["walls","death_pits","adhesives","fans","gravity_zones","moving_walls"]:
  var items:Variant=level.get(key,[])
  if not items is Array: return "Invalid " + key
  for item in items:
   var rect:Variant=item if key in ["walls","death_pits","adhesives"] else item.get("rect") if item is Dictionary else null
   if not rect is Array or rect.size()!=4: return "Invalid " + key + " rectangle."
   for n in rect:
    if not number(n): return "Invalid rectangle values."
   if rect[2]<=0 or rect[3]<=0: return "Rectangles need positive size."
   if key=="fans" and not pair(item.get("force")): return "Invalid fan force."
   if key=="gravity_zones" and not pair(item.get("gravity")): return "Invalid gravity vector."
   if key=="moving_walls" and (not pair(item.get("offset")) or not number(item.get("speed",0.25))): return "Invalid moving wall path."
 var ramps:Variant=level.get("ramps",[])
 if not ramps is Array:return "Invalid ramps."
 for ramp in ramps:
  if not ramp is Dictionary or not pair(ramp.get("a")) or not pair(ramp.get("b")):return "Invalid ramp endpoints."
  if absf(float(ramp.a[0])-float(ramp.b[0]))<1 or absf(float(ramp.a[1])-float(ramp.b[1]))<1:return "Ramp needs distinct horizontal and vertical endpoints."
 var goal:Variant=level.get("goal",[])
 if not goal is Array or (not goal.is_empty() and (goal.size()!=3 or not pair([goal[0],goal[1]]) or not (goal[2] is float or goal[2] is int) or goal[2]<=0)): return "Invalid goal."
 if targets>1: return "Only one target is allowed."
 if playable and targets!=1:return "Place exactly one target."
 if playable and goal.is_empty():return "Place a goal."
 var mechanisms:Variant=level.get("mechanisms",{})
 if not mechanisms is Dictionary:return "Invalid mechanisms."
 for kind in ["plates","switches","doors","gates"]:
  var collection:Variant=mechanisms.get(kind,[])
  if not collection is Array:return "Invalid mechanism list."
  for item in collection:
   if not item is Dictionary or not rectangle(item.get("rect")):return "Invalid mechanism rectangle."
   if kind!="gates" and not item.get("id") is String:return "Mechanism needs an ID."
   if kind=="plates" and not number(item.get("threshold",1)):return "Invalid plate threshold."
   if kind=="switches" and not item.get("mode","toggle") is String:return "Invalid switch mode."
   if kind=="doors" and (not pair(item.get("offset")) or not item.get("source","") is String or not number(item.get("speed",100))):return "Invalid door."
   if kind=="gates" and not pair(item.get("direction")):return "Invalid gate direction."
 for kind in ["bindings","logic","timers"]:
  var collection:Variant=mechanisms.get(kind,[])
  if not collection is Array:return "Invalid mechanism configuration."
  for item in collection:
   if not item is Dictionary:return "Invalid mechanism configuration item."
   if kind=="bindings":
    if not item.get("source","") is String or not item.get("kind","") is String or not number(item.get("index")) or int(item.index)!=item.index or item.index<0:return "Invalid binding."
    if item.kind=="fan" and item.index>=level.get("fans",[]).size():return "Invalid fan binding."
    if item.kind=="rotor" and (item.index>=level.bodies.size() or not level.bodies[int(item.index)].has("rotor")):return "Invalid rotor binding."
   if kind=="logic" and (not item.get("id") is String or not item.get("sources",[]) is Array):return "Invalid logic."
   if kind=="timers" and (not item.get("id") is String or not item.get("source") is String or not number(item.get("delay",0)) or not number(item.get("duration",3))):return "Invalid timer."
 return ""

static func number(v:Variant)->bool:
 return (v is int or v is float) and is_finite(float(v))
static func rectangle(v:Variant)->bool:
 if not v is Array or v.size()!=4:return false
 for n in v:
  if not number(n):return false
 return v[2]>0 and v[3]>0
static func pair(v: Variant) -> bool:
 return v is Array and v.size()==2 and number(v[0]) and number(v[1])

func safe_name(value: String) -> String:
 var s:=""
 for c in value.strip_edges():
  if c.is_valid_identifier() or c in "0123456789 -_": s+=c
 s=s.strip_edges().replace(" ","_")
 return s.left(60)

func save_as(name: String) -> String:
 var error:=validation(data)
 if error!="":return error
 var clean:=safe_name(name)
 if clean.is_empty():return "Enter a name using letters, numbers, spaces, - or _."
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
 var path:=directory+"/"+clean+".json"
 var f:=FileAccess.open(path,FileAccess.WRITE)
 if not f:return "Could not write the level."
 f.store_string(JSON.stringify({"format":"tangle-custom-level","version":VERSION,"level":data},"  "))
 f.close();filename=clean; saved_title=str(data.get("title",""))
 return ""

func load_named(name: String) -> String:
 var clean:=safe_name(name)
 if clean!=name or clean.is_empty():return "Invalid file name."
 var path:=directory+"/"+clean+".json"
 var f:=FileAccess.open(path,FileAccess.READ)
 if not f:return "Could not open level."
 if f.get_length()>2_000_000:return "Level file is too large."
 var json:=JSON.new()
 if json.parse(f.get_as_text())!=OK:return "Invalid JSON at line %d." % json.get_error_line()
 var wrapper:Variant=json.data
 if not wrapper is Dictionary or wrapper.get("format")!="tangle-custom-level" or wrapper.get("version")!=VERSION:return "Unsupported level format or version."
 var raw:Variant=wrapper.get("level")
 var error:=validation(raw)
 if error!="":return error
 data=normalize(raw);filename=clean;saved_title=str(data.get("title",""));undo_stack.clear();redo_stack.clear()
 return ""

func names() -> Array:
 var result:Array=[]
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
 var dir:=DirAccess.open(directory)
 if dir:
  dir.list_dir_begin()
  var f:=dir.get_next()
  while not f.is_empty():
   if not dir.current_is_dir() and f.ends_with(".json"):result.append(f.trim_suffix(".json"))
   f=dir.get_next()
 result.sort();return result

# A pivot cannot rotate an entire assembly when both references are held in
# that same rigid assembly. Ignore the center so the warning stays local.
func pivot_references_share_rigid_arm(pivot:Dictionary)->bool:
 var center:int=int(pivot.p)
 var goal:int=int(pivot.b)
 var pending:Array=[int(pivot.a)]
 var visited:Dictionary={}
 while not pending.is_empty():
  var current:int=pending.pop_back()
  if current==goal:return true
  if visited.has(current):continue
  visited[current]=true
  for link in data.get("links",[]):
   var modifiers:Array=link.get("modifiers",[])
   if modifiers.has("extendable") or link.get("type","")=="actuator":continue
   var a:int=int(link.a);var b:int=int(link.b)
   if a==center or b==center:continue
   if a==current and not visited.has(b):pending.append(b)
   elif b==current and not visited.has(a):pending.append(a)
 return false

func remove_bodies(indices: Array) -> void:
 indices.sort();indices.reverse()
 for index in indices:
  var link_map:={}
  var next_link:=0
  for li in data.links.size():
   var link:Dictionary=data.links[li]
   if int(link.a)!=index and int(link.b)!=index:link_map[li]=next_link;next_link+=1
  for engine in data.bodies:
   if not engine.get("rocket",false):continue
   var mount:int=int(engine.get("thrust_mount_link",-1))
   if mount>=0:
    if link_map.has(mount):engine.thrust_mount_link=link_map[mount]
    else:
     var engine_index:int=data.bodies.find(engine)
     if engine_index>=0:RocketEngine.set_definition_mount(data.bodies,data.links,engine_index,-1)
  var joints_kept:Array=[]
  for joint in data.sliding_joints:
   if int(joint.body)==index or not link_map.has(int(joint.guide)):continue
   var copy:Dictionary=joint.duplicate(true);copy.guide=link_map[int(joint.guide)]
   if int(copy.body)>index:copy.body-=1
   joints_kept.append(copy)
  data.sliding_joints=joints_kept
  var pivots_kept:Array=[]
  for pivot in data.pivots:
   if int(pivot.a)==index or int(pivot.p)==index or int(pivot.b)==index:continue
   var copy:Dictionary=pivot.duplicate(true)
   for endpoint in ["a","p","b"]:
    if int(copy[endpoint])>index:copy[endpoint]-=1
   pivots_kept.append(copy)
  data.pivots=pivots_kept
  for key in ["ropes","links"]:
   var kept:Array=[]
   for connection in data[key]:
    if int(connection.a)==index or int(connection.b)==index:continue
    var copy:Dictionary=connection.duplicate(true)
    if int(copy.a)>index:copy.a-=1
    if int(copy.b)>index:copy.b-=1
    kept.append(copy)
   data[key]=kept
  var kept_bindings:Array=[]
  for binding in data.mechanisms.get("bindings",[]):
   var copy:Dictionary=binding.duplicate(true)
   if copy.get("kind","")=="rotor":
    if int(copy.get("index",-1))==index:continue
    if int(copy.get("index",-1))>index:copy.index-=1
   kept_bindings.append(copy)
  data.mechanisms.bindings=kept_bindings
  data.bodies.remove_at(index)
  for body in data.bodies:
   if not body.get("rocket",false):continue
   var reference:int=int(body.get("thrust_reference",-1))
   if reference==index:body.thrust_reference=-1
   elif reference>index:body.thrust_reference=reference-1
