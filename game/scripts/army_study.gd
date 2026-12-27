extends RefCounted
## A step stays on the board until the learner finds the square or piece.
## Square IDs are a1=0. The opening board is never moved to answer a question.
const Narration=preload("res://scripts/academy_narration.gd")
const GU=preload("res://assets/fonts/NotoSansGujarati.ttf")
const HI=preload("res://assets/fonts/NotoSansDevanagari.ttf")
const SETUP=18
const ARMY=16
const STAGES=17
const ORDER=["P","N","B","R","Q","K"]
# Title, local names, value, White's starting squares. Black mirrors the rank.
const PIECES={
 "P":["Pawn","प्यादा","પ્યાદું",1,[8,9,10,11,12,13,14,15]],
 "N":["Knight","घोड़ा","ઘોડો",3,[1,6]],
 "B":["Bishop","ऊँट","ઊંટ",3,[2,5]],
 "R":["Rook","हाथी","હાથી",5,[0,7]],
 "Q":["Queen","रानी","રાણી",9,[3]],
 "K":["King","राजा","રાજા",null,[4]]
}
const TARGETS=[0,1,2,18,3,4]
const POSITIONS=["","r1bq1rk1/ppp2ppp/2np1n2/4p3/2B1P3/2NP1N2/PPP2PPP/R1BQ1RK1 w - - 0 8","8/5k2/6p1/8/3K4/2P5/8/8 w - - 0 35"]
const LENGTH={SETUP:6,ARMY:7,STAGES:3}
const FIRST_CUE={SETUP:1,ARMY:7,STAGES:15}
var step:=0
var squares:Array=[]
var focus_squares:Array=[]
var opposite:Array=[]
var file:=-1
var rank:=-1
var route:Array=[]
var revision:=0
var cue:=0
var selected_role:=""
var labels:Dictionary={}
var emphasis:Array=[]
var hinted:=false
var device_requested:=false
var reader_started:=false
var gu:=false
var reveal_time:=0.0
var reader_text:=""
var reader_en:=""

func start(t):
 step=0
 gu=t.story.language=="gu"
 t.phase="explore"
 t.voice_status.hide()
 t.voice_mute.show()
 t.portrait_view.study_mode=true
 t.instruction_stage.show()
 var heading_font=FontVariation.new()
 heading_font.base_font=GU if gu else HI
 heading_font.variation_opentype={"wght":700}
 heading_font.variation_embolden=.55
 t.instruction_stage.add_theme_font_override("font",heading_font)
 t.study_action.add_theme_font_override("font",GU if gu else HI)
 t.feedback.add_theme_font_override("font",GU if gu else HI)
 t.instruction_stage.add_theme_color_override("font_color",t.Hud.GOLD)
 t.set_camera_stage("board")
 t.app.board_look=Vector3(0,.1,0)
 if t.index!=STAGES:t.story.show_position(t,"")
 show(t)

func reset_guide():
 focus_squares=[];opposite=[];route=[];labels={};emphasis=[];hinted=false
 file=-1;rank=-1
 revision+=1

func show(t):
 t.voice.stop()
 reset_guide()
 reveal_time=0.0
 cue=FIRST_CUE[t.index]+step
 t.hint_button.visible=cue in [4,13]
 t.voice_status.hide()
 selected_role=""
 match t.index:
  SETUP:setup_step(t)
  ARMY:army_step(t)
  STAGES:stage_step(t)
 t.lesson_scroll.scroll_vertical=0
 present_board(t)
 t.portrait_space.visible=not selected_role.is_empty()
 t.portrait_view.visible=t.portrait_space.visible
 if t.portrait_view.visible:t.portrait_view.show_piece(selected_role,focus_squares[0])
 # Prepare the hidden portrait before starting the continuous c3 / queen cue.
 elif cue==5:t.portrait_view.show_piece("Q",3)
 t.progress_meter.max_value=LENGTH[t.index]
 t.progress_meter.value=step+1
 t.progress_caption.text="%d / %d steps"%[step+1,LENGTH[t.index]]
 t.layout()
 replay(t)

