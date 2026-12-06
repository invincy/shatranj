extends RefCounted

const LESSON=12
const SETUP="5k2/8/8/8/8/8/4K3/R6R w - - 0 1"
const PRACTICE="5k2/8/8/8/R7/8/4K3/7R w - - 0 1"
const GU_FONT=preload("res://assets/fonts/NotoSansGujarati.ttf")
const HI_FONT=preload("res://assets/fonts/NotoSansDevanagari.ttf")
const LINES=[["चलो, chess खेलें! ये तुम्हारी सेना है। इसमें दो हाथी हैं। दिखे? एक इस कोने में… और दूसरा उस कोने में!","Chess में हाथी को rook भी कहते हैं। देखो, ये सीधा आगे चला। रास्ता खाली हो, तो ये पीछे या बगल में भी सीधा चल सकता है।","अब तुम्हारी बारी! दूसरे हाथी पर tap करो।","इसे कहाँ ले जाना चाहोगे? कोई एक चमकता हुआ square चुनो।","हाँ! तुम्हारा हाथी बगल में भी सीधा चला।","हाँ! तुम्हारा हाथी सीधा आगे बढ़ा।"],["ચાલો, chess રમીએ! આ તમારી સેના છે. એમાં બે હાથી છે. દેખાયા? એક આ ખૂણે… અને બીજો પેલા ખૂણે!","Chessમાં હાથીને rook પણ કહે છે. જુઓ, આ સીધો આગળ ચાલ્યો. રસ્તો ખાલી હોય તો એ પાછળ કે બાજુમાં પણ સીધો ચાલી શકે છે.","હવે તમારો વારો! બીજા હાથી પર tap કરો.","એને ક્યાં લઈ જશો? કોઈ એક ચમકતો square પસંદ કરો.","હા! તમારો હાથી બાજુમાં પણ સીધો ચાલ્યો.","હા! તમારો હાથી સીધો આગળ વધ્યો."]]
var lang:=0
var demo_move_at:=0.0
var remaining:=0.0
var choices:HBoxContainer
var again:Button
var targets:Array=[]

func setup(t,box):
 choices=HBoxContainer.new()
 box.add_child(choices)
 for i in range(2):
  var b=t.app._button(["हिन्दी","ગુજરાતી"][i],choose.bind(t,i))
  b.add_theme_font_override("font",[HI_FONT,GU_FONT][i])
  choices.add_child(b)
 again=t.app._button("",practice.bind(t))
 box.add_child(again)
 hide_controls()

func hide_controls():
 choices.hide()
 again.hide()

func begin(t):
 t.phase="choose_language"
 t.voice.stop()
 t.voice_status.hide()
 t.feedback.text="Choose your lesson language"
 t.progress.text=""
 choices.show()

func speak(t,line:int,fallback:float):
 var folder="hindi" if lang==0 else "gujarati"
 var path="res://assets/audio/"+folder+"/elephant_"+str(line)+".mp3"
 var clip=load(path) as AudioStreamMP3
 remaining=clip.get_length() if clip else fallback
 t.feedback.text=LINES[lang][line]
 t.voice.play_file(path)

func choose(t,i:int):
 lang=i
 t.story.language="hi" if i==0 else "gu"
 choices.hide()
 t.feedback.add_theme_font_override("font",[HI_FONT,GU_FONT][lang])
 t.phase="meet_army"
 speak(t,0,8)

func update(t,delta:float):
 if t.phase=="meet_demo" and t.app.game.history.is_empty() and not t.app.busy and remaining<=demo_move_at:
  t.camera_shot(t.app.board_camera,t.app.board_look,.8)
  t.app._make_move(0,24)
 remaining-=delta
 if remaining>0 or t.voice.player.playing or t.app.busy:return
 if t.phase=="meet_army":
  t.story.show_position(t,SETUP)
  t.phase="meet_demo"
  speak(t,1,10)
  demo_move_at=remaining-2.2
  var target=t.app._square_pos(0)+Vector3.UP*.7
  t.camera_shot(target+Vector3(1,3,4),target,.65)
 elif t.phase=="meet_demo":
  practice(t)

func practice(t):
 t.stop_camera()
 t.app._set_view(0,48,13.2)
 t.story.show_position(t,PRACTICE)
 t.phase="meet_select"
 t.selected=false
 t.complete=false
 t.practice_target=-1
 t.continue_prompt.hide()
 t.next_button.hide()
 again.hide()
 targets.clear()
 speak(t,2,3)

func tap(t,square:int):
 if t.app.busy:return
 if t.phase=="meet_select" and square==7:
  t.phase="meet_move"
  targets.clear()
  for move in t.app.game.legal_moves(7):targets.append(move.to)
  speak(t,3,4)
 elif t.phase=="meet_move" and square in targets:
  t.phase="meet_arrival"
  t.practice_target=square
  t.voice.stop()
  t.app._make_move(7,square)

func finish(t):
 t.finish_exercise()
 var font=[HI_FONT,GU_FONT][lang]
 for b in [again,t.continue_prompt,t.next_button]:b.add_theme_font_override("font",font)
 t.next_button.text=["आगे","આગળ"][lang]
 t.continue_prompt.text=t.next_button.text+" →"
 again.text=["फिर चलाएँ?","ફરી ચલાવીએ?"][lang]
 again.show()
 speak(t,4 if t.practice_target<8 else 5,3)

