extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
func _initialize()->void:
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/momentum_transfer_candidate.json"))
 for tethered in [true,false]:
  var w:=W.new();w.set_preset(d.preset);var target:=L.populate(w,d)
  if not tethered:w.ropes.clear();w.rebuild_networks()
  var hit:=false;var best_y:float=w.bodies[target].p.y
  for tick in 720:
   w.step(1.0/120,[],0,[1] if tick<30 else [],1 if tick<30 else 0)
   if w.bodies[1].p.distance_to(w.bodies[target].p)<w.bodies[1].r+w.bodies[target].r+1:hit=true
   best_y=minf(best_y,w.bodies[target].p.y)
  print("tethered=",tethered," hit=",hit," gold minimum y=",best_y," final=",w.bodies[target].p)
 quit()