# The game position never changes while reading a diagram. Reveal one pair
# at a time in setup and give the matching models room on a crowded rank.
func present_board(t):
 for sq in t.app.pieces:
  var piece:Node3D=t.app.pieces[sq]
  var key:String=t.app.game.board[sq].to_upper()
  var is_target:bool=sq in focus_squares or sq in opposite
  piece.visible=true
  if t.index==SETUP and not t.complete:
   if cue==1:piece.visible=key=="P"
   elif cue==2:piece.visible=false
   elif cue in [3,4] or reveal_time>0:piece.visible=sq==2
   else:piece.visible=key=="Q" or (cue==6 and key=="K")
  var fitted:float=.64 if key in ["R","N","B"] else .84
  if t.index==ARMY and not is_target and cue!=13:fitted*=.72
  piece.scale=Vector3.ONE*fitted

func name_for(key:String)->String:
 var p:Array=PIECES[key]
 return "%s (%s)"%[p[0],p[2 if gu else 1]]

# Localised visual descriptions. The device reader reads the same labels and
# can use their English equivalents if no local Hindi / Gujarati voice exists.
const CAPTIONS={
 1:["केसरिया White है, हरी सेना Black है। नीचे बाएँ a1 गहरा है और दाएँ h1 हल्का।","કેસરી સેના White છે અને લીલી Black. નીચે ડાબે a1 ઘેરો અને જમણે h1 હલકો છે."],
 2:["खड़ी लाइन को file कहते हैं। हर file का एक letter है। a1 से एक square दाएँ है b1।","ઊભી લાઇન એટલે file. દરેક fileનો એક અક્ષર છે. a1થી એક square જમણે b1 છે."],
 3:["आड़ी लाइन यानी rank। पहले letter, फिर number। file c और rank 1 मिलकर बनते हैं c1।","આડી લાઇન એટલે rank. પહેલાં અક્ષર, પછી અંક. file c અને rank 1 મળે ત્યાં c1 છે."],
 4:["ऊँट को c1 पर ही रहने दो। file c में नीचे से तीसरा square खोजो।","ઊંટને c1 પર જ રહેવા દો. file c પર નીચેથી ત્રીજું square શોધો."],
 6:["रानी के ठीक पास।\nWhite e1 · Black e8","રાણીની બાજુમાં.\nWhite e1 · Black e8"],
 13:["एक घोड़ा और दो प्यादे\n3 + 1 + 1 = 5 points","એક ઘોડો અને બે પ્યાદાં\n3 + 1 + 1 = 5 points"],
 14:["करीब 5 points।\nजीत की गारंटी नहीं।","આશરે 5 points.\nજીત પાકી નથી."],
 15:["मोहरे बीच की ओर लाओ।","મહોરાંને મધ્ય તરફ લાવો."],
 16:["c4 के ऊँट का निशाना f7 है।","c4ના ઊંટનું નિશાન f7 છે."],
 17:["राजा प्यादे को आगे बढ़ने में मदद करता है।","રાજા પ્યાદાને આગળ વધવામાં મદદ કરે છે."]
}
func card(t,title:String,description:String,action_en:String,action_hi:String,action_gu:String):
 var localized=description
 if CAPTIONS.has(cue) and (not t.complete or cue==14):localized=CAPTIONS[cue][1 if gu else 0]
 if cue==5:
  if reveal_time>0:localized="file c અને rank 3." if gu else "file c और rank 3।"
  else:localized="પોતાના રંગ પર\nWhite d1 · હલકો\nBlack d8 · ઘેરો" if gu else "अपने रंग पर\nWhite d1 · हल्का\nBlack d8 · गहरा"
 t.instruction_stage.text=title
 var action=action_gu if gu else action_hi
 t.feedback.text=localized
 t.study_action.text=action
 t.study_action.show()
 reader_en=title.get_slice(" (",0)+". "+description+". "+action_en
 reader_text=title+". "+localized+". "+action

