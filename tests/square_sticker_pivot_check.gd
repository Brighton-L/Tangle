extends SceneTree
const M=preload("res://scripts/editor_model.gd")
var failures:=0
var editor
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func point(raw:Array)->Vector2:return Vector2(raw[0],raw[1])
func relative_assembly_angle(w)->float:
 return wrapf((w.bodies[6].p-w.bodies[4].p).angle()-(w.bodies[1].p-w.bodies[2].p).angle(),-PI,PI)
func play_case(data:Dictionary,action:String,steps:int)->Dictionary:
 editor.model.data=data.duplicate(true)
 editor.start_playtest();var play=editor.playtest;play.set_physics_process(false)
 var world=play.world
 var click:=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true;click.position=world.bodies[8].p;play._unhandled_input(click)
 var pivot:Dictionary=world.pivots[0]
 var start:float=world.pivot_angle(pivot.a,pivot.p,pivot.b)
 var assembly_start:float=relative_assembly_angle(world)
 Input.action_press(action)
 for i in steps:play._physics_process(1.0/120.0)
 Input.action_release(action)
 var actual:float=world.pivot_angle(pivot.a,pivot.p,pivot.b)
 var result:Dictionary={"selected":play.selected_bodies.has(8),"target":pivot.target,"actual":actual,"delta":wrapf(actual-start,-PI,PI),"assembly_delta":wrapf(relative_assembly_angle(world)-assembly_start,-PI,PI),"body4":world.bodies[4].p,"body6":world.bodies[6].p,"arm_length":world.bodies[4].p.distance_to(world.bodies[6].p)}
 var held:float=pivot.target
 for i in 60:play._physics_process(1.0/120.0)
 result.hold_error=absf(world.pivot_angle(pivot.a,pivot.p,pivot.b)-held)
 editor.end_playtest()
 return result
func run()->void:
 var source:=FileAccess.open("res://tests/fixtures/SquareStickerThingv2.json",FileAccess.READ)
 var document:Dictionary=JSON.parse_string(source.get_as_text())
 var model:=M.new();var original:Dictionary=model.normalize(document.level)
 editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.model.data=original.duplicate(true)
 check(model.validation(original,true)=="","saved SquareStickerThingv2 validates")
 check(editor.model.pivot_references_share_rigid_arm(original.pivots[0]),"saved references share one rigid sticker assembly")
 editor.selection=[{"kind":"pivots","index":0}];editor.refresh_properties();await process_frame
 var warning:=false
 for child in editor.properties.get_children():
  if child is Label and child.text.contains("Both references are linked"):warning=true
 check(warning,"editor warns about same-assembly pivot references")
 var old_e:=play_case(original,"pivot_clockwise",60)
 var old_q:=play_case(original,"pivot_counterclockwise",60)
 print("SAVED E ",old_e)
 print("SAVED Q ",old_q)
 check(old_e.selected and old_e.target>6.0 and absf(old_e.delta)<0.01,"saved level receives E but physical included angle stays fixed")
 check(old_q.selected and old_q.target< -5.0 and absf(old_q.delta)<0.01,"saved level receives Q but physical included angle stays fixed")
 var fixed:Dictionary=original.duplicate(true)
 fixed.pivots[0].a=1.0;fixed.pivots[0].b=7.0
 var center:Vector2=point(fixed.bodies[8].p)
 var a:Vector2=point(fixed.bodies[1].p)-center
 var b:Vector2=point(fixed.bodies[7].p)-center
 fixed.pivots[0].angle=atan2(a.cross(b),a.dot(b));fixed.pivots[0].speed=1.0;fixed.pivots[0].torque=1000000.0;fixed.pivots[0].torque_version=2
 editor.model.data=fixed.duplicate(true)
 check(not editor.model.pivot_references_share_rigid_arm(fixed.pivots[0]),"corrected references span chassis and sticky arm")
 var good_e:=play_case(fixed,"pivot_clockwise",120)
 var good_q:=play_case(fixed,"pivot_counterclockwise",120)
 print("CORRECTED E ",good_e)
 print("CORRECTED Q ",good_q)
 check(good_e.selected and good_e.delta>0.9 and absf(good_e.assembly_delta-good_e.delta)<0.05,"E physically rotates entire sticky assembly relative to chassis")
 check(good_q.selected and good_q.delta< -0.9 and absf(good_q.assembly_delta-good_q.delta)<0.05,"Q physically rotates entire sticky assembly relative to chassis")
 check(absf(good_e.arm_length-80.0)<0.5 and absf(good_q.arm_length-80.0)<0.5,"sticky arm remains rigid through both turns")
 check(good_e.hold_error<0.1 and good_q.hold_error<0.1,"corrected pivot holds after release")
 var copy_model:=M.new();var load_error:=copy_model.load_named("SquareStickerThingv2_PivotFixed")
 check(load_error=="" and copy_model.data.pivots[0].a==1.0 and copy_model.data.pivots[0].b==7.0,"corrected custom-level copy loads in editor")
 if load_error=="":
  var copy_e:=play_case(copy_model.data,"pivot_clockwise",120)
  check(copy_e.delta>0.9 and copy_e.assembly_delta>0.9,"saved corrected copy physically rotates during playtest")
 print("Failures: ",failures);quit(1 if failures else 0)
