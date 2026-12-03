extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
const M=preload("res://scripts/editor_model.gd")
var failed:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failed+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var w:=W.new();w.gravity_zones=[{"rect":Rect2(-1000,-1000,3000,3000),"gravity":Vector2.ZERO}]
 w.add_body(Vector2(100,100),8,1,Color.WHITE,true);w.add_body(Vector2(200,100),8,1,Color.WHITE)
 var idx:=w.add_configured_link(0,1,100,["extendable","passive","breakable"],70,130,60,8000,Vector2(100,0))
 w.bodies[1].v=Vector2(100,0)
 for i in 120:w.step(1.0/120,[],1,[1])
 check(w.links[idx].length==100 and w.bodies[1].p.distance_to(w.bodies[0].p)<=131,"passive ignores W and stops at maximum")
 w.bodies[1].v=Vector2(-100,0)
 for i in 180:w.step(1.0/120,[],-1,[1])
 check(w.links[idx].length==100 and w.bodies[1].p.distance_to(w.bodies[0].p)>=69,"passive ignores S and stops at minimum")
 w.break_link(idx);check(not w.links[idx].active,"breakable passive disconnects")
 w=W.new();w.gravity_zones=[{"rect":Rect2(-1000,-1000,3000,3000),"gravity":Vector2.ZERO}]
 w.add_body(Vector2(100,100),8,1,Color.WHITE,true);w.add_body(Vector2(200,100),8,1,Color.WHITE)
 w.add_configured_link(0,1,100,["stationary","extendable"],50,150,60,8000,Vector2(100,0))
 for i in 120:w.step(1.0/120,[],1,[1])
 check(w.bodies[1].p.x>120 and absf(w.bodies[1].p.y-100)<1,"stationary motor extends on locked axis")
 w=W.new();var c:=w.add_cap(Vector2(180,100));for_dummy(w,c)
 var m:=M.new();var d:=M.blank();d.bodies=[{"p":[100,100]},{"p":[200,100]},{"p":[150,100],"cap":true}];d.links=[{"a":0,"b":1,"length":100,"modifiers":["extendable","passive","sliding"],"min":50,"max":150,"speed":60,"force":8000}];d.sliding_joints=[{"guide":0,"body":2}]
 check(m.validation(d)=="","combined modifiers and cap validate")
 var copy:=d.duplicate(true);copy.links[0].modifiers=["passive"];check(m.validation(copy)!="","passive without extendable rejected")
 var loaded:=W.new();L.populate(loaded,d);check(loaded.bodies[2].cap and loaded.sliding_joints.size()==1 and loaded.link_has_index(0,"passive"),"cap and modifiers load")
 print("RESULT failures=",failed);quit(1 if failed else 0)
func for_dummy(w:W,c:int)->void:
 var p:Vector2=w.bodies[c].p;for i in 100:w.step(1.0/120,[],0,[c],1)
 check(w.bodies[c].p==p and w.bodies[c].v==Vector2.ZERO,"unattached cap has no gravity or propulsion")
