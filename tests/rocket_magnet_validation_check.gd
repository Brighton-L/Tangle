extends SceneTree
const Model=preload("res://scripts/editor_model.gd")
var fails:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:fails+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var model:=Model.new();var d:=model.blank()
 d.bodies=[{"p":[200.0,200.0],"r":12,"mass":1,"rocket":true,"thrust_max":3000,"throttle_start":0,"throttle_min":0,"throttle_max":100,"throttle_speed":100,"thrust_reference":1,"thrust_angle_offset":0},{"p":[200.0,260.0],"r":3,"mass":1,"cap":true},{"p":[300.0,200.0],"r":12,"mass":1,"magnet":true,"magnetic":true,"magnet_force":2500,"magnet_range":180,"magnet_start":100,"magnet_min":0,"magnet_max":100,"magnet_speed":100,"magnet_repulse":false},{"p":[360.0,200.0],"r":12,"mass":1,"magnetic":true}]
 check(model.validation(d)=="","valid rocket, cap, magnet and magnetic cargo load")
 d.bodies[0].thrust_reference=99;check(model.validation(d)!="","out-of-range rocket reference rejected")
 d.bodies[0].thrust_reference=1;d.bodies[1].p=[200.0,200.0];check(model.validation(d)=="","coincident rocket reference is safely permitted")
 d.bodies[1].p=[200.0,260.0];d.bodies[2].magnet_range=0;check(model.validation(d)!="","zero magnetic range rejected")
 d.bodies[2].magnet_range=180;d.bodies[1].magnetic=true;check(model.validation(d)!="","magnetic cap rejected")
 d.bodies[1].erase("magnetic")
 d.pivots=[{"a":0,"p":1,"b":2,"angle":0,"speed":1,"torque":1000000,"min":-PI,"max":PI,"limits":false,"passive":true,"breakable":true,"automatic":true,"rotation_start":1,"rotation_cw_max":3,"rotation_ccw_max":3,"rotation_accel":1}]
 check(model.validation(d)!="","Automatic and Passive pivot combination rejected")
 d.pivots[0].passive=false;check(model.validation(d)=="","valid Automatic pivot configuration accepted")
 d.pivots[0].rotation_start=4;check(model.validation(d)!="","automatic starting speed outside limits rejected")
 print("RESULT failures=",fails);quit(1 if fails else 0)
