extends "res://scripts/world.gd"
var break_calls: Array[int] = []
func break_rope(index:int)->void:
 break_calls.append(index)
 super.break_rope(index)
