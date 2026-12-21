extends Node3D

const SIZE=72
const Water=preload("res://shaders/water.gdshader")
const Ground=preload("res://shaders/terrain.gdshader")
var noise=FastNoiseLite.new()
var rng=RandomNumberGenerator.new()
var resources:Array[Dictionary]=[]
var blockers:Array[Vector3]=[]
var mesh_cache:Dictionary={}
var materials:Dictionary={}
var fire_node:Node3D
var shelter_node:Node3D
var sun:DirectionalLight3D
var env:Environment
var foliage_batches:Array[MultiMeshInstance3D]=[]
var tree_batch_count:=0
var scan_batches:Array[MultiMeshInstance3D]=[]
var scanned_rock:Mesh
var scanned_fern:Mesh
var textured_ground:=false

func river_x(z:float)->float: return 10.+7.*sin(z*.042)
func river_dist(x:float,z:float)->float: return abs(x-river_x(z))
func height(x:float,z:float)->float:
 var d=river_dist(x,z)
 var base=1.2+noise.get_noise_2d(x,z)*5.0+sin(z*.059)*1.1
 var edge=smoothstep(37.,72.,Vector2(x,z).length())*18.
 return lerpf(-.70,base+edge,smoothstep(2.8,9.,d))
func surface(x:float,z:float)->Vector3:return Vector3(x,height(x,z),z)
func _ready()->void:
 noise.seed=12417;noise.frequency=.032;noise.fractal_octaves=4
 rng.seed=12417
 scanned_rock=load_scan("rock")
 scanned_fern=load_scan("fern")
 setup_sky()
 terrain()
 river()
 forest()
 camp()
 cave_landmark()
func load_scan(kind:String)->Mesh:
 var path="res://assets/generated/"+kind+".glb"
 if not ResourceLoader.exists(path):return null
 var scene=(load(path) as PackedScene).instantiate()
 var nodes=scene.find_children("*","MeshInstance3D",true,false)
 var mesh:Mesh=null
 if not nodes.is_empty():mesh=nodes[0].mesh
 elif scene is MeshInstance3D:mesh=scene.mesh
 scene.free()
 return mesh
func scan_rock(parent:Node3D,p:Vector3,size:float,angle:float)->MeshInstance3D:
 var obj=MeshInstance3D.new();obj.mesh=scanned_rock;parent.add_child(obj)
 var box=scanned_rock.get_aabb();var scale_factor=size/maxf(box.size.x,box.size.z)
 obj.scale=Vector3.ONE*scale_factor;obj.rotation.y=angle
 obj.position=p-Vector3(0,box.position.y*scale_factor,0)
 return obj
func cave_landmark()->void:
 var p=surface(-26,-25)
 for i in range(7):
  var a=PI*i/6.
  var o=mesh_obj(rock_mesh(),p+Vector3(cos(a)*3.4,sin(a)*3.1+1.2,0),Color("686b62"));o.scale=Vector3(2.0,2.1,2.2)
 var back=mesh_obj(rock_mesh(),p+Vector3(0,1.6,-2.5),Color("3c443d"));back.scale=Vector3(3.0,2.5,1.7)
func material(c:Color)->StandardMaterial3D:
 if not materials.has(c):
  var m=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.93;materials[c]=m
 return materials[c]
func mesh_obj(mesh:Mesh, p:Vector3, c:Color, parent:Node3D=self)->MeshInstance3D:
 var o=MeshInstance3D.new();o.mesh=mesh;o.material_override=material(c);parent.add_child(o);o.position=p;return o
func setup_sky()->void:
 var w=WorldEnvironment.new();env=Environment.new();w.environment=env;add_child(w)
 var sky=Sky.new();var sm=ProceduralSkyMaterial.new()
 sm.sky_top_color=Color("557d9a");sm.sky_horizon_color=Color("c7d3c7");sm.ground_bottom_color=Color("343c2c");sm.ground_horizon_color=Color("b4c2af")
 sky.sky_material=sm;env.sky=sky;env.background_mode=Environment.BG_SKY
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("b8c7d4");env.ambient_light_energy=.43
 env.fog_enabled=true;env.fog_light_color=Color("c4d0be");env.fog_density=.007
 sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-53,-38,0);sun.light_color=Color("fff0d7");sun.light_energy=1.05;sun.shadow_enabled=true;sun.directional_shadow_max_distance=55.;add_child(sun)
