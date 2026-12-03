extends SceneTree
const World=preload("res://scripts/world.gd")
const Lift=preload("res://scripts/adjustable_buoyancy.gd")
const Model=preload("res://scripts/editor_model.gd")
const Style=preload("res://scripts/object_style.gd")
var failures:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func close(a:float,b:float,tolerance:=0.02)->bool:return absf(a-b)<tolerance
func _initialize()->void:call_deferred("run")
func add(w:World,p:Vector2,mass:=1.0,base:=1000.0,start:=100.0,minimum:=0.0,maximum:=500.0)->int:
 var i:int=w.add_body(p,12,mass,Color.WHITE)
 Lift.configure(w.bodies[i],{"adjustable_buoyancy":true,"buoyancy":base,"buoyancy_start":start,"buoyancy_min":minimum,"buoyancy_max":maximum,"buoyancy_speed":100.0})
 return i
func run()->void:
 var w:=World.new();var a:=add(w,Vector2(200,200))
 var mass:float=1.0/w.bodies[a].inv;var radius:float=w.bodies[a].r
 w.bodies[a].v=Vector2(20,30)
 Lift.adjust_selected(w.bodies,[a],-1,1.0)
 check(close(w.bodies[a].buoyancy_percent,0) and close(w.bodies[a].buoyancy,0),"0% removes buoyant force")
 check(Style.runtime_color(w.bodies[a])==Style.BUOYANCY_ZERO and Style.definition_color({"adjustable_buoyancy":true,"buoyancy_start":0})==Style.BUOYANCY_ZERO,"zero-lift adjustable object is blue in game and editor")
 check(close(w.acceleration_at(w.bodies[a].p,w.bodies[a].inv,w.bodies[a].gravity,w.bodies[a].buoyancy).y,700),"zero buoyancy matches ordinary gravity")
 Lift.reset_selected(w.bodies,[a])
 check(close(w.bodies[a].buoyancy,1000) and close(w.acceleration_at(w.bodies[a].p,w.bodies[a].inv,1,w.bodies[a].buoyancy).y,-300),"100% matches existing 1000-unit buoyancy")
 check(Style.runtime_color(w.bodies[a])==Style.BUOYANT,"100% adjustable object is green")
 Lift.adjust_selected(w.bodies,[a],1,1.0)
 check(close(w.bodies[a].buoyancy_percent,200) and close(w.bodies[a].buoyancy,2000) and close(w.acceleration_at(w.bodies[a].p,w.bodies[a].inv,1,w.bodies[a].buoyancy).y,-1300),"200% doubles buoyant force")
 check(close(1.0/w.bodies[a].inv,mass) and close(w.bodies[a].r,radius) and w.bodies[a].v==Vector2(20,30),"changing lift preserves mass radius and velocity")
 Lift.adjust_selected(w.bodies,[a],1,10);check(close(w.bodies[a].buoyancy_percent,500),"maximum enforced")
 Lift.adjust_selected(w.bodies,[a],-1,10);check(close(w.bodies[a].buoyancy_percent,0),"minimum enforced")
 Lift.reset_selected(w.bodies,[a]);Lift.neutral_selected(w,[a])
 check(close(w.bodies[a].buoyancy_percent,70) and close(w.acceleration_at(w.bodies[a].p,w.bodies[a].inv,1,w.bodies[a].buoyancy).y,0),"C balances a single object's actual gravity")
 check(w.bodies[a].v==Vector2(20,30),"neutral calculation preserves momentum")
 var b:=w.add_body(Vector2(290,200),12,1,Color.WHITE);w.add_link(a,b,90,true)
 Lift.neutral_selected(w,[a]);check(close(w.bodies[a].buoyancy_percent,140),"connected aircraft includes other object's weight")
 var balanced:=World.new();var motor:=add(balanced,Vector2(200,200));var load:=balanced.add_body(Vector2(280,200),12,1,Color.WHITE);balanced.add_link(motor,load,80)
 Lift.neutral_selected(balanced,[motor])
 for tick in 120:balanced.step(1.0/120.0,[],0)
 var center_y:float=(balanced.bodies[motor].p.y+balanced.bodies[load].p.y)*0.5
 check(absf(center_y-200.0)<1.0,"neutral connected pair holds center-of-mass altitude for one second (y %.2f)" % center_y)
 w.break_link(0);Lift.neutral_selected(w,[a]);check(close(w.bodies[a].buoyancy_percent,70),"detaching a module recalculates topology")
 var c:=add(w,Vector2(380,200));w.add_link(a,b,90);w.add_link(b,c,90,true)
 Lift.reset_selected(w.bodies,[a,c]);Lift.neutral_selected(w,[a,c])
 check(close(w.bodies[a].buoyancy_percent,105) and close(w.bodies[c].buoyancy_percent,105),"two selected engines share required additional lift")
 w.bodies[b].buoyancy=500;Lift.neutral_selected(w,[a,c])
 check(close(w.bodies[a].buoyancy_percent,80) and close(w.bodies[c].buoyancy_percent,80) and close(w.bodies[b].buoyancy,500),"unselected buoyancy is accounted for but not edited")
 w.bodies[a].buoyancy_max=90;w.bodies[c].buoyancy_max=90;w.bodies[b].buoyancy=0
 Lift.neutral_selected(w,[a,c]);check(close(w.bodies[a].buoyancy_percent,90) and close(w.bodies[c].buoyancy_percent,90),"insufficient maximum uses closest achievable lift")
 w.break_link(2);Lift.neutral_selected(w,[a,c])
 check(close(w.bodies[c].buoyancy_percent,70) and close(w.bodies[a].buoyancy_percent,90),"selected disconnected assemblies balance independently")
 w.bodies[a].buoyancy_start=35;w.bodies[c].buoyancy_start=170
 Lift.reset_selected(w.bodies,[a,c]);check(close(w.bodies[a].buoyancy_percent,35) and close(w.bodies[c].buoyancy_percent,170),"V resets engines with different starting settings")
 w.gravity_zones=[{"rect":Rect2(0,0,800,450),"gravity":Vector2(0,1000)}]
 w.bodies[a].buoyancy_max=500;Lift.neutral_selected(w,[a]);check(close(w.bodies[a].buoyancy_percent,200),"gravity zone is included in neutral weight")
 var rope_world:=World.new();var engine:=add(rope_world,Vector2(200,100));var cargo:=rope_world.add_body(Vector2(300,100),12,1,Color.WHITE);var ri:=rope_world.add_rope(engine,cargo,100,50,150)
 Lift.neutral_selected(rope_world,[engine]);check(rope_world.bodies[engine].buoyancy_percent>140 and rope_world.ropes[ri].active,"connected rope particle weight contributes to neutral lift")
 rope_world.break_rope(ri);Lift.neutral_selected(rope_world,[engine]);check(close(rope_world.bodies[engine].buoyancy_percent,70),"broken rope removes cargo and rope mass from neutral calculation")
 var fixed:=World.new();var anchor:=fixed.add_body(Vector2(100,100),8,10,Color.WHITE,true);var flyer:=add(fixed,Vector2(200,100));fixed.add_link(anchor,flyer,100)
 Lift.neutral_selected(fixed,[flyer]);check(close(fixed.bodies[flyer].buoyancy_percent,70),"fixed anchor contributes no gravity weight")
 var cap_world:=World.new();var cap_engine:=add(cap_world,Vector2(200,100));var cap:=cap_world.add_cap(Vector2(240,100));cap_world.add_link(cap_engine,cap,40)
 Lift.neutral_selected(cap_world,[cap_engine]);check(close(cap_world.bodies[cap_engine].buoyancy_percent,70),"Connection Cap contributes no independent weight")
 cap_world.bodies[cap_engine].stuck_at=cap_world.bodies[cap_engine].p
 Lift.reset_selected(cap_world.bodies,[cap_engine]);Lift.neutral_selected(cap_world,[cap_engine])
 check(cap_world.bodies[cap_engine].has("stuck_at") and close(cap_world.bodies[cap_engine].buoyancy_percent,70),"neutral calculation leaves sticky attachment in place")
 var high:=World.new();var hi:=add(high,Vector2(200,200),1,1000,1000,0,2000);for step in 120:high.step(1.0/120,[],0)
 check(high.bodies[hi].p.is_finite() and high.bodies[hi].v.is_finite(),"high configured lift remains finite for 120 steps")
 var model:=Model.new();var valid:=model.blank();valid.bodies=[{"p":[100,100],"r":12,"mass":1,"adjustable_buoyancy":true,"buoyancy":1000,"buoyancy_start":100,"buoyancy_min":0,"buoyancy_max":1000,"buoyancy_speed":100}]
 check(model.validation(valid)=="","maximum above 500% validates")
 valid.bodies[0].buoyancy_start=1100;check(model.validation(valid)!="","start above maximum rejected")
 valid.bodies[0].buoyancy_start=100;valid.bodies[0].fixed=true;check(model.validation(valid)!="","fixed adjustable object rejected")
 print("RESULT failures=",failures);quit(1 if failures else 0)
