extends Node2D

const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
const FanVisual = preload("res://scripts/fan_visual.gd")
const ObjectStyle = preload("res://scripts/object_style.gd")
const LinkVisual = preload("res://scripts/link_visual.gd")
const AdjustableBuoyancy = preload("res://scripts/adjustable_buoyancy.gd")
const RocketEngine = preload("res://scripts/rocket_engine.gd")
const RocketVisual = preload("res://scripts/rocket_visual.gd")
const Magnet = preload("res://scripts/magnet.gd")
const MagnetVisual = preload("res://scripts/magnet_visual.gd")
var mechanisms
var fan_visual_world: TangleWorld
var fan_visual_phases: Array[float] = []
var world: TangleWorld
var selected_bodies: Array[int] = []
var horizontal_input := 0.0
var paused := false
var won := false
var failed := false
var goal_time := 0.0
var target := 0
var goal := Rect2(270, 150, 60, 52)
var scenario := "level"
var level_data: Dictionary = {}
var elapsed := 0.0
var restarts := 0
var stall_time := 0.0
var lab_index := 0
var active_ropes: Array[int] = []
const LAB_NAMES := ["Pendulum", "Smooth Lift", "Multi-Object Network", "Rope Collision", "Elastic Launch"]
const EXPERIMENTS_PATH := "res://levels/experiments.json"
var experiment_index := 0
var pulse_engaged: Array[int] = []
var pulse_rest: Array[float] = []
var experiment_data: Dictionary = {}
var pulse_action := ""

# Register physical keys once so playtest and campaign use the same actions.
func _enter_tree() -> void:
	for action in ["pivot_counterclockwise", "pivot_clockwise", "buoyancy_decrease", "buoyancy_increase", "rocket_counterclockwise", "rocket_clockwise"]:
		if not InputMap.has_action(action): InputMap.add_action(action)
	var q:=InputEventKey.new();q.physical_keycode=KEY_Q
	if not InputMap.action_has_event("pivot_counterclockwise",q):InputMap.action_add_event("pivot_counterclockwise",q)
	var e:=InputEventKey.new();e.physical_keycode=KEY_E
	if not InputMap.action_has_event("pivot_clockwise",e):InputMap.action_add_event("pivot_clockwise",e)
	var z:=InputEventKey.new();z.physical_keycode=KEY_Z
	if not InputMap.action_has_event("buoyancy_decrease",z):InputMap.action_add_event("buoyancy_decrease",z)
	var x:=InputEventKey.new();x.physical_keycode=KEY_X
	if not InputMap.action_has_event("buoyancy_increase",x):InputMap.action_add_event("buoyancy_increase",x)
	var f:=InputEventKey.new();f.physical_keycode=KEY_F
	if not InputMap.action_has_event("rocket_counterclockwise",f):InputMap.action_add_event("rocket_counterclockwise",f)
	var g:=InputEventKey.new();g.physical_keycode=KEY_G
	if not InputMap.action_has_event("rocket_clockwise",g):InputMap.action_add_event("rocket_clockwise",g)

func pivot_participant(index:int)->bool:
	if world==null:return false
	for pivot in world.pivots:
		if pivot.active and index in [pivot.a,pivot.p,pivot.b]:return true
	return false

# Animation state is visual-only and never modifies the simulated fan dictionaries.
func _process(delta: float) -> void:
	if world == null: return
	if fan_visual_world != world:
		fan_visual_world = world
		fan_visual_phases.clear()
	while fan_visual_phases.size() < world.fans.size(): fan_visual_phases.append(0.0)
	var animated := false
	for i in world.fans.size():
		var fan:Dictionary = world.fans[i]
		var active:bool = fan.get("enabled",true) and not paused and not won and not failed
		if active and FanVisual.angular_speed(fan.force) > 0:
			fan_visual_phases[i] = FanVisual.advance_phase(fan_visual_phases[i],fan.force,delta,true)
			animated = true
	if animated: queue_redraw()

