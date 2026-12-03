extends "res://scripts/world.gd"
var profile_us: Dictionary = {"body":0,"rope_environment":0,"rope_body":0,"rope_rope":0,"links":0,"sliders":0,"sticky":0}
func collide_bodies()->void:
 var t:=Time.get_ticks_usec();super.collide_bodies();profile_us.body+=Time.get_ticks_usec()-t
func collide_rope_walls()->void:
 var t:=Time.get_ticks_usec();super.collide_rope_walls();profile_us.rope_environment+=Time.get_ticks_usec()-t
func collide_rope_bodies()->void:
 var t:=Time.get_ticks_usec();super.collide_rope_bodies();profile_us.rope_body+=Time.get_ticks_usec()-t
func collide_ropes()->void:
 var t:=Time.get_ticks_usec();super.collide_ropes();profile_us.rope_rope+=Time.get_ticks_usec()-t
func constrain_links()->void:
 var t:=Time.get_ticks_usec();super.constrain_links();profile_us.links+=Time.get_ticks_usec()-t
func constrain_sliders()->void:
 var t:=Time.get_ticks_usec();super.constrain_sliders();profile_us.sliders+=Time.get_ticks_usec()-t
func constrain_sticky(dt:float)->void:
 var t:=Time.get_ticks_usec();super.constrain_sticky(dt);profile_us.sticky+=Time.get_ticks_usec()-t
