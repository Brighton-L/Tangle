extends SceneTree
const Magnet=preload("res://scripts/magnet.gd")
const Rocket=preload("res://scripts/rocket_engine.gd")
var fails:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:fails+=1
func _initialize()->void:call_deferred("run")
func click(canvas:Control,p:Vector2)->void:
 var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true;event.position=canvas.to_screen(p);canvas._gui_input(event)
 event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=false;event.position=canvas.to_screen(p);canvas._gui_input(event)
func place(editor,tool:String,p:Vector2)->void:editor.tool=tool;click(editor.canvas,p)
func link(editor,a:Vector2,b:Vector2)->void:editor.tool="Rigid link";click(editor.canvas,a);click(editor.canvas,b)
func magnetic(editor,index:int)->bool:
 editor.selection=[{"kind":"bodies","index":index}];editor.refresh_properties()
 for box in editor.properties.get_children():
  if not box.is_queued_for_deletion() and box is CheckBox and box.text=="Magnetic":box.button_pressed=true;return editor.model.data.bodies[index].magnetic
 return false
func automatic(editor,index:int)->bool:
 editor.selection=[{"kind":"pivots","index":index}];editor.refresh_properties()
 for box in editor.properties.get_children():
  if not box.is_queued_for_deletion() and box is CheckBox and box.text=="Automatic rotation":box.button_pressed=true;return editor.model.data.pivots[index].automatic
 return false
func key(game,code:int)->void:
 var event:=InputEventKey.new();event.keycode=code;event.pressed=true;game._unhandled_input(event)
func advance(game,count:int)->void:
 for i in count:game._physics_process(1.0/120.0)
