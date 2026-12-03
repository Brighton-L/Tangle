extends SceneTree
const ProgressScript = preload("res://scripts/progress.gd")
func _initialize() -> void:
	var path := "/tmp/tangle-progress-test.json"
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	var p = ProgressScript.new()
	p.save_path = path
	var locked: bool = p.unlocked(0) and not p.unlocked(1)
	p.complete(0)
	var unlocked: bool = p.unlocked(1) and not p.unlocked(2)
	var awarded: bool = p.achievements.has("first_tug") and not p.achievements.has("snap")
	var q = ProgressScript.new()
	q.save_path = path
	q.load_save()
	var persisted: bool = q.completed.has(0) and q.achievements.has("first_tug")
	DirAccess.remove_absolute(path)
	print("%s sequential unlocks and condition-based award" % ("PASS" if locked and unlocked and awarded else "FAIL"))
	print("%s progress persists and reloads" % ("PASS" if persisted else "FAIL"))
	p.free()
	q.free()
	quit(0 if locked and unlocked and awarded and persisted else 1)
