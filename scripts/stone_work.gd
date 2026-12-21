extends SubViewportContainer
# Interactive 3D craft preview. Each successful hit visibly chips the core.
var core:MeshInstance3D
var hammer:MeshInstance3D
var pivot:Node3D
var marker:MeshInstance3D
var view:SubViewport
var chips:Array[RigidBody3D]=[]
var work_world:Node3D
var aim_offset:=0.0
var target_angle:=0.0
var hit_count:=0
var mesh:Mesh
var scale_factor:=1.
var last_hit:=false
func setup(rock:Mesh)->void:
 mesh=rock;custom_minimum_size=Vector2(530,225);stretch=true
 mouse_filter=Control.MOUSE_FILTER_STOP
 view=SubViewport.new();view.size=Vector2i(530,225);view.own_world_3d=true;view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE;add_child(view)
 var world=Node3D.new();view.add_child(world);work_world=world
 var floor_body=StaticBody3D.new();world.add_child(floor_body);floor_body.position.y=-.38
 var floor_collision=CollisionShape3D.new();var floor_shape=BoxShape3D.new();floor_shape.size=Vector3(6,.1,6);floor_collision.shape=floor_shape;floor_body.add_child(floor_collision)
 var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("202820");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("dad4be");env.environment.ambient_light_energy=.64;world.add_child(env)
 var light=DirectionalLight3D.new();light.rotation_degrees=Vector3(-48,-35,0);light.light_energy=1.4;world.add_child(light)
 var cam=Camera3D.new();world.add_child(cam);cam.position=Vector3(0,1.6,3.4);cam.look_at(Vector3(0,.24,0));cam.fov=38;cam.current=true
 pivot=Node3D.new();world.add_child(pivot);pivot.rotation.y=.7
 var box=rock.get_aabb();scale_factor=1.45/maxf(box.size.x,box.size.z)
 core=MeshInstance3D.new();core.mesh=rock;pivot.add_child(core);core.scale=Vector3.ONE*scale_factor;core.position=-box.get_center()*scale_factor
 hammer=MeshInstance3D.new();hammer.mesh=rock;world.add_child(hammer);hammer.scale=Vector3.ONE*scale_factor*.38;hammer.position=Vector3(.83,.77,.10)
 marker=MeshInstance3D.new();var sphere=SphereMesh.new();sphere.radius=.035;sphere.height=.07;marker.mesh=sphere
 var m=StandardMaterial3D.new();m.albedo_color=Color("f5c36e");m.emission_enabled=true;m.emission=Color("f5a844");marker.material_override=m;pivot.add_child(marker);update_marker()
func _gui_input(event:InputEvent)->void:
 if event is InputEventScreenDrag:
  aim_offset=wrapf(aim_offset+event.relative.x*.015,-PI,PI);update_aim();accept_event()
 elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
  aim_offset=wrapf(aim_offset+event.relative.x*.015,-PI,PI);update_aim();accept_event()
func update_aim()->void:pivot.rotation.y=.7+aim_offset
func update_marker()->void:
 var angle=-.7-target_angle
 marker.position=Vector3(sin(angle)*.47,.22,cos(angle)*.47)
func aligned()->bool:return absf(wrapf(aim_offset-target_angle,-PI,PI))<=.66
func align_target()->void:
 aim_offset=target_angle;update_aim()
func strike(success:bool)->void:
 last_hit=success
 if success:hit_count+=1
 var old=hammer.position;var swing=create_tween();swing.tween_property(hammer,"position",Vector3(.23,.2,.1),.09);swing.tween_property(hammer,"position",old,.14)
 if success:
  core.scale*=Vector3(.86,.92,.93)
  var chip=RigidBody3D.new();work_world.add_child(chip);chip.position=pivot.to_global(Vector3(.35,.16,.10));chip.mass=.08
  var visual=MeshInstance3D.new();visual.mesh=mesh;chip.add_child(visual);visual.scale=Vector3.ONE*scale_factor*.17
  var shape=CollisionShape3D.new();var ball=SphereShape3D.new();ball.radius=.07;shape.shape=ball;chip.add_child(shape);chips.append(chip)
  chip.apply_central_impulse(Vector3(.17,.10,.04));chip.apply_torque_impulse(Vector3(.006,.011,.003))
 if success:
  target_angle=wrapf(hit_count*1.1,-PI,PI);update_marker()
