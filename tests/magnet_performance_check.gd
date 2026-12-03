extends SceneTree
const W=preload("res://scripts/world.gd")
const Magnet=preload("res://scripts/magnet.gd")
func _initialize()->void:call_deferred("run")
func make_scene(magnets:int,cargo:int,ordinary:int)->W:
 var w:=W.new()
 for i in magnets:
  var index:=w.add_body(Vector2(50+(i%15)*25,50+(i/15)*25),8,1,Color.WHITE)
  Magnet.configure(w.bodies[index],{"magnet":true,"magnet_force":2500,"magnet_range":180,"magnet_start":100,"magnet_min":0,"magnet_max":100,"magnet_speed":100,"magnet_repulse":false})
 for i in cargo:
  var index:=w.add_body(Vector2(60+(i%15)*25,100+(i/15)*25),8,1,Color.WHITE)
  w.bodies[index].magnetic=true
 for i in ordinary:w.add_body(Vector2(500+(i%15)*12,50+(i/15)*12),6,1,Color.WHITE)
 return w
func measure(w:W,steps:int)->float:
 var started:int=Time.get_ticks_usec()
 for i in steps:Magnet.apply_forces(w.bodies,1.0/120)
 return float(Time.get_ticks_usec()-started)/1000.0
func run()->void:
 var one:=make_scene(1,50,0);var many:=make_scene(20,50,0);var mixed:=make_scene(20,50,100)
 var one_ms:=measure(one,240);var many_ms:=measure(many,240);var mixed_ms:=measure(mixed,240)
 print("MAGNET_BENCHMARK 240 magnetic-force passes: one magnet + 50 cargo %.2f ms (%.3f ms/pass); 20 magnets + 50 cargo %.2f ms (%.3f ms/pass); same plus 100 ordinary %.2f ms (%.3f ms/pass)" % [one_ms,one_ms/240,many_ms,many_ms/240,mixed_ms,mixed_ms/240])
 var full:=make_scene(10,30,20)
 var full_started:int=Time.get_ticks_usec()
 for i in 120:full.step(1.0/120,[],0)
 var full_ms:float=float(Time.get_ticks_usec()-full_started)/1000.0
 print("MAGNET_BENCHMARK 120 complete physics steps, 10 magnets + 30 cargo + 20 ordinary: %.2f ms (%.3f ms/step)" % [full_ms,full_ms/120])
 var baseline:=make_scene(10,30,20)
 for body in baseline.bodies:body.erase("magnet");body.erase("magnetic")
 var baseline_started:int=Time.get_ticks_usec()
 for i in 120:baseline.step(1.0/120,[],0)
 var baseline_ms:float=float(Time.get_ticks_usec()-baseline_started)/1000.0
 print("MAGNET_BENCHMARK same starting bodies without magnetic forces: %.2f ms (%.3f ms/step); trajectories differ after step 1" % [baseline_ms,baseline_ms/120])
 var finite:=true
 for w in [one,many,mixed,full,baseline]:
  for body in w.bodies:
   if not body.v.is_finite():finite=false
 print(("PASS" if finite else "FAIL")+" all benchmark velocities finite")
 quit(0 if finite else 1)
