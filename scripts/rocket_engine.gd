extends RefCounted

const DEFAULT_THRUST:=3000.0
const MAX_THRUST:=20000.0
const MAX_PERCENT:=500.0
const MAX_SPEED:=2000.0
const DEFAULT_ROTATION_SPEED:=PI/2.0

static func configure(body:Dictionary,definition:Dictionary)->void:
 if not definition.get("rocket",false) or body.inv<=0.0 or body.get("cap",false):return
 body.rocket=true
 body.thrust_max=float(definition.get("thrust_max",DEFAULT_THRUST))
 body.throttle_start=float(definition.get("throttle_start",0.0))
 body.throttle_percent=body.throttle_start
 body.throttle_min=float(definition.get("throttle_min",0.0))
 body.throttle_max=float(definition.get("throttle_max",100.0))
 body.throttle_speed=float(definition.get("throttle_speed",100.0))
 body.thrust_reference=int(definition.get("thrust_reference",-1))
 body.thrust_mount_link=int(definition.get("thrust_mount_link",-1))
 body.thrust_angle_offset=float(definition.get("thrust_angle_offset",0.0))
 body.thrust_start_angle=float(definition.get("thrust_start_angle",-PI/2.0))
 body.thrust_world_angle=body.thrust_start_angle
 body.thrust_rotation_speed=float(definition.get("thrust_rotation_speed",DEFAULT_ROTATION_SPEED))

static func position(body:Dictionary)->Vector2:
 var p:Variant=body.p
 return p if p is Vector2 else Vector2(float(p[0]),float(p[1]))

static func link_angle(bodies:Array,links:Array,index:int,engine_index:int)->float:
 if index<0 or index>=links.size():return NAN
 var link:Dictionary=links[index]
 if not link.get("active",true):return NAN
 var other:int=-1
 if int(link.a)==engine_index:other=int(link.b)
 elif int(link.b)==engine_index:other=int(link.a)
 if other<0 or other>=bodies.size():return NAN
 var delta:Vector2=position(bodies[engine_index])-position(bodies[other])
 return delta.angle() if delta.length_squared()>=0.000001 else NAN

static func definition_angle(bodies:Array,links:Array,index:int)->float:
 var engine:Dictionary=bodies[index]
 var mount:int=int(engine.get("thrust_mount_link",-1))
 var angle:float=link_angle(bodies,links,mount,index)
 if is_finite(angle):return angle+float(engine.get("thrust_angle_offset",0.0))
 var reference:int=int(engine.get("thrust_reference",-1))
 if mount<0 and reference>=0 and reference<bodies.size() and reference!=index:
  var delta:Vector2=position(engine)-position(bodies[reference])
  if delta.length_squared()>=0.000001:return delta.angle()+float(engine.get("thrust_angle_offset",0.0))
 return float(engine.get("thrust_start_angle",-PI/2.0))

static func definition_direction(bodies:Array,index:int,links:Array=[])->Vector2:
 if index<0 or index>=bodies.size() or not bodies[index].get("rocket",false):return Vector2.ZERO
 return Vector2.RIGHT.rotated(definition_angle(bodies,links,index))

static func direction(bodies:Array,index:int,links:Array=[])->Vector2:
 if index<0 or index>=bodies.size():return Vector2.ZERO
 var engine:Dictionary=bodies[index]
 if not engine.get("rocket",false):return Vector2.ZERO
 var mount:int=int(engine.get("thrust_mount_link",-1))
 var angle:float=link_angle(bodies,links,mount,index)
 if is_finite(angle):engine.thrust_world_angle=angle+float(engine.get("thrust_angle_offset",0.0))
 elif mount<0:
  var reference:int=int(engine.get("thrust_reference",-1))
  if reference>=0 and reference<bodies.size() and reference!=index:
   var delta:Vector2=position(engine)-position(bodies[reference])
   if delta.length_squared()>=0.000001:engine.thrust_world_angle=delta.angle()+float(engine.get("thrust_angle_offset",0.0))
 return Vector2.RIGHT.rotated(float(engine.get("thrust_world_angle",engine.get("thrust_start_angle",-PI/2.0))))

static func force(bodies:Array,index:int,links:Array=[])->Vector2:
 var axis:=direction(bodies,index,links)
 if axis==Vector2.ZERO:return Vector2.ZERO
 var engine:Dictionary=bodies[index]
 return axis*float(engine.thrust_max)*float(engine.throttle_percent)/100.0

static func set_definition_mount(bodies:Array,links:Array,engine_index:int,mount:int,reference:int=-1)->void:
 var engine:Dictionary=bodies[engine_index]
 var old_angle:float=definition_angle(bodies,links,engine_index)
 engine.thrust_start_angle=old_angle
 engine.thrust_mount_link=mount
 engine.thrust_reference=reference
 var base:float=link_angle(bodies,links,mount,engine_index)
 if mount<0 and reference>=0 and reference<bodies.size() and reference!=engine_index:
  var delta:Vector2=position(engine)-position(bodies[reference])
  if delta.length_squared()>=0.000001:base=delta.angle()
 engine.thrust_angle_offset=old_angle-base if is_finite(base) else 0.0

static func adjust_selected(bodies:Array,selected:Array[int],direction_value:float,delta:float)->void:
 if direction_value==0.0 or delta<=0.0:return
 var seen:Dictionary={}
 for index in selected:
  if seen.has(index) or index<0 or index>=bodies.size():continue
  seen[index]=true
  var body:Dictionary=bodies[index]
  if not body.get("rocket",false) or body.inv<=0.0:continue
  body.throttle_percent=clampf(float(body.throttle_percent)+direction_value*float(body.throttle_speed)*delta,float(body.throttle_min),float(body.throttle_max))

static func rotate_selected(bodies:Array,links:Array,selected:Array[int],direction_value:float,delta:float)->void:
 if direction_value==0.0 or delta<=0.0:return
 var seen:Dictionary={}
 for index in selected:
  if seen.has(index) or index<0 or index>=bodies.size():continue
  seen[index]=true
  var body:Dictionary=bodies[index]
  if not body.get("rocket",false):continue
  var prior:float=direction(bodies,index,links).angle()
  var change:float=direction_value*float(body.get("thrust_rotation_speed",DEFAULT_ROTATION_SPEED))*delta
  var mount_angle:float=link_angle(bodies,links,int(body.get("thrust_mount_link",-1)),index)
  if is_finite(mount_angle) or (int(body.get("thrust_mount_link",-1))<0 and int(body.get("thrust_reference",-1))>=0):
   body.thrust_angle_offset=float(body.get("thrust_angle_offset",0.0))+change
  else:body.thrust_start_angle=float(body.get("thrust_start_angle",-PI/2.0))+change
  body.thrust_world_angle=prior+change

static func reset_selected(bodies:Array,selected:Array[int])->void:
 var seen:Dictionary={}
 for index in selected:
  if seen.has(index) or index<0 or index>=bodies.size():continue
  seen[index]=true
  var body:Dictionary=bodies[index]
  if body.get("rocket",false) and body.inv>0.0:body.throttle_percent=body.throttle_start
