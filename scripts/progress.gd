extends Node

const SAVE_PATH := "user://tangle_progress.json"
var save_path := SAVE_PATH
var completed: Array = []
var achievements: Array = []
var current_level := 0
const DEFINITIONS := {
	"first_tug": "First Tug",
	"ten_levels": "Getting the Hang of It",
	"snap": "Snap!",
	"stall": "Under Pressure",
	"restarts": "Well, That Didn't Work",
	"overthinker": "Professional Overthinker",
	"divorce": "Divorce",
	"floor_string": "The Floor Is String",
	"fast_finish": "NO NO NO NO YES",
	"all_levels": "Untangled"
}

func _ready() -> void:
	load_save()

func load_save() -> void:
	if not FileAccess.file_exists(save_path): return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null: return
	var data: Variant = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		completed.clear()
		if data.get("completed", []) is Array:
			for level in data.get("completed", []):
				if (level is int or level is float) and level >= 0 and level == floor(level): completed.append(int(level))
		achievements = data.get("achievements", []) if data.get("achievements", []) is Array else []

func save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"completed":completed,"achievements":achievements}))
	else: push_warning("Could not save Tangle progress")

func unlocked(index: int) -> bool:
	return index == 0 or completed.has(index-1)

func award(id: String) -> void:
	if DEFINITIONS.has(id) and not achievements.has(id):
		achievements.append(id)
		save()

func complete(index: int) -> void:
	if not completed.has(index): completed.append(index)
	if index == 0: award("first_tug")
	if completed.size() >= 10: award("ten_levels")
	# All twenty must exist and be completed, even during development.
	if completed.size() >= 20: award("all_levels")
	save()
