extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var progress=root.get_node("Progress")
	progress.save_path="/tmp/tangle-overhaul-replays.json"
	var failures:=0
	for index in [0,2]:
		progress.current_level=index
		progress.completed.clear()
		var game=load("res://scenes/main.tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		var start:Vector2=game.world.bodies[game.target].p
		var stage:=false
		if index==0:
			game.selected_bodies.append(2)
			Input.action_press("ui_left")
			for tick in 360:game._physics_process(1.0/120)
			Input.action_release("ui_left")
			stage=game.mechanisms.signals.get("open",false) and game.mechanisms.doors[0].fraction>0.98
			game.selected_bodies.clear()
			game.selected_bodies.append(game.target)
			Input.action_press("ui_right")
			for tick in 1200:
				if tick==60:Input.action_press("ui_up")
				if tick==150:Input.action_release("ui_up")
				game._physics_process(1.0/120)
				if game.won:break
			Input.action_release("ui_right")
			Input.action_release("ui_up")
		else:
			game.selected_bodies.append(game.target)
			var initial:float=game.world.ropes[0].length
			Input.action_press("ui_down")
			for tick in 144:game._physics_process(1.0/120)
			Input.action_release("ui_down")
			stage=game.world.ropes[0].length > initial+100
			Input.action_press("ui_right")
			Input.action_press("ui_up")
			for tick in 1200:
				if tick==120:Input.action_release("ui_up")
				game._physics_process(1.0/120)
				if game.won:break
			Input.action_release("ui_right")
			Input.action_release("ui_up")
		var completed:bool=game.won and progress.completed.has(index)
		game.reset_level()
		var reset:bool=not game.won and game.selected_bodies.is_empty() and game.world.bodies[game.target].p.is_equal_approx(start)
		if index==0:reset=reset and not game.mechanisms.switches[0].active and game.mechanisms.doors[0].fraction==0
		var ok:=stage and completed and reset
		if not ok:failures+=1
		print("%s level %d %s: stage=%s completion=%s restart=%s" % ["PASS" if ok else "FAIL",index+1,game.level_data.title,stage,completed,reset])
		game.free()
	if FileAccess.file_exists(progress.save_path):DirAccess.remove_absolute(progress.save_path)
	print("RESULT %d/2" % [2-failures])
	quit(1 if failures else 0)