func _ready() -> void:
	scenario = get_meta("scenario", "level")
	reset_level()
	if scenario == "level":
		var restart := Button.new()
		restart.text = "Restart"
		restart.position = Vector2(702, 12)
		restart.pressed.connect(func():
			restarts += 1
			if restarts >= 10: Progress.award("restarts")
			reset_level()
		)
		add_child(restart)
		var menu := Button.new()
		menu.text = "Levels"
		menu.position = Vector2(638, 12)
		menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
		add_child(menu)
	elif scenario == "experimental_lab":
		var previous := Button.new()
		previous.text = "◀ Test"
		previous.position = Vector2(520,10)
		previous.pressed.connect(func(): change_experiment(-1))
		add_child(previous)
		var next := Button.new()
		next.text = "Test ▶"
		next.position = Vector2(605,10)
		next.pressed.connect(func(): change_experiment(1))
		add_child(next)
		var menu := Button.new()
		menu.text = "Menu"
		menu.position = Vector2(735,10)
		menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
		add_child(menu)
	elif scenario == "fun_lab":
		var previous := Button.new()
		previous.text = "◀ Test"
		previous.position = Vector2(520, 10)
		previous.pressed.connect(func(): change_lab(-1))
		add_child(previous)
		var next := Button.new()
		next.text = "Test ▶"
		next.position = Vector2(600, 10)
		next.pressed.connect(func(): change_lab(1))
		add_child(next)
		var menu := Button.new()
		menu.text = "Menu"
		menu.position = Vector2(745, 10)
		menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
		add_child(menu)

func experiment_list() -> Array:
	var f := FileAccess.open(EXPERIMENTS_PATH,FileAccess.READ)
	if not f: return []
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Array else []

func change_experiment(direction: int) -> void:
	experiment_index = posmod(experiment_index + direction, 3)
	reset_level()
	queue_redraw()

func change_lab(direction: int) -> void:
	lab_index = posmod(lab_index + direction, LAB_NAMES.size())
	reset_level()
	queue_redraw()

func reset_level() -> void:
	world = World.new()
	mechanisms = Mechanisms.new()
	selected_bodies.clear()
	active_ropes.clear()
	pulse_engaged.clear()
	pulse_rest.clear()
	pulse_action = ""
	horizontal_input = 0.0
	paused = false
	won = false
	failed = false
	goal_time = 0.0
	world.walls = [Rect2(0, 420, 800, 30), Rect2(-20, 0, 20, 450), Rect2(800, 0, 20, 450), Rect2(410, 305, 85, 115)]
	if scenario == "experimental_lab":
		var experiments := experiment_list()
		if experiment_index >= experiments.size(): return
		experiment_data = experiments[experiment_index]
		world.set_preset(experiment_data.get("preset","Snappy"))
		target = Levels.populate(world,experiment_data)
		mechanisms.configure(world,experiment_data.get("mechanisms",{}))
		var region: Array = experiment_data.goal
		goal = Rect2(region[0]-region[2],region[1]-region[2],region[2]*2,region[2]*2)
		for rope in world.ropes:
			pulse_rest.append(rope.length)
			if experiment_index == 0: rope.speed = float(experiment_data.get("pulse_in_speed",160.0))
		return
	if scenario == "fun_lab":
		world.set_preset("Snappy")
		setup_lab()
		return
	if scenario != "level":
		setup_test(scenario)
		return
	var levels := Levels.all()
	if Progress.current_level < 0 or Progress.current_level >= levels.size():
		push_error("Invalid level index")
		return
	level_data = levels[Progress.current_level]
	world.set_preset(level_data.get("preset", "Snappy"))
	target = Levels.populate(world, level_data)
	mechanisms.configure(world,level_data.get("mechanisms",{}))
	var g: Array = level_data.goal
	goal = Rect2(g[0]-g[2],g[1]-g[2],g[2]*2,g[2]*2)
	elapsed = 0.0
	stall_time = 0.0

func setup_lab() -> void:
	world.walls = [Rect2(0,420,800,30),Rect2(-20,0,20,450),Rect2(800,0,20,450)]
	var a := world.add_body(Vector2(270,100),8,1,Color.WHITE,true)
	var b := world.add_body(Vector2(380,270),18,1,Color("f4cf68"))
	match lab_index:
		0: # Pendulum starts displaced, so gravity starts a swing.
			world.add_rope(a,b,205,80,300)
		1:
			world.bodies[b].p = Vector2(270,310)
			world.bodies[b].old = world.bodies[b].p
			world.bodies[b].inv = 0.5
			world.add_rope(a,b,210,70,320)
		2:
			var c := world.add_body(Vector2(480,300),18,1,Color("79aee8"))
			world.add_rope(a,b,205,90,300)
			world.add_rope(b,c,110,50,200)
		3:
			var c := world.add_body(Vector2(510,100),8,1,Color.WHITE,true)
			var d := world.add_body(Vector2(420,270),18,1,Color("ed8a85"))
			world.add_rope(a,b,205,90,300)
			world.add_rope(c,d,205,90,300)
		4:
			world.bodies[b].p = Vector2(270,300)
			world.bodies[b].old = world.bodies[b].p
			var ri := world.add_rope(a,b,140,70,300)
			world.ropes[ri].type = "elastic"
			world.ropes[ri].compliance = 0.0003

