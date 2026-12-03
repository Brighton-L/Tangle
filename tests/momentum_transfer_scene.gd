extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/momentum_transfer_candidate.json"))
 for mode in ["intended", "held_D"]:
  var g=load("res://scenes/physics_prototypes.tscn").instantiate()
  root.add_child(g)
  g.set_physics_process(false)
  g.world=W.new();g.world.set_preset(d.preset)
  g.target=L.populate(g.world,d);g.prototype_data=d
  g.goal=Rect2(d.goal[0]-d.goal[2],d.goal[1]-d.goal[2],d.goal[2]*2,d.goal[2]*2)
  g.won=false;g.goal_time=0;g.selected_bodies.clear()
  g.select_at(g.world.bodies[1].p)
  Input.action_press("ui_right")
  var collision:=false
  for tick in 960:
   if mode=="intended" and tick==30:Input.action_release("ui_right")
   g._physics_process(1.0/120)
   var blue:Dictionary=g.world.bodies[1];var gold:Dictionary=g.world.bodies[g.target]
   if blue.p.distance_to(gold.p)<blue.r+gold.r+1:collision=true
   if g.won:
    print(mode," completed at ",tick/120.0," blue contact=",collision," gold=",gold.p)
    break
  if not g.won:print(mode," did not complete in 8 s")
  Input.action_release("ui_right")
  g.free()
 quit()
