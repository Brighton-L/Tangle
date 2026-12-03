extends SceneTree
const W=preload("res://scripts/world.gd")
const T=preload("res://scripts/terrain.gd")
const L=preload("res://scripts/levels.gd")
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:
 var w:=W.new();w.walls=L.base_walls([]);w.ramps=[T.ramp_polygon(Vector2(100,350),Vector2(500,250))]
 var b:=w.add_body(Vector2(400,250),12,1,Color.WHITE)
 var max_pen:=0.0
 for tick in 120:
  w.step(1.0/120,[],0);max_pen=maxf(max_pen,T.circle_push(w.bodies[b].p,12,w.ramps[0]).length())
 check(w.bodies[b].p.x<350 and w.bodies[b].p.y>250 and max_pen<0.1,"ordinary object slides downhill on actual slope; max penetration %.4f" % max_pen)
 w=W.new();w.walls=L.base_walls([]);w.ramps=[T.ramp_polygon(Vector2(100,250),Vector2(500,350))];b=w.add_body(Vector2(200,250),12,1,Color.WHITE)
 for tick in 120:w.step(1.0/120,[],0)
 check(w.bodies[b].p.x>250 and w.bodies[b].p.y>250,"object slides downhill on the opposite slope orientation")
 w=W.new();w.walls=L.base_walls([]);w.ramps=[T.ramp_polygon(Vector2(100,300),Vector2(700,299))];b=w.add_body(Vector2(400,280),12,1,Color.WHITE)
 for tick in 120:w.step(1.0/120,[],0)
 check(w.bodies[b].p.distance_to(Vector2(400,287.5))<5 and w.bodies[b].v.length()<5,"object approximately rests on a nearly flat frictionless slope")
 w=W.new();w.walls=L.base_walls([]);w.ramps=[T.ramp_polygon(Vector2(100,350),Vector2(500,250))];b=w.add_body(Vector2(300,385),12,1,Color.WHITE);w.bodies[b].buoyancy=1200
 var speed:=0.0;max_pen=0.0
 for tick in 180:
  w.step(1.0/120,[],0);speed=maxf(speed,w.bodies[b].v.length());max_pen=maxf(max_pen,T.circle_push(w.bodies[b].p,12,w.ramps[0]).length())
 check(w.bodies[b].p.y<385 and max_pen<0.1 and speed<1000,"buoyancy acts against ramp underside; peak speed %.1f penetration %.4f" % [speed,max_pen])
 w=W.new();w.ramps=[T.ramp_polygon(Vector2(100,350),Vector2(500,250))];b=w.add_body(Vector2(300,320),12,1,Color.WHITE);w.bodies[b].buoyancy=1200
 w.step(1.0/120,[],0)
 check(w.bodies[b].v.length()<100 and T.circle_push(w.bodies[b].p,12,w.ramps[0]).length()<0.1,"pre-existing ramp overlap is corrected without an artificial launch")
 w=W.new();w.walls=L.base_walls([]);w.ramps=[T.ramp_polygon(Vector2(100,350),Vector2(500,250))];b=w.add_body(Vector2(300,100),12,1,Color.WHITE);w.bodies[b].v=Vector2(0,40000)
 w.step(1.0/120,[],0)
 var fast_pos:Vector2=w.bodies[b].p
 var top_y:float=350.0-(fast_pos.x-100.0)*0.25
 check(fast_pos.y<=top_y-10.0 and T.circle_push(fast_pos,12,w.ramps[0]).length()<0.1,"fast object remains above the sloped face rather than tunneling")
 w=W.new();w.ramps=[T.ramp_polygon(Vector2(100,350),Vector2(500,250))];b=w.add_body(Vector2(300,400),12,1,Color.WHITE);w.bodies[b].v=Vector2(0,-40000)
 w.step(1.0/120,[],0)
 check(w.bodies[b].p.y>=361.9,"fast upward object cannot tunnel through the ramp underside")
 w=W.new();w.walls=L.base_walls([]);w.ramps=[T.ramp_polygon(Vector2(100,420),Vector2(400,300))];b=w.add_body(Vector2(65,408),12,1,Color.WHITE)
 max_pen=0;speed=0
 for tick in 240:
  w.step(1.0/120,[],0,[b],1);max_pen=maxf(max_pen,T.circle_push(w.bodies[b].p,12,w.ramps[0]).length());speed=maxf(speed,w.bodies[b].v.length())
 check(w.bodies[b].p.x>200 and max_pen<0.1 and speed<1500,"body crosses floor/ramp seam uphill; x %.1f penetration %.4f peak speed %.1f" % [w.bodies[b].p.x,max_pen,speed])
 w=W.new();w.walls=L.base_walls([]);w.ramps=[T.ramp_polygon(Vector2(250,400),Vector2(300,100))];b=w.add_body(Vector2(210,200),12,1,Color.WHITE)
 max_pen=0
 for tick in 180:
  w.step(1.0/120,[],0,[b],1);max_pen=maxf(max_pen,T.circle_push(w.bodies[b].p,12,w.ramps[0]).length())
 check(max_pen<0.1 and w.bodies[b].p.is_finite() and w.bodies[b].v.length()<1500,"steep slope remains finite; penetration %.4f" % max_pen)
 w=W.new();w.walls=L.base_walls([]);w.ramps=[T.ramp_polygon(Vector2(100,350),Vector2(500,250))]
 var anchor:=w.add_body(Vector2(470,130),8,1,Color.WHITE,true);b=w.add_body(Vector2(220,300),12,1,Color.WHITE)
 var ri:=w.add_rope(anchor,b,320,100,400);var startx:float=w.bodies[b].p.x;max_pen=0
 for tick in 180:
  w.step(1.0/120,[ri],-1);max_pen=maxf(max_pen,T.circle_push(w.bodies[b].p,12,w.ramps[0]).length())
 check(w.bodies[b].p.x>startx+25 and max_pen<0.1 and w.bodies[b].p.is_finite(),"rope pulls object uphill across ramp; x %.1f penetration %.4f" % [w.bodies[b].p.x,max_pen])
 w=W.new();w.walls=L.base_walls([]);w.ramps=[T.ramp_polygon(Vector2(100,420),Vector2(400,300))]
 var b1:=w.add_body(Vector2(40,395),10,1,Color.WHITE);var b2:=w.add_body(Vector2(70,395),10,1,Color.WHITE)
 w.add_rope(b1,b2,40,20,80);max_pen=0
 for tick in 240:
  w.step(1.0/120,[],0,[b1,b2],1)
  for bi in [b1,b2]:max_pen=maxf(max_pen,T.circle_push(w.bodies[bi].p,10,w.ramps[0]).length())
 check(w.bodies[b1].p.x>100 and w.bodies[b2].p.x>100 and max_pen<0.5,"connected objects cross onto ramp; x %.1f/%.1f penetration %.4f" % [w.bodies[b1].p.x,w.bodies[b2].p.x,max_pen])
 var thin:=T.ramp_polygon(Vector2(0,90),Vector2(10,80))
 var interval:=T.segment_polygon_interval(Vector2(2,60),Vector2(2,140),thin)
 check(interval.x>=0 and interval.y>interval.x and not Geometry2D.is_point_in_polygon(Vector2(2,100),thin),"full rope segment detects a thin ramp between midpoint samples")
 var pit:=Rect2(300,200,50,50)
 check(not T.circle_sweeps_rect(Vector2(290,225),Vector2(290,225),10,pit),"touching pit edge without entering is safe")
 check(not T.circle_sweeps_rect(Vector2(292,192),Vector2(292,192),10,pit),"pit corner bounding-box proximity is safe")
 check(T.circle_sweeps_rect(Vector2(200,225),Vector2(450,225),10,pit),"swept circle detects fast horizontal pit crossing")
 check(T.circle_sweeps_rect(Vector2(320,100),Vector2(320,240),10,pit),"swept circle detects falling into pit")
 check(not T.circle_sweeps_rect(Vector2(200,190),Vector2(450,190),10,pit),"fast tangent to pit edge is safe")
 print("RESULT: %d failure(s)" % failures);quit(1 if failures else 0)