func attached_ropes() -> Array[int]:
	var result: Array[int] = []
	for i in world.ropes.size():
		var rope: Dictionary = world.ropes[i]
		if rope.active and rope.get("reelable",true) and (selected_bodies.has(rope.a) or selected_bodies.has(rope.b)):
			result.append(i)
	return result

func setup_test(which: String) -> void:
	world.walls = [Rect2(0,420,800,30)]
	var a := world.add_body(Vector2(180,100), 7, 1, Color.WHITE, true)
	var b := world.add_body(Vector2(620,100), 7, 1, Color.WHITE, true)
	match which:
		"hanging", "ball_on_rope", "rope_crossing", "network_splitting":
			world.add_rope(a,b,480,440,500)
			if which == "ball_on_rope": world.add_body(Vector2(400,120),18,1,Color.ORANGE)
			if which == "rope_crossing" or which == "network_splitting":
				var c := world.add_body(Vector2(400,50),7,1,Color.WHITE,true)
				var d := world.add_body(Vector2(400,350),15,1,Color.CORNFLOWER_BLUE)
				world.add_rope(c,d,310,200,350)
				if which == "network_splitting":
					world.add_rope(a,c,230,200,250)
		"pillar", "stall":
			world.walls.append(Rect2(365,180,70,140))
			var c := world.add_body(Vector2(500,340),18,1,Color.ORANGE)
			world.add_rope(a,c,430,120,500)
		"forces":
			var c := world.add_body(Vector2(400,300),18,1,Color.ORANGE)
			world.bodies[c].buoyancy = 1000.0
			world.add_rope(a,c,320,150,400)
			world.fans.append({"rect":Rect2(250,150,300,220),"force":Vector2(100,-150)})
			world.gravity_zones.append({"rect":Rect2(550,160,180,200),"gravity":Vector2(300,0)})
		"slider_link":
			var c := world.add_body(Vector2(400,240),18,1,Color.ORANGE)
			var d := world.add_body(Vector2(400,300),16,1,Color.CORNFLOWER_BLUE)
			world.bodies[c].rail = [Vector2(400,140),Vector2(400,330)]
			world.add_rope(a,c,260,100,400)
			world.add_link(c,d,60)
		"elastic":
			var c := world.add_body(Vector2(300,300),16,1,Color.ORANGE)
			var ri := world.add_rope(a,c,170,70,300)
			world.ropes[ri].type = "elastic"
			world.ropes[ri].compliance = 0.0003
		"breakable":
			var c := world.add_body(Vector2(300,300),16,1,Color.ORANGE)
			var ri := world.add_rope(a,c,200,70,300)
			world.ropes[ri].type = "breakable"
			world.ropes[ri].break_force = 30.0
			world.ropes[ri].break_delay = 0.4
		"sticky":
			var c := world.add_body(Vector2(400,200),16,1,Color.ORANGE)
			world.bodies[c].sticky = true
			world.bodies[c].sticky_strength = 1500.0
			world.adhesives.append(Rect2(330,300,140,15))
			world.walls.append(world.adhesives[0])
		"rotor":
			world.bodies[a].rotor = {"center":Vector2(200,110),"radius":20.0,"phase":0.0,"speed":1.0}
			var c := world.add_body(Vector2(220,300),16,1,Color.ORANGE)
			world.add_rope(a,c,190,80,300)
		"moving_wall":
			world.moving_walls.append({"index":world.walls.size(),"origin":Vector2(350,230),"size":Vector2(80,100),"offset":Vector2(120,0),"speed":0.25})
			world.walls.append(Rect2(350,230,80,100))
			var c := world.add_body(Vector2(420,180),16,1,Color.ORANGE)
			world.add_rope(a,c,280,80,400)

