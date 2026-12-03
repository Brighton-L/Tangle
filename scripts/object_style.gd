extends RefCounted

const NORMAL := Color("79aee8")
const TARGET := Color("f4cf68")
const ANCHOR := Color("a9bac7")
const BUOYANT := Color("72d69e")
const LIGHT := Color("b794e8")
const HEAVY := Color("ef7575")
const STICKY := Color("ed91b5")
const BUOYANCY_ZERO := Color("79aee8")
const ROCKET := Color("e99b63")
const MAGNET := Color("6d99ab")

static func adjustable_color(percent:float)->Color:
 return BUOYANCY_ZERO.lerp(BUOYANT,clampf(percent/100.0,0.0,1.0))

# A combined-property object uses the most distinctive special color. Targets
# retain their separate gold outline, regardless of their fill color.
static func special_color(sticky:bool,buoyancy:float,mass:float,fallback:Color,light:=false)->Color:
 if sticky:return STICKY
 if buoyancy>0.0:return BUOYANT
 if mass>1.00001:return HEAVY
 if light:return LIGHT
 return fallback

static func definition_color(body:Dictionary)->Color:
 if body.get("fixed",false):return ANCHOR
 if body.get("magnet",false):return MAGNET
 if body.get("rocket",false):return ROCKET
 if body.get("adjustable_buoyancy",false) and not body.get("sticky",false):return adjustable_color(float(body.get("buoyancy_start",100.0)))
 var fallback:Color=TARGET if body.get("target",false) else NORMAL
 return special_color(body.get("sticky",false),float(body.get("buoyancy",0.0)),float(body.get("mass",1.0)),fallback,body.get("light",false))

static func runtime_color(body:Dictionary)->Color:
 var fallback:Color=body.color
 var inv:float=body.inv
 if inv<=0.0:return fallback
 if body.get("magnet",false):return MAGNET
 if body.get("rocket",false):return ROCKET
 if body.get("adjustable_buoyancy",false) and not body.get("sticky",false):return adjustable_color(float(body.get("buoyancy_percent",100.0)))
 return special_color(body.get("sticky",false),float(body.get("buoyancy",0.0)),1.0/inv,fallback,body.get("light",false))
