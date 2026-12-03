extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
func _initialize()->void:
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/momentum_transfer_candidate.json"))
 for duration in [30,60,90,120,180,240,480]:
  var w:=W.new();w.set_preset(d.preset);var target:=L.populate(w,d)
  var first_hit:=-1
  var highest:=1000.0
  for tick in 720:
   var bodies:Array=[1] if tick<duration else []
   w.step(1.0/120,[],0,bodies,1 if tick<duration else 0)
   var gold:Dictionary=w.bodies[target];var blue:Dictionary=w.bodies[1]
   highest=minf(highest,gold.p.y)
   if first_hit<0 and gold.p.distance_to(blue.p)<gold.r+blue.r+1:
    first_hit=tick
    print("duration=",duration/120.0," collision at ",tick/120.0," blue=",blue.p," velocity=",blue.v," gold=",gold.p," v=",gold.v)
   if tick in [119,239,359,479,719]:print("duration=",duration/120.0," time=",(tick+1)/120.0," blue=",blue.p," gold=",gold.p," v=",gold.v)
  print("duration=",duration/120.0," first_hit=",first_hit," min_y=",highest)
 quit()