func _physics_process(delta: float) -> void:
	if paused or won or failed: return
	var focus:=get_viewport().gui_get_focus_owner()
	if not Input.is_key_pressed(KEY_CTRL) and not Input.is_key_pressed(KEY_META) and not Input.is_key_pressed(KEY_ALT) and not (is_instance_valid(focus) and focus.is_visible_in_tree() and (focus is LineEdit or focus is TextEdit)):
		var buoyancy_direction:=Input.get_action_strength("buoyancy_increase")-Input.get_action_strength("buoyancy_decrease")
		AdjustableBuoyancy.adjust_selected(world.bodies,selected_bodies,buoyancy_direction,delta)
		RocketEngine.adjust_selected(world.bodies,selected_bodies,buoyancy_direction,delta)
		RocketEngine.rotate_selected(world.bodies,world.links,selected_bodies,Input.get_action_strength("rocket_clockwise")-Input.get_action_strength("rocket_counterclockwise"),delta)
		Magnet.adjust_selected(world.bodies,selected_bodies,buoyancy_direction,delta)
	var direction := Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	if Input.is_key_pressed(KEY_W): direction -= 1.0
	if Input.is_key_pressed(KEY_S): direction += 1.0
	horizontal_input = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	if Input.is_key_pressed(KEY_A): horizontal_input -= 1.0
	if Input.is_key_pressed(KEY_D): horizontal_input += 1.0
	horizontal_input = clampf(horizontal_input, -1.0, 1.0)
	if scenario == "level" and not level_data.get("allow_object_force", true): horizontal_input = 0.0
	mechanisms.step(world,delta)
	if scenario == "experimental_lab" and experiment_index == 0:
		# W is momentary in Pulse; released ropes deploy slack toward their initial rest lengths.
		var selected_now := attached_ropes()
		var pressing := direction < 0.0
		for ri in selected_now:
			if pressing and not pulse_engaged.has(ri): pulse_engaged.append(ri)
		pulse_action = "CONTRACT" if pressing and not selected_now.is_empty() else ""
		for ri in pulse_engaged.duplicate():
			if not world.ropes[ri].active:
				pulse_engaged.erase(ri)
				continue
			if pressing and selected_now.has(ri): continue
			var rope: Dictionary = world.ropes[ri]
			rope.length = minf(pulse_rest[ri],rope.length + float(experiment_data.get("pulse_out_speed",150.0)) * delta)
			pulse_action = "RELEASE"
			if rope.length >= pulse_rest[ri]-0.001: pulse_engaged.erase(ri)
		direction = -1.0 if pressing else 0.0
	# Recompute connections every fixed step, so broken ropes disappear automatically.
	if direction != 0: active_ropes = attached_ropes()
	else: active_ropes.clear()
	var pivot_direction:=Input.get_action_strength("pivot_clockwise")-Input.get_action_strength("pivot_counterclockwise")
	world.step(delta, active_ropes, clampf(direction,-1,1), selected_bodies, horizontal_input, pivot_direction)
	if target >= 0 and target < world.bodies.size():
		var target_body:Dictionary=world.bodies[target]
		for pit in world.death_pits:
			if world.Terrain.circle_sweeps_rect(target_body.old,target_body.p,target_body.r,pit):
				failed=true
				break
	selected_bodies = selected_bodies.filter(func(i): return i >= 0 and i < world.bodies.size() and (world.bodies[i].inv > 0 or pivot_participant(i)))
	if scenario == "level":
		for item in world.events:
			if item.type == "break": Progress.award("snap")
			if item.type == "split": Progress.award("divorce")
		elapsed += delta
		if elapsed >= 600.0: Progress.award("overthinker")
		var any_stalled := false
		for ri in active_ropes:
			var r: Dictionary = world.ropes[ri]
			if direction < 0 and r.length > r.min + 0.01 and (r.load >= r.force or r.get("reel_factor",1.0) <= 0.01): any_stalled = true
		if any_stalled:
			stall_time += delta
			if stall_time >= 5.0: Progress.award("stall")
		else: stall_time = 0.0
	if failed:
		queue_redraw()
		return
	if scenario == "level" or scenario == "experimental_lab":
		var ball: Dictionary = world.bodies[target]
		if ball.p.distance_to(goal.get_center()) <= ball.r + goal.size.x * 0.5:
			goal_time += delta
			if goal_time >= 0.2:
				won = true
				if scenario == "level":
					Progress.complete(Progress.current_level)
					if ball.v.length() >= 350.0: Progress.award("fast_finish")
		else: goal_time = 0.0
	queue_redraw()

