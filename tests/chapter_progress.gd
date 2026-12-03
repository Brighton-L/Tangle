extends SceneTree
const ProgressScript=preload("res://scripts/progress.gd")
func _initialize()->void:
	var file := "/tmp/tangle-chapter-progress.json"
	if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	var p=ProgressScript.new()
	p.save_path=file
	for i in range(28): p.completed.append(i)
	var ok:=p.unlocked(28) and not p.unlocked(29)
	for i in range(28,40):
		ok = ok and p.unlocked(i)
		p.complete(i)
		if i < 39: ok = ok and p.unlocked(i+1)
	var q=ProgressScript.new()
	q.save_path=file
	q.load_save()
	ok = ok and q.completed.size()==40 and q.completed.has(39) and q.unlocked(28)
	print("%s sequential chapter unlock and save/reload" % ("PASS" if ok else "FAIL"))
	p.free()
	q.free()
	if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	quit(0 if ok else 1)
