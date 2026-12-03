extends SceneTree
const W=preload('res://scripts/world.gd')
const T=preload('res://scripts/terrain.gd')
func _initialize()->void:
 var w:=W.new();w.ramps=[T.ramp_polygon(Vector2(100,350),Vector2(500,250))]
 var a:=w.add_body(Vector2(300,287),12,1,Color.WHITE)
 var b:=w.add_body(Vector2(300,271),12,1,Color.WHITE)
 print('before ',T.circle_push(w.bodies[a].p,12,w.ramps[0]).length())
 w.collide_bodies()
 var penetration:=T.circle_push(w.bodies[a].p,12,w.ramps[0]).length()
 print('after ',penetration,' pos ',w.bodies[a].p)
 print('PASS pair contact leaves first body outside ramp' if penetration<0.1 else 'FAIL pair contact embeds first body')
 quit(0 if penetration<0.1 else 1)
