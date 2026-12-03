extends SceneTree
const W=preload("res://scripts/world.gd")
func run_case(count:int,caps:bool,gravity:bool,push:bool=false,slider:bool=false)->Dictionary:
 var w:=W.new()
 if not gravity:w.gravity_zones=[{"rect":Rect2(-2000,-2000,5000,5000),"gravity":Vector2.ZERO}]
 var o:=w.add_body(Vector2(300,180),10,1,Color.WHITE)
 var others:=[]
 for i in count:
  var pos:=Vector2(300+80*cos(TAU*float(i)/maxi(1,count)),180+80*sin(TAU*float(i)/maxi(1,count)))
  var c:=w.add_cap(pos) if caps else w.add_body(pos,3,1,Color.WHITE)
  others.append(c);w.add_link(o,c,80)
 if slider and count>0:
  var a:=w.add_body(Vector2(150,260),4,1,Color.WHITE,true)
  var b:=w.add_body(Vector2(500,260),4,1,Color.WHITE,true)
  var guide:=w.add_link(a,b,350)
  w.add_sliding_joint(guide,others[0])
 var y0:float=w.bodies[o].p.y;var x0:float=w.bodies[o].p.x
 var peak:=0.0;var finite:=true
 for frame in 240:
  w.step(1.0/120,[],0,[o] if push else [],1.0 if push else 0.0)
  peak=maxf(peak,w.bodies[o].v.length())
  for body in w.bodies:finite=finite and body.p.is_finite() and body.v.is_finite()
 var other_y:=0.0;var other_v:=0.0
 if count>0:other_y=w.bodies[others[0]].p.y;other_v=w.bodies[others[0]].v.length()
 return {"dx":w.bodies[o].p.x-x0,"dy":w.bodies[o].p.y-y0,"v":w.bodies[o].v.length(),"peak":peak,"other_y":other_y,"other_v":other_v,"other_inv":w.bodies[others[0]].inv if count>0 else -1,"finite":finite}
func _initialize()->void:
 for push in [false,true]:
  for count in [0,1,2,4,8]:
   for caps in [true,false]:
    if count==0 and not caps:continue
    var r:=run_case(count,caps,not push,push)
    print("case push=%s n=%d caps=%s %s" % [push,count,caps,JSON.stringify(r)])
 for caps in [true,false]:print("sliding caps=%s %s" % [caps,JSON.stringify(run_case(1,caps,false,true,true))])
 quit()
