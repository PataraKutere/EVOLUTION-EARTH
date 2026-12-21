extends Node3D
# Original parametric humanoid mesh. Each tapered section is built from shaped cross sections.
var limbs:Array[Node3D]=[]
var torso:Node3D
var phase:=0.0
var skill_motion:=0.0
static var mats:Dictionary={}
static var meshes:Dictionary={}
var motion:=0.0
var head:Node3D
var braid:Node3D
var tool:Node3D
var current_tool:=""
var imported_model:Node3D
var animator:AnimationPlayer
var skeleton:Skeleton3D
var current_animation:=""
var using_imported:=false
var low_detail:=false
var anim_clock:=0.0
static func mat(c:Color)->Material:
 if not mats.has(c):
  var m=ShaderMaterial.new();m.shader=preload("res://shaders/organic.gdshader");m.set_shader_parameter("base_color",c);m.set_shader_parameter("detail_strength",.28 if c.r<c.g*1.4 else .14);mats[c]=m
 return mats[c]
func segment(parent:Node3D, rings:Array, color:Color, sides:=20)->MeshInstance3D:
 var key=str(rings)+str(sides)
 if not meshes.has(key):
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(0)
  for j in range(rings.size()-1):
   for i in sides:
    var k=(i+1)%sides
    var a=ring_vertex(rings[j],i,sides);var b=ring_vertex(rings[j],k,sides)
    var c=ring_vertex(rings[j+1],i,sides);var d=ring_vertex(rings[j+1],k,sides)
    for p in [a,b,c,b,d,c]: st.add_vertex(p)
  st.index();st.generate_normals();meshes[key]=st.commit()
 var obj=MeshInstance3D.new();obj.mesh=meshes[key];obj.material_override=mat(color);parent.add_child(obj);return obj
func ring_vertex(r:Array,i:int,n:int)->Vector3:
 var a=TAU*i/n
 return Vector3(cos(a)*r[1],r[0],sin(a)*r[2]+(r[3] if r.size()>3 else 0.0))
func pivot(parent:Node3D,p:Vector3)->Node3D:
 var n=Node3D.new();parent.add_child(n);n.position=p;return n
func detail(parent:Node3D,p:Vector3,s:Vector3,c:Color)->MeshInstance3D:
 if not meshes.has("detail"):
  var m=SphereMesh.new();m.radial_segments=20;m.rings=12;meshes["detail"]=m
 var obj=MeshInstance3D.new();obj.mesh=meshes["detail"];obj.material_override=mat(c);parent.add_child(obj);obj.position=p;obj.scale=s;return obj
