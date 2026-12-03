extends SceneTree
const Spy=preload("res://tests/manual_break_world.gd")
const World=preload("res://scripts/world.gd")
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func key(game,code:int,echo:=false,ctrl:=false,pressed:=true)->void:
 var event:=InputEventKey.new();event.keycode=code;event.pressed=pressed;event.echo=echo;event.ctrl_pressed=ctrl
 game._unhandled_input(event)
func build(game)->void:
 game.world=Spy.new();game.selected_bodies.clear()
 for i in 5:game.world.add_body(Vector2(100+i*90,180),10,1,Color.WHITE,i==0)
 for pair in [[0,1],[1,2],[2,3],[1,3],[1,4]]:
  var ri:int=game.world.add_rope(pair[0],pair[1],250,50,400)
  game.world.ropes[ri].type="breakable" if ri<3 else "ordinary" if ri==3 else "elastic"
 game.world.add_link(1,4,270)
func active(game,index:int)->bool:return game.world.ropes[index].active
func swinging_world()->World:
 var w:=World.new()
 w.gravity_zones=[{"rect":Rect2(-1000,-1000,3000,3000),"gravity":Vector2.ZERO}]
 w.add_body(Vector2(200,200),8,1,Color.WHITE,true)
 var b:=w.add_body(Vector2(300,200),14,1,Color.WHITE)
 w.bodies[b].v=Vector2(0,160)
 var r:=w.add_rope(0,1,100,70,150);w.ropes[r].type="breakable"
 for i in 30:w.step(1.0/120,[],0)
 return w
