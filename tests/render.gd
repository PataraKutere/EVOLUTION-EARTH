extends SceneTree
const Game=preload("res://main.tscn")
func _initialize()->void:call_deferred("run")
func run()->void:
 var g=Game.instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 for i in 12:await process_frame
 await RenderingServer.frame_post_draw
 var image=root.get_texture().get_image()
 if image==null or image.is_empty():push_error("No rendered image");quit(1);return
 var result=image.save_png("build/preview.png")
 print("Rendered preview: ",image.get_size()," output=",result)
 quit(0 if result==OK else 1)
