extends RefCounted

# A finite triangular wedge. Its solid underside ends at the lower endpoint.
static func ramp_polygon(a:Vector2,b:Vector2)->PackedVector2Array:
 var left:=a if a.x<b.x else b
 var right:=b if a.x<b.x else a
 var corner:=Vector2(left.x,right.y) if left.y<right.y else Vector2(right.x,left.y)
 return PackedVector2Array([left,right,corner])

static func circle_push(p:Vector2,radius:float,poly:PackedVector2Array)->Vector2:
 var inside:=Geometry2D.is_point_in_polygon(p,poly)
 var closest:=Vector2.ZERO;var closest_distance:=INF;var outward:=Vector2.ZERO
 var centroid:Vector2=(poly[0]+poly[1]+poly[2])/3.0
 for i in poly.size():
  var a:Vector2=poly[i];var b:Vector2=poly[(i+1)%poly.size()]
  var q:=Geometry2D.get_closest_point_to_segment(p,a,b)
  var distance:=p.distance_to(q)
  if distance<closest_distance:
   closest=q;closest_distance=distance
   outward=(b-a).orthogonal().normalized()
   if outward.dot(centroid-a)>0:outward=-outward
 if inside:
  var direction:Vector2=(closest-p).normalized() if closest_distance>0.00001 else outward
  return direction*(radius+closest_distance)
 if closest_distance>=radius:return Vector2.ZERO
 var direction:Vector2=(p-closest).normalized() if closest_distance>0.00001 else outward
 return direction*(radius-closest_distance)

# Find the first circle contact with a convex ramp along the current time step.
static func sweep_circle(start:Vector2,finish:Vector2,radius:float,poly:PackedVector2Array)->Vector2:
 var motion:=finish-start
 if motion.length_squared()<0.00000001:return finish
 var centroid:Vector2=(poly[0]+poly[1]+poly[2])/3.0
 var first:=2.0;var hit_normal:=Vector2.ZERO
 for i in poly.size():
  var a:Vector2=poly[i];var b:Vector2=poly[(i+1)%poly.size()]
  var edge:=b-a;var n:=edge.orthogonal().normalized()
  if n.dot(centroid-a)>0:n=-n
  var initial:float=(start-a).dot(n);var speed:float=motion.dot(n)
  if initial>=radius-0.001 and speed< -0.00001:
   var t:float=(radius-initial)/speed
   if t>=-0.00001 and t<=1.0 and t<first:
    t=maxf(0,t)
    var contact:=start+motion*t-n*radius
    var along:float=(contact-a).dot(edge)/edge.length_squared()
    if along>=0 and along<=1:first=t;hit_normal=n
  var offset:=start-a
  var qa:=motion.length_squared();var qb:=2.0*offset.dot(motion);var qc:=offset.length_squared()-radius*radius
  var disc:=qb*qb-4.0*qa*qc
  if qc>=0 and disc>=0:
   var t:float=(-qb-sqrt(disc))/(2.0*qa)
   if t>=0 and t<=1 and t<first:
    var n_corner:Vector2=(start+motion*t-a).normalized()
    if motion.dot(n_corner)<0:first=t;hit_normal=n_corner
 if first>1:return finish
 var contact:=start+motion*first
 var remainder:=finish-contact
 return contact+remainder-hit_normal*minf(0.0,remainder.dot(hit_normal))

# Clip a segment to the triangle, independent of the rope sampling spacing.
static func segment_polygon_interval(a:Vector2,b:Vector2,poly:PackedVector2Array)->Vector2:
 var centroid:Vector2=(poly[0]+poly[1]+poly[2])/3.0
 var motion:=b-a;var low:=0.0;var high:=1.0
 for i in poly.size():
  var p:Vector2=poly[i];var edge:Vector2=poly[(i+1)%poly.size()]-p
  var n:=edge.orthogonal().normalized()
  if n.dot(centroid-p)>0:n=-n
  var distance:float=(a-p).dot(n);var speed:float=motion.dot(n)
  if absf(speed)<0.000001:
   if distance>0:return Vector2(-1,-1)
  else:
   var t:float=-distance/speed
   if speed<0:low=maxf(low,t)
   else:high=minf(high,t)
   if low>high:return Vector2(-1,-1)
 return Vector2(low,high)

# Exact rounded-rectangle sweep: strict interior tests do not count tangency.
static func circle_sweeps_rect(start:Vector2,finish:Vector2,radius:float,rect:Rect2)->bool:
 var epsilon:=0.0001
 var r:=maxf(0.0,radius-epsilon)
 var horizontal:=Rect2(rect.position-Vector2(r,0),rect.size+Vector2(2*r,0)).grow(-epsilon)
 var vertical:=Rect2(rect.position-Vector2(0,r),rect.size+Vector2(0,2*r)).grow(-epsilon)
 if segment_rect(start,finish,horizontal) or segment_rect(start,finish,vertical):return true
 for corner in [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]:
  var closest:=Geometry2D.get_closest_point_to_segment(corner,start,finish)
  if closest.distance_squared_to(corner)<r*r:return true
 return false

static func segment_rect(a:Vector2,b:Vector2,rect:Rect2)->bool:
 if rect.size.x<=0 or rect.size.y<=0:return false
 var d:=b-a;var low:=0.0;var high:=1.0
 for axis in 2:
  if absf(d[axis])<0.000001:
   if a[axis]<rect.position[axis] or a[axis]>rect.end[axis]:return false
  else:
   var t1:float=(rect.position[axis]-a[axis])/d[axis]
   var t2:float=(rect.end[axis]-a[axis])/d[axis]
   low=maxf(low,minf(t1,t2));high=minf(high,maxf(t1,t2))
   if low>high:return false
 return true
