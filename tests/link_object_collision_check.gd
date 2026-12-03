extends SceneTree
const W=preload('res://scripts/world.gd')
const M=preload('res://scripts/editor_model.gd')
const L=preload('res://scripts/levels.gd')
var failures:=0
func check(ok:bool,label:String)->void:
 print(('PASS ' if ok else 'FAIL ')+label)
 if not ok:failures+=1
func make(collide:bool)->W:
 var w:=W.new()
 w.gravity_zones=[{'rect':Rect2(-1000,-1000,3000,3000),'gravity':Vector2.ZERO}]
 w.add_body(Vector2(100,200),5,1,Color.WHITE,true)
 w.add_body(Vector2(300,200),5,1,Color.WHITE,true)
 w.add_body(Vector2(200,190),10,1,Color.WHITE)
 w.add_configured_link(0,1,200,['collide_with_objects'] if collide else [],80,300,100,8750,Vector2(200,0))
 return w
func _initialize()->void:call_deferred('run')
func run()->void:
 var off:=make(false);off.collide_link_bodies()
 check(off.bodies[2].p==Vector2(200,190),'ordinary link remains noncolliding')
 var on:=make(true);on.collide_link_bodies()
 check(on.bodies[2].p.y<=187.01,'enabled link separates intersecting object')
 var guided:=make(true);guided.add_sliding_joint(0,2);guided.collide_link_bodies()
 check(guided.bodies[2].p==Vector2(200,190),'slider attached to guide is exempt from its collision')
 on.bodies[2].p=Vector2(200,150);on.collide_link_bodies()
 check(on.bodies[2].p==Vector2(200,150),'no distant contact')
 on.links[0].active=false;on.bodies[2].p=Vector2(200,190);on.collide_link_bodies()
 check(on.bodies[2].p==Vector2(200,190),'broken or inactive link has no contact')
 var moving:=W.new();moving.gravity_zones=[{'rect':Rect2(-1000,-1000,3000,3000),'gravity':Vector2.ZERO}]
 moving.add_body(Vector2(100,200),5,1,Color.WHITE);moving.add_body(Vector2(300,200),5,1,Color.WHITE);moving.add_body(Vector2(200,190),10,1,Color.WHITE)
 moving.add_configured_link(0,1,200,['collide_with_objects'],80,300,100,8750,Vector2(200,0));moving.collide_link_bodies()
 check(moving.bodies[2].p.y<190 and moving.bodies[0].p.y>200 and moving.bodies[1].p.y>200,'contact transfers reaction to movable endpoints')
 var cap:=moving.add_cap(Vector2(200,190));var cap_pos:Vector2=moving.bodies[cap].p;moving.collide_link_bodies()
 check(moving.bodies[cap].p==cap_pos,'connection cap remains collision-free')
 var model:=M.new();var data:=M.blank()
 data.bodies=[{'p':[100,200]},{'p':[300,200]},{'p':[200,190]}]
 data.links=[{'a':0,'b':1,'length':200,'modifiers':['collide_with_objects']}]
 check(model.validation(data)=='','new modifier validates')
 var loaded:=W.new();L.populate(loaded,data)
 check(loaded.link_has_index(0,'collide_with_objects'),'new modifier loads')
 var editor=load('res://scenes/level_editor.tscn').instantiate();root.add_child(editor);await process_frame
 editor.model.data=data.duplicate(true);editor.selection=[{'kind':'links','index':0}];editor.refresh_properties();await process_frame
 var found:=false;var sliding_toggle:=false
 for child in editor.properties.get_children():
  if child is CheckBox:
   if child.text=='Collide with objects':found=true
   if child.text=='Sliding':sliding_toggle=true
 check(found and not sliding_toggle,'editor shows collision toggle and no sliding modifier toggle')
 var collision_box:CheckBox
 for child in editor.properties.get_children():
  if child is CheckBox and child.text=='Collide with objects':collision_box=child
 if collision_box:collision_box.button_pressed=false
 check(not editor.model.data.links[0].modifiers.has('collide_with_objects'),'editor toggle disables contact')
 editor.model.undo();check(editor.model.data.links[0].modifiers.has('collide_with_objects'),'undo restores collision modifier')
 editor.model.directory='/tmp/tangle-link-collision-test'
 var save_error:String=editor.model.save_as('collision_link');editor.model.reset();var load_error:String=editor.model.load_named('collision_link')
 check(save_error.is_empty() and load_error.is_empty() and editor.model.data.links[0].modifiers.has('collide_with_objects'),'save/load preserves collision modifier')
 var falling:=make(true);falling.gravity_zones=[];falling.bodies[2].p=Vector2(200,150);falling.bodies[2].old=falling.bodies[2].p
 var peak_pen:=0.0
 for tick in 120:
  falling.step(1.0/120,[],0)
  peak_pen=maxf(peak_pen,maxf(0,213.0-falling.bodies[2].p.y)) if falling.bodies[2].p.y>200 else peak_pen
 check(falling.bodies[2].p.y<=187.1 and falling.bodies[2].p.is_finite(),'falling object rests on colliding link')
 print('RESULT failures=',failures);quit(1 if failures else 0)