# Manual breakage uses the same network-splitting path as tension breakage.
func break_selected_breakable_connections() -> void:
	if world == null or selected_bodies.is_empty(): return
	for ri in world.ropes.size():
		var rope: Dictionary = world.ropes[ri]
		if not rope.active or rope.get("type", "ordinary") != "breakable": continue
		if not selected_bodies.has(rope.a) and not selected_bodies.has(rope.b): continue
		world.break_rope(ri)
		if scenario == "level":
			Progress.award("snap")
			if world.components[rope.a] != world.components[rope.b]: Progress.award("divorce")
	for li in world.links.size():
		var link: Dictionary = world.links[li]
		if not link.active or not world.link_has(link,"breakable"): continue
		if not selected_bodies.has(link.a) and not selected_bodies.has(link.b): continue
		world.break_link(li)
		if scenario == "level" and world.components[link.a] != world.components[link.b]: Progress.award("divorce")
	for pi in world.pivots.size():
		var pivot:Dictionary=world.pivots[pi]
		if not pivot.active or not pivot.breakable:continue
		if not selected_bodies.has(pivot.a) and not selected_bodies.has(pivot.p) and not selected_bodies.has(pivot.b):continue
		world.break_pivot(pi)

func release_selected_sticky_objects() -> void:
	if world==null:return
	for index in selected_bodies:
		world.release_sticky(index)

func buoyancy_shortcut_allowed(event:InputEventKey)->bool:
	var focus:=get_viewport().gui_get_focus_owner()
	return not paused and not won and not failed and not event.ctrl_pressed and not event.meta_pressed and not event.alt_pressed and not (is_instance_valid(focus) and focus.is_visible_in_tree() and (focus is LineEdit or focus is TextEdit))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_C:
				if buoyancy_shortcut_allowed(event):AdjustableBuoyancy.neutral_selected(world,selected_bodies)
			KEY_V:
				if buoyancy_shortcut_allowed(event):
					AdjustableBuoyancy.reset_selected(world.bodies,selected_bodies)
					RocketEngine.reset_selected(world.bodies,selected_bodies)
					Magnet.reset_selected(world.bodies,selected_bodies)
			KEY_B:
				if buoyancy_shortcut_allowed(event):Magnet.toggle_selected(world.bodies,selected_bodies)
			KEY_P:
				var focus := get_viewport().gui_get_focus_owner()
				if not event.ctrl_pressed and not event.meta_pressed and not event.alt_pressed and not (is_instance_valid(focus) and focus.is_visible_in_tree() and (focus is LineEdit or focus is TextEdit)):
					release_selected_sticky_objects()
			KEY_L:
				var focus := get_viewport().gui_get_focus_owner()
				if not event.ctrl_pressed and not event.meta_pressed and not event.alt_pressed and not (is_instance_valid(focus) and focus.is_visible_in_tree() and (focus is LineEdit or focus is TextEdit)):
					break_selected_breakable_connections()
			KEY_R:
				if scenario == "level":
					restarts += 1
					if restarts >= 10: Progress.award("restarts")
				reset_level()
			KEY_SPACE: paused = not paused
			KEY_ESCAPE:
				selected_bodies.clear()
				active_ropes.clear()
			KEY_M:
				if scenario == "level": get_tree().change_scene_to_file("res://scenes/menu.tscn")
			KEY_N:
				if scenario == "level" and won and Progress.current_level + 1 < Levels.all().size():
					Progress.current_level += 1
					restarts = 0
					reset_level()
			KEY_BRACKETLEFT:
				if scenario == "fun_lab": change_lab(-1)
				elif scenario == "experimental_lab": change_experiment(-1)
			KEY_BRACKETRIGHT:
				if scenario == "fun_lab": change_lab(1)
				elif scenario == "experimental_lab": change_experiment(1)
		queue_redraw()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		select_at(event.position, event.shift_pressed)
		queue_redraw()

