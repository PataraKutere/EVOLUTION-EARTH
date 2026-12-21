extends SceneTree
const Game=preload("res://main.tscn")
func _initialize()->void:call_deferred("run")
func run()->void:
 var g=Game.instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 for i in 12:await process_frame
 await RenderingServer.frame_post_draw
 print("Active instanced objects ",g.land.active_instances," / ",g.land.total_instances,"; visible resource nodes ",g.land.visible_resources)
 print("Rendered primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"; draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 var image=root.get_texture().get_image()
 if image==null or image.is_empty():push_error("No rendered image");quit(1);return
 var result=image.save_png("build/preview.png")
 print("Rendered preview: ",image.get_size()," output=",result)
 quit(0 if result==OK else 1)
