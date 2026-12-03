extends SceneTree
const W=preload("res://scripts/world.gd")
func _initialize()->void:
 for breakable in [false,true]:
  var w:=W.new()
  for i in 10:w.add_body(Vector2(80+i*55,160),10,1,Color.WHITE,i==0)
  for i in 9:w.add_link(i,i+1,55,breakable)
  var begin:=Time.get_ticks_usec()
  for tick in 600:w.step(1.0/120,[],0,[9],1)
  print("breakable=",breakable," ms/step=",(Time.get_ticks_usec()-begin)/600000.0," active=",w.links.filter(func(link):return link.active).size())
 quit()
