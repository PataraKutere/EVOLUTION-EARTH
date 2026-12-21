extends SubViewportContainer
# Interactive 3D craft preview. Each successful hit visibly chips the core.
var core:MeshInstance3D
var hammer:MeshInstance3D
var pivot:Node3D
var marker:MeshInstance3D
var view:SubViewport
var chips:Array[MeshInstance3D]=[]
var hit_count:=0
var mesh:Mesh
var scale_factor:=1.
var last_hit:=false
func setup(rock:Mesh)->void:
 mesh=rock;custom_minimum_size=Vector2(530,225);stretch=true
 mouse_filter=Control.MOUSE_FILTER_STOP
 view=SubViewport.new();view.size=Vector2i(530,225);view.own_world_3d=true;view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE;add_child(view)
 var world=Node3D.new();view.add_child(world)
 var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("202820");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("dad4be");env.environment.ambient_light_energy=.64;world.add_child(env)
 var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-48,-35,0);light.light_energy=1.4;world.add_child(light)
 var cam=Camera3D.new();world.add_child(cam);cam.position=Vector3(0,1.6,3.4);cam.look_at(Vector3(0,.24,0));cam.fov=38;cam.current=true
 pivot=Node3D.new();world.add_child(pivot);pivot.rotation.y=.7
 var box=rock.get_aabb();scale_factor=1.45/maxf(box.size.x,box.size.z)
 core=MeshInstance3D.new();core.mesh=rock;pivot.add_child(core);core.scale=Vector3.ONE*scale_factor;core.position=-box.get_center()*scale_factor
 hammer=MeshInstance3D.new();hammer.mesh=rock;world.add_child(hammer);hammer.scale=Vector3.ONE*scale_factor*.38;hammer.position=Vector3(.83,.77,.10)
 marker=MeshInstance3D.new();var sphere=SphereMesh.new();sphere.radius=.035;sphere.height=.07;marker.mesh=sphere
 var m=StandardMaterial3D.new();m.albedo_color=Color("f5c36e");m.emission_enabled=true;m.emission=Color("f5a844");marker.material_override=m;pivot.add_child(marker);marker.position=Vector3(.28,.22,.33)
func _gui_input(event:InputEvent)->void:
 if event is InputEventScreenDrag:
  pivot.rotation.y+=event.relative.x*.015;accept_event()
 elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
  pivot.rotation.y+=event.relative.x*.015;accept_event()
func strike(success:bool)->void:
 hit_count+=1;last_hit=success
 var old=hammer.position;var swing=create_tween();swing.tween_property(hammer,"position",Vector3(.23,.2,.1),.09);swing.tween_property(hammer,"position",old,.14)
 if success:
  core.scale*=Vector3(.86,.92,.93)
  var chip=MeshInstance3D.new();chip.mesh=mesh;pivot.add_child(chip);chip.scale=Vector3.ONE*scale_factor*.17;chip.position=Vector3(.44,.14,.1);chips.append(chip)
  var t=create_tween();t.tween_property(chip,"position",Vector3(.68,-.28,.16),.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  t.parallel().tween_property(chip,"rotation",Vector3(.8,1.7,.5),.22)
 marker.rotation.y+=1.;marker.position=Vector3(cos(hit_count*1.5)*.28,.22,sin(hit_count*1.5)*.33)
