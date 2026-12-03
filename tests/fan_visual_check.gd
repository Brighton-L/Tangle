extends SceneTree
const FV=preload("res://scripts/fan_visual.gd")
const W=preload("res://scripts/world.gd")
var failures:=0
class DrawProbe extends Node2D:
 var drawn:=false
 func _draw()->void:
  FV.draw(self,Rect2(30,30,200,160),Vector2(0,-700),1.0,true)
  FV.draw(self,Rect2(250,30,100,160),Vector2(700,0),0.0,false)
  drawn=true
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func drag(c:Control,a:Vector2,b:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=c.to_screen(a);c._gui_input(e)
 var m:=InputEventMouseMotion.new();m.position=c.to_screen(b);m.relative=c.to_screen(b)-c.to_screen(a);c._gui_input(m)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=c.to_screen(b);c._gui_input(e)
func run()->void:
 var probe:=DrawProbe.new();root.add_child(probe)
 for i in 3:await process_frame
 check(probe.drawn,"active and inactive fan draw callbacks execute without script errors")
 var oriented:=true
 for v in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2(1,-1)]:
  var rect:=Rect2(40,50,160,120);var geometry:=FV.layout(rect,v*500)
  oriented=oriented and geometry.direction.distance_to(v.normalized())<0.00001
  oriented=oriented and (geometry.arrow_end-geometry.arrow_start).dot(v)>0
  oriented=oriented and rect.has_point(geometry.center) and rect.has_point(geometry.arrow_start) and rect.has_point(geometry.arrow_end)
 check(oriented,"fan arrows follow force direction within the airflow region")
 check(FV.angular_speed(Vector2(0,1000))>FV.angular_speed(Vector2(0,250)) and FV.angular_speed(Vector2.ZERO)==0,"blade speed follows force strength")
 var step:=0.0
 for i in 60:step=FV.advance_phase(step,Vector2(0,-500),1.0/60,true)
 var once:=FV.advance_phase(0,Vector2(0,-500),1.0,true)
 check(absf(step-once)<0.00001,"animation is frame-rate independent for equal elapsed time")
 check(FV.advance_phase(1.23,Vector2(0,-500),1,false)==1.23,"inactive fan phase remains stationary")
 var e=load("res://scenes/level_editor.tscn").instantiate();root.add_child(e);await process_frame
 e.snap_enabled=false;e.canvas.set_process(false);e.place_rect("Fan",Rect2(200,120,120,100))
 var fan:Dictionary=e.model.data.fans[0];var selection:Dictionary=e.canvas.hit_item(Vector2(250,160))
 check(selection.get("kind","")=="fans" and e.is_selected("fans",0),"fan region remains selectable")
 e.tool="Select";drag(e.canvas,Vector2(320,220),Vector2(350,250))
 check(fan.rect[2]==150 and fan.rect[3]==130,"fan resize handle still works")
 drag(e.canvas,Vector2(230,150),Vector2(250,160))
 check(fan.rect[0]==220 and fan.rect[1]==130,"fan region remains draggable")
 fan.force=[500,0];e.canvas._process(0.5)
 var phase:float=e.canvas.fan_visual_phases[0]
 check(phase>0 and FV.layout(Rect2(220,130,150,130),Vector2(fan.force[0],fan.force[1])).direction==Vector2.RIGHT,"editor preview animates and follows edited direction")
 e.place_rect("Switch",Rect2(40,40,30,30));e.connect_signal({"kind":"switches","index":0},{"kind":"fans","index":0})
 var prior:float=e.canvas.fan_visual_phases[0];e.canvas._process(0.5)
 check(not e.canvas.fan_preview_enabled(0) and e.canvas.fan_visual_phases[0]==prior,"trigger-linked editor preview stays still while untriggered")
 var editor_draws:=[0]
 e.canvas.draw.connect(func():editor_draws[0]+=1)
 e.canvas.queue_redraw();await process_frame;await process_frame
 check(editor_draws[0]>0,"editor canvas executes its fan draw path")
 e.place("Target",Vector2(100,300));e.place("Goal",Vector2(700,100))
 var design_before:=JSON.stringify(e.model.data)
 e.start_playtest();var play=e.playtest;play.set_process(false);play.set_physics_process(false)
 play._physics_process(1.0/120);play._process(0.1)
 var off_phase:float=play.fan_visual_phases[0]
 play._process(0.5)
 check(not play.world.fans[0].enabled and play.fan_visual_phases[0]==off_phase,"editor playtest linked fan stays stationary while off")
 play.world.bodies[play.target].p=Vector2(50,50);play.world.bodies[play.target].old=Vector2(50,50)
 play._physics_process(1.0/120);play._process(0.25)
 check(play.world.fans[0].enabled and play.fan_visual_phases[0]!=off_phase,"editor playtest fan spins after its switch activates")
 e.end_playtest();check(JSON.stringify(e.model.data)==design_before,"fan animation does not mutate editor design")
 var g=load("res://scenes/fun_lab.tscn").instantiate();root.add_child(g);g.set_process(false);g.set_physics_process(false)
 g.world=W.new();g.world.fans=[{"rect":Rect2(0,0,300,300),"force":Vector2(500,0),"enabled":true}]
 var b:int=g.world.add_body(Vector2(100,100),10,1,Color.WHITE);g.world.bodies[b].gravity=0
 var baseline:=W.new();baseline.fans=[{"rect":Rect2(0,0,300,300),"force":Vector2(500,0),"enabled":true}]
 var b2:=baseline.add_body(Vector2(100,100),10,1,Color.WHITE);baseline.bodies[b2].gravity=0
 var game_draws:=[0]
 g.draw.connect(func():game_draws[0]+=1)
 g.queue_redraw();await process_frame;await process_frame
 check(game_draws[0]>0,"gameplay canvas executes its fan draw path")
 var fan_before:=JSON.stringify(g.world.fans)
 for i in 120:
  g._process(1.0/120);g.world.step(1.0/120,[],0);baseline.step(1.0/120,[],0)
 check(g.fan_visual_phases[0]>0 and JSON.stringify(g.world.fans)==fan_before,"gameplay animation advances without changing fan configuration")
 check(g.world.bodies[b].p.distance_to(baseline.bodies[b2].p)<0.00001 and g.world.bodies[b].v.distance_to(baseline.bodies[b2].v)<0.00001 and g.world.walls.is_empty(),"fan animation leaves forces, motion and collision geometry unchanged")
 g.world.fans[0].enabled=false;var stopped:float=g.fan_visual_phases[0];g._process(1.0)
 check(g.fan_visual_phases[0]==stopped,"gameplay disabled fan keeps its current blade angle")
 g.world.fans[0].enabled=true;g._process(0.2)
 check(g.fan_visual_phases[0]!=stopped,"gameplay fan resumes from the stopped angle")
 g.paused=true;stopped=g.fan_visual_phases[0];g._process(1.0)
 check(g.fan_visual_phases[0]==stopped,"paused gameplay freezes blade animation")
 var progress=root.get_node("Progress");progress.save_path="/tmp/tangle-fan-visual-progress.json"
 var total:=0;var loaded:=0
 for i in e.model.Levels.all().size():
  if e.model.Levels.all()[i].get("fans",[]).is_empty():continue
  total+=1;progress.current_level=i
  var level=load("res://scenes/main.tscn").instantiate();root.add_child(level);level.set_process(false);level.set_physics_process(false)
  if level.world.fans.size()==e.model.Levels.all()[i].fans.size():loaded+=1
  level.free()
 check(total>0 and loaded==total,"all %d existing fan-containing campaign levels load" % total)
 # Timing only visual-state updates, with no rendering; not a rendered FPS test.
 g.paused=false;g.world=W.new()
 for i in 20:g.world.fans.append({"rect":Rect2(0,0,100,100),"force":Vector2(500,0)})
 var started:=Time.get_ticks_usec()
 for frame in 3000:g._process(1.0/60)
 print("PERF 20 fan animation-state updates: %.4f ms/frame (headless; drawing excluded)" % ((Time.get_ticks_usec()-started)/3000.0/1000.0))
 print("RESULT: %d failure(s)" % failures);quit(1 if failures else 0)
