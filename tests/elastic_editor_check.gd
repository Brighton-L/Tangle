extends SceneTree
var failures:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.place("Anchor",Vector2(200,200));editor.place("Target",Vector2(300,200));editor.place("Goal",Vector2(700,200))
 editor.tool="Elastic";editor.add_connection(0,1)
 editor.model.data.gravity_zones.append({"rect":[0,0,800,420],"gravity":[0,0]})
 var before:String=JSON.stringify(editor.model.data)
 editor.start_playtest();var game=editor.playtest;game.set_physics_process(false);game.select_at(game.world.bodies[1].p)
 var rest:float=game.world.ropes[0].length;var peak:=0.0
 Input.action_press("ui_right")
 for tick in 60:
  game._physics_process(1.0/120)
  peak=maxf(peak,game.world.bodies[0].p.distance_to(game.world.bodies[1].p))
 Input.action_release("ui_right")
 var inward:=false;var return_distance:=INF
 for tick in 120:
  game._physics_process(1.0/120)
  var b:Dictionary=game.world.bodies[1]
  return_distance=minf(return_distance,b.p.distance_to(game.world.bodies[0].p))
  if b.v.x < -20.0:inward=true
 check(game.world.ropes[0].type=="elastic","editor creates a real elastic rope")
 check(peak>rest*1.2,"elastic rope visibly stretches under normal push (peak %.1f, rest %.1f)" % [peak,rest])
 check(inward and return_distance<peak-15.0,"elastic rope pulls back after release")
 check(is_equal_approx(game.world.ropes[0].length,rest),"stretch does not change reeled rest length")
 Input.action_press("ui_up")
 for tick in 15:game._physics_process(1.0/120)
 Input.action_release("ui_up")
 check(game.world.ropes[0].length<rest-1.0,"reeling shortens the elastic rest length")
 editor.end_playtest();check(JSON.stringify(editor.model.data)==before,"playtest preserves original elastic design")
 editor.model.data.ropes[0].compliance=0.00005
 editor.start_playtest()
 check(is_equal_approx(editor.playtest.world.ropes[0].compliance,0.00005),"explicit saved compliance is preserved")
 editor.end_playtest()
 editor.model.data.ropes[0].erase("compliance")
 editor.start_playtest()
 check(is_equal_approx(editor.playtest.world.ropes[0].compliance,0.0003),"elastic rope without a setting receives the new default")
 editor.end_playtest()
 print("RESULT: %d failure(s)" % failures);quit(1 if failures else 0)
