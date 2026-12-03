extends SceneTree
const W=preload("res://scripts/world.gd")
func case(caps:bool)->Dictionary:
 var w:=W.new();w.gravity_zones=[{"rect":Rect2(-1000,-1000,4000,4000),"gravity":Vector2.ZERO}]
 var center:=Vector2(300,200)
 var nodes:=[]
 for offset in [Vector2(-80,0),Vector2(0,-60),Vector2(80,0),Vector2(0,60)]:
  var p:Vector2=center+offset
  nodes.append(w.add_cap(p) if caps else w.add_body(p,3,1,Color.WHITE))
 for edge in [[0,1],[1,2],[2,3],[3,0]]:w.add_link(nodes[edge[0]],nodes[edge[1]],100)
 var driver:=w.add_body(center+Vector2(0,140),10,1,Color.WHITE)
 w.add_link(nodes[3],driver,80);w.bodies[driver].v=Vector2(0,-120)
 var peak:=0.0;var late:=0.0;var finite:=true;var max_error:=0.0
 for i in 1200:
  w.step(1.0/120,[],0)
  if i>=600:late+=w.bodies[driver].v.length()/600.0
  peak=maxf(peak,w.bodies[driver].v.length())
  for link in w.links:max_error=maxf(max_error,absf(w.bodies[link.a].p.distance_to(w.bodies[link.b].p)-link.length))
  for b in w.bodies:finite=finite and b.p.is_finite() and b.v.is_finite()
 return {"driver":w.bodies[driver].p,"speed":w.bodies[driver].v.length(),"peak":peak,"late_mean_speed":late,"max_link_error":max_error,"finite":finite}
func _initialize()->void:
 for caps in [false,true]:print("diamond caps=%s %s" % [caps,JSON.stringify(case(caps))])
 quit()