func build(skin:=Color("ad7754"),hide:=Color("594735"),npc:=false)->void:
 low_detail=npc
 var path="res://assets/generated/human_lod.glb" if npc else "res://assets/generated/human.glb"
 if ResourceLoader.exists(path):
  var pack=load(path) as PackedScene
  imported_model=pack.instantiate() as Node3D
  add_child(imported_model);imported_model.rotation.y=PI
  var sk=imported_model.find_children("*","Skeleton3D",true,false)
  var ap=imported_model.find_children("*","AnimationPlayer",true,false)
  if not sk.is_empty() and not ap.is_empty():
   skeleton=sk[0] as Skeleton3D;animator=ap[0] as AnimationPlayer
   using_imported=true
   if low_detail:animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
   for mesh_node in imported_model.find_children("*","MeshInstance3D",true,false):
    for i in mesh_node.mesh.get_surface_count():
     var source=mesh_node.mesh.surface_get_material(i)
     if source is StandardMaterial3D and "hide" in source.resource_name.to_lower():
      var variation=source.duplicate() as StandardMaterial3D
      variation.albedo_color=hide.darkened(.12)
      mesh_node.set_surface_override_material(i,variation)
   for animation in animator.get_animation_list():
    if animation!="RESET":animator.get_animation(animation).loop_mode=Animation.LOOP_LINEAR
   var mount=BoneAttachment3D.new();mount.bone_name="wrist.R";skeleton.add_child(mount)
   tool=pivot(mount,Vector3(0,.045,0));tool.rotation.z=PI/2.
   animate(.01,0.,false)
   return
  imported_model.queue_free()
 torso=pivot(self,Vector3.ZERO)
 segment(torso,[[.88,.14,.09],[.99,.17,.12],[1.13,.16,.11],[1.31,.23,.13],[1.43,.23,.10],[1.48,.13,.08],[1.50,.07,.065]],skin)
 # Hide garment, layered seams and cord belt.
 segment(torso,[[.69,.145,.14],[.78,.22,.16],[.91,.20,.145],[1.05,.17,.13],[1.17,.185,.135],[1.34,.235,.145],[1.45,.18,.11]],hide)
 segment(torso,[[.95,.198,.145],[.97,.204,.149],[1.015,.201,.144],[1.03,.19,.137]],Color("302b22"))
 for i in range(7):
  var a=TAU*i/7.;detail(torso,Vector3(cos(a)*.203,.97,sin(a)*.147),Vector3(.022,.044,.027),Color("ad8759"))
 var neck=pivot(torso,Vector3(0,1.49,0))
 segment(neck,[[0,.075,.065],[.14,.071,.066]],skin)
 head=pivot(torso,Vector3(0,1.58,0))
 segment(head,[[0,.055,.06,-.01],[.055,.09,.075,-.02],[.12,.105,.09,-.02],[.21,.098,.09],[.28,.065,.065],[.30,.012,.018]],skin,16)
 segment(head,[[.12,.107,.095,.014],[.22,.11,.098,.016],[.29,.07,.07,.008],[.31,.005,.005]],Color("302720"),16)
 for side in [-1,1]:
  detail(head,Vector3(side*.11,.115,0),Vector3(.048,.075,.042),skin)
  detail(head,Vector3(side*.041,.15,-.101),Vector3(.033,.019,.012),Color("342922"))
 detail(head,Vector3(0,.11,-.115),Vector3(.036,.061,.052),skin)
 detail(head,Vector3(0,.066,-.095),Vector3(.072,.013,.018),skin.darkened(.25))
 detail(head,Vector3(0,.045,-.043),Vector3(.116,.07,.12),Color("493328"))
 for side in [-1,1]:
  detail(head,Vector3(side*.048,.172,-.094),Vector3(.068,.019,.024),Color("392a22"))
  detail(head,Vector3(side*.045,.145,-.112),Vector3(.032,.02,.017),Color("bcaa91"))
  detail(head,Vector3(side*.045,.145,-.12),Vector3(.012,.014,.01),Color("392f25"))
 braid=pivot(head,Vector3(0,.18,.10))
 for i in 5:detail(braid,Vector3(0,-i*.05,.015),Vector3(.09-i*.009,.095,.08-i*.008),Color("382a20"))

 for side in [-1,1]:
  var arm=pivot(torso,Vector3(side*.23,1.37,0))
  segment(arm,[[-.30,.056,.056],[-.22,.065,.06],[-.085,.087,.078],[.02,.076,.074]],skin)
  var fore=pivot(arm,Vector3(0,-.29,0))
  segment(fore,[[-.28,.032,.032],[-.16,.05,.048],[-.04,.058,.05],[0,.049,.045]],skin)
  detail(fore,Vector3(0,-.32,0),Vector3(.076,.12,.053),skin)
  detail(fore,Vector3(-side*.035,-.31,-.018),Vector3(.035,.074,.035),skin)
  segment(fore,[[-.055,.064,.06],[-.02,.064,.06]],Color("684b32"))
  if side==1:tool=pivot(fore,Vector3(0,-.32,0))
  limbs.append(arm);limbs.append(fore)
  var leg=pivot(torso,Vector3(side*.095,.9,0))
  segment(leg,[[-.41,.057,.06],[-.29,.075,.079],[-.085,.105,.10],[.02,.09,.09]],skin)
  var shin=pivot(leg,Vector3(0,-.41,0))
  segment(shin,[[-.38,.046,.045],[-.21,.068,.068],[-.03,.059,.057],[0,.052,.054]],skin)
  detail(shin,Vector3(0,-.40,-.045),Vector3(.13,.10,.24),Color("82614a"))
  limbs.append(leg);limbs.append(shin)
func equip(kind:String)->void:
 if current_tool==kind:return
 current_tool=kind
 for child in tool.get_children():child.queue_free()
 if kind=="":return
 var length:=1.38 if kind=="spear" else .62
 segment(tool,[[-length*.25,.024,.026],[length*.75,.022,.023]],Color("62442e"),9)
 if kind=="spear":
  segment(tool,[[length*.72,.035,.02],[length*.87,.07,.022],[length*1.03,.001,.001]],Color("555d5c"),8)
 else:
  var blade=detail(tool,Vector3(.06,length*.69,0),Vector3(.26,.16,.075),Color("646762"))
  blade.rotation.z=-.35
func animate(delta:float,speed:float,working:bool)->void:
 phase+=delta*(2.4+speed*2.2)
 motion=lerpf(motion,clampf(speed/4.5,0,1),minf(1.,delta*9.))
 if using_imported:
  var desired="Work" if working else ("Run" if speed>4.2 else ("Walk" if speed>.15 else "Idle"))
  if current_animation!=desired and animator.has_animation(desired):
   current_animation=desired;animator.play(desired,.20)
  animator.speed_scale=clampf(speed/3.15,.65,1.35) if desired=="Walk" else 1.
  if low_detail:
   anim_clock+=delta
   if anim_clock>=.0625:animator.advance(anim_clock);anim_clock=0.
  return
 var stride=motion*.78
 skill_motion=move_toward(skill_motion,1.0 if working else 0.0,delta*5.)
 for i in [0,4]:
  var side=1. if i==0 else -1.
  var swing=sin(phase)*side
  limbs[i].rotation.x=lerpf(swing*stride*.75,-.68+sin(phase*2.)*.36,skill_motion)
  limbs[i].rotation.z=side*.10
  limbs[i+1].rotation.x=lerpf(-.13-maxf(0.,swing)*stride*.65,-.94,skill_motion)
  limbs[i+2].rotation.x=-swing*stride
  limbs[i+3].rotation.x=maxf(0.,swing)*stride*1.25
 torso.position.y=abs(sin(phase))*stride*.045-.11*skill_motion+sin(phase*.5)*.009
 torso.rotation.x=motion*.09+skill_motion*.20
 torso.rotation.z=sin(phase)*motion*.025
 head.rotation.x=-torso.rotation.x*.55
 braid.rotation.x=sin(phase-.6)*motion*.18