func lighting(hour:float)->void:
 var daylight=clampf(sin((hour-6.)/24.*TAU)*1.5+.28,.08,1.)
 sun.rotation_degrees=Vector3(-15.-daylight*53.,-35.+(hour-12.)*7.,0)
 sun.light_energy=1.12*daylight;env.ambient_light_energy=.12+.34*daylight
 env.fog_light_color=Color("253347").lerp(Color("c3d1bf"),daylight)
func terrain()->void:
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in range(-SIZE,SIZE):
  for x in range(-SIZE,SIZE):
   var a=surface(x,z);var b=surface(x+1,z);var c=surface(x,z+1);var d=surface(x+1,z+1)
   for p in [a,b,c,b,d,c]:st.add_vertex(p)
 st.index();st.generate_normals()
 var o=MeshInstance3D.new();o.mesh=st.commit()
 var m=ShaderMaterial.new();m.shader=Ground
 for key in ["Diffuse","nor_gl","Rough"]:
  var path="res://assets/generated/ground_"+key+".jpg"
  if ResourceLoader.exists(path):m.set_shader_parameter({"Diffuse":"ground_albedo","nor_gl":"ground_normal","Rough":"ground_roughness"}[key],load(path))
 textured_ground=ResourceLoader.exists("res://assets/generated/ground_Diffuse.jpg")
 m.set_shader_parameter("use_texture",textured_ground);o.material_override=m;add_child(o)
func river()->void:
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in range(-SIZE,SIZE,2):
  var a=Vector3(river_x(z)-4.,-.22,z);var b=Vector3(river_x(z)+4.,-.22,z)
  var c=Vector3(river_x(z+2)-4.,-.22,z+2);var d=Vector3(river_x(z+2)+4.,-.22,z+2)
  for p in [a,b,c,b,d,c]:st.add_vertex(p)
 st.generate_normals()
 var o=MeshInstance3D.new();o.mesh=st.commit();var m=ShaderMaterial.new();m.shader=Water;o.material_override=m;add_child(o)
func cylinder(top:float,bottom:float,h:float,sides:=8)->CylinderMesh:
 var m=CylinderMesh.new();m.top_radius=top;m.bottom_radius=bottom;m.height=h;m.radial_segments=sides;m.rings=0;return m
func rock_mesh()->ArrayMesh:
 if mesh_cache.has("rock"):return mesh_cache.rock
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rr=RandomNumberGenerator.new();rr.seed=52
 var rings:Array=[]
 for j in 5:
  var angle=PI*j/4.;var ring:Array=[]
  for i in 10:
   var a=TAU*i/10.;var r=sin(angle)*rr.randf_range(.78,1.13)
   ring.append(Vector3(cos(a)*r,cos(angle)*.75,sin(a)*r))
  rings.append(ring)
 for j in 4:
  for i in 10:
   var k=(i+1)%10
   for p in [rings[j][i],rings[j+1][i],rings[j][k],rings[j][k],rings[j+1][i],rings[j+1][k]]:st.add_vertex(p)
 st.generate_normals();mesh_cache.rock=st.commit();return mesh_cache.rock
func branch(parent:Node3D,a:Vector3,b:Vector3,rad:float,c:Color)->void:
 var d=b-a;var ob=mesh_obj(cylinder(rad*.45,rad,d.length(),7),(a+b)/2,c,parent)
 ob.quaternion=Quaternion(Vector3.UP,d.normalized())
