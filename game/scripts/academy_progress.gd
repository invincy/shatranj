extends RefCounted
# Saved lesson IDs are stable even when a new chapter is taught first.
const STUDY_ORDER=[18,16,17]
static func lesson_count()->int:
 return preload("res://scripts/chess_lessons.gd").LESSONS.size()
var path:="user://academy-progress.cfg"
var completed:Dictionary={}
var save_failed:=false
var language:="hi"
func load_progress():
 completed.clear()
 language="hi"
 var config=ConfigFile.new()
 if config.load(path)!=OK:return
 var saved_language=config.get_value("academy","language","hi")
 if saved_language is String and saved_language=="gu":language="gu"
 var values=config.get_value("academy","completed",[])
 if not values is Array:return
 for value in values:
  if (value is int or value is float) and int(value)==value and value>=0 and value<lesson_count():completed[int(value)]=true
func finish(index:int):
 if index<0 or index>=lesson_count():return
 completed[index]=true
 _save("completed",completed.keys())
func set_language(code:String):
 if code not in ["hi","gu"]:return
 language=code
 _save("language",language)
func _save(key:String,value:Variant):
 # A language change must never overwrite another session's lesson progress.
 var config=ConfigFile.new()
 if FileAccess.file_exists(path) and config.load(path)!=OK:
  save_failed=true
  return
 config.set_value("academy",key,value)
 save_failed=config.save(path)!=OK
func next_lesson()->int:
 for index in STUDY_ORDER:
  if not completed.has(index):return index
 for index in range(lesson_count()):
  if not completed.has(index):return index
 return STUDY_ORDER[0]
func xp()->int:return completed.size()*25
func count(indices:Array)->int:
 var result:=0
 for index in indices:
  if completed.has(index):result+=1
 return result
