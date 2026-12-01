extends SceneTree
const Main=preload("res://scripts/main.gd")
func _initialize():call_deferred("run")
func run():
 var app=Main.new();app.intro_enabled=false;root.add_child(app);await process_frame
 app._new_game();var queen=app.pieces[3]
 var arrow=queen.find_children("RoyalHeldArrow*","MeshInstance3D",true,false)
 assert(arrow.size()==1 and not arrow[0].visible)
 var player=app._animation_player(queen);assert(not player.is_playing())
 var skel=app._royal_skeleton(queen);var hand=skel.find_bone("hand_l")
 var carrying=skel.get_bone_global_pose(hand).origin
 app._animate(queen,"attack");player.advance(.15);player.pause();player.seek(.74,true)
 assert(arrow[0].visible)
 var aiming=skel.get_bone_global_pose(hand).origin
 assert(carrying.distance_to(aiming)>.10)
 app._animate(queen,"idle");assert(not arrow[0].visible)
 var motion=load("res://scripts/royal_motion.gd")
 var state=motion.travel_state(queen,queen.position+Vector3(0,0,1),1.0)
 assert(state.rig.carry.size()==7)
 for endpoint in [0.0,state.duration]:
  motion.travel_frame(endpoint,queen,state)
  for index in state.rig.carry:
   assert(skel.get_bone_pose(index).is_equal_approx(state.rig.carry[index]))
 motion.turn_frame(1.0,queen,0,PI/2)
 for index in state.rig.carry:
  assert(skel.get_bone_pose(index).is_equal_approx(state.rig.carry[index]))
 app.queue_free();await process_frame;print("PASS authored carry pose, frozen board idle, arrow visibility and distinct aiming pose");quit()
