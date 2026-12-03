extends SceneTree
const FV=preload("res://scripts/fan_visual.gd")
class Probe extends Node2D:
 var count:=0
 var elapsed:=0
 var calls:=0
 func _draw()->void:
  var start:=Time.get_ticks_usec()
  for i in count:FV.draw(self,Rect2((i%5)*150,(i/5)*100,120,80),Vector2(500,0),float(i)*0.1,true)
  elapsed+=Time.get_ticks_usec()-start
  calls+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var node:=Probe.new();root.add_child(node)
 for n in [0,20]:
  node.count=n
  for i in 10:node.queue_redraw();await process_frame
  node.elapsed=0;node.calls=0
  for i in 300:node.queue_redraw();await process_frame
  print("draws=",n," callbacks=",node.calls," script_ms_per_draw=",float(node.elapsed)/maxi(1,node.calls)/1000.0," (headless dummy renderer)")
 quit()