func branch_geometry(st:SurfaceTool,a:Vector3,b:Vector3,r1:float,r2:float)->void:
 var dir=(b-a).normalized()
 var basis=Basis(Vector3.UP,0.)
 if absf(dir.dot(Vector3.UP))<.999:basis=Basis(Quaternion(Vector3.UP,dir))
 for i in 9:
  var q=basis*Vector3(cos(TAU*i/9.),0,sin(TAU*i/9.))
  var r=basis*Vector3(cos(TAU*(i+1)/9.),0,sin(TAU*(i+1)/9.))
  for v in [a+q*r1,a+r*r1,b+q*r2,a+r*r1,b+r*r2,b+q*r2]:st.add_vertex(v)
func foliage_geometry(st:SurfaceTool,center:Vector3,scale:Vector3,rr:RandomNumberGenerator)->void:
 for j in 20:
  var a=rr.randf_range(0,TAU)
  var r=sqrt(rr.randf()) 
  var p=center+Vector3(cos(a)*scale.x*r,rr.randf_range(-scale.y,scale.y),sin(a)*scale.z*r)
  var side=Vector3(cos(a),rr.randf_range(-.28,.28),sin(a))*.34
  var up=Vector3(rr.randf_range(-.15,.15),rr.randf_range(.22,.43),rr.randf_range(-.15,.15))
  var col=Color("415938").lerp(Color("819052"),rr.randf_range(0.,.76))
  for v in [p-side,p+up,p+side,p-side,p+side,p-up]:
   st.set_color(col);st.add_vertex(v)
func tree_variant(seed_value:int,pine:bool)->Array:
 var rr=RandomNumberGenerator.new();rr.seed=seed_value
 var wood=SurfaceTool.new();wood.begin(Mesh.PRIMITIVE_TRIANGLES)
 var leaf=SurfaceTool.new();leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
 var h=rr.randf_range(5.3,7.6)
 var bend=Vector3(rr.randf_range(-.34,.34),0,rr.randf_range(-.35,.35))
 var mid=Vector3(0,h*.52,0)+bend*.4
 branch_geometry(wood,Vector3.ZERO,mid,.25,.14)
 branch_geometry(wood,mid,Vector3(0,h,0)+bend,.14,.035)
 for i in range(12 if pine else 9):
  var a=TAU*i*.382
  var level=.35+float(i)*(.55/(11. if pine else 8.))
  var origin=Vector3(0,h*level,0)+bend*level
  var length=(1.-level)*3.0 if pine else rr.randf_range(1.1,2.3)
  var tip=origin+Vector3(cos(a)*length,.32 if pine else .85,sin(a)*length)
  branch_geometry(wood,origin,tip,.08,.017)
  for k in 3:
   var at=origin.lerp(tip,.4+.3*k)
   foliage_geometry(leaf,at,Vector3(.65,.40,.65) if pine else Vector3(.7,.55,.7),rr)
  if not pine:foliage_geometry(leaf,tip+Vector3.UP*.3,Vector3(.85,.6,.85),rr)
 foliage_geometry(leaf,Vector3(0,h-.15,0)+bend,Vector3(.6,.7,.6),rr)
 wood.index();wood.generate_normals();leaf.generate_normals()
 return [wood.commit(),leaf.commit()]
