extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var progress=root.get_node("Progress")
	for index in [0,2]:
		progress.current_level=index
		var game=load("res://scenes/main.tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		game.selected_bodies.append(game.target)
		Input.action_press("ui_up")
		var start:=Time.get_ticks_usec()
		var count:=0
		for tick in 240:
			game._physics_process(1.0/120)
			count+=1
			if game.won:break
		Input.action_release("ui_up")
		print("%s: %.3fs wall / %.3fs simulated, headless"%[game.level_data.title,(Time.get_ticks_usec()-start)/1000000.0,count/120.0])
		game.free()
	quit()
