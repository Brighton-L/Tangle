extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 for which in ["ramp","deflector"]:
  var path="res://tests/fixtures/traveling_ramp_candidate.json" if which=="ramp" else "res://tests/fixtures/rope_deflector_candidate.json"
  var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
  for mode in ["intended", "shortcut"]:
   var g=load("res://scenes/physics_prototypes.tscn").instantiate()
   root.add_child(g)
   g.set_physics_process(false)
   g.world=W.new()
   g.world.set_preset(d.preset)
   g.target=L.populate(g.world,d)
   g.prototype_data=d
   g.goal=Rect2(d.goal[0]-d.goal[2],d.goal[1]-d.goal[2],2*d.goal[2],2*d.goal[2])
   g.won=false;g.goal_time=0.0
   g.selected_bodies.clear()
   if mode=="shortcut":
    g.select_at(g.world.bodies[1].p)
    g.select_at(g.world.bodies[g.target].p,true)
    Input.action_press("ui_up" if which=="ramp" else "ui_down")
    Input.action_press("ui_left" if which=="ramp" else "ui_right")
   for tick in 960:
    if mode=="intended":
     if which=="ramp" and tick==120:
      g.select_at(g.world.bodies[1].p);Input.action_press("ui_up")
     if which=="ramp" and tick==480:Input.action_release("ui_up")
     if which=="deflector" and tick==0:
      g.select_at(g.world.bodies[1].p);Input.action_press("ui_down")
     if which=="deflector" and tick==180:
      Input.action_release("ui_down");g.select_at(g.world.bodies[g.target].p);Input.action_press("ui_right")
     if which=="deflector" and tick==240:Input.action_release("ui_right")
    g._physics_process(1.0/120)
    if g.won:
     print(which," ",mode," scene COMPLETED at ",tick/120.0," gold=",g.world.bodies[g.target].p," selected=",g.selected_bodies)
     break
   if not g.won:print(which," ",mode," scene FAILED gold=",g.world.bodies[g.target].p)
   for action in ["ui_up","ui_down","ui_left","ui_right"]:Input.action_release(action)
   g.free()
 quit()
