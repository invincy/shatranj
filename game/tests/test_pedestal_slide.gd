extends SceneTree
const Main=preload("res://scripts/main.gd")
func _initialize():call_deferred("run")
func run():
 var app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
 app._new_game(true)
 for role in ["P","R","B","N","Q","K"]:
  var node=app._piece(role,27)
  var base=node.get_node("CourtPedestal")
  var offset:Vector3=base.position
  var start:Vector3=node.position
  var target:Vector3=start+Vector3(1,0,0)
  var t=app.create_tween()
  app._travel(t,node,target,.4)
  await create_timer(.18).timeout
  assert(is_equal_approx(node.position.y,start.y))
  assert(base.position.is_equal_approx(offset))
  assert(not app._animation_player(node).is_playing())
  await t.finished
  assert(node.position.is_equal_approx(target))
  print("PASS static pedestal slide ",role)
  node.queue_free()
 app.queue_free();await process_frame;quit()
