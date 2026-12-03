extends SceneTree
const W=preload("res://scripts/world.gd")
var failures:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func click(canvas:Control,p:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=canvas.to_screen(p);canvas._gui_input(e)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=canvas.to_screen(p);canvas._gui_input(e)
func gameplay_click(play:Node2D,p:Vector2,shift:=false)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.shift_pressed=shift;play._unhandled_input(e)
func press_p(play:Node2D)->void:
 var e:=InputEventKey.new();e.keycode=KEY_P;e.pressed=true;play._unhandled_input(e)
func run()->void:
 var w:=W.new();var body:=w.add_body(Vector2(100,60),10,1,Color.PINK)
 w.bodies[body].sticky=true;w.bodies[body].sticky_strength=2000.0
 var adhesive:=Rect2(0,100,200,15);w.adhesives.append(adhesive);w.walls.append(adhesive)
 var first:=-1;var detach_count:=0;var previous:=false
 for i in 300:
  w.step(1.0/120.0,[],0,[])
  var now:bool=w.bodies[body].has("stuck_at")
  if now and first<0:first=i
  if previous and not now:detach_count+=1
  previous=now
 check(first>=0 and detach_count==0 and previous,"falling sticky object captures and stays attached for 300 steps")
 check(absf(w.bodies[body].p.y-90.0)<0.001 and w.bodies[body].v.length()<0.001,"attachment rests at collision clearance with zero impact velocity")
 for i in 300:w.step(1.0/120.0,[],0,[body],1.0)
 check(w.bodies[body].has("stuck_at"),"holding right movement does not unstick attached object")
 var linked:=W.new();var attached:=linked.add_body(Vector2(100,90),10,1,Color.PINK);var mover:=linked.add_body(Vector2(100,50),10,1,Color.WHITE)
 linked.bodies[attached].sticky=true;linked.bodies[attached].sticky_strength=2000.0;linked.add_link(attached,mover,40)
 linked.adhesives.append(adhesive);linked.walls.append(adhesive);linked.step(1.0/120.0,[],0,[])
 for i in 300:linked.step(1.0/120.0,[],0,[mover],1.0)
 check(linked.bodies[attached].has("stuck_at"),"moving a linked object does not pull normal sticky attachment free")
 var wall:=W.new();wall.gravity_zones=[{"rect":Rect2(-100,-100,500,500),"gravity":Vector2.ZERO}]
 var wall_ball:=wall.add_body(Vector2(60,150),10,1,Color.PINK);wall.bodies[wall_ball].sticky=true;wall.bodies[wall_ball].v=Vector2(250,0)
 wall.adhesives.append(Rect2(100,100,20,100));wall.walls.append(wall.adhesives[0])
 for i in 120:wall.step(1.0/120.0,[],0,[])
 check(wall.bodies[wall_ball].has("stuck_at") and absf(wall.bodies[wall_ball].p.x-90.0)<0.01,"sticky object captures vertical adhesive wall")
 var ceiling:=W.new();ceiling.gravity_zones=[{"rect":Rect2(-100,-100,500,500),"gravity":Vector2.ZERO}]
 var ceiling_ball:=ceiling.add_body(Vector2(100,160),10,1,Color.PINK);ceiling.bodies[ceiling_ball].sticky=true;ceiling.bodies[ceiling_ball].v=Vector2(0,-250)
 ceiling.adhesives.append(Rect2(0,100,200,20));ceiling.walls.append(ceiling.adhesives[0])
 for i in 120:ceiling.step(1.0/120.0,[],0,[])
 check(ceiling.bodies[ceiling_ball].has("stuck_at") and absf(ceiling.bodies[ceiling_ball].p.y-130.0)<0.01,"sticky object captures underside of adhesive ceiling")
 var plain:=W.new();var ordinary:=plain.add_body(Vector2(100,60),10,1,Color.PINK);plain.bodies[ordinary].sticky=true;plain.walls.append(adhesive)
 for i in 100:plain.step(1.0/120.0,[],0,[])
 check(not plain.bodies[ordinary].has("stuck_at"),"ordinary wall still cannot attach")
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.snap_enabled=false
 editor.tool="Sticky";click(editor.canvas,Vector2(100,60));click(editor.canvas,Vector2(150,60))
 check(editor.model.data.bodies[0].sticky_strength==50000.0 and editor.model.data.bodies[0].sticky_strength_version==2,"new sticky objects use stronger default")
 editor.tool="Object";click(editor.canvas,Vector2(300,60))
 editor.tool="Target";click(editor.canvas,Vector2(700,300))
 editor.tool="Goal";click(editor.canvas,Vector2(700,100))
 editor.place_rect("Adhesive",adhesive)
 var legacy:Dictionary=editor.model.data.duplicate(true)
 legacy.bodies[0].sticky_strength=2000.0;legacy.bodies[0].erase("sticky_strength_version")
 check(editor.model.normalize(legacy).bodies[0].sticky_strength==50000.0,"old default sticky strength migrates on load")
 legacy.bodies[0].sticky_strength=1000.0
 check(editor.model.normalize(legacy).bodies[0].sticky_strength==1000.0,"explicit nondefault stick force remains configurable")
 var fixture:=FileAccess.open("res://tests/fixtures/SquareStickerThingv2.json",FileAccess.READ)
 var saved_user_level:Dictionary=editor.model.normalize(JSON.parse_string(fixture.get_as_text()).level)
 check(saved_user_level.bodies[4].sticky_strength==50000.0,"SquareStickerThingv2 fixture gets stronger old-default adhesion on load")
 var design_before:=JSON.stringify(editor.model.data)
 editor.start_playtest();var play=editor.playtest;play.set_physics_process(false)
 for i in 80:play._physics_process(1.0/120.0)
 check(play.world.bodies[0].has("stuck_at") and play.world.bodies[1].has("stuck_at"),"editor-placed sticky objects attach during playtest")
 press_p(play);check(play.world.bodies[0].has("stuck_at") and play.world.bodies[1].has("stuck_at"),"P with no selection does nothing")
 gameplay_click(play,play.world.bodies[0].p);gameplay_click(play,play.world.bodies[1].p,true)
 check(play.selected_bodies.has(0) and play.selected_bodies.has(1),"Shift-click selects both sticky objects")
 var before_v:Vector2=play.world.bodies[0].v
 press_p(play)
 check(not play.world.bodies[0].has("stuck_at") and not play.world.bodies[1].has("stuck_at"),"P releases all selected sticky objects")
 check(play.world.bodies[0].v==before_v and absf(play.world.bodies[0].p.y-(adhesive.position.y-play.world.bodies[0].r))<0.01,"P adds no launch impulse or position jump y %.2f r %.2f" % [play.world.bodies[0].p.y,play.world.bodies[0].r])
 play._physics_process(1.0/120.0)
 check(not play.world.bodies[0].has("stuck_at") and not play.world.bodies[1].has("stuck_at"),"release cooldown prevents same-frame reattachment")
 for i in 50:play._physics_process(1.0/120.0)
 check(play.world.bodies[0].has("stuck_at") and play.world.bodies[1].has("stuck_at"),"released objects can attach again after cooldown")
 play.selected_bodies.clear();gameplay_click(play,play.world.bodies[2].p);press_p(play)
 check(play.world.bodies[0].has("stuck_at") and play.world.bodies[1].has("stuck_at"),"P with only ordinary object selected leaves sticky attachments")
 play.reset_level();check(not play.world.bodies[0].has("stuck_at") and absf(play.world.bodies[0].p.y-60.0)<0.01,"restart restores unstuck design positions y %.2f" % play.world.bodies[0].p.y)
 editor.end_playtest();check(JSON.stringify(editor.model.data)==design_before,"return to edit preserves original sticky design")
 editor.model.directory="/tmp/tangle-sticky-release";var err:String=editor.model.save_as("sticky_release")
 editor.model.reset();var loaded:String=editor.model.load_named("sticky_release")
 check(err=="" and loaded=="" and editor.model.data.bodies[0].get("sticky",false),"save/load preserves sticky object and adhesive")
 print("Failures: ",failures);quit(1 if failures else 0)