func setup_step(t):
 var sq:int=TARGETS[step]
 squares=[sq]
 if cue!=4:focus_squares=[sq]
 match cue:
  1:
   labels={0:"a1",7:"h1"}
   opposite=[7]
   card(t,"White & Black","Saffron is White. Green is Black.\nDark a1 on the left, light h1 on the right.","Tap a one.","नीचे बाएँ a1 चुनो।","નીચે ડાબે a1 પસંદ કરો.")
  2:
   file=1;labels={0:"a1",1:"b1"}
   card(t,"File  ·  a – h","Letters name the columns. One square right of a1 is b1.","Tap b one.","b1 पर टैप करो।","b1 પર ટૅપ કરો.")
  3:
   file=2;rank=0;labels={2:"c1"}
   card(t,"Rank  ·  1 – 8","Numbers name the rows. Letter first, then number. File c meets rank 1 at c1.","Tap c one.","c1 पर टैप करो।","c1 પર ટૅપ કરો.")
  4:
   card(t,"Can you find it?","Find file c. Count three squares from the bottom. Leave the bishop on c1.","Tap the empty square.","खाली square पर टैप करो।","ખાલી square પર ટૅપ કરો.")
  5:
   # First acknowledge c3 on the unchanged board, then shift to the queens.
   focus_squares=[18];file=2;rank=2
   reveal_time=Narration.QUEENS_AT[t.story.language];labels={18:"c3"}
   card(t,"Correct  ·  c3","File c meets rank 3 here.","Now find the queens.","अब रानी को देखो।","હવે રાણીને જુઓ.")
  6:
   selected_role="K";opposite=[60];file=4;labels={4:"e1",60:"e8"}
   card(t,name_for("K"),"Beside the queen\nWhite e1 · Black e8","Tap your king.","अपना राजा चुनो।","તમારો રાજા પસંદ કરો.")

func queens(t):
 reset_guide()
 reveal_time=0
 focus_squares=[3];opposite=[59];file=3;labels={3:"d1",59:"d8"}
 present_board(t)
 selected_role="Q"
 card(t,name_for("Q"),"On her own colour\nWhite d1 · light\nBlack d8 · dark","Tap your queen.","अपनी रानी चुनो।","તમારી રાણી પસંદ કરો.")
 t.portrait_view.show();t.portrait_space.show()
 if device_requested:replay(t)
 t.lesson_scroll.scroll_vertical=0
 t.layout()

func army_step(t):
 if cue==13:
  squares=[0,7];focus_squares=[1,8,9]
  card(t,"Which piece is worth 5?","A knight and two pawns\n3 + 1 + 1 = 5 points","Tap one piece of equal value.","उतनी कीमत का एक मोहरा चुनो।","એટલી કિંમતનું એક મહોરું પસંદ કરો.")
  return
 selected_role=ORDER[step]
 var piece:Array=PIECES[selected_role]
 squares=piece[4].duplicate()
 focus_squares=squares.duplicate()
 for sq in squares:opposite.append(sq^56)
 var count=squares.size()
 var places="a2 – h2  /  a7 – h7" if selected_role=="P" else coordinates(t,squares)+"  /  "+coordinates(t,opposite)
 card(t,name_for(selected_role),places,"Choose your "+piece[0]+".",piece[1]+" चुनो।",piece[2]+" પસંદ કરો.")
 var value_en="Keep the king safe from checkmate." if piece[3]==null else ("About one point each." if piece[3]==1 else "About %d points each."%piece[3])
 var value_local=("રાજાને માતથી બચાવો." if gu else "राजा को मात से बचाओ।") if piece[3]==null else (("દરેકના આશરે %d પૉઇન્ટ." if gu else "हर एक के करीब %d पॉइंट।")%piece[3])
 var summary="16 pieces each. 32 in all. " if cue==7 else ""
 if gu:
  t.feedback.text="દરેક બાજુ %d\nદરેકના આશરે %d points\n%s"%[count,piece[3],places] if piece[3]!=null else "1 દરેક બાજુ · e1 / e8\nકિંમત pointsમાં નથી.\nમાતથી બચાવો."
  if cue==7:t.feedback.text="16 દરેક બાજુ · કુલ 32\n8 પ્યાદાં · 1 point દરેક\n"+places
 else:
  t.feedback.text="हर तरफ़ %d\nकीमत करीब %d points\n%s"%[count,piece[3],places] if piece[3]!=null else "हर तरफ़ 1 · e1 / e8\nकीमत points में नहीं।\nमात से बचाओ।"
  if cue==7:t.feedback.text="हर तरफ़ 16 · कुल 32\n8 प्यादे · 1 point हर एक\n"+places
 reader_en=summary+"%s. %d per side. %s. %s Tap your %s."%[piece[0],count,places,value_en,piece[0]]
 if cue==7:summary="16 દરેક બાજુ. કુલ 32. " if gu else "हर तरफ़ 16। कुल 32। "
 reader_text=summary+piece[2 if gu else 1]+". "+piece[0]+". "+str(count)+(" દરેક બાજુ. " if gu else " हर तरफ़। ")+places+". "+value_local+" "+t.study_action.text

