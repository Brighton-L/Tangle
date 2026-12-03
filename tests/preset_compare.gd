extends SceneTree
const World = preload("res://scripts/world.gd")
func _initialize() -> void:
 var failures:=0
 for name in ["Snappy","Legacy","unknown"]:
  var world:=World.new()
  world.set_preset(name)
  var ok:bool=world.preset_name=="Snappy" and world.tuning.reel_speed==200.0 and world.tuning.reel_force==8750.0 and world.tuning.push_force==700.0 and world.tuning.damping==0.9995
  print(("PASS " if ok else "FAIL ")+name+" resolves to Snappy")
  if not ok:failures+=1
 print("RESULT: %d failure(s)" % failures)
 quit(1 if failures else 0)
