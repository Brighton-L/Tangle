extends SceneTree
const W=preload("res://scripts/world.gd")
const Rocket=preload("res://scripts/rocket_engine.gd")
const Lift=preload("res://scripts/adjustable_buoyancy.gd")
var fails:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:fails+=1
func near(a:float,b:float,t:=0.02)->bool:return absf(a-b)<t
func _initialize()->void:call_deferred("run")
func engine(w:W,p:Vector2,reference:int,throttle:=0.0)->int:
 var i:int=w.add_body(p,12,1,Color.WHITE)
 Rocket.configure(w.bodies[i],{"rocket":true,"thrust_max":3000,"throttle_start":throttle,"throttle_min":0,"throttle_max":100,"throttle_speed":100,"thrust_reference":reference,"thrust_angle_offset":0})
 return i
func run()->void:
 var w:=W.new();var ref:=w.add_body(Vector2(200,260),3,1,Color.WHITE);var e:=engine(w,Vector2(200,200),ref)
 check(Rocket.force(w.bodies,e)==Vector2.ZERO,"zero throttle produces zero thrust")
 Rocket.adjust_selected(w.bodies,[e],1,0.5)
 check(near(w.bodies[e].throttle_percent,50) and near(Rocket.force(w.bodies,e).y,-1500),"50% produces half maximum thrust")
 Rocket.adjust_selected(w.bodies,[e],1,0.5)
 check(near(Rocket.force(w.bodies,e).y,-3000),"100% produces maximum thrust")
 w.bodies[e].v=Vector2(25,30);var inverse:float=w.bodies[e].inv;var radius:float=w.bodies[e].r
 Rocket.adjust_selected(w.bodies,[e],-1,0.1)
 check(w.bodies[e].v==Vector2(25,30) and w.bodies[e].inv==inverse and w.bodies[e].r==radius,"throttle edit preserves velocity mass and collision size")
 w.bodies[e].throttle_percent=100;w.step(1.0/120,[],0)
 check(w.bodies[e].v.y<30 and w.bodies[e].p.y<200.3,"upward thrust accelerates engine in physics step")
 var positions:=[Vector2(200,260),Vector2(200,140),Vector2(260,200),Vector2(140,200),Vector2(260,260)]
 var expected:=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(-1,-1).normalized()]
 for i in positions.size():
  w.bodies[ref].p=positions[i];w.bodies[e].p=Vector2(200,200)
  check(Rocket.direction(w.bodies,e).distance_to(expected[i])<0.001,"orientation follows reference position %d" % i)
  var directional:=W.new();directional.gravity_zones=[{"rect":Rect2(-10000,-10000,20000,20000),"gravity":Vector2.ZERO}]
  var direction_ref:=directional.add_body(positions[i],3,1,Color.WHITE,true)
  var direction_engine:=engine(directional,Vector2(200,200),direction_ref,100)
  directional.step(1.0/120,[],0)
  check(directional.bodies[direction_engine].v.dot(expected[i])>20 and absf(directional.bodies[direction_engine].v.cross(expected[i]))<0.1,"physics applies thrust in direction %d" % i)
 w.bodies[e].thrust_angle_offset=PI/2
 check(Rocket.direction(w.bodies,e).distance_to(expected[4].rotated(PI/2))<0.001,"angle offset rotates thrust axis")
 var all_finite:=true
 w.bodies[e].thrust_angle_offset=0
 for degrees in range(0,721,5):
  w.bodies[ref].p=w.bodies[e].p-Vector2.RIGHT.rotated(deg_to_rad(degrees))*60
  if not Rocket.direction(w.bodies,e).is_finite():all_finite=false
 check(all_finite and Rocket.direction(w.bodies,e).distance_to(Vector2.RIGHT)<0.001,"orientation stays finite through two full rotations")
 w.bodies[e].thrust_reference=-1;check(Rocket.force(w.bodies,e).length()>0,"cleared reference retains thrust")
 w.bodies[e].thrust_reference=999;check(Rocket.force(w.bodies,e).length()>0,"invalid reference retains last direction")
 w.bodies[e].thrust_reference=ref;w.bodies[ref].p=w.bodies[e].p
 check(Rocket.force(w.bodies,e).length()>0,"coincident reference retains last direction")
 var neutral:=W.new();ref=neutral.add_body(Vector2(200,260),3,1,Color.WHITE,true);e=engine(neutral,Vector2(200,200),ref)
 Lift.neutral_selected(neutral,[e]);check(near(neutral.bodies[e].throttle_percent,700.0/3000.0*100.0),"C balances one upward engine against its weight")
 var cargo:=neutral.add_body(Vector2(280,200),12,1,Color.WHITE);neutral.add_link(e,cargo,80)
 Lift.neutral_selected(neutral,[e]);check(near(neutral.bodies[e].throttle_percent,1400.0/3000.0*100.0),"C includes connected cargo weight")
 var second:=engine(neutral,Vector2(360,200),cargo);neutral.bodies[second].thrust_angle_offset=-PI/2;neutral.add_link(cargo,second,80)
 Rocket.reset_selected(neutral.bodies,[e,second]);Lift.neutral_selected(neutral,[e,second])
 check(neutral.bodies[e].throttle_percent>0 and neutral.bodies[second].throttle_percent>0,"C distributes lift among two upward engines")
 var mixed:=W.new();ref=mixed.add_body(Vector2(200,260),3,1,Color.WHITE,true);e=engine(mixed,Vector2(200,200),ref)
 var buoy:=mixed.add_body(Vector2(280,200),12,1,Color.WHITE);Lift.configure(mixed.bodies[buoy],{"adjustable_buoyancy":true,"buoyancy":1000,"buoyancy_start":0,"buoyancy_min":0,"buoyancy_max":100,"buoyancy_speed":100});mixed.add_link(e,buoy,80)
 Lift.neutral_selected(mixed,[e,buoy])
 check(mixed.bodies[e].throttle_percent>0 and mixed.bodies[buoy].buoyancy_percent>0 and near(mixed.bodies[e].throttle_percent*30+mixed.bodies[buoy].buoyancy,1400),"C shares force between selected rocket and buoyant object")
 var horizontal:=W.new();ref=horizontal.add_body(Vector2(150,200),3,1,Color.WHITE,true);e=engine(horizontal,Vector2(200,200),ref)
 Lift.neutral_selected(horizontal,[e]);check(near(horizontal.bodies[e].throttle_percent,0),"horizontal engine cannot supply vertical lift")
 var angled:=W.new();ref=angled.add_body(Vector2(150,250),3,1,Color.WHITE,true);e=engine(angled,Vector2(200,200),ref)
 Lift.neutral_selected(angled,[e]);check(near(-Rocket.force(angled.bodies,e).y,700),"C accounts for angled rocket's vertical component")
 var downward:=W.new();ref=downward.add_body(Vector2(200,140),3,1,Color.WHITE,true);e=engine(downward,Vector2(200,200),ref,100)
 Lift.neutral_selected(downward,[e]);check(near(downward.bodies[e].throttle_percent,0),"C reduces downward thrust when upward force is needed")
 var limited:=W.new();ref=limited.add_body(Vector2(200,260),3,1,Color.WHITE,true);e=engine(limited,Vector2(200,200),ref);limited.bodies[e].throttle_max=10
 Lift.neutral_selected(limited,[e]);check(near(limited.bodies[e].throttle_percent,10),"insufficient maximum thrust clamps at closest setting")
 var momentum:=Vector2(40,-10);limited.bodies[e].v=momentum;Lift.neutral_selected(limited,[e]);check(limited.bodies[e].v==momentum,"C preserves existing momentum")
 var unselected:=W.new();ref=unselected.add_body(Vector2(200,260),3,1,Color.WHITE,true);var selected_engine:=engine(unselected,Vector2(200,200),ref);var other_engine:=engine(unselected,Vector2(280,200),ref,20)
 unselected.add_link(selected_engine,other_engine,80)
 var other_upward:float=-Rocket.force(unselected.bodies,other_engine).y
 Lift.neutral_selected(unselected,[selected_engine])
 check(near(-Rocket.force(unselected.bodies,selected_engine).y+other_upward,1400) and near(unselected.bodies[other_engine].throttle_percent,20),"C accounts for existing unselected rocket thrust")
 var cap_world:=W.new();var cap:=cap_world.add_cap(Vector2(200,260));e=engine(cap_world,Vector2(200,200),cap);cap_world.add_link(e,cap,60)
 check(Rocket.direction(cap_world.bodies,e).distance_to(Vector2.UP)<0.00001,"Connection Cap can define orientation")
 var high:=W.new();ref=high.add_body(Vector2(200,260),3,1,Color.WHITE,true);e=engine(high,Vector2(200,200),ref,100);high.bodies[e].thrust_max=20000
 for i in 240:high.step(1.0/120,[],0)
 check(high.bodies[e].p.is_finite() and high.bodies[e].v.is_finite(),"high thrust remains finite for 240 steps")
 print("RESULT failures=",fails);quit(1 if fails else 0)
