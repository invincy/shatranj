extends RefCounted
## Times in seconds on the final Aoede MP3s. Each beat follows a spoken
## reference. Its highlight is drawn in the same viewport as the pieces.
const QUEENS_AT={"hi":3.04,"gu":2.94}
# Final invitation to tap, timed to each recorded line, in seconds.
const ASK={
 "hi":[0,10.30,10.20,10.08,5.24,10.67,7.18,12.16,7.42,7.32,8.10,5.95,6.35,10.79,0,6.04,7.79,6.5],
 "gu":[0,10.33,11.17,10.29,5.31,9.72,6.71,12.12,7.20,6.77,8.05,6.03,6.65,11.29,0,6.90,8.30,7.23]
}
const PAWNS=[8,9,10,11,12,13,14,15]
const OPPOSING_PAWNS=[48,49,50,51,52,53,54,55]
# [Hindi, Gujarati, squares]. The c3 question deliberately has no answer cue.
const BEATS={
 1:[[0,0,PAWNS],[2.49,2.23,OPPOSING_PAWNS],[4.95,4.42,[7]],[7.46,7.18,[0]]],
 2:[[6.29,6.48,[0]],[8.86,9.60,[1]]],
 3:[[7.0,7.0,[2]]],
 5:[[0,0,[18]],[3.04,2.94,[3,59]],[4.53,4.52,[3]],[7.39,7.05,[59]],[10.67,9.72,[3]]],
 6:[[0,0,[3,4]],[1.85,2.05,[4]],[4.67,4.44,[60]],[7.18,6.71,[4]]],
 7:[[0,0,[]],[3.68,3.61,PAWNS],[6.4,6.23,OPPOSING_PAWNS],[9.2,8.95,PAWNS]],
 8:[[0,0,[1,6]],[2.55,2.46,[1]],[3.62,3.33,[6]],[5.29,5.04,[1,6]]],
 9:[[0,0,[2,5]],[1.9,2.0,[2]],[3.0,3.1,[5]],[4.97,4.65,[2,5]]],
 10:[[0,0,[0,7]],[3.04,2.72,[0]],[4.12,3.61,[7]],[5.0,5.4,[0,7]]],
 11:[[0,0,[3]]],
 12:[[0,0,[4]]],
 13:[[1.67,1.6,[1]],[2.66,2.5,[8,9]],[4.02,3.96,[1]],[4.67,4.66,[8]],[5.18,5.19,[9]],[5.97,6.11,[1,8,9]],[7.0,7.2,[]]],
 15:[[3.9,4.37,[1,6]]],
 16:[[4.52,5.02,[26]],[5.73,6.07,[53]],[7.79,8.30,[26]]],
 17:[[3.1,3.76,[27]],[4.1,4.53,[18]],[6.2,7.23,[27]]]
}
static func path(lang:String,cue:int)->String:
 return "res://assets/audio/army/%s/%02d.mp3"%[lang,cue]

static func emphasis(cue:int,lang:String,seconds:float)->Array:
 var chosen:Array=[]
 var column=1 if lang=="gu" else 0
 for beat in BEATS.get(cue,[]):
  if seconds<beat[column]:break
  chosen=beat[2]
 return chosen
