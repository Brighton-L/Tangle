extends SceneTree
const W=preload("res://scripts/world.gd")
const Spy=preload("res://tests/breakable_link_spy.gd")
const L=preload("res://scripts/levels.gd")
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func key(game,code:int,echo:=false,ctrl:=false)->void:
 var event:=InputEventKey.new();event.keycode=code;event.pressed=true;event.echo=echo;event.ctrl_pressed=ctrl;game._unhandled_input(event)
func pair_world(breakable:bool,separation:float)->W:
 var w:=W.new();w.gravity_zones=[{"rect":Rect2(-1000,-1000,3000,3000),"gravity":Vector2.ZERO}]
 w.add_body(Vector2(200,200),8,1,Color.WHITE,true);w.add_body(Vector2(200+separation,200),10,1,Color.WHITE)
 w.add_link(0,1,100,breakable);return w
func build(game)->void:
 game.world=Spy.new();game.selected_bodies.clear()
 for i in 6:game.world.add_body(Vector2(100+i*80,200),10,1,Color.WHITE)
 game.world.add_link(0,1,80,true);game.world.add_link(1,2,80,true);game.world.add_link(2,3,80,true)
 game.world.add_link(1,3,160);game.world.add_link(1,4,240,false)
 var rope:int=game.world.add_rope(1,4,240,100,300);game.world.ropes[rope].type="breakable"
 game.world.add_rope(1,5,320,100,400)
 var elastic:int=game.world.add_rope(2,5,240,100,400);game.world.ropes[elastic].type="elastic"
func moving_world()->W:
 var w:=W.new();w.gravity_zones=[{"rect":Rect2(-1000,-1000,3000,3000),"gravity":Vector2.ZERO}]
 w.add_body(Vector2(200,200),10,1,Color.WHITE);w.add_body(Vector2(300,200),10,1,Color.WHITE)
 w.bodies[0].v=Vector2(0,60);w.bodies[1].v=Vector2(0,180);w.add_link(0,1,100,true)
 for tick in 30:w.step(1.0/120,[],0)
 return w