func forest()->void:
 var woods:Array=[];var leaves:Array=[]
 for i in 4:
  var pair=tree_variant(615+i*29,i<2);woods.append(pair[0]);leaves.append(pair[1])
 var groups:Array=[[],[],[],[]]
 for i in 320:
  var x=rng.randf_range(-65,65);var z=rng.randf_range(-65,65)
  if river_dist(x,z)<7.5 or Vector2(x+6,z-6).length()<9:continue
  var p=surface(x,z);var h=rng.randf_range(.75,1.45);var rot=rng.randf_range(0,TAU)
  blockers.append(p)
  groups[i%4].append(Transform3D(Basis(Vector3.UP,rot).scaled(Vector3(h,h,h)),p))
 for i in 4:
  var transforms:Array[Transform3D]=[];transforms.assign(groups[i])
  var trunks=batch(woods[i],transforms,Color("58442b"))
  var bark=ShaderMaterial.new();bark.shader=preload("res://shaders/bark.gdshader");trunks.material_override=bark
  var canopy=batch(leaves[i],transforms,Color("415938"),true)
  var lm=ShaderMaterial.new();lm.shader=preload("res://shaders/leaves.gdshader");canopy.material_override=lm
  foliage_batches.append(canopy);tree_batch_count+=2
 # Grass and rocks use instance batches, independent from gatherable resources.
 var grass_mesh=SurfaceTool.new();grass_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 5:
  var a=TAU*i/5.;var side=Vector3(cos(a),0,sin(a))*.045
  var base=Vector3(sin(a)*.12,-.22,cos(a)*.12)
  var top=base+Vector3(sin(a)*.11,.45+float(i%3)*.08,cos(a)*.11)
  for v in [base-side,base+side,top]:grass_mesh.add_vertex(v)
 grass_mesh.generate_normals()
 var blades=grass_mesh.commit()
 var grass:Array[Transform3D]=[]
 for i in 4500:
  var x=rng.randf_range(-52,52);var z=rng.randf_range(-52,52)
  if river_dist(x,z)<5:continue
  var p=surface(x,z);var sc=rng.randf_range(.45,1.3)
  grass.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(sc,sc,sc)),p+Vector3.UP*.23*sc))
 var grass_batch=batch(blades,grass,Color("59683b"),true)
 grass_batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 foliage_batches.append(grass_batch)
 for i in 65:
  var x=rng.randf_range(-48,48);var z=rng.randf_range(-48,48)
  if river_dist(x,z)<4:continue
  var p=surface(x,z);var sc=rng.randf_range(.65,2.0);var ang=rng.randf_range(0,TAU)
  if scanned_rock!=null:scan_rock(self,p,sc,ang)
  else:
   var o=mesh_obj(rock_mesh(),p+Vector3.UP*.18,Color("77786e"));o.scale=Vector3.ONE*sc*.5;o.rotation.y=ang
 if scanned_fern!=null:
  var ferns:Array[Transform3D]=[]
  for i in 160:
   var x=rng.randf_range(-40,40);var z=rng.randf_range(-40,40)
   if river_dist(x,z)<5.:continue
   var sc=rng.randf_range(.65,1.45)
   ferns.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*sc),surface(x,z)))
  var fern_batch=batch(scanned_fern,ferns,Color.WHITE,true)
  fern_batch.material_override=null;fern_batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  scan_batches.append(fern_batch)
 # Deterministic resources around the first camp, plus farther exploration.
 for i in 48:
  var a=TAU*i/48.;var r=4.+(i%8)*2.2;var x=-6.+cos(a)*r;var z=6.+sin(a)*r
  if river_dist(x,z)<4: x-=8
  var types=["stone","wood","fiber","berries"]
  resource(types[i%4],surface(x,z))
 for i in 36:
  var x=rng.randf_range(-50,50);var z=rng.randf_range(-50,50)
  if river_dist(x,z)>5:resource(["stone","wood","fiber","berries"][i%4],surface(x,z))
func batch(mesh:Mesh,trans:Array[Transform3D],c:Color,double_sided:=false)->MultiMeshInstance3D:
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=trans.size()
 for i in trans.size():mm.set_instance_transform(i,trans[i])
 var n=MultiMeshInstance3D.new();n.multimesh=mm
 var m=material(c)
 if double_sided:m.cull_mode=BaseMaterial3D.CULL_DISABLED
 n.material_override=m;add_child(n);return n
func set_quality(level:int)->void:
 sun.shadow_enabled=level>0
 for b in scan_batches:b.multimesh.visible_instance_count=int(b.multimesh.instance_count*(.45 if level==0 else .78 if level==1 else 1.))
 sun.directional_shadow_max_distance=32. if level==1 else 55.
 for b in foliage_batches:
  if b==foliage_batches.back():
   b.multimesh.visible_instance_count=int(b.multimesh.instance_count*(.50 if level==0 else (.78 if level==1 else 1.)))
  else:
   b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if level==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
