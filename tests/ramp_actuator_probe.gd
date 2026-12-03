extends SceneTree
const W=preload('res://scripts/world.gd')
const T=preload('res://scripts/terrain.gd')
func run_case(mode:String)->void:
 var w:=W.new();w.walls=[Rect2(0,420,800,30)];w.ramps=[T.ramp_polygon(Vector2(100,420),Vector2(420,260))]
 var b:=w.add_body(Vector2(70,408),12,1,Color.WHITE)
 var a:=-1
 if mode=='motor':
  a=w.add_body(Vector2(40,408),8,1,Color.WHITE,true)
  w.add_actuator(a,b,30,20,370,160,8750)
 var max_pen:=0.0;var min_x:=INF;var max_speed:=0.0
 for i in 480:
  w.step(1.0/120,[],1 if mode=='motor' else 0,[b],1 if mode=='push' else 0)
  max_pen=maxf(max_pen,T.circle_push(w.bodies[b].p,12,w.ramps[0]).length())
  min_x=minf(min_x,w.bodies[b].p.x);max_speed=maxf(max_speed,w.bodies[b].v.length())
 print(mode,' pos=',w.bodies[b].p,' v=',w.bodies[b].v,' pen=',max_pen,' minx=',min_x,' peak=',max_speed,' link=',w.links[0].length if mode=='motor' else 0)
func _initialize()->void:
 run_case('push');run_case('motor');quit()
