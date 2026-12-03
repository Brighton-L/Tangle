extends "res://scripts/world.gd"
var link_break_calls:Array[int]=[]
var rope_break_calls:Array[int]=[]
func break_link(index:int)->void:
 link_break_calls.append(index)
 super.break_link(index)
func break_rope(index:int)->void:
 rope_break_calls.append(index)
 super.break_rope(index)