func resource(kind:String,p:Vector3)->void:
 var n=Node3D.new();add_child(n);n.position=p
 match kind:
  "stone":
   for i in 3:
    if scanned_rock!=null:scan_rock(n,Vector3(i*.24-.24,0,i*.17-.17),.33+i*.09,i*1.7)
    else:
     var o=mesh_obj(rock_mesh(),Vector3(i*.22-.2,.13,i*.16-.16),Color("9a9b8b"),n);o.scale=Vector3.ONE*(.22+i*.065)
  "wood":
   branch(n,Vector3(-.6,.1,-.15),Vector3(.5,.15,.16),.09,Color("876143"))
   branch(n,Vector3(.05,.12,-.45),Vector3(.27,.13,.4),.055,Color("a1774b"))
  "fiber","berries":
   for i in 5:
    var a=TAU*i/5.;var o=mesh_obj(rock_mesh(),Vector3(cos(a)*.20,.3,sin(a)*.20),Color("637e37"),n);o.scale=Vector3(.25,.38,.25)
   if kind=="berries":
    for i in 6:
     var a=TAU*i/6.;var o=mesh_obj(rock_mesh(),Vector3(cos(a)*.26,.45,sin(a)*.26),Color("a84b36"),n);o.scale=Vector3.ONE*.06
 resources.append({"node":n,"kind":kind,"cooldown":0.})
func camp()->void:
 var p=surface(-6,6)
 fire_node=Node3D.new();add_child(fire_node);fire_node.position=p+Vector3(2,0,1)
 for i in 9:
  var a=TAU*i/9.;var ob=mesh_obj(rock_mesh(),Vector3(cos(a)*.55,.12,sin(a)*.55),Color("85816d"),fire_node);ob.scale=Vector3.ONE*.20
 for i in 3:branch(fire_node,Vector3(-.42,.08,i*.18-.18),Vector3(.42,.08,.18-i*.18),.06,Color("75513a"))
 var flame=mesh_obj(cylinder(0,.24,.65,7),Vector3(0,.4,0),Color("fa9a3c"),fire_node)
 var fm=StandardMaterial3D.new();fm.albedo_color=Color("ffab35");fm.emission_enabled=true;fm.emission=Color("ff771a");fm.emission_energy_multiplier=2.;flame.material_override=fm
 var light=OmniLight3D.new();light.position.y=.5;light.light_color=Color("ff892f");light.light_energy=2.0;light.omni_range=8.;fire_node.add_child(light)
 fire_node.hide()
 shelter_node=Node3D.new();add_child(shelter_node);shelter_node.position=surface(-10,7)
 for side in [-1,1]:
  branch(shelter_node,Vector3(side*1.4,0,1.5),Vector3(0,2.1,1.5),.095,Color("7e5a38"))
  branch(shelter_node,Vector3(side*1.4,0,-1.5),Vector3(0,2.1,-1.5),.095,Color("7e5a38"))
  var roof=BoxMesh.new();roof.size=Vector3(2.65,.09,3.2)
  var o=mesh_obj(roof,Vector3(side*.70,1.06,0),Color("8c7850"),shelter_node);o.rotation.z=-side*.98
 branch(shelter_node,Vector3(0,2.1,-1.65),Vector3(0,2.1,1.65),.1,Color("5c452d"))
 shelter_node.hide()
func update_resources(delta:float)->void:
 for r in resources:
  if r.cooldown>0:
   r.cooldown=maxf(0,r.cooldown-delta)
   if r.cooldown==0:r.node.show()
func nearest(p:Vector3,limit:=2.9)->Dictionary:
 var best:Dictionary={};var dist=limit*limit
 for r in resources:
  if r.cooldown>0:continue
  var n:Node3D=r.node;var d=p.distance_squared_to(n.position)
  if d<dist:dist=d;best=r
 return best
