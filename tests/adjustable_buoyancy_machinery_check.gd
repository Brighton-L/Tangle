extends SceneTree
const W=preload("res://scripts/world.gd")
const Lift=preload("res://scripts/adjustable_buoyancy.gd")
var failures:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func engine(w:W,p:Vector2)->int:
 var i:int=w.add_body(p,12,1,Color.WHITE)
 Lift.configure(w.bodies[i],{"adjustable_buoyancy":true,"buoyancy":1000,"buoyancy_start":100,"buoyancy_min":0,"buoyancy_max":500,"buoyancy_speed":100})
 return i
func advance(w:W,steps:int,selected:Array=[],reel:=0.0,pivot:=0.0)->void:
 for i in steps:w.step(1.0/120.0,[],reel,selected,0,pivot)
func finite(w:W)->bool:
 for body in w.bodies:
  if not body.p.is_finite() or not body.v.is_finite():return false
 return true
func run()->void:
 var rope:=W.new();var e:=engine(rope,Vector2(200,150));var cargo:=rope.add_body(Vector2(300,150),12,1,Color.WHITE);rope.add_rope(e,cargo,100,50,150)
 Lift.adjust_selected(rope.bodies,[e],1,1.0);advance(rope,120)
 check(finite(rope) and rope.bodies[e].buoyancy_percent==200 and rope.ropes[0].active,"adjustable engine operates with a rope and cargo")
 var rigid:=W.new();e=engine(rigid,Vector2(200,150));cargo=rigid.add_body(Vector2(280,150),12,1,Color.WHITE);rigid.add_link(e,cargo,80)
 Lift.neutral_selected(rigid,[e]);advance(rigid,120)
 check(finite(rigid) and absf(rigid.bodies[e].buoyancy_percent-140)<0.01,"rigid-linked payload weight is included")
 var active:=W.new();e=engine(active,Vector2(200,150));cargo=active.add_body(Vector2(280,150),12,1,Color.WHITE)
 active.add_configured_link(e,cargo,80,["extendable"],50,130,100,8750,Vector2(80,0));Lift.adjust_selected(active.bodies,[e],1,0.5)
 advance(active,120,[e],1)
 check(finite(active) and active.links[0].length>80 and active.bodies[e].buoyancy_percent==150,"active actuator moves while lift is adjustable")
 var passive:=W.new();e=engine(passive,Vector2(200,150));cargo=passive.add_body(Vector2(280,150),12,1,Color.WHITE)
 passive.add_configured_link(e,cargo,80,["extendable","passive"],50,130,100,8750,Vector2(80,0));Lift.adjust_selected(passive.bodies,[e],1,0.5)
 advance(passive,120,[e],1)
 check(finite(passive) and passive.links[0].length==80 and passive.bodies[e].buoyancy_percent==150,"passive actuator ignores drive while lift remains adjustable")
 var pivot:=W.new();var center:=engine(pivot,Vector2(250,160));var arm_a:=pivot.add_body(Vector2(300,160),10,1,Color.WHITE);var arm_b:=pivot.add_body(Vector2(250,230),10,1,Color.WHITE)
 pivot.add_link(center,arm_a,50);pivot.add_link(center,arm_b,70)
 pivot.add_pivot(arm_a,center,arm_b,PI/2,1,1000000,-PI,PI,false,false,false)
 Lift.adjust_selected(pivot.bodies,[center],1,0.5);advance(pivot,120,[center],0,1)
 check(finite(pivot) and pivot.bodies[center].buoyancy_percent==150 and absf(pivot.pivot_angle(arm_a,center,arm_b)-PI/2)>0.1,"motorized pivot rotates while central engine changes lift")
 var flyer:=W.new();e=engine(flyer,Vector2(250,160));Lift.neutral_selected(flyer,[e]);var unloaded:float=flyer.bodies[e].buoyancy_percent
 cargo=flyer.add_body(Vector2(330,160),12,1,Color.WHITE);flyer.add_link(e,cargo,80);Lift.neutral_selected(flyer,[e])
 var loaded:float=flyer.bodies[e].buoyancy_percent;advance(flyer,60)
 check(finite(flyer) and unloaded==70 and loaded==140,"flyer compensates for connected payload")
 flyer.bodies[e].v=Vector2.ZERO;Lift.adjust_selected(flyer.bodies,[e],-1,1.0);advance(flyer,30)
 var descent:float=flyer.bodies[e].v.y
 Lift.adjust_selected(flyer.bodies,[e],1,2.0);advance(flyer,30)
 check(finite(flyer) and descent>0 and flyer.bodies[e].v.y<descent,"lift adjustment changes descent toward ascent")
 var detached:=W.new();var first:=engine(detached,Vector2(200,150));var second:=engine(detached,Vector2(280,150));var li:=detached.add_link(first,second,80,true)
 Lift.adjust_selected(detached.bodies,[first],1,0.5);Lift.adjust_selected(detached.bodies,[second],-1,0.25)
 detached.break_link(li)
 check(detached.components[first]!=detached.components[second] and detached.bodies[first].buoyancy_percent==150 and detached.bodies[second].buoyancy_percent==75,"detached modules retain independent settings")
 print("RESULT failures=",failures);quit(1 if failures else 0)