func coordinates(t,ids:Array)->String:
 var words=PackedStringArray()
 for sq in ids:words.append(t.app.Rules.square_name(sq))
 return " · ".join(words)

func stage_step(t):
 t.story.show_position(t,POSITIONS[step])
 selected_role=["N","B","K"][step]
 squares=[[1,6],[26],[27]][step]
 focus_squares=squares.duplicate()
 match step:
  0:card(t,"Opening","Bring pieces towards the centre.","Tap a knight.","एक घोड़ा चुनो।","એક ઘોડો પસંદ કરો.")
  1:
   route=[26,53];opposite=[53]
   card(t,"Middlegame","The bishop on c4 attacks f7.","Tap that bishop.","ऊँट चुनो।","ઊંટ પસંદ કરો.")
  2:card(t,"Endgame","Your king can help the pawn advance.","Tap the king on d four.","d4 पर राजा चुनो।","d4 પર રાજા પસંદ કરો.")

func hint(t):
 hinted=true;emphasis=[];t.study_action.show()
 if cue==4:
  file=2;rank=2;focus_squares=[18]
  t.feedback.text="file c અને rank 3 જ્યાં મળે છે ત્યાં ટૅપ કરો." if gu else "जहाँ file c और rank 3 मिलें वहाँ टैप करो।"
 elif cue==13:
  focus_squares=[0,7]
  t.feedback.text="તમારા ખૂણામાં જુઓ. કયું મહોરું પાંચ પ્યાદાં જેટલું છે?" if gu else "अपने दोनों कोनों में देखो। कौन सा मोहरा पाँच प्यादों के बराबर है?"
 else:
  var square=t.app.Rules.square_name(squares[0])
  t.study_action.text=("ફરી જુઓ. %s પર ટૅપ કરો." if gu else "फिर देखो। %s पर टैप करो।")%square
 revision+=1
 t.lesson_scroll.scroll_vertical=0
 if device_requested and not t.voice.reader_pending() and not t.voice.player.playing:
  var english="Try "+t.app.Rules.square_name(squares[0])+"."
  if cue==4:english="Look where file C meets rank three."
  if cue==13:english="Look at your two corners."
  var tip=t.feedback.text if cue in [4,13] else t.study_action.text
  t.voice.read_aloud(spoken(tip,t.story.language),t.story.language,spoken(english,"en"))

func spoken(text:String,locale:String)->String:
 # Spell square coordinates explicitly so a1 is not read as a word or a date.
 const LETTERS={"hi":["ए","बी","सी","डी","ई","एफ़","जी","एच"],"gu":["એ","બી","સી","ડી","ઈ","એફ","જી","એચ"],"en":["A","B","C","D","E","F","G","H"]}
 const RANKS={"hi":["वन","टू","थ्री","फ़ोर","फ़ाइव","सिक्स","सेवन","एट"],"gu":["વન","ટુ","થ્રી","ફોર","ફાઇવ","સિક્સ","સેવન","એઇટ"],"en":["one","two","three","four","five","six","seven","eight"]}
 for i in 8:
  var letter="abcdefgh"[i]
  if not text.contains(letter):continue
  for j in 8:
   text=text.replace(letter+str(j+1),LETTERS[locale][i]+" "+RANKS[locale][j])
 return text.replace(" · ",", ").replace(" / ",". ").replace("\n",". ").replace("..",".")

