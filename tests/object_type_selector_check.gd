extends SceneTree
const L=preload('res://scripts/levels.gd')
const W=preload('res://scripts/world.gd')
var fails:=0
func check(ok:bool,name:String)->void:
 print(('PASS ' if ok else 'FAIL ')+name)
 if not ok:fails+=1
func _initialize()->void:call_deferred('run')
func run()->void:
 var e=load('res://scenes/level_editor.tscn').instantiate();root.add_child(e);await process_frame
 e.model.directory='/tmp/tangle-object-selector-test'
 e.place('Target',Vector2(200,200));e.place('Object',Vector2(300,200));e.place('Goal',Vector2(700,100));e.tool='Rigid link';e.add_connection(0,1)
 var original_link:Dictionary=e.model.data.links[0].duplicate(true)
 e.selection=[{'kind':'bodies','index':1}];e.refresh_properties();await process_frame
 var picker:OptionButton
 for child in e.properties.get_children():
  if child is OptionButton:picker=child
 check(picker!=null and picker.item_count==9,'type selector shows nine base types')
 picker.item_selected.emit(1)
 check(e.model.data.bodies[1].light and e.model.data.bodies[1].mass==0.5 and e.model.data.links[0]==original_link,'Light conversion preserves connections')
 e.model.undo();check(not e.model.data.bodies[1].get('light',false),'undo restores object type')
 e.model.redo();check(e.model.data.bodies[1].light,'redo restores Light')
 e.selection=[{'kind':'bodies','index':0}];e.refresh_properties();await process_frame
 for child in e.properties.get_children():
  if child is OptionButton:picker=child
 picker.item_selected.emit(4)
 check(e.model.data.bodies[0].cap and not e.model.data.bodies[0].get('target',false),'cap conversion clears target')
 e.selection=[{'kind':'bodies','index':0},{'kind':'bodies','index':1}];e.refresh_properties();await process_frame
 for child in e.properties.get_children():
  if child is OptionButton:picker=child
 picker.item_selected.emit(2)
 check(e.model.data.bodies[0].mass==5 and e.model.data.bodies[1].mass==5 and e.model.data.links.size()==1,'multi-selection converts both to Heavy')
 e.selection=[{'kind':'bodies','index':0}];e.refresh_properties();await process_frame
 var buoyant:CheckBox
 for child in e.properties.get_children():
  if child is CheckBox and child.text=='Buoyancy':buoyant=child
 if buoyant:buoyant.button_pressed=true
 check(buoyant!=null and e.model.data.bodies[0].buoyancy==1000,'property toggle adds buoyancy')
 var err:String=e.model.save_as('object_types');e.model.reset();var loaded:String=e.model.load_named('object_types')
 check(err.is_empty() and loaded.is_empty() and e.model.data.bodies[0].mass==5 and e.model.data.bodies[0].buoyancy==1000,'save/load preserves selected type and property')
 var w:=W.new();L.populate(w,e.model.data)
 check(w.bodies[0].inv==0.2 and w.bodies[0].buoyancy==1000,'runtime receives converted object settings')
 print('RESULT failures=',fails);quit(1 if fails else 0)
