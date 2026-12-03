extends SceneTree
const W=preload("res://scripts/world.gd")
const Model=preload("res://scripts/editor_model.gd")
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var world:=W.new()
 check(world.preset_name=="Snappy" and world.tuning.push_force==700.0 and world.tuning.reel_speed==200.0,"new worlds default to Snappy")
 world.set_preset("Legacy")
 check(world.preset_name=="Snappy" and world.tuning.reel_force==8750.0,"older preset requests resolve to Snappy")
 var progress=root.get_node("Progress");progress.save_path="/tmp/tangle-snappy-only.json"
 var all_snappy:=true
 for i in 40:
  progress.current_level=i
  var g=load("res://scenes/main.tscn").instantiate();root.add_child(g);g.set_physics_process(false)
  all_snappy=all_snappy and g.world.preset_name=="Snappy" and g.world.tuning.push_force==700.0;g.free()
 check(all_snappy,"all 40 campaign levels use Snappy")
 var lab=load("res://scenes/fun_lab.tscn").instantiate();root.add_child(lab);lab.set_physics_process(false)
 all_snappy=true
 for i in 5:
  lab.lab_index=i;lab.reset_level();all_snappy=all_snappy and lab.world.preset_name=="Snappy"
 lab.free();check(all_snappy,"all five Fun Lab setups use Snappy")
 var exp=load("res://scenes/experimental_lab.tscn").instantiate();root.add_child(exp);exp.set_physics_process(false);all_snappy=true
 for i in 3:
  exp.experiment_index=i;exp.reset_level();all_snappy=all_snappy and exp.world.preset_name=="Snappy"
 exp.free();check(all_snappy,"all experimental lab levels use Snappy")
 var proto=load("res://scenes/physics_prototypes.tscn").instantiate();root.add_child(proto);proto.set_physics_process(false);all_snappy=true
 for i in 3:
  proto.prototype_index=i;proto.reset_level();all_snappy=all_snappy and proto.world.preset_name=="Snappy"
 proto.free();check(all_snappy,"all physics prototypes use Snappy")
 var model:=Model.new();var prior:Dictionary=model.blank();prior.preset="Legacy"
 check(model.normalize(prior).preset=="Snappy" and model.blank().preset=="Snappy","editor migrates older level preset names")
 print("RESULT: %d failure(s)" % failures);quit(1 if failures else 0)
