extends SceneTree
const W=preload("res://scripts/world.gd")
const Rocket=preload("res://scripts/rocket_engine.gd")
const Magnet=preload("res://scripts/magnet.gd")
const Lift=preload("res://scripts/adjustable_buoyancy.gd")
var fails:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:fails+=1
func _initialize()->void:call_deferred("run")
func zero(w:W)->void:w.gravity_zones=[{"rect":Rect2(-10000,-10000,20000,20000),"gravity":Vector2.ZERO}]
func rocket(w:W,p:Vector2,reference:int)->int:
 var i:int=w.add_body(p,12,1,Color.WHITE)
 Rocket.configure(w.bodies[i],{"rocket":true,"thrust_max":3000,"throttle_start":50,"throttle_min":0,"throttle_max":100,"throttle_speed":100,"thrust_reference":reference,"thrust_angle_offset":0})
 return i
func magnet(w:W,p:Vector2)->int:
 var i:int=w.add_body(p,12,1,Color.WHITE)
 Magnet.configure(w.bodies[i],{"magnet":true,"magnet_force":2500,"magnet_range":180,"magnet_start":100,"magnet_min":0,"magnet_max":100,"magnet_speed":100,"magnet_repulse":false})
 return i
func finite(w:W)->bool:
 for b in w.bodies:
  if not b.p.is_finite() or not b.v.is_finite():return false
 return true
func run()->void:
 var w:=W.new();zero(w)
 var chassis:=w.add_body(Vector2(200,200),12,1,Color.WHITE)
 var reference:=w.add_cap(Vector2(280,260));var engine:=rocket(w,Vector2(280,200),reference)
 w.add_configured_link(chassis,engine,80,["extendable"],50,130,100,8750,Vector2(80,0));w.add_link(engine,reference,60)
 for i in 120:w.step(1.0/120,[],1,[engine])
 check(finite(w) and w.links[0].length>80 and Rocket.force(w.bodies,engine).length()>1000,"rocket operates on extendable arm with cap orientation")
 var slider:=W.new();zero(slider)
 var a:=slider.add_body(Vector2(100,200),8,1,Color.WHITE,true);var b:=slider.add_body(Vector2(400,200),8,1,Color.WHITE,true)
 var guide:=slider.add_link(a,b,300);reference=slider.add_cap(Vector2(160,200));engine=rocket(slider,Vector2(200,200),reference);slider.add_link(reference,engine,40);slider.add_sliding_joint(guide,engine)
 var start_x:float=slider.bodies[engine].p.x
 for i in 120:slider.step(1.0/120,[],0)
 check(finite(slider) and slider.bodies[engine].p.x>start_x+20 and absf(slider.bodies[engine].p.y-200)<3,"rocket pushes a sliding-joint vehicle along its rail")
 var detached:=W.new();zero(detached)
 reference=detached.add_cap(Vector2(200,260));engine=rocket(detached,Vector2(200,200),reference);chassis=detached.add_body(Vector2(280,200),12,1,Color.WHITE)
 detached.add_link(engine,reference,60);var breakable:=detached.add_link(engine,chassis,80,true)
 var before:Vector2=detached.bodies[engine].v;detached.break_link(breakable)
 check(detached.bodies[engine].throttle_percent==50 and detached.bodies[engine].v==before and detached.components[engine]!=detached.components[chassis],"detached rocket retains throttle and momentum")
 var machine:=W.new();zero(machine)
 chassis=machine.add_body(Vector2(150,180),12,1,Color.WHITE)
 var head:=magnet(machine,Vector2(230,180));var cargo:=machine.add_body(Vector2(300,180),12,1,Color.WHITE);machine.bodies[cargo].magnetic=true
 machine.add_configured_link(chassis,head,80,["extendable"],50,130,100,8750,Vector2(80,0))
 var start_cargo:float=machine.bodies[cargo].p.x
 for i in 120:machine.step(1.0/120,[],1,[head])
 check(finite(machine) and machine.links[0].length>80 and machine.bodies[cargo].p.x<start_cargo,"magnet on active actuator pulls loose magnetic cargo")
 var mixed:=W.new();reference=mixed.add_cap(Vector2(200,260));engine=rocket(mixed,Vector2(200,200),reference);var magnetic_source:=magnet(mixed,Vector2(300,200));var buoy:=mixed.add_body(Vector2(400,200),12,1,Color.WHITE)
 Lift.configure(mixed.bodies[buoy],{"adjustable_buoyancy":true,"buoyancy":1000,"buoyancy_start":100,"buoyancy_min":0,"buoyancy_max":500,"buoyancy_speed":100})
 var selected:Array[int]=[engine,magnetic_source,buoy]
 mixed.bodies[magnetic_source].magnet_start=50;mixed.bodies[magnetic_source].magnet_power=50
 Rocket.adjust_selected(mixed.bodies,selected,1,0.5);Magnet.adjust_selected(mixed.bodies,selected,1,0.5);Lift.adjust_selected(mixed.bodies,selected,1,0.5)
 check(mixed.bodies[engine].throttle_percent==100 and mixed.bodies[magnetic_source].magnet_power==100 and mixed.bodies[buoy].buoyancy_percent==150,"mixed rocket, magnet and buoyancy settings respond to the same X input independently")
 Rocket.reset_selected(mixed.bodies,selected);Magnet.reset_selected(mixed.bodies,selected);Lift.reset_selected(mixed.bodies,selected)
 check(mixed.bodies[engine].throttle_percent==50 and mixed.bodies[magnetic_source].magnet_power==50 and mixed.bodies[buoy].buoyancy_percent==100,"V resets each selected power type to its own start")
 print("RESULT failures=",fails);quit(1 if fails else 0)