func click(c:Control,p:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=c.to_screen(p);c._gui_input(e)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=c.to_screen(p);c._gui_input(e)
func run()->void:
 # Identical position-based solver responses for compression and extension.
 for separation in [150.0,50.0]:
  var ordinary:=pair_world(false,separation);var fragile:=pair_world(true,separation)
  ordinary.constrain_links();fragile.constrain_links()
  check(absf(ordinary.bodies[1].p.distance_to(ordinary.bodies[0].p)-100)<0.001 and fragile.bodies[1].p==ordinary.bodies[1].p,"breakable link matches ordinary solver under "+("tension" if separation>100 else "compression"))
 # Sample sustained forcing, impacts and buoyancy without automatic destruction.
 var stressed:=pair_world(true,100);stressed.bodies[1].buoyancy=1400;stressed.gravity_zones=[]
 stressed.bodies[1].p=Vector2(200,300);stressed.bodies[1].old=stressed.bodies[1].p
 stressed.walls=[Rect2(290,0,10,420)];stressed.tuning.push_force=10000
 var finite:=true;var max_error:=0.0;var hit_wall:=false
 for tick in 480:
  stressed.step(1.0/120,[],0,[1],1)
  finite=finite and stressed.bodies[1].p.is_finite() and stressed.bodies[1].v.is_finite()
  max_error=maxf(max_error,absf(stressed.bodies[0].p.distance_to(stressed.bodies[1].p)-100))
  if stressed.bodies[1].p.x+stressed.bodies[1].r>=289.9:hit_wall=true
 check(stressed.links[0].active and finite and hit_wall,"sustained force, buoyancy and wall impacts never auto-break link (max distance error %.2f)" % max_error)
 var g=load("res://scenes/fun_lab.tscn").instantiate();root.add_child(g);g.set_process(false);g.set_physics_process(false)
 var draws:=[0];g.draw.connect(func():draws[0]+=1)
 build(g);g.queue_redraw();await process_frame;await process_frame
 check(draws[0]>0,"gameplay draw path runs with breakable link markings")
 build(g);g.select_at(g.world.bodies[0].p);key(g,KEY_L)
 check(g.world.link_break_calls==[0] and not g.world.links[0].active,"one selected object breaks one directly attached link")
 build(g);g.selected_bodies.assign([1]);key(g,KEY_L)
 check(g.world.link_break_calls==[0,1] and g.world.rope_break_calls==[0],"one object breaks multiple links and attached breakable rope")
 check(g.world.links[2].active and g.world.links[3].active and g.world.links[4].active and g.world.ropes[1].active and g.world.ropes[2].active,"remote, ordinary and elastic connections remain intact")
 key(g,KEY_L);check(g.world.link_break_calls==[0,1] and g.world.rope_break_calls==[0],"already-broken connections are not broken again")
 build(g);g.select_at(g.world.bodies[1].p);g.select_at(g.world.bodies[2].p,true);key(g,KEY_L)
 check(g.world.link_break_calls==[0,1,2] and g.world.rope_break_calls==[0],"Shift-selected objects break a shared link only once")
 build(g);key(g,KEY_L);check(g.world.link_break_calls.is_empty() and g.world.rope_break_calls.is_empty(),"L with no selection does nothing")
 build(g);g.selected_bodies.assign([5]);key(g,KEY_L);check(g.world.link_break_calls.is_empty() and g.world.rope_break_calls.is_empty(),"L with no eligible direct connections does nothing")
 build(g);g.selected_bodies.assign([1]);key(g,KEY_L,true);key(g,KEY_L,false,true)
 check(g.world.link_break_calls.is_empty() and g.world.rope_break_calls.is_empty(),"key echo and modified shortcut do not break links")
 var progress=root.get_node("Progress");progress.save_path="/tmp/tangle-breakable-link-progress.json";progress.achievements.clear()
 build(g);g.scenario="level";g.selected_bodies.assign([0]);key(g,KEY_L)
 check(not g.world.links[0].active and progress.achievements.has("divorce") and not progress.achievements.has("snap"),"campaign gameplay breaks link and awards only the actual network split")
 g.scenario="fun_lab"
 # A reelable rope, gravity zone and buoyant object use the unchanged solver.
 var mixed:=W.new();mixed.gravity_zones=[{"rect":Rect2(0,0,800,420),"gravity":Vector2(300,0)}]
 var fixed:=mixed.add_body(Vector2(150,100),8,1,Color.WHITE,true);var gold:=mixed.add_body(Vector2(150,200),12,1,Color.WHITE);var float_body:=mixed.add_body(Vector2(250,200),12,1,Color.WHITE)
 mixed.bodies[float_body].buoyancy=1000;var reeled:=mixed.add_rope(fixed,gold,100,50,180);mixed.add_link(gold,float_body,100,true)
 for tick in 120:mixed.step(1.0/120,[reeled],-1,[gold],1)
 check(mixed.links[0].active and mixed.ropes[reeled].length<99 and mixed.bodies[gold].p.is_finite() and mixed.bodies[float_body].p.is_finite(),"link works with reeling, buoyancy and a sideways-gravity zone")
 # The moment of release changes neither position nor velocity.
 var moving:=moving_world();var reference:=moving_world()
 g.world=moving;g.selected_bodies.assign([1]);var before_p:Vector2=moving.bodies[1].p;var before_v:Vector2=moving.bodies[1].v;var before_old:Vector2=moving.bodies[1].old
 var other_p:Vector2=moving.bodies[0].p;var other_v:Vector2=moving.bodies[0].v;var other_old:Vector2=moving.bodies[0].old
 key(g,KEY_L)
 check(not moving.links[0].active and moving.bodies[1].p==before_p and moving.bodies[1].v==before_v and moving.bodies[1].old==before_old and moving.bodies[0].p==other_p and moving.bodies[0].v==other_v and moving.bodies[0].old==other_old,"manual release preserves both moving bodies' positions and velocities")
 check(moving.components[0]!=moving.components[1],"breaking a link recomputes graph components")
 var initial_distance:float=moving.bodies[1].p.distance_to(moving.bodies[0].p)
 reference.break_link(0)
 for tick in 60:
  moving.step(1.0/120,[],0);reference.step(1.0/120,[],0)
 var identical:=true
 for i in 2:identical=identical and moving.bodies[i].p.distance_to(reference.bodies[i].p)<0.0001 and moving.bodies[i].v.distance_to(reference.bodies[i].v)<0.0001
 check(identical,"manual and direct release have identical motion over 60 physics steps")
 check(moving.bodies[1].p.distance_to(moving.bodies[0].p)>initial_distance+5,"broken link no longer enforces its distance")
 moving.bodies[1].p=moving.bodies[0].p+Vector2(5,0);moving.collide_bodies()
 check(moving.bodies[1].p.distance_to(moving.bodies[0].p)>=19.99,"released objects continue to collide")
 # Separate networks suppress existing overlaps until the ropes actually separate.
 var cross:=W.new();var a:=cross.add_body(Vector2(100,100),8,1,Color.WHITE,true);var b:=cross.add_body(Vector2(200,100),8,1,Color.WHITE,true)
 var c:=cross.add_body(Vector2(100,100),8,1,Color.WHITE,true);var d:=cross.add_body(Vector2(200,100),8,1,Color.WHITE,true)
 cross.add_rope(a,b,100,80,120);cross.add_rope(c,d,100,80,120);var link:=cross.add_link(b,c,100,true)
 var mid:int=cross.ropes[1].n/2;var same_before:Vector2=cross.point(cross.ropes[1],mid);cross.collide_ropes()
 check(cross.point(cross.ropes[1],mid)==same_before,"same-network ropes ignore one another before splitting")
 cross.break_link(link);cross.collide_ropes()
 check(cross.components[a]!=cross.components[c] and cross.suppressed.has("0:1") and cross.point(cross.ropes[1],mid)==same_before,"link split suppresses pre-existing rope overlap")
 for body in [c,d]:cross.bodies[body].p+=Vector2(0,100)
 for i in range(1,cross.ropes[1].n):cross.ropes[1].p[i]+=Vector2(0,100)
 cross.collide_ropes();check(not cross.suppressed.has("0:1"),"split-network collision suppression clears after separation")
 for body in [c,d]:cross.bodies[body].p-=Vector2(0,99)
 for i in range(1,cross.ropes[1].n):cross.ropes[1].p[i]-=Vector2(0,99)
 var returned:Vector2=cross.point(cross.ropes[1],mid);cross.collide_ropes()
 check(cross.point(cross.ropes[1],mid).distance_to(returned)>0.001,"newly separate ropes collide after re-contact")
 # The same pre-existing overlap rule applies to a rope and newly separate body.
 var overlap:=W.new();overlap.gravity_zones=[{"rect":Rect2(0,0,800,420),"gravity":Vector2.ZERO}]
 var oa:=overlap.add_body(Vector2(100,200),8,1,Color.WHITE,true);var ob:=overlap.add_body(Vector2(300,200),8,1,Color.WHITE,true);var oc:=overlap.add_body(Vector2(200,200),10,1,Color.WHITE)
 overlap.add_rope(oa,ob,200,180,240);var ol:=overlap.add_link(ob,oc,100,true);overlap.break_link(ol)
 check(overlap.suppressed_body.has("0:2"),"link split suppresses existing rope/body overlap")
 overlap.bodies[oc].p=Vector2(200,250);overlap.step(1.0/120,[],0)
 check(not overlap.suppressed_body.has("0:2"),"rope/body suppression clears after separation")
 overlap.bodies[oc].p=Vector2(200,200);var c_before:Vector2=overlap.bodies[oc].p;overlap.collide_rope_bodies()
 check(overlap.bodies[oc].p.distance_to(c_before)>0.001,"separate rope and object collide after re-contact")
 # Backward compatibility and typed file validation.
 var legacy:Dictionary={"bodies":[{"p":[100,100]},{"p":[200,100]}],"ropes":[],"links":[{"a":0,"b":1,"length":100}]}
 var old:=W.new();L.populate(old,legacy);check(not old.links[0].breakable and old.links[0].active,"unmarked existing rigid link remains ordinary")
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.model.directory="/tmp/tangle-breakable-link-tests";editor.snap_enabled=false
 editor.place("Target",Vector2(200,200));editor.place("Object",Vector2(350,200));editor.place("Goal",Vector2(700,100))
 editor.tool="Breakable Rigid Link";click(editor.canvas,Vector2(200,200));click(editor.canvas,Vector2(350,200))
 check(editor.model.data.links.size()==1 and editor.model.data.links[0].breakable,"editor two-click tool creates a breakable rigid link")
 check(editor.canvas.hit_item(Vector2(275,200)).get("kind","")=="links","breakable link is selectable in editor")
 editor.refresh_properties();await process_frame
 var toggle:CheckBox
 for child in editor.properties.get_children():
  if child is CheckBox and child.text=="Breakable with L":toggle=child
 if toggle:toggle.button_pressed=false
 check(toggle!=null and not editor.model.data.links[0].breakable,"inspector converts breakable to ordinary")
 if toggle:toggle.button_pressed=true
 check(toggle!=null and editor.model.data.links[0].breakable,"inspector converts ordinary to breakable")
 if toggle:toggle.button_pressed=false
 editor.model.undo();check(editor.model.data.links[0].breakable,"undo restores breakable link property")
 editor.model.redo();check(not editor.model.data.links[0].breakable,"redo restores ordinary link property")
 editor.model.undo()
 var save_error:String=editor.model.save_as("breakable_link");editor.model.reset();var load_error:String=editor.model.load_named("breakable_link")
 check(save_error.is_empty() and load_error.is_empty() and editor.model.data.links[0].breakable,"save/load preserves breakable rigid link")
 var original:String=JSON.stringify(editor.model.data);editor.start_playtest();var play=editor.playtest;play.set_process(false);play.set_physics_process(false);play.select_at(play.world.bodies[play.target].p)
 key(play,KEY_L);check(not play.world.links[0].active,"L breaks editor-created link during playtest")
 play.reset_level();check(play.world.links[0].active and play.world.links[0].breakable,"playtest restart restores breakable link")
 play.select_at(play.world.bodies[play.target].p);key(play,KEY_L);editor.end_playtest()
 check(JSON.stringify(editor.model.data)==original and editor.model.data.links[0].breakable,"return to editor preserves original link definition")
 editor.model.save_as("breakable_link");editor.model.reset();editor.model.load_named("breakable_link")
 check(editor.model.data.links[0].breakable,"saving after playtest preserves the original link")
 editor.selection=[{"kind":"links","index":0}];editor.delete_selection();check(editor.model.data.links.is_empty(),"editor deletes selected breakable link")
 editor.model.undo();check(editor.model.data.links.size()==1 and editor.model.data.links[0].breakable,"undo restores deleted breakable link")
 var bad:Dictionary=editor.model.data.duplicate(true);bad.links[0].breakable="yes"
 check(not editor.model.validation(bad).is_empty(),"invalid breakable-link flag is rejected")
 editor.selection=[{"kind":"bodies","index":0},{"kind":"bodies","index":1}];editor.duplicate_selection()
 check(editor.model.data.links.size()==2 and editor.model.data.links[1].breakable,"duplicating both endpoints preserves link breakability")
 print("RESULT: %d failure(s)" % failures);quit(1 if failures else 0)
