extends Control
const Levels = preload("res://scripts/levels.gd")
var list: VBoxContainer

func _ready() -> void:
	show_home()

func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

func base(title: String) -> VBoxContainer:
	clear()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 80)
	margin.add_theme_constant_override("margin_right", 80)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	margin.add_child(v)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 30)
	v.add_child(label)
	return v

func button(parent: Control, label: String, action: Callable, disabled := false) -> void:
	var b := Button.new()
	b.text = label
	b.disabled = disabled
	b.pressed.connect(action)
	parent.add_child(b)

func show_home() -> void:
	var v := base("TANGLE")
	var label := Label.new()
	label.text = "A little game about pulling strings."
	v.add_child(label)
	button(v, "Choose a level", show_levels)
	button(v, "Level Editor", func(): get_tree().change_scene_to_file("res://scenes/level_editor.tscn"))
	button(v, "Fun Lab", func(): get_tree().change_scene_to_file("res://scenes/fun_lab.tscn"))
	button(v, "Experimental Gameplay Lab", func(): get_tree().change_scene_to_file("res://scenes/experimental_lab.tscn"))
	button(v, "Physics Prototypes", func(): get_tree().change_scene_to_file("res://scenes/physics_prototypes.tscn"))
	button(v, "Quit", func(): get_tree().quit())

func show_levels() -> void:
	var v := base("SELECT A LEVEL")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var levels := Levels.all()
	for i in levels.size():
		if i == 0 or i == 20 or i == 28:
			var section := Label.new()
			section.text = "FOUNDATIONS" if i == 0 else "ADVANCED · STAGED PUZZLES" if i == 20 else "MOTION PUZZLES · SNAPPY"
			section.add_theme_font_size_override("font_size",14)
			list.add_child(section)
		var index: int = i
		var status := "  ✓" if Progress.completed.has(i) else "" if Progress.unlocked(i) else "  • locked"
		button(list, "%02d  %s%s" % [i+1,levels[i].title,status], func(): start_level(index), not Progress.unlocked(i))
	button(v, "Back", show_home)

func start_level(index: int) -> void:
	Progress.current_level = index
	get_tree().change_scene_to_file("res://scenes/main.tscn")
