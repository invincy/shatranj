extends RefCounted

const LESSON=12
const GROUPS=[[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15],[8,9,10,11,12,13,14,15],[0,7],[1,6],[2,5],[3,4],[60]]
const HI=["ये chess है। दो सेनाएँ बारी-बारी से एक चाल चलती हैं।","तुम्हारी सेना में आठ प्यादे हैं।","दो हाथी · Rooks","दो घोड़े · Knights","दो ऊँट · Bishops","एक रानी और एक राजा। कुल 16 मोहरे। सामने भी 16।","जीतने के लिए सामने वाले राजा को checkmate दो। यानी ऐसा check जिससे कोई चाल राजा को बचा न सके।"]
const GU=["આ chess છે. બે સેના વારાફરતી એક ચાલ ચાલે છે.","તમારી સેનામાં આઠ પ્યાદાં છે.","બે હાથી · Rooks","બે ઘોડા · Knights","બે ઊંટ · Bishops","એક રાણી અને એક રાજા. કુલ 16 મોહરા. સામે પણ 16.","જીતવા માટે સામેના રાજાને checkmate આપો. એટલે એવો check કે કોઈ ચાલ રાજાને બચાવી ન શકે."]
const TIMES_HI=[0,11.8,13.6,16,17.4,18.7,24.2,32.9]
const TIMES_GU=[0,11.3,13.2,15.3,16.8,18.1,23.9,31.3]
var beat:=-1

func begin(t):
 t.phase="army_intro"
 t.progress.text=""
 beat=-1
 t.portrait_view.hide()
 var gu=t.app.lesson_language=="gu"
 t.feedback.add_theme_font_override("font",preload("res://assets/fonts/NotoSansGujarati.ttf") if gu else preload("res://assets/fonts/NotoSansDevanagari.ttf"))
 t.voice.play_file("res://assets/audio/"+("gujarati" if gu else "hindi")+"/army_welcome.mp3")
 t.voice_status.hide()
 update(t)

func update(t):
 if t.phase!="army_intro":return
 var gu=t.app.lesson_language=="gu"
 var times=TIMES_GU if gu else TIMES_HI
 var stage=0
 for i in range(1,times.size()):
  if t.narration_time()>=times[i]:stage=i
 if stage==beat:return
 beat=stage
 if beat==GROUPS.size():
  t.phase="find_king"
  t.feedback.text="સામેની સેનાનો રાજા શોધો અને tap કરો." if gu else "सामने वाली सेना का राजा ढूँढो और tap करो।"
 else:t.feedback.text=(GU if gu else HI)[beat]

func tap(t,square:int):
 if t.phase!="find_king":return
 var gu=t.app.lesson_language=="gu"
 if square!=60:
  t.feedback.text="સામેની છેલ્લી હરોળમાં રાજા શોધો." if gu else "सामने की पिछली कतार में राजा ढूँढो।"
  return
 t.finish_exercise()
 t.feedback.text="સાચું! રમત જીતવા આ રાજાને checkmate આપવાનું છે." if gu else "सही! खेल जीतने के लिए इसी राजा को checkmate देना है।"
