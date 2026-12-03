extends SceneTree
const W=preload('res://scripts/world.gd')
const T=preload('res://scripts/terrain.gd')
func _initialize()->void:
 for slope in [60.0,120.0,200.0,300.0]:
  for startx in [70.0,110.0,180.0,260.0]:
   for mode in ['push','motor']:
    var w:=W.new();w.walls=[Rect2(0,420,800,30)];w.ramps=[T.ramp_polygon(Vector2(100,420),Vector2(420,420-slope))]
    var start_y:float=420-(startx-100)*slope/320-12 if startx>=100 else 408.0
    var b:=w.add_body(Vector2(startx,start_y),12,1,Color.WHITE)
    if mode=='motor':
     var a:=w.add_body(Vector2(startx-40,start_y),8,1,Color.WHITE,true)
     w.add_actuator(a,b,40,30,360,180,8750)
    var max_pen:=0.0;var max_speed:=0.0
    for i in 240:
     w.step(1.0/120,[],1 if mode=='motor' else 0,[b],1 if mode=='push' else 0)
     max_pen=maxf(max_pen,T.circle_push(w.bodies[b].p,12,w.ramps[0]).length())
     max_speed=maxf(max_speed,w.bodies[b].v.length())
    print('slope=',slope,' start=',startx,' mode=',mode,' x=',w.bodies[b].p.x,' y=',w.bodies[b].p.y,' pen=',max_pen,' speed=',max_speed)
 quit()
