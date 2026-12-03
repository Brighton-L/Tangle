extends SceneTree
const Style=preload("res://scripts/object_style.gd")
const Levels=preload("res://scripts/levels.gd")
const World=preload("res://scripts/world.gd")
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 check(Style.definition_color({})==Style.NORMAL,"ordinary objects remain blue")
 check(Style.definition_color({"target":true})==Style.TARGET,"ordinary target remains gold")
 check(Style.definition_color({"mass":5})==Style.HEAVY,"heavy object is red")
 check(Style.definition_color({"buoyancy":1000})==Style.BUOYANT,"buoyant object is green")
 check(Style.definition_color({"sticky":true})==Style.STICKY,"sticky object is pink")
 check(Style.definition_color({"mass":5,"buoyancy":1000})==Style.BUOYANT and Style.definition_color({"mass":5,"buoyancy":1000,"sticky":true})==Style.STICKY,"combined properties use sticky then buoyant color")
 check(Style.definition_color({"target":true,"sticky":true})==Style.STICKY,"special target uses its property color")
 var d:Dictionary={"bodies":[{"p":[100,100],"mass":5},{"p":[200,100],"buoyancy":1000},{"p":[300,100],"sticky":true,"target":true},{"p":[400,100],"fixed":true}],"ropes":[]}
 var w:=World.new();var target:=Levels.populate(w,d)
 check(target==2 and w.bodies[0].color==Style.HEAVY and w.bodies[1].color==Style.BUOYANT and w.bodies[2].color==Style.STICKY and w.bodies[3].color==Style.ANCHOR,"level loader uses the same colors and preserves target")
 check(w.bodies[0].inv==0.2 and w.bodies[1].buoyancy==1000 and w.bodies[2].sticky,"colors do not alter object properties")
 var custom:=w.add_body(Vector2(500,100),10,1,Color.WHITE);w.bodies[custom].buoyancy=1000
 check(Style.runtime_color(w.bodies[custom])==Style.BUOYANT,"runtime-created buoyant objects are green")
 w.bodies[custom].sticky=true
 check(Style.runtime_color(w.bodies[custom])==Style.STICKY,"runtime sticky property takes precedence")
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.place("Heavy",Vector2(100,100));editor.place("Buoyant",Vector2(200,100));editor.place("Sticky",Vector2(300,100));editor.place("Target",Vector2(400,100));editor.place("Goal",Vector2(700,100))
 var bodies:Array=editor.model.data.bodies
 check(Style.definition_color(bodies[0])==Style.HEAVY and Style.definition_color(bodies[1])==Style.BUOYANT and Style.definition_color(bodies[2])==Style.STICKY,"editor placement colors match object mechanics")
 editor.select_item({"kind":"bodies","index":3},false);await process_frame
 var sticky_box:CheckBox
 for item in editor.properties.get_children():
  if item is CheckBox and item.text=="Sticky":sticky_box=item
 if sticky_box:sticky_box.button_pressed=true
 check(sticky_box!=null and bodies[3].sticky and Style.definition_color(bodies[3])==Style.STICKY,"editing sticky property updates target fill")
 var before:=JSON.stringify(editor.model.data);editor.start_playtest();var game=editor.playtest
 check(game!=null and game.world.bodies[0].color==Style.HEAVY and game.world.bodies[1].color==Style.BUOYANT and game.world.bodies[2].color==Style.STICKY and game.world.bodies[3].color==Style.STICKY,"editor playtest colors agree with the editor")
 editor.end_playtest();check(JSON.stringify(editor.model.data)==before,"color handling leaves level data unchanged")
 print("RESULT: %d failure(s)" % failures);quit(1 if failures else 0)
