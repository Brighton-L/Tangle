extends SceneTree
var failures:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var e=load("res://scenes/level_editor.tscn").instantiate();root.add_child(e);await process_frame
 var original:Dictionary=e.model.Levels.all()[7].duplicate(true)
 e.model.data=e.model.normalize(original);e.model.data.hint="Unsaved change"
 var before:=JSON.stringify(e.model.data)
 var progress=root.get_node("Progress");var completed:Array=progress.completed.duplicate();var awards:Array=progress.achievements.duplicate()
 e.start_playtest();var g=e.playtest
 check(g!=null and g.target==1,"Sideways copy starts playtest")
 if g:
  g.set_physics_process(false);g.select_at(g.world.bodies[g.target].p);Input.action_press("ui_up")
  for tick in 240:
   if tick==12:Input.action_release("ui_up")
   g._physics_process(1.0/120)
   if g.won:break
  Input.action_release("ui_up")
  check(g.won,"actual controls reach Sideways goal")
  g.reset_level();check(not g.won and g.world.bodies[g.target].p.distance_to(Vector2(300,300))<0.01,"playtest reset restores initial position")
  e.end_playtest()
 check(JSON.stringify(e.model.data)==before,"unsaved design unchanged after testing")
 check(progress.completed==completed and progress.achievements==awards,"playtest leaves progress and achievements unchanged")
 check(JSON.stringify(e.model.Levels.all()[7])==JSON.stringify(original),"campaign source unchanged")
 print("RESULT failures=",failures);quit(1 if failures else 0)
