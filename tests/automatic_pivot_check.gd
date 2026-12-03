extends SceneTree
const W=preload("res://scripts/world.gd")
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:fails+=1
func auto(w:W,a:int,p:int,b:int,speed:=1.0,torque:=1000000.0)->int:
 var i:int=w.add_pivot(a,p,b,w.pivot_angle(a,p,b),1,torque,-PI,PI,true,false,true)
 var pivot:Dictionary=w.pivots[i];pivot.automatic=true;pivot.rotation_start=speed;pivot.rotation_speed=speed;pivot.rotation_cw_max=3.0;pivot.rotation_ccw_max=3.0;pivot.rotation_accel=1.0;pivot.measured_speed=0.0
 return i
func make_world(fixed:=true)->W:
 var w:=W.new();w.gravity_zones=[{"rect":Rect2(-10000,-10000,20000,20000),"gravity":Vector2.ZERO}]
 var p:=w.add_body(Vector2(300,220),10,1,Color.WHITE,fixed)
 var a:=w.add_cap(Vector2(250,220));var b:=w.add_cap(Vector2(300,290))
 w.add_link(p,a,50);w.add_link(p,b,70);auto(w,a,p,b)
 return w
func run()->void:
 var w:=make_world();var initial:float=w.pivot_angle(1,0,2)
 for i in 1200:
  w.step(1.0/120,[],0)
 var traveled:float=w.pivots[0].angle-initial
 check(traveled>8.0 and is_finite(w.pivots[0].measured_speed),"automatic clockwise motor travels more than one full turn (%.2f rad)" % traveled)
 check(absf(w.pivots[0].measured_speed-1.0)<0.25,"measured relative speed follows +1 rad/s target (%.2f)" % w.pivots[0].measured_speed)
 var weak:=make_world();weak.pivots[0].torque=50.0
 for i in 120:weak.step(1.0/120,[],0)
 var weak_speed:float=weak.pivots[0].measured_speed;var weak_lambda:float=absf(weak.pivots[0].lambda)
 check(weak_speed<0.2 and weak_lambda<=50.0/14400.0+0.00001,"torque 50 stalls below target (speed %.4f rad/s, impulse %.6f)" % [weak_speed,weak_lambda])
 weak.pivots[0].torque=1000000.0
 for i in 120:weak.step(1.0/120,[],0)
 check(absf(weak.pivots[0].measured_speed-1.0)<0.25,"raising torque lets loaded motor reach target")
 w=make_world();w.pivots[0].rotation_speed=-1.0
 for i in 900:w.step(1.0/120,[],0)
 check(w.pivots[0].angle-initial< -5.0 and w.pivots[0].measured_speed< -0.7,"counterclockwise motor completes substantial negative rotation")
 w=make_world();w.pivots[0].rotation_speed=0.0;w.bodies[2].v=Vector2(100,0)
 for i in 120:w.step(1.0/120,[],0)
 check(absf(w.pivots[0].measured_speed)<0.5,"zero-speed motor resists induced relative motion")
 w=make_world();w.pivots[0].rotation_speed=0.0
 for i in 240:w.step(1.0/120,[],0,[0],0,1)
 check(absf(w.pivots[0].rotation_speed-2.0)<0.02,"E increases signed speed at configured rate")
 for i in 240:w.step(1.0/120,[],0,[0],0,-1)
 check(absf(w.pivots[0].rotation_speed)<0.02,"Q decreases speed through zero")
 for i in 240:w.step(1.0/120,[],0,[0],0,-1)
 check(absf(w.pivots[0].rotation_speed+2.0)<0.02,"Q reverses into counterclockwise speed")
 for i in 240:w.step(1.0/120,[],0,[0],0,-1)
 check(absf(w.pivots[0].rotation_speed+3.0)<0.02,"counterclockwise speed limit clamps")
 w=make_world();w.pivots[0].rotation_cw_max=0.5;w.pivots[0].rotation_speed=0.0
 for i in 240:w.step(1.0/120,[],0,[0],0,1)
 check(absf(w.pivots[0].rotation_speed-0.5)<0.02,"clockwise speed limit clamps")
 var free:=make_world(false);var before_a:float=(free.bodies[1].p-free.bodies[0].p).angle();var before_b:float=(free.bodies[2].p-free.bodies[0].p).angle()
 for i in 180:free.step(1.0/120,[],0)
 var delta_a:float=wrapf((free.bodies[1].p-free.bodies[0].p).angle()-before_a,-PI,PI)
 var delta_b:float=wrapf((free.bodies[2].p-free.bodies[0].p).angle()-before_b,-PI,PI)
 check(delta_a*delta_b<0 and absf(delta_a)>0.1 and absf(delta_b)>0.1,"free motor counter-rotates both supporting arms (%.2f, %.2f rad)" % [delta_a,delta_b])
 var vehicle:=make_world(false);var x_before:float=vehicle.bodies[0].p.x
 for i in 120:vehicle.step(1.0/120,[],0,[0],1.0,0)
 check(vehicle.bodies[0].p.x>x_before+10 and vehicle.pivots[0].angle>initial+0.5,"automatic motor rotates while chassis translates")
 var two:=make_world(false);var center2:=two.add_body(Vector2(550,220),10,1,Color.WHITE);var arm2a:=two.add_cap(Vector2(500,220));var arm2b:=two.add_cap(Vector2(550,290));two.add_link(center2,arm2a,50);two.add_link(center2,arm2b,70);var second:=auto(two,arm2a,center2,arm2b,0.0)
 two.pivots[0].rotation_speed=0.0
 for i in 120:two.step(1.0/120,[],0,[0,center2],0,1)
 check(two.pivots[0].rotation_speed>0.9 and two.pivots[second].rotation_speed>0.9,"Q/E adjusts two selected automatic pivots")
 var blocked:=make_world();var lock:=blocked.add_link(1,2,Vector2(250,220).distance_to(Vector2(300,290)),true)
 for i in 300:blocked.step(1.0/120,[],0)
 var stalled:float=blocked.pivots[0].angle
 check(absf(stalled-initial)<0.1 and absf(blocked.pivots[0].measured_speed)<0.2,"closed triangle stalls without accumulating angle error")
 blocked.break_link(lock)
 for i in 240:blocked.step(1.0/120,[],0)
 check(blocked.pivots[0].angle>stalled+1.0 and absf(blocked.pivots[0].measured_speed)<3.0,"motor resumes after obstruction removed without explosive recovery")
 blocked.break_pivot(0)
 check(not blocked.pivots[0].active,"breakable automatic pivot disconnects")
 print("RESULT failures=",fails);quit(1 if fails else 0)
