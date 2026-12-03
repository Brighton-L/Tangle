extends SceneTree
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 var dir:="/tmp/tangle-save-name-test";DirAccess.make_dir_recursive_absolute(dir)
 for name in ["Original","Original_","New_Name","Existing","different_filename"]:DirAccess.remove_absolute(dir+"/"+name+".json")
 editor.model.directory=dir;editor.name_edit.text="Original";editor.save_level()
 check(editor.model.filename=="Original" and FileAccess.file_exists(dir+"/Original.json"),"initial save")
 editor.model.data.description="changed design";editor.name_edit.text="New Name";editor.save_level()
 var original=JSON.parse_string(FileAccess.get_file_as_string(dir+"/Original.json"))
 var copy=JSON.parse_string(FileAccess.get_file_as_string(dir+"/New_Name.json"))
 check(original.level.title=="Original" and original.level.description!="changed design" and copy.level.title=="New Name" and copy.level.description=="changed design","renaming and saving creates a new file without changing original")
 editor.model.data.description="second save";editor.save_level();copy=JSON.parse_string(FileAccess.get_file_as_string(dir+"/New_Name.json"))
 check(copy.level.description=="second save","subsequent save updates the new level")
 editor.model.data.title="Existing";editor.model.save_as("Existing");editor.name_edit.text="New Name";editor.save_level()
 check(editor.model.filename=="Existing" and editor.status.text.contains("exists"),"existing destination is protected")
 editor.model.load_named("Original");editor.name_edit.text="Original";editor.model.data.description="updated original";editor.save_level()
 check(editor.model.filename=="Original" and JSON.parse_string(FileAccess.get_file_as_string(dir+"/Original.json")).level.description=="updated original","loading and saving unchanged title updates its file")
 editor.model.save_as("different_filename");editor.name_edit.text="Original";editor.model.data.description="alias save";editor.save_level()
 check(editor.model.filename=="different_filename" and JSON.parse_string(FileAccess.get_file_as_string(dir+"/different_filename.json")).level.description=="alias save","Save As filename may differ from unchanged title")
 editor.name_edit.text="Original_";editor.save_level();editor.name_edit.text="Original ";editor.save_level()
 check(editor.model.filename=="Original_" and editor.status.text.contains("exists"),"sanitized-name collision preserves existing file")
 print("RESULT failures=",failures);quit(1 if failures else 0)
