extends "res://scripts/game.gd"
signal returned
var design:Dictionary={}
func _ready()->void:
 scenario="editor_playtest"
 set_physics_process(false)
func start()->void:
 reset_level();set_physics_process(true)
 var back:=Button.new();back.text="Return to Edit";back.position=Vector2(650,10);back.pressed.connect(func():returned.emit());add_child(back)
 var restart:=Button.new();restart.text="Reset";restart.position=Vector2(580,10);restart.pressed.connect(reset_level);add_child(restart)
func reset_level()->void:
 world=World.new();mechanisms=Mechanisms.new();selected_bodies.clear();active_ropes.clear();paused=false;won=false;failed=false;goal_time=0.0
 world.set_preset(design.get("preset","Snappy"));target=Levels.populate(world,design);mechanisms.configure(world,design.get("mechanisms",{}))
 var region:Array=design.goal;goal=Rect2(region[0]-region[2],region[1]-region[2],region[2]*2,region[2]*2)
 for i in design.bodies.size():
  var src:Dictionary=design.bodies[i];var body:Dictionary=world.bodies[i]
  body.gravity=float(src.get("gravity_scale",1.0));body.v=Vector2(src.get("velocity_x",0),src.get("velocity_y",0))
 for i in design.ropes.size():
  var src:Dictionary=design.ropes[i];var rope:Dictionary=world.ropes[i]
  rope.speed=float(src.get("reel_speed",rope.speed));rope.force=float(src.get("reel_force",rope.force))
func _physics_process(delta:float)->void:
 if paused or won or failed:return
 super._physics_process(delta)
 if failed:return
 var b:Dictionary=world.bodies[target]
 if b.p.distance_to(goal.get_center())<=b.r+goal.size.x*0.5:
  goal_time+=delta
  if goal_time>=0.2:won=true
 else:goal_time=0.0
 queue_redraw()
func _draw()->void:
 if world==null:return
 super._draw()
 var target_body:Dictionary=world.bodies[target]
 draw_arc(target_body.p,target_body.r+5,0,TAU,40,Color("f8e7a5"),2,true)
 draw_circle(goal.get_center(),goal.size.x*0.5,Color(0.35,0.85,0.72,0.12))
 draw_arc(goal.get_center(),goal.size.x*0.5,0,TAU,48,Color("70dfbd"),2,true)
 if won:draw_string(ThemeDB.fallback_font,Vector2(270,65),"COMPLETE — Return to Edit",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
 if paused:draw_string(ThemeDB.fallback_font,Vector2(350,65),"PAUSED",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
