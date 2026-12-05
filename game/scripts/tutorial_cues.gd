extends RefCounted
# Clip-local onsets from the supplied V2 measured transcription. Audio stays 1.0x.
const STARTS=[9.04,3.0,2.0,1.71,4.64,.8,4.24,0.0,5.07]
const CUES=[
 [[0.0,"Pawn: one square forward",[[12,20]],[]],[4.82,"First move: two squares if clear",[[12,20,28]],[20,28]],[9.04,"Capture diagonally — not straight",[[12,19]],[19]]],
 [[0.0,"Rook: straight along ranks and files",[[27,24],[27,31],[27,3],[27,51]],[]],[9.06,"Cannot jump over a piece",[[27,51]],[51]]],
 [[0.0,"Bishop: diagonal paths",[[27,0],[27,6],[27,48],[27,54]],[]],[6.02,"Cannot jump over a piece",[[27,54]],[54]],[11.32,"Every square on this path has the same colour",[[27,36,45,54]],[27,36,45,54]]],
 [[0.0,"Knight: two squares, then one sideways",[[27,35,43,44]],[43,44]],[7.17,"Jump over pieces along the route",[[27,35,43,44]],[44]],[10.75,"Capture only on the landing square",[[27,35,43,44]],[44]]],
 [[0.0,"Queen: straight and diagonal paths",[[27,24],[27,30],[27,3],[27,59],[27,0],[27,6],[27,48],[27,63]],[]],[8.58,"A clear path — no jumping",[[27,30]],[30]]],
 [[0.0,"King: one square in any direction",[[27,18],[27,19],[27,20],[27,26],[27,28],[27,34],[27,35],[27,36]],[]],[4.37,"Avoid squares attacked by the enemy",[[44,4],[44,60],[44,40],[44,47]],[20,28,36]],[9.39,"Enemy rook attacks the e-file and sixth rank",[[44,4],[44,60],[44,40],[44,47]],[20,28,36]]],
 [[0.0,"Castling: king and rook work together",[[4,5,6],[7,5]],[4,7]],[4.24,"King: e1 to g1",[[4,5,6]],[5,6]],[6.48,"Rook: h1 to f1",[[4,6],[7,5]],[5,6]],[9.9,"Neither piece has moved; path must be clear",[[4,6],[7,5]],[5,6]],[14.46,"King cannot start, cross or finish in check",[[4,5,6]],[4,5,6]]],
 [[0.0,"Pin: attacker → shield → king",[],[60,12,4]]],
 [[0.0,"Fork: one piece threatens two targets",[[18,26,34,35]],[50,45]],[5.07,"From d5, the knight attacks king AND rook",[[18,26,34,35]],[35,50,45]],[15.33,"King must escape check; rook is threatened",[],[50,45]]]
]
static func cue(index:int,time:float)->Array:
 var chosen:Array=CUES[index][0]
 for entry in CUES[index]:
  if time>=entry[0]:chosen=entry
 return chosen
static func path(from:int,to:int,knight:bool=false)->Array:
 if not knight:return [from,to]
 var dx=to%8-from%8;var dy=to/8-from/8
 var corner=from+dx if abs(dx)>abs(dy) else from+dy*8
 return [from,corner,to]
