extends SceneTree
const W=preload("res://scripts/world.gd")
func run_case(cap:bool,rope:bool)->Dictionary:
 var w:=W.new();w.gravity_zones=[{"rect":Rect2(-1000,-1000,4000,4000),"gravity":Vector2.ZERO}]
 var a:=w.add_body(Vector2(200,200),10,1,Color.WHITE)
 var b:=w.add_cap(Vector2(280,200)) if cap else w.add_body(Vector2(280,200),3,1,Color.WHITE)
 if rope:w.add_rope(a,b,80,60,120)
 else:w.add_link(a,b,80)
 var peak:=0.0;var max_error:=0.0;var finite:=true
 for i in 240:
  w.step(1.0/120,[],0,[a],1)
  peak=maxf(peak,w.bodies[a].v.length())
  max_error=maxf(max_error,absf(w.bodies[a].p.distance_to(w.bodies[b].p)-80))
  for body in w.bodies:finite=finite and body.p.is_finite() and body.v.is_finite()
 return {"dx":w.bodies[a].p.x-200,"other_dx":w.bodies[b].p.x-280,"other_v":w.bodies[b].v.x,"peak":peak,"max_error":max_error,"finite":finite}
func _initialize()->void:
 for rope in [false,true]:
  for cap in [false,true]:print("rope=%s cap=%s %s" % [rope,cap,JSON.stringify(run_case(cap,rope))])
 var w:=W.new();var c:=w.add_cap(Vector2(220,180));w.walls=[Rect2(210,170,30,30)]
 for i in 120:w.step(1.0/120,[],0,[c],1)
 print("unattached cap at wall: ",w.bodies[c].p," velocity ",w.bodies[c].v)
 quit()
