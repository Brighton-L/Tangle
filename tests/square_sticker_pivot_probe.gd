extends SceneTree
const M=preload("res://scripts/editor_model.gd")
const L=preload("res://scripts/levels.gd")
var editor
func _initialize()->void:call_deferred("run")
func v(a:Array)->Vector2:return Vector2(a[0],a[1])
func physical_angle(w)->float:
 var p:Dictionary=w.pivots[0]
 return w.pivot_angle(p.a,p.p,p.b)
func assembly_angle(w)->float:
 var chassis:Vector2=w.bodies[1].p-w.bodies[2].p
 var sticker:Vector2=w.bodies[6].p-w.bodies[4].p
 return wrapf(sticker.angle()-chassis.angle(),-PI,PI)
func distance(w,a:int,b:int)->float:return w.bodies[a].p.distance_to(w.bodies[b].p)
func run_case(name:String,data:Dictionary,action:String,frames:int)->void:
 editor.model.data=data.duplicate(true)
 editor.start_playtest();var play=editor.playtest;play.set_physics_process(false)
 var w=play.world
 play.select_at(w.bodies[8].p)
 var initial:float=physical_angle(w)
 var assembly_initial:float=assembly_angle(w)
 var center_initial:Vector2=w.bodies[8].p
 Input.action_press(action)
 for i in frames:play._physics_process(1.0/120.0)
 Input.action_release(action)
 var current:float=physical_angle(w)
 var assembly_current:float=assembly_angle(w)
 var max_error:=0.0
 for link in w.links:
  if link.active:max_error=maxf(max_error,absf(distance(w,link.a,link.b)-link.length))
 print(name," selected=",play.selected_bodies," target=",w.pivots[0].target," actual=",current," delta=",wrapf(current-initial,-PI,PI)," tracked=",w.pivots[0].angle," assembly_delta=",wrapf(assembly_current-assembly_initial,-PI,PI)," center_dx=",w.bodies[8].p-center_initial," max_link_error=",max_error," sticker_positions=",w.bodies[4].p," ",w.bodies[5].p," ",w.bodies[6].p)
 editor.end_playtest()
func run()->void:
 var f:=FileAccess.open("res://tests/fixtures/SquareStickerThingv2.json",FileAccess.READ)
 var raw:Dictionary=JSON.parse_string(f.get_as_text())
 var m:=M.new();var original:Dictionary=m.normalize(raw.level)
 editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 print("loaded validation=",m.validation(original,true)," pivot=",original.pivots[0])
 var diagnostic=preload("res://scripts/world.gd").new();L.populate(diagnostic,original)
 diagnostic.pivots[0].target+=1.0
 var before:float=physical_angle(diagnostic)
 diagnostic.constrain_pivots(1.0/120.0)
 var after_pivot:float=physical_angle(diagnostic)
 for pass_index in 6:diagnostic.constrain_links()
 var after_links:float=physical_angle(diagnostic)
 print("single correction before=",before," after_pivot=",after_pivot," after_links=",after_links)
 run_case("saved E 60",original,"pivot_clockwise",60)
 run_case("saved Q 60",original,"pivot_counterclockwise",60)
 var fixed:Dictionary=original.duplicate(true)
 fixed.pivots[0].a=1;fixed.pivots[0].b=7
 var center:Vector2=v(fixed.bodies[8].p)
 var a:Vector2=v(fixed.bodies[1].p)-center
 var b:Vector2=v(fixed.bodies[7].p)-center
 fixed.pivots[0].angle=atan2(a.cross(b),a.dot(b));fixed.pivots[0].speed=1.0
 run_case("rewired 100k E 120",fixed,"pivot_clockwise",120)
 run_case("rewired 100k Q 120",fixed,"pivot_counterclockwise",120)
 fixed.pivots[0].torque=1000000.0
 run_case("rewired 1m E 120",fixed,"pivot_clockwise",120)
 run_case("rewired 1m Q 120",fixed,"pivot_counterclockwise",120)
 fixed.pivots[0].speed=3.0
 run_case("rewired 1m speed3 E 120",fixed,"pivot_clockwise",120)
 fixed.pivots[0].speed=12.0
 run_case("rewired 1m speed12 E 60",fixed,"pivot_clockwise",60)
 quit()
