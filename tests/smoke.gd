extends SceneTree
const Game=preload("res://main.tscn")
const P=preload("res://scripts/progress.gd")
var checks=0
var failed=0
func check(ok:bool,t:String)->void:
 checks+=1
 if ok: print("PASS: ",t)
 else: failed+=1;push_error("FAIL: "+t)
func _initialize()->void:call_deferred("run")
func run()->void:
 var g=Game.instantiate();root.add_child(g);g.set_physics_process(false)
 check(g.land.resources.size()>50,"gatherable world generated")
 check(g.people.size()==4 and g.animals.size()==5,"tribe and wildlife")
 check(g.player.using_imported and g.player.skeleton.get_bone_count()>=20,"CC0 anatomical humanoid and reduced rig")
 check(g.player.animator.has_animation("Walk") and g.player.animator.has_animation("Run") and g.player.animator.has_animation("Work"),"imported skeletal animations")
 check(g.land.scanned_rock!=null and g.land.scanned_fern!=null and g.land.textured_ground,"CC0 scanned environment assets loaded")
 check(g.land.scan_batches.size()>1,"spatially instanced scanned ferns")
 check(g.land.pine_mesh!=null and g.land.pine_lod!=null and g.land.grass_scan!=null,"scanned pine and grass with far LOD")
 check(g.people[0].low_detail and g.people[0].using_imported,"NPC reduced detail skeleton")
 check(g.camera.current,"third person camera")
 check(g.land.height(10,0)<g.land.height(-6,0),"river valley")
 check(g.land.tree_batch_count>8 and g.land.foliage_batches.size()>5,"spatial tree and grass batches")
 check(g.land.active_instances<g.land.total_instances,"distant cells culled")
 var far_count=0
 for cell in g.land.lod_cells:
  if cell.far!=null and cell.far.visible:far_count+=1
 check(far_count>0,"far detail switched on")
 var batch=g.land.foliage_batches.back().multimesh
 g.change_setting("quality",0);check(not g.land.sun.shadow_enabled and batch.visible_instance_count<batch.instance_count,"low graphics reduces render workload")
 g.change_setting("quality",2);check(g.land.sun.shadow_enabled and batch.visible_instance_count==batch.instance_count,"high graphics restores foliage and shadows")
 g.change_setting("fps",120);check(Engine.max_fps==120,"120 FPS cap selectable")
 g.change_setting("distance",5.);g.load_settings();check(g.camera_distance==5. and g.quality==2 and g.fps_limit==120,"graphics settings persisted")
 g.open_settings();check(g.state=="settings","settings panel opens");g.close_panel()
 g.toggle_sprint();check(g.sprint,"sprint toggle");g.toggle_sprint()
 g.player.animate(.1,4.,false);check(g.player.motion>0.,"smooth running blend")
 g.player.equip("axe");check(g.player.tool.get_child_count()>0,"visible equipped tool")
 g.update_camera(.1);check(g.camera.position.is_finite(),"camera follows safely")

 var item=g.land.resources[0];g.player.position=item.node.position;g.interact();check(g.working>0,"resource interaction starts work")
 g.finish_work();g.working=0
 check(P.count(g.data,item.kind)==2 and item.cooldown>0,"resource collected")
 check(not P.craft(g.data,"axe"),"recipe checks ingredients")
 P.gain(g.data,"stone",5);g.begin_craft("blade")
 check(g.state=="knap","knapping opens")
 g.timing=.5;g.knap_hit();check(g.stone_work.chips.size()==1 and g.stone_work.last_hit,"3D stone hit creates visible chip")
 check(g.stone_work.chips[0] is RigidBody3D,"actual rigid body stone chip")
 check(not g.stone_work.aligned(),"next strike requires new angle")
 for i in 3:g.stone_work.aim_offset=g.stone_work.target_angle;g.timing=.5;g.knap_hit()
 check(P.count(g.data,"blade")==1,"timed stone knapping produces blade")
 P.gain(g.data,"wood",15);P.gain(g.data,"fiber",8)
 g.begin_craft("axe");check(P.count(g.data,"axe")==1,"axe crafted")
 g.begin_craft("fire");check(g.data.flags.fire and g.land.fire_node.visible,"campfire constructed")
 g.begin_craft("shelter");check(g.data.flags.shelter and g.land.shelter_node.visible,"shelter constructed")
 g.begin_craft("rod");check(P.count(g.data,"rod")==1,"fishing equipment")
 g.player.position=g.land.surface(10,0);g.begin_fish();check(g.state=="fish","river fishing")
 g.timing=.6;g.fish_hit();check(P.count(g.data,"fish")==1,"fishing timing success")
 g.data.hunger=50.;check(P.eat(g.data,"fish") and g.data.hunger>50,"food restores hunger")
 g.close_panel();g.data.thirst=20.;g.interact();check(g.data.thirst>20,"river water")
 g.player.position=g.land.shelter_node.position;g.data.energy=10.;g.interact();check(g.data.energy>10,"shelter rest")
 var hour=float(g.data.hour);P.tick(g.data,5.,true);check(g.data.hour>hour,"time and needs progress")
 g.save_game(false);var saved=P.load_data();check(saved.flags.shelter and saved.items.axe==1,"offline save and restore")
 g.close_panel();g.move_vector=Vector2(0,-1);var pos=g.player.position;g._physics_process(.1);check(g.player.position.distance_to(pos)>0.02,"movement")
 g.queue_free();await process_frame
 print("RESULT: %d/%d checks passed"%[checks-failed,checks]);quit(0 if failed==0 else 1)
