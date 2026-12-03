extends SceneTree
const W=preload('res://scripts/world.gd')
const L=preload('res://scripts/levels.gd')
const T=preload('res://scripts/terrain.gd')
func _initialize()->void:
 var path='/Users/bright/Library/Application Support/Godot/app_userdata/Tangle/custom_levels/coolMazeThing.json'
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path)).level
 for mode in ['d','s','s_d','w_d']:
  var w:=W.new();L.populate(w,data)
  var max_pen:=0.0;var peak:=0.0
  for frame in 600:
   var dir:=1.0 if mode.begins_with('s') else -1.0 if mode=='w_d' else 0.0
   var horiz:=1.0 if mode.ends_with('d') else 0.0
   w.step(1.0/120,[],dir,[4,5],horiz)
   if mode=='s_d' and frame%60==0:print('frame ',frame,' target ',w.bodies[4].p,' top ',w.bodies[5].p,' cmd ',w.links[4].length,' actual ',w.bodies[3].p.distance_to(w.bodies[4].p))
   for i in [4,5]:
    var body:Dictionary=w.bodies[i]
    peak=maxf(peak,body.v.length())
    for ramp in w.ramps:max_pen=maxf(max_pen,T.circle_push(body.p,body.r,ramp).length())
  print(mode,' target=',w.bodies[4].p,' top=',w.bodies[5].p,' max_pen=',max_pen,' peak=',peak)
 quit()