func run()->void:
 var g=load("res://scenes/fun_lab.tscn").instantiate();root.add_child(g);g.set_physics_process(false)
 build(g);g.selected_bodies.assign([3]);key(g,KEY_L)
 check(g.world.break_calls==[2] and not active(g,2) and active(g,3),"one selected object breaks its single attached breakable rope")
 build(g);g.selected_bodies.assign([1]);key(g,KEY_L)
 check(not active(g,0) and not active(g,1),"one object breaks multiple directly attached breakable ropes")
 check(active(g,2) and active(g,3) and active(g,4) and g.world.links[0].active,"remote breakable, ordinary, elastic and rigid connections stay intact")
 check(g.world.break_calls==[0,1],"one break call per affected rope")
 key(g,KEY_L);check(g.world.break_calls==[0,1],"pressing again ignores ropes already broken")
 build(g);g.selected_bodies.assign([2]);key(g,KEY_L)
 check(active(g,0) and not active(g,1) and not active(g,2),"selected object breaks connections to unselected neighbors")
 build(g);g.selected_bodies.assign([1,2]);key(g,KEY_L)
 check(g.world.break_calls==[0,1,2] and not active(g,0) and not active(g,1) and not active(g,2),"multiple selections break all ropes and shared rope only once")
 build(g);g.select_at(g.world.bodies[1].p);g.select_at(g.world.bodies[2].p,true);key(g,KEY_L)
 check(g.selected_bodies==[1,2] and g.world.break_calls==[0,1,2],"Shift-click selection works with L")
 build(g);key(g,KEY_L);check(g.world.break_calls.is_empty(),"no selection does nothing")
 build(g);g.selected_bodies.assign([4]);key(g,KEY_L);check(g.world.break_calls.is_empty(),"selection with no attached breakable rope does nothing")
 build(g);g.selected_bodies.assign([1]);key(g,KEY_L,true);key(g,KEY_L,false,true);key(g,KEY_L,false,false,false)
 check(g.world.break_calls.is_empty(),"key repeat, Ctrl shortcut and key release do not break")
 var input:=LineEdit.new();root.add_child(input);input.grab_focus();await process_frame
 build(g);g.selected_bodies.assign([1]);key(g,KEY_L)
 check(g.world.break_calls.is_empty(),"text field focus prevents gameplay break")
 input.release_focus();input.queue_free()
 build(g);g.selected_bodies.assign([1]);key(g,KEY_A)
 check(g.world.break_calls.is_empty(),"other keys do not trigger breakage")
 var control:=swinging_world();g.world=swinging_world();g.selected_bodies.assign([1])
 var pos:Vector2=g.world.bodies[1].p;var vel:Vector2=g.world.bodies[1].v;var old:Vector2=g.world.bodies[1].old
 var tension:float=g.world.point(g.world.ropes[0],0).distance_to(g.world.point(g.world.ropes[0],g.world.ropes[0].n))
 check(vel.length()>10 and tension>90,"momentum test starts moving with a taut rope")
 key(g,KEY_L)
 check(not g.world.ropes[0].active and g.world.bodies[1].p==pos and g.world.bodies[1].v==vel and g.world.bodies[1].old==old,"break preserves position, velocity and previous position immediately")
 control.break_rope(0)
 for i in 60:
  g.world.step(1.0/120,[],0);control.step(1.0/120,[],0)
 check(g.world.bodies[1].p.distance_to(control.bodies[1].p)<0.0001 and g.world.bodies[1].v.distance_to(control.bodies[1].v)<0.0001,"release matches existing break path over 60 physics steps")
 check(not g.world.ropes[0].active and g.attached_ropes().is_empty(),"broken rope stays out of selected reel and active constraints")
 var progress=root.get_node("Progress");progress.save_path="/tmp/tangle-manual-break-progress.json";progress.achievements.clear()
 build(g);g.scenario="level";g.selected_bodies.assign([2]);key(g,KEY_L)
 check(progress.achievements.has("snap") and progress.achievements.has("divorce"),"campaign manual break records snap and actual split achievements")
 progress.achievements.clear();build(g);g.selected_bodies.assign([3]);key(g,KEY_L)
 check(progress.achievements.has("snap") and not progress.achievements.has("divorce"),"breaking a redundant connection does not award a split")
 g.scenario="fun_lab"
 progress.achievements.clear();progress.current_level=14
 var campaign=load("res://scenes/main.tscn").instantiate();root.add_child(campaign);campaign.set_physics_process(false)
 campaign.select_at(campaign.world.bodies[campaign.target].p);key(campaign,KEY_L)
 check(not campaign.world.ropes[0].active,"L breaks the selected campaign rope")
 key(campaign,KEY_R);check(campaign.world.ropes[0].active and campaign.world.ropes[0].type=="breakable","campaign restart restores the breakable rope")
 campaign.free()
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.model.directory="/tmp/tangle-manual-break-levels"
 editor.place("Target",Vector2(300,300));editor.place("Anchor",Vector2(300,80));editor.place("Goal",Vector2(500,180));editor.tool="Breakable";editor.add_connection(0,1)
 var original:String=JSON.stringify(editor.model.data)
 var error:String=editor.model.save_as("manual_break_test");check(error.is_empty(),"save editor breakable level")
 error=editor.model.load_named("manual_break_test");check(error.is_empty() and editor.model.data.ropes[0].type=="breakable","load preserves breakable classification")
 var saved:String=JSON.stringify(editor.model.data);editor.start_playtest();var play=editor.playtest;play.set_physics_process(false);play.select_at(play.world.bodies[play.target].p);key(play,KEY_L)
 check(not play.world.ropes[0].active,"L breaks an editor-created rope in playtest")
 play.reset_level();check(play.world.ropes[0].active and play.world.ropes[0].type=="breakable","playtest restart restores broken rope")
 play.select_at(play.world.bodies[play.target].p);key(play,KEY_L);editor.end_playtest()
 check(JSON.stringify(editor.model.data)==saved and editor.model.data.ropes[0].type=="breakable","return to edit preserves saved design after manual break")
 error=editor.model.save_as("manual_break_test");editor.model.reset();error=editor.model.load_named("manual_break_test")
 check(error.is_empty() and editor.model.data.ropes[0].type=="breakable","save and reload after playtest preserve original rope")
 check(JSON.parse_string(original).ropes[0].type=="breakable","original design remains breakable")
 print("RESULT: %d failure(s)" % failures)
 quit(1 if failures else 0)
