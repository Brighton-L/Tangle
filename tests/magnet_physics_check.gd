extends SceneTree
const W=preload("res://scripts/world.gd")
const Magnet=preload("res://scripts/magnet.gd")
var fails:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:fails+=1
func near(a:float,b:float,t:=0.02)->bool:return absf(a-b)<t
func _initialize()->void:call_deferred("run")
func make_magnet(w:W,p:Vector2,power:=100.0)->int:
 var i:int=w.add_body(p,12,1,Color.WHITE)
 Magnet.configure(w.bodies[i],{"magnet":true,"magnet_force":2500,"magnet_range":180,"magnet_start":power,"magnet_min":0,"magnet_max":100,"magnet_speed":100,"magnet_repulse":false})
 return i
func run()->void:
 var w:=W.new();w.gravity_zones=[{"rect":Rect2(-1000,-1000,3000,3000),"gravity":Vector2.ZERO}]
 var m:=make_magnet(w,Vector2(200,200));var cargo:=w.add_body(Vector2(260,200),12,1,Color.WHITE);w.bodies[cargo].magnetic=true
 var strength:float=Magnet.pair_force(w.bodies[m],w.bodies[cargo]).x
 check(near(strength,2500.0*pow(1.0-60.0/180.0,2)),"bounded quadratic falloff gives measured force %.2f" % strength)
 Magnet.apply_forces(w.bodies,1.0/120)
 check(near(w.bodies[m].v.x,-w.bodies[cargo].v.x) and w.bodies[m].v.x>0,"free magnet and cargo receive equal opposite reaction")
 w.bodies[m].magnet_power=50;check(near(Magnet.pair_force(w.bodies[m],w.bodies[cargo]).x,strength*0.5),"50% power halves force")
 w.bodies[m].magnet_power=0;check(Magnet.pair_force(w.bodies[m],w.bodies[cargo])==Vector2.ZERO,"zero power gives zero force")
 w.bodies[m].magnet_power=100;w.bodies[m].magnet_repulse=true
 check(Magnet.pair_force(w.bodies[m],w.bodies[cargo]).x<0,"repulsion reverses force")
 w.bodies[m].magnet_repulse=false;w.bodies[cargo].magnetic=false
 check(Magnet.pair_force(w.bodies[m],w.bodies[cargo])==Vector2.ZERO,"ordinary non-magnetic object is unaffected")
 w.bodies[cargo].magnetic=true;w.bodies[cargo].p=Vector2(380,200)
 check(Magnet.pair_force(w.bodies[m],w.bodies[cargo])==Vector2.ZERO,"force reaches zero at range")
 w.bodies[cargo].p=Vector2(200,200)
 check(Magnet.pair_force(w.bodies[m],w.bodies[cargo])==Vector2.ZERO,"overlapping centers are safe")
 w.bodies[cargo].p=Vector2(201,200)
 check(Magnet.pair_force(w.bodies[m],w.bodies[cargo]).length()<=2500,"near-overlap force stays bounded")
 var stationary:=W.new();m=make_magnet(stationary,Vector2(200,200));cargo=stationary.add_body(Vector2(260,200),12,1,Color.WHITE,true);stationary.bodies[cargo].magnetic=true
 Magnet.apply_forces(stationary.bodies,1.0/120)
 check(stationary.bodies[m].v.x>0 and stationary.bodies[cargo].v==Vector2.ZERO,"fixed magnetic target absorbs reaction")
 var pair:=W.new();m=make_magnet(pair,Vector2(200,200));var other:=make_magnet(pair,Vector2(260,200))
 check(near(Magnet.pair_force(pair.bodies[m],pair.bodies[other]).length(),strength*2),"two active magnets combine contributions once")
 pair.bodies[other].magnet_repulse=true
 check(Magnet.pair_force(pair.bodies[m],pair.bodies[other])==Vector2.ZERO,"opposing magnet modes cancel")
 pair.bodies[m].magnet_power=0
 check(Magnet.pair_force(pair.bodies[m],pair.bodies[other]).x<0,"zero-power magnet still responds to active magnet")
 var third:=make_magnet(pair,Vector2(320,200));pair.bodies[third].magnet_speed=200
 Magnet.adjust_selected(pair.bodies,[m,third],-1,0.25)
 check(pair.bodies[m].magnet_power==0 and near(pair.bodies[third].magnet_power,50) and near(pair.bodies[other].magnet_power,100),"multi-selection adjusts only chosen magnets at individual speeds")
 Magnet.toggle_selected(pair.bodies,[m,third]);check(pair.bodies[m].magnet_repulse and pair.bodies[third].magnet_repulse and pair.bodies[other].magnet_repulse,"B toggles selected magnets once")
 Magnet.reset_selected(pair.bodies,[m,third]);check(pair.bodies[m].magnet_power==100 and not pair.bodies[m].magnet_repulse and pair.bodies[third].magnet_power==100 and not pair.bodies[third].magnet_repulse,"V resets selected magnet power and mode")
 var network:=W.new();m=make_magnet(network,Vector2(200,200));cargo=network.add_body(Vector2(260,200),12,1,Color.WHITE);network.bodies[cargo].magnetic=true;network.add_link(m,cargo,60)
 check(Magnet.pair_force(network.bodies[m],network.bodies[cargo]).length()>0,"same-network objects interact magnetically")
 var loose:=network.add_body(Vector2(200,260),12,1,Color.WHITE);network.bodies[loose].magnetic=true
 check(network.components[loose]!=network.components[m] and Magnet.pair_force(network.bodies[m],network.bodies[loose]).length()>0,"different networks interact magnetically")
 var crane:=W.new();var anchor:=crane.add_body(Vector2(300,75),8,1,Color.WHITE,true);m=make_magnet(crane,Vector2(300,140));crane.add_link(anchor,m,65)
 var starting:Array=[]
 for x in [265.0,300.0,335.0]:
  cargo=crane.add_body(Vector2(x,195),10,1,Color.WHITE);crane.bodies[cargo].magnetic=true;starting.append(crane.bodies[cargo].p.y)
 for i in 60:crane.step(1.0/120,[],0)
 var lifted:=0
 for i in 3:
  if crane.bodies[i+2].p.y<starting[i]-5:lifted+=1
 check(lifted==3,"default anchored magnet lifts three 1 kg cargo objects in 0.5 s")
 check(crane.bodies[m].p.is_finite() and crane.bodies[m].v.is_finite(),"crane remains finite")
 print("RESULT failures=",fails);quit(1 if fails else 0)
