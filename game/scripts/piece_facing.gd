extends RefCounted
## Choose a standing heading from this piece's movement pattern. Occupancy
## does not change the pattern: blocked pieces still have a stable facing.
static func directions(piece:String)->Array:
 var forward=-1.0 if piece==piece.to_upper() else 1.0
 if piece.to_lower()=="p":return [Vector2(0,forward)]
 if piece.to_lower()=="r":return [Vector2(0,forward),Vector2(1,0),Vector2(-1,0),Vector2(0,-forward)]
 if piece.to_lower()=="b":return [Vector2(1,forward),Vector2(-1,forward),Vector2(1,-forward),Vector2(-1,-forward)]
 if piece.to_lower()=="n":return [Vector2(1,2*forward),Vector2(-1,2*forward),Vector2(2,forward),Vector2(-2,forward),Vector2(2,-forward),Vector2(-2,-forward),Vector2(1,-2*forward),Vector2(-1,-2*forward)]
 return [Vector2(0,forward),Vector2(1,forward),Vector2(-1,forward),Vector2(1,0),Vector2(-1,0),Vector2(1,-forward),Vector2(-1,-forward),Vector2(0,-forward)]
static func yaw(piece:String,square:int,king_square:int)->float:
 var options=directions(piece);var heading:Vector2=options[0]
 if king_square>=0 and king_square!=square:
  var toward=Vector2(king_square%8-square%8,square/8-king_square/8).normalized();var best=-INF
  for option in options:
   var candidate:Vector2=option.normalized();var score=candidate.dot(toward)
   if score>best+.00001:best=score;heading=candidate
 return atan2(heading.x,heading.y)
