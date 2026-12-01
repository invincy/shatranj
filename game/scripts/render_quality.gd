extends RefCounted
static func target_size(logical:Vector2,density:float,quality:int,budget:=3600000.0)->Vector2i:
 var factor=minf(maxf(density,1.0),[1.0,1.5,2.0][clampi(quality,0,2)])
 var target=logical*factor
 if target.x*target.y>budget:target*=sqrt(budget/(target.x*target.y))
 return Vector2i(maxi(2,int(target.x)),maxi(2,int(target.y)))