func select_at(position: Vector2, additive := false) -> void:
	var hit_body := -1
	for i in range(world.bodies.size() - 1, -1, -1):
		var body: Dictionary = world.bodies[i]
		if (body.inv > 0 or pivot_participant(i)) and body.p.distance_to(position) <= maxf(body.r + 4.0,12.0 if pivot_participant(i) else 0.0):
			hit_body = i
			break
	if not additive or hit_body < 0:
		selected_bodies.clear()
	if hit_body >= 0:
		if selected_bodies.has(hit_body): selected_bodies.erase(hit_body)
		else: selected_bodies.append(hit_body)


func _draw() -> void:
	if world == null: return
	var font := ThemeDB.fallback_font
	if scenario == "level" or scenario == "experimental_lab":
		draw_circle(goal.get_center(), goal.size.x * 0.5, Color(0.35,0.85,0.72,0.12))
		draw_arc(goal.get_center(),goal.size.x * 0.5,0,TAU,48,Color("70dfbd"),2,true)
		draw_string(font, Vector2(goal.position.x+5,goal.position.y-8), "GOAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("85e5c7"))
	for zone in world.gravity_zones:
		draw_rect(zone.rect,Color(0.45,0.38,0.8,0.12))
		draw_rect(zone.rect,Color(0.62,0.56,0.85,0.5),false,1)
		draw_string(font,zone.rect.position+Vector2(8,16),"GRAVITY " + str(zone.gravity.normalized()),HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("b5aadd"))
	for i in world.fans.size():
		var fan:Dictionary = world.fans[i]
		var phase:float = fan_visual_phases[i] if i < fan_visual_phases.size() else 0.0
		FanVisual.draw(self,fan.rect,fan.force,phase,fan.get("enabled",true))
	for body in world.bodies:
		if body.has("rail"):
			draw_line(body.rail[0],body.rail[1],Color("a7a5ce"),5,true)
			draw_line(body.rail[0],body.rail[1],Color("333343"),2,true)
	for pit in world.death_pits:
		draw_rect(pit,Color(0.8,0.2,0.25,0.22))
		draw_rect(pit,Color("ec686e"),false,2)
	for ramp in world.ramps:
		draw_colored_polygon(ramp,Color("35414d"))
		draw_polyline(PackedVector2Array([ramp[0],ramp[1],ramp[2],ramp[0]]),Color("52616d"),1,true)
	for wall in world.walls:
		draw_rect(wall,Color("35414d"))
		draw_rect(wall,Color("52616d"),false,1)
	for plate in mechanisms.plates:
		draw_rect(plate.rect, Color("76ddb3") if mechanisms.signals.get(plate.id,false) else Color("a98865"))
	for switch in mechanisms.switches:
		draw_rect(switch.rect,Color("76ddb3") if switch.active else Color("ddaa69"))
		draw_rect(switch.rect,Color.WHITE,false,1)
	for door in mechanisms.doors:
		var area: Rect2 = world.walls[door.index]
		draw_rect(area, Color("e07c73") if door.blocked else Color("719ead"))
	for gate in world.one_way_gates:
		draw_rect(gate.rect,Color(0.5,0.8,0.9,0.4))
		var center: Vector2 = gate.rect.get_center()
		var tip: Vector2 = center + gate.normal * 18
		draw_line(center-gate.normal*18,tip,Color.WHITE,2,true)
		draw_line(tip,tip-gate.normal*6+gate.normal.orthogonal()*5,Color.WHITE,2,true)
		draw_line(tip,tip-gate.normal*6-gate.normal.orthogonal()*5,Color.WHITE,2,true)
	for timer in mechanisms.timers:
		if timer.elapsed >= 0:
			draw_string(font,Vector2(580,76),"TIME %.1f" % maxf(0.0,timer.delay + timer.duration - timer.elapsed),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("f5d391"))
	for surface in world.adhesives:
		draw_rect(surface,Color("d288a6"))
		for x in range(int(surface.position.x),int(surface.end.x),12):
			draw_line(Vector2(x,surface.position.y),Vector2(x+8,surface.end.y),Color("f2c0d0"),1)
	for body in world.bodies:
		if body.has("rotor"):
			draw_arc(body.rotor.center,body.rotor.radius,0,TAU,40,Color("756d94"),1.5,true)
			draw_line(body.rotor.center,body.p,Color("c2b2df"),3,true)
			draw_circle(body.rotor.center,5,Color("c2b2df"))
	for link in world.links:
		if not link.active: continue
		var a:Vector2=world.bodies[link.a].p
		var b:Vector2=world.bodies[link.b].p
		draw_line(a,b,Color("c4b7da"),6,true)
		if world.link_has(link,"extendable"): LinkVisual.draw_actuator(self,a,b)
		if world.link_has(link,"stationary"): LinkVisual.draw_stationary(self,a,b)
		if world.link_has(link,"breakable"): LinkVisual.draw_markings(self,a,b)
	for joint in world.sliding_joints:
		if not joint.active: continue
		var pos:Vector2=world.bodies[joint.body].p
		draw_arc(pos,world.bodies[joint.body].r+4,0,TAU,24,Color("66e2e4"),2,true)
	for pivot in world.pivots:
		if not pivot.active:continue
		var center:Vector2=world.bodies[pivot.p].p
		var a:Vector2=world.bodies[pivot.a].p
		var b:Vector2=world.bodies[pivot.b].p
		var color:=Color("7fe0d8") if pivot.get("automatic",false) else Color("faad73") if not pivot.passive else Color("a9a5d7")
		draw_line(center,a,color,1.5,true)
		draw_line(center,b,color,1.5,true)
		draw_arc(center,18,(a-center).angle(),(a-center).angle()+wrapf((b-center).angle()-(a-center).angle(),-PI,PI),20,color,2,true)
		draw_circle(center,5,color)
		if pivot.get("automatic",false):
			var output_speed:float=float(pivot.rotation_speed)*(-1.0 if pivot.get("invert_rotation",false) else 1.0)
			draw_string(font,center+Vector2(8,-9),"AUTO +" if output_speed>0.01 else "AUTO -" if output_speed< -0.01 else "AUTO 0",HORIZONTAL_ALIGNMENT_LEFT,-1,10,color)
			if selected_bodies.has(pivot.a) or selected_bodies.has(pivot.p) or selected_bodies.has(pivot.b):draw_string(font,center+Vector2(8,8),"%.0f°/s actual %.0f°/s" % [rad_to_deg(output_speed),rad_to_deg(pivot.measured_speed)],HORIZONTAL_ALIGNMENT_LEFT,-1,10,color)
	for ri in world.ropes.size():
		var rope: Dictionary = world.ropes[ri]
		if not rope.active: continue
		var pts := PackedVector2Array()
		for i in range(rope.n+1): pts.append(world.point(rope,i))
		var ratio: float = clampf(rope.load / rope.force,0,1)
		var color := Color("72d69e").lerp(Color("f0d36f"),minf(1,ratio*2)) if ratio < 0.5 else Color("f0d36f").lerp(Color("ef7575"),(ratio-0.5)*2)
		if rope.get("type", "ordinary") == "elastic":
			color = color.lerp(Color("a78ee8"),0.45)
		if rope.get("type", "ordinary") == "breakable":
			color = color.lerp(Color("ff485b"),0.18)
		if active_ropes.has(ri) and not paused and not won:
			var stalled: bool = rope.get("reel_factor",1.0) <= 0.01 and rope.length > rope.min + 0.01
			draw_polyline(pts,Color(1.0,0.36,0.3,0.4) if stalled else Color(0.72,0.9,1.0,0.35),6,true)
		draw_polyline(pts,color,3,true)
		if rope.get("type", "ordinary") == "elastic" or rope.get("type", "ordinary") == "breakable":
			var mid: Vector2 = pts[pts.size()/2]
			draw_string(font,mid+Vector2(5,-7),"E" if rope.type == "elastic" else "!",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	for body_index in world.bodies.size():
		var body: Dictionary = world.bodies[body_index]
		if selected_bodies.has(body_index):
			draw_arc(body.p,body.r+8,0,TAU,40,Color(1,1,1,0.9),2.0,true)
			if not paused and not won and absf(horizontal_input) > 0.01:
				var side := signf(horizontal_input)
				var start: Vector2 = body.p + Vector2(side * (body.r+13),0)
				var tip := start + Vector2(side * 15,0)
				draw_line(start,tip,Color.WHITE,2,true)
				draw_line(tip,tip + Vector2(-side*5,-4),Color.WHITE,2,true)
				draw_line(tip,tip + Vector2(-side*5,4),Color.WHITE,2,true)
		if (scenario == "level" or scenario == "experimental_lab") and body_index == target:
			draw_arc(body.p,body.r+5,0,TAU,40,Color("f8e7a5"),2,true)
		draw_circle(body.p,body.r,Color("d4c2fa") if body.get("cap",false) else ObjectStyle.runtime_color(body))
		draw_arc(body.p,body.r,0,TAU,32,Color(1,1,1,0.28),1.5,true)
		if body.get("rocket",false):
			RocketVisual.draw(self,body.p,body.r,RocketEngine.direction(world.bodies,body_index,world.links),float(body.throttle_percent),false)
			if selected_bodies.has(body_index):draw_string(font,body.p+Vector2(body.r+10,-body.r-8),"%d%%" % roundi(body.throttle_percent),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("ffd3ad"))
		if body.get("magnet",false):
			MagnetVisual.draw(self,body.p,body.r,float(body.magnet_range),float(body.magnet_power),bool(body.magnet_repulse),selected_bodies.has(body_index))
			if selected_bodies.has(body_index):draw_string(font,body.p+Vector2(body.r+10,-body.r-8),"%d%%" % roundi(body.magnet_power),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("bbf1ef"))
		elif body.get("magnetic",false):MagnetVisual.draw_magnetic_marker(self,body.p,body.r)
		if body.get("adjustable_buoyancy",false):
			draw_circle(body.p+Vector2(body.r*0.62,-body.r*0.62),3.0,Color("d8f9f2"))
			if selected_bodies.has(body_index):draw_string(font,body.p+Vector2(body.r+10,-body.r-8),"%d%%" % roundi(body.buoyancy_percent),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("d8f9f2"))
	var heading: String = "%02d  %s" % [Progress.current_level+1, level_data.get("title", "TANGLE")] if scenario == "level" else "FUN LAB · " + LAB_NAMES[lab_index] if scenario == "fun_lab" else "EXPERIMENT · " + experiment_data.get("title", "") if scenario == "experimental_lab" else "TANGLE"
	draw_string(font,Vector2(25,30),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("e8f1f2"))
	var control_text := "Click object · Shift-click add · W/S reel/links · A/D push · Q/E pivot · F/G rocket angle · Z/X power · Space pause"
	if scenario == "experimental_lab" and experiment_index == 0: control_text = "Click gold  ·  W contract / release to extend  ·  A/D push  ·  Space pause  ·  R restart"
	draw_string(font,Vector2(25,52),control_text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aab9c1"))
	if scenario == "level":
		draw_string(font,Vector2(25,72),level_data.get("hint", ""),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aab9c1"))
		draw_string(font,Vector2(610,30),"M  LEVELS",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aab9c1"))
	if scenario == "experimental_lab":
		draw_string(font,Vector2(25,72),experiment_data.get("hint", ""),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aab9c1"))
		if pulse_action != "": draw_string(font,Vector2(25,94),pulse_action,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("8bdab9"))
	elif scenario == "fun_lab": draw_string(font,Vector2(25,76),"Snappy  ·  [ / ] choose test  ·  R restart",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("aab9c1"))
	elif scenario != "level": draw_string(font,Vector2(25,76),"TEST: " + scenario + ("  ·  B breaks the connector" if scenario == "network_splitting" else ""),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
	draw_string(font,Vector2(25,116),"L: Break attached breakable strings, links and pivots",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aab9c1"))
	draw_string(font,Vector2(25,134),"P: Unstick selected sticky objects",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aab9c1"))
	draw_string(font,Vector2(25,152),"Z/X: Power  ·  C: Neutral vertical force  ·  V: Reset  ·  B: Magnet mode",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aab9c1"))
	if failed:
		draw_rect(Rect2(230,205,340,44),Color(0.12,0.04,0.05,0.94))
		draw_string(font,Vector2(250,233),"FAILED  ·  R restart",HORIZONTAL_ALIGNMENT_CENTER,300,19,Color("ff9a9d"))
	elif paused or won:
		var text := ("COMPLETE  ·  R restart  ·  [ / ] switch" if scenario == "experimental_lab" else "COMPLETE  ·  N next  ·  M levels") if won else "PAUSED  ·  Space resume"
		draw_rect(Rect2(230,205,340,44),Color(0.04,0.07,0.08,0.9))
		draw_string(font,Vector2(250,233),text,HORIZONTAL_ALIGNMENT_CENTER,300,19,Color.WHITE)