func replay(t):
 if hinted and not t.complete:
  # A fresh attempt should not keep an answer exposed by a hint.
  show(t)
  return
 t.voice.stop()
 device_requested=false;reader_started=false
 emphasis=[];hinted=false;revision+=1
 t.study_action.visible=not t.complete
 if t.complete and cue!=14:return
 if t.LessonVoice.muted or t.app.sound.muted:return
 var path=Narration.path(t.story.language,cue)
 if ResourceLoader.exists(path) and t.voice.play_file(path):
  # Replaying the combined line returns to its c3 confirmation first.
  if cue==5 and reveal_time<=0:
   reset_guide();selected_role=""
   setup_step(t);present_board(t)
   t.portrait_view.hide();t.portrait_space.hide()
   t.layout()
  if not t.complete:t.study_action.hide()
  return
 var english=reader_en
 var local=reader_text
 if cue==5 and reveal_time>0:
  english="Correct. c3."
  local="સાચું! c3." if gu else "सही! c3."
 device_requested=true
 t.voice.read_aloud(spoken(local,t.story.language),t.story.language,spoken(english,"en"))

func update(t,delta:float):
 var caption="Voice"
 var playing:bool=t.voice.player.playing
 var seconds:float=t.voice.player.get_playback_position() if playing else 0.0
 if not hinted and not t.complete:
  var targets=Narration.emphasis(cue,t.story.language,seconds) if playing else []
  if targets!=emphasis:
   emphasis=targets;revision+=1
  if not device_requested:
   t.study_action.visible=not playing or seconds>=Narration.ASK[t.story.language][cue]
 if playing:caption="Gujarati" if gu else "Hindi"
 if t.LessonVoice.muted or t.app.sound.muted:caption="Muted"
 elif device_requested:
  if t.voice.reading:
   reader_started=true
   caption="English" if t.voice.uses_english else ("Gujarati" if gu else "Hindi")
  elif not reader_started and not t.voice.reader_pending():caption="Text only"
 var voice_label=t.voice_mute.get_meta("caption")
 if voice_label.text!=caption:voice_label.text=caption
 if reveal_time>0:
  if playing:reveal_time=Narration.QUEENS_AT[t.story.language]-seconds
  else:reveal_time-=delta
  if t.voice.reader_pending():reveal_time=maxf(.01,reveal_time)
  if reveal_time<=0:
   queens(t)
   if playing:t.study_action.hide()

func tap(t,square:int):
 if reveal_time>0:return
 if square not in squares:
  hint(t)
  return
 if step+1<LENGTH[t.index]:
  step+=1
  show(t)
  return
 squares=[]
 reset_guide()
 t.voice.stop()
 t.portrait_view.hide();t.portrait_space.hide();t.study_action.hide()
 t.finish_exercise()
 present_board(t)
 t.instruction_stage.add_theme_color_override("font_color",t.Hud.JADE)
 if t.index==ARMY:
  cue=14;selected_role="R";focus_squares=[0,7];opposite=[56,63]
  present_board(t)
  t.portrait_view.show();t.portrait_space.show();t.portrait_view.show_piece("R",0)
  t.layout()
  card(t,name_for("R"),"About 5 points. More points alone cannot win.","Play for checkmate.","मात देना ज़रूरी है।","માત આપવી જરૂરી છે.")
  replay(t)
 elif t.index==SETUP:
  card(t,"Board ready","You can read the board. Next, meet your 16 pieces.","Meet your army.","अब अपनी सेना से मिलो।","હવે તમારી સેનાને મળો.")
  t.feedback.text="હવે તમારાં 16 મહોરાંને મળો." if gu else "अब अपने 16 मोहरों से मिलो।"
  t.study_action.hide()
  device_requested=false
 else:
  card(t,"Well done!","Opening, middlegame, endgame. All three stages complete.","Return to the Academy.","अकादमी में वापस जाओ।","એકેડેમીમાં પાછા જાઓ.")
  t.feedback.text="ત્રણેય તબક્કા પૂરા થયા." if gu else "खेल के तीनों चरण पूरे हुए।"
  device_requested=false
 t.lesson_scroll.scroll_vertical=0