func reset_editor(editor)->void:editor.model.reset();editor.selection.clear();editor.refresh()
func run()->void:
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.model.directory="/tmp/tangle-magnet-auto-tests";editor.snap_enabled=false
 # Magnetic crane, including editor checkbox and save/load.
 place(editor,"Anchor",Vector2(300,75));place(editor,"Magnet",Vector2(300,140))
 for x in [265.0,300.0,335.0]:place(editor,"Object",Vector2(x,195))
 editor.model.data.bodies[2].target=true;place(editor,"Goal",Vector2(700,100));link(editor,Vector2(300,75),Vector2(300,140))
 check(magnetic(editor,2) and magnetic(editor,3) and magnetic(editor,4),"editor Magnetic checkbox configures three cargo objects")
 check(editor.model.validation(editor.model.data,true)=="","magnetic crane validates")
 var saved:String=editor.model.save_as("magnetic_crane");editor.model.reset();var loaded:String=editor.model.load_named("magnetic_crane")
 check(saved=="" and loaded=="" and editor.model.data.bodies[1].magnet and editor.model.data.bodies[4].magnetic,"magnet settings save and load")
 editor.start_playtest();var game=editor.playtest;game.set_physics_process(false)
 game.select_at(game.world.bodies[1].p)
 var original_y:float=game.world.bodies[3].p.y;advance(game,60)
 check(game.world.bodies[3].p.y<original_y-5,"editor-created crane lifts loose magnetic cargo")
 Input.action_press("buoyancy_decrease");advance(game,120);Input.action_release("buoyancy_decrease")
 check(absf(game.world.bodies[1].magnet_power)<0.001,"held Z reduces selected magnet power to zero")
 key(game,KEY_B);check(game.world.bodies[1].magnet_repulse,"B toggles selected magnet to repulsion")
 key(game,KEY_V);check(game.world.bodies[1].magnet_power==100 and not game.world.bodies[1].magnet_repulse,"V restores start power and attraction mode")
 game.reset_level();check(game.world.bodies[1].magnet_power==100 and not game.world.bodies[1].magnet_repulse,"restart restores magnet state")
 editor.end_playtest()
 # A launcher uses only contactless forces and an in-flight mode switch.
 reset_editor(editor)
 place(editor,"Magnet",Vector2(200,200));place(editor,"Target",Vector2(270,200));place(editor,"Goal",Vector2(700,100))
 check(magnetic(editor,1),"launcher cargo is magnetic")
 editor.model.data.gravity_zones=[{"rect":[0.0,0.0,800.0,420.0],"gravity":[0.0,0.0]}]
 editor.start_playtest();game=editor.playtest;game.set_physics_process(false)
 var start_x:float=game.world.bodies[1].p.x;advance(game,20)
 var attracted_x:float=game.world.bodies[1].p.x
 check(attracted_x<start_x,"attraction moves loose cargo without connection")
 game.select_at(game.world.bodies[0].p);key(game,KEY_B)
 var before_v:float=game.world.bodies[1].v.x;advance(game,8)
 check(game.world.bodies[1].v.x>before_v,"switching to repulsion changes cargo acceleration without teleportation")
 editor.end_playtest()
 # A free automatic motor carries a magnet and responds to Q/E.
 reset_editor(editor)
 place(editor,"Target",Vector2(300,220));place(editor,"Connection Cap",Vector2(250,220));place(editor,"Connection Cap",Vector2(300,290));place(editor,"Magnet",Vector2(300,330));place(editor,"Object",Vector2(345,330));place(editor,"Goal",Vector2(700,100))
 check(magnetic(editor,4),"sweeper cargo is magnetic")
 link(editor,Vector2(300,220),Vector2(250,220));link(editor,Vector2(300,220),Vector2(300,290));link(editor,Vector2(300,290),Vector2(300,330))
 editor.tool="Motorized Pivot";click(editor.canvas,Vector2(300,220));click(editor.canvas,Vector2(250,220));click(editor.canvas,Vector2(300,290))
 check(automatic(editor,0) and editor.model.validation(editor.model.data,true)=="","editor enables Automatic on mobile pivot")
 editor.model.data.pivots[0].breakable=true
 editor.model.data.gravity_zones=[{"rect":[0.0,0.0,800.0,420.0],"gravity":[0.0,0.0]}]
 var source:=JSON.stringify(editor.model.data);saved=editor.model.save_as("automatic_sweeper");editor.model.reset();loaded=editor.model.load_named("automatic_sweeper")
 check(saved=="" and loaded=="" and editor.model.data.pivots[0].automatic,"automatic pivot persists through save/load")
 editor.start_playtest();game=editor.playtest;game.set_physics_process(false)
 var first_angle:float=game.world.pivots[0].angle;var first_cargo:Vector2=game.world.bodies[4].p
 advance(game,180)
 check(game.world.pivots[0].angle>first_angle+1.0 and absf(game.world.pivots[0].measured_speed)>0.4,"mobile automatic pivot physically rotates at measured speed")
 check(game.world.bodies[4].p.distance_to(first_cargo)>5 and game.world.bodies[4].p.is_finite(),"automatic magnetic sweeper moves loose cargo")
 game.select_at(game.world.bodies[0].p);var speed_before:float=game.world.pivots[0].rotation_speed
 Input.action_press("pivot_clockwise");advance(game,60);Input.action_release("pivot_clockwise")
 check(game.world.pivots[0].rotation_speed>speed_before+0.3,"selected automatic pivot responds to held E")
 Input.action_press("pivot_counterclockwise");advance(game,60);Input.action_release("pivot_counterclockwise")
 check(absf(game.world.pivots[0].rotation_speed-speed_before)<0.03,"held Q decreases automatic speed")
 var body_velocity:Vector2=game.world.bodies[0].v
 key(game,KEY_L)
 check(not game.world.pivots[0].active and game.world.bodies[0].v==body_velocity and game.world.links[0].active,"L breaks automatic pivot without velocity reset or other link breakage")
 game.reset_level();check(absf(game.world.pivots[0].rotation_speed-1.0)<0.01,"reset restores automatic starting speed")
 editor.end_playtest();check(JSON.stringify(editor.model.data)==JSON.stringify(editor.model.normalize(JSON.parse_string(source))),"return keeps unsimulated magnet and motor design")
 # Automatic motor with a rocket engine on the rotating arm.
 reset_editor(editor)
 place(editor,"Target",Vector2(300,220));place(editor,"Connection Cap",Vector2(250,220));place(editor,"Connection Cap",Vector2(300,290));place(editor,"Rocket Engine",Vector2(300,330));place(editor,"Goal",Vector2(700,100))
 link(editor,Vector2(300,220),Vector2(250,220));link(editor,Vector2(300,220),Vector2(300,290));link(editor,Vector2(300,290),Vector2(300,330))
 editor.tool="Motorized Pivot";click(editor.canvas,Vector2(300,220));click(editor.canvas,Vector2(250,220));click(editor.canvas,Vector2(300,290))
 check(automatic(editor,0),"rotating rocket assembly uses Automatic pivot")
 editor.model.data.bodies[3].thrust_reference=2;editor.model.data.bodies[3].throttle_start=50
 editor.model.data.gravity_zones=[{"rect":[0.0,0.0,800.0,420.0],"gravity":[0.0,0.0]}]
 check(editor.model.validation(editor.model.data,true)=="","automatic rocket assembly validates")
 editor.start_playtest();game=editor.playtest;game.set_physics_process(false)
 var axis:Vector2=Rocket.direction(game.world.bodies,3);advance(game,120)
 check(Rocket.direction(game.world.bodies,3).distance_to(axis)>0.2 and game.world.bodies[3].p.is_finite(),"rocket thrust direction follows automatic arm geometry and stays finite")
 editor.end_playtest()
 print("RESULT failures=",fails);quit(1 if fails else 0)
