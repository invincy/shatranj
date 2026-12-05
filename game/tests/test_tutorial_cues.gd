extends SceneTree
const Cues=preload("res://scripts/tutorial_cues.gd")
func _initialize():call_deferred("run")
func run():
 for index in range(9):
  var last=-1.0
  for cue in Cues.CUES[index]:
   assert(cue[0]>last);last=cue[0]
   assert(not str(cue[1]).is_empty())
   for route in cue[2]:
    assert(route.size()>=2)
    for square in route:assert(square>=0 and square<64)
   for square in cue[3]:assert(square>=0 and square<64)
  print("PASS timed visual cue coverage ",index)
 for origin in range(64):
  for target in range(64):
   var dx=absi(target%8-origin%8);var dy=absi(target/8-origin/8)
   if not ((dx==2 and dy==1) or (dx==1 and dy==2)):continue
   var path=Cues.path(origin,target,true)
   var first=absi(path[1]%8-origin%8)+absi(path[1]/8-origin/8)
   var second=absi(path[1]%8-target%8)+absi(path[1]/8-target/8)
   assert(first==2 and second==1,"every L path follows two then one")
 assert(Cues.cue(0,5.0)[2]==[[12,20,28]])
 assert(Cues.cue(0,10.0)[2]==[[12,19]])
 assert(Cues.cue(6,7.0)[2].has([7,5]))
 assert(Cues.cue(8,6.0)[3].has(50) and Cues.cue(8,6.0)[3].has(45))
 print("PASS pawn phases, castling dual routes and fork targets; all knight routes")
 quit()
