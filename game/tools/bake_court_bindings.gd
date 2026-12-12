extends SceneTree
## Run after changing court source geometry or the semantic skinning repair:
## godot --headless --path game --script res://tools/bake_court_bindings.gd
const Skinning=preload("res://scripts/court_skinning.gd")
func _initialize():call_deferred("run")
func run():
 Skinning.bake_mode=true
 var app=load("res://scripts/main.gd").new();app.intro_enabled=false;root.add_child(app);await process_frame
 for role in ["P","p","R","r","B","b","N","n","K","k"]:
  var piece=app._piece(role,27);piece.queue_free();await process_frame
 var resource=Resource.new();resource.set_meta("format",1)
 resource.set_meta("raw_size",var_to_bytes(Skinning.generated).size())
 resource.set_meta("data",var_to_bytes(Skinning.generated).compress(FileAccess.COMPRESSION_ZSTD))
 assert(ResourceSaver.save(resource,Skinning.BINDINGS)==OK)
 print("BAKED court bindings: ",Skinning.generated.size()," verified source meshes, ",resource.get_meta("data").size()," compressed bytes")
 app.queue_free();await process_frame;quit()
