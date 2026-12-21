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
var pine_mesh:Mesh
var pine_lod:Mesh
var grass_scan:Mesh
var lod_cells:Array[Dictionary]=[]
var lod_quality:=1
var active_instances:=0
var total_instances:=0
var last_lod_position:=Vector3(9999,9999,9999)
var tree_spatial:Dictionary={}
var visible_resources:=0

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
 pine_mesh=load_scan("pine");pine_lod=load_scan("pine_lod");grass_scan=load_scan("grass")
 if grass_scan!=null:prepare_cutout(grass_scan)
 if pine_mesh!=null:prepare_cutout(pine_mesh)
 if pine_lod!=null:prepare_cutout(pine_lod)
 setup_sky()
 terrain()
 river()
 forest()
 camp()
 cave_landmark()
 update_lod(surface(-6,6),true)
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
func prepare_cutout(mesh:Mesh)->void:
 for i in mesh.get_surface_count():
  var mat=mesh.surface_get_material(i)
  if mat is StandardMaterial3D and mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
   mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;mat.alpha_scissor_threshold=.35
   mat.cull_mode=BaseMaterial3D.CULL_DISABLED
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
func foliage_geometry(st:SurfaceTool,center:Vector3,scale:Vector3,rr:RandomNumberGenerator,count:=16)->void:
 for j in count:
  var a=rr.randf_range(0,TAU);var r=sqrt(rr.randf())
  var p=center+Vector3(cos(a)*scale.x*r,rr.randf_range(-scale.y,scale.y),sin(a)*scale.z*r)
  var side=Vector3(cos(a),rr.randf_range(-.20,.20),sin(a))*.40
  var up=Vector3(rr.randf_range(-.18,.18),rr.randf_range(.32,.48),rr.randf_range(-.18,.18))
  var col=Color("55764a").lerp(Color("a3b56f"),rr.randf())
  var vertices=[p-side-up,p+side-up,p+side+up,p-side+up]
  # Leaf cluster region from the CC0 Tree Small 02 diffuse atlas.
  var coords=[Vector2(.49,.02),Vector2(.84,.02),Vector2(.84,.65),Vector2(.49,.65)]
  for k in [0,1,2,0,2,3]:
   st.set_color(col);st.set_uv(coords[k]);st.add_vertex(vertices[k])
func tree_variant(seed_value:int,pine:bool,detail_count:=16)->Array:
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
   foliage_geometry(leaf,at,Vector3(.65,.40,.65) if pine else Vector3(.7,.55,.7),rr,detail_count)
  if not pine:foliage_geometry(leaf,tip+Vector3.UP*.3,Vector3(.85,.6,.85),rr,detail_count)
 foliage_geometry(leaf,Vector3(0,h-.15,0)+bend,Vector3(.6,.7,.6),rr,detail_count)
 wood.index();wood.generate_normals();leaf.generate_normals()
 return [wood.commit(),leaf.commit()]
func chunk_key(p:Vector3)->Vector2i:return Vector2i(floori(p.x/24.),floori(p.z/24.))
func add_transform(groups:Dictionary,t:Transform3D)->void:
 var key=chunk_key(t.origin)
 if not groups.has(key):groups[key]=[]
 groups[key].append(t)
func chunk_batch(mesh:Mesh,trans:Array,center:Vector3,override:Material=null)->MultiMeshInstance3D:
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=trans.size()
 for i in trans.size():
  var t:Transform3D=trans[i];t.origin-=center;mm.set_instance_transform(i,t)
 var instance=MultiMeshInstance3D.new();instance.multimesh=mm;instance.material_override=override
 add_child(instance);instance.position=center
 instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return instance
func register_cells(near_mesh:Mesh,far_mesh:Mesh,groups:Dictionary,kind:String,override:Material=null)->void:
 for key in groups:
  var center=Vector3((key.x+.5)*24.,0,(key.y+.5)*24.)
  var near_node=chunk_batch(near_mesh,groups[key],center,override)
  var far_node:MultiMeshInstance3D=null
  if far_mesh!=null:far_node=chunk_batch(far_mesh,groups[key],center,override);far_node.hide()
  lod_cells.append({"center":center,"near":near_node,"far":far_node,"kind":kind,"count":groups[key].size()})
  total_instances+=groups[key].size()
  if kind=="tree" or kind=="leaf":tree_batch_count+=1
  if kind=="grass":foliage_batches.append(near_node)
  if kind=="fern":scan_batches.append(near_node)
func build_tree_index()->void:
 tree_spatial.clear()
 for p in blockers:
  var key=Vector2i(floori(p.x/4.),floori(p.z/4.))
  if not tree_spatial.has(key):tree_spatial[key]=[]
  tree_spatial[key].append(p)
func tree_blocked(point:Vector3,radius:float,height_limit:=6.)->bool:
 var key=Vector2i(floori(point.x/4.),floori(point.z/4.))
 for x in range(-1,2):
  for z in range(-1,2):
   for tree in tree_spatial.get(key+Vector2i(x,z),[]):
    if absf(point.y-tree.y)<height_limit and Vector2(tree.x-point.x,tree.z-point.z).length_squared()<radius*radius:return true
 return false
func update_lod(p:Vector3,force:=false)->void:
 if not force and p.distance_squared_to(last_lod_position)<4.:return
 last_lod_position=p;active_instances=0;visible_resources=0
 for cell in lod_cells:
  var distance=Vector2(p.x-cell.center.x,p.z-cell.center.z).length()
  var kind:String=cell.kind
  var max_distance=91. if kind in ["tree","leaf"] else (27. if kind=="grass" else 46.)
  var near_distance=17. if kind in ["tree","leaf"] else max_distance
  # Chunk center distance plus the cell radius keeps nearby geometry from popping.
  if lod_quality==0:near_distance-=8.;max_distance-=12.
  elif lod_quality==2:near_distance+=7.;max_distance+=10.
  var near_visible=distance<near_distance+13.
  var far_visible=not near_visible and distance<max_distance+13. and cell.far!=null
  cell.near.visible=near_visible
  cell.near.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind in ["tree","leaf"] and lod_quality>0 and distance<23. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if cell.far!=null:cell.far.visible=far_visible
  if near_visible or far_visible:active_instances+=int(cell.count)
  if kind in ["grass","fern"]:
   cell.near.multimesh.visible_instance_count=int(cell.count*(.60 if lod_quality==0 else 1.))
 for r in resources:
  r.node.visible=r.cooldown<=0. and p.distance_squared_to(r.node.position)<2304.
  if r.node.visible:visible_resources+=1
func forest()->void:
 var groups:Array=[{},{}];var broad=tree_variant(615,false,18);var broad_far=tree_variant(615,false,5);broad_far[0]=broad[0]
 var bark=ShaderMaterial.new();bark.shader=preload("res://shaders/bark.gdshader");bark.set_shader_parameter("bark_atlas",load("res://assets/generated/bark_atlas.jpg"))
 var leaves=ShaderMaterial.new();leaves.shader=preload("res://shaders/leaves.gdshader");leaves.set_shader_parameter("leaf_atlas",load("res://assets/generated/leaf_atlas.jpg"))
 for i in 320:
  var x=rng.randf_range(-65,65);var z=rng.randf_range(-65,65)
  if river_dist(x,z)<7.0 or Vector2(x+6,z-6).length()<7:continue
  var p=surface(x,z);var h=rng.randf_range(.78,1.48);var rot=rng.randf_range(0,TAU)
  blockers.append(p)
  add_transform(groups[i%2],Transform3D(Basis(Vector3.UP,rot).scaled(Vector3(h,h,h)),p))
 build_tree_index()
 if pine_mesh!=null and pine_lod!=null:register_cells(pine_mesh,pine_lod,groups[0],"tree")
 else:register_cells(broad[0],broad_far[0],groups[0],"tree",bark);register_cells(broad[1],broad_far[1],groups[0],"leaf",leaves)
 register_cells(broad[0],broad_far[0],groups[1],"tree",bark)
 register_cells(broad[1],broad_far[1],groups[1],"leaf",leaves)
 var grass_groups:Dictionary={};var rock_groups:Dictionary={};var fern_groups:Dictionary={}
 for i in 1800:
  var x=rng.randf_range(-57,57);var z=rng.randf_range(-57,57)
  if river_dist(x,z)<5:continue
  var p=surface(x,z);var sc=rng.randf_range(.55,1.1)
  add_transform(grass_groups,Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*sc),p))
 if grass_scan!=null:register_cells(grass_scan,null,grass_groups,"grass")
 for i in 95:
  var x=rng.randf_range(-55,55);var z=rng.randf_range(-55,55)
  if river_dist(x,z)<4:continue
  var p=surface(x,z);var sc=rng.randf_range(.65,2.0);var ang=rng.randf_range(0,TAU)
  if scanned_rock!=null:
   var box=scanned_rock.get_aabb();var factor=sc/maxf(box.size.x,box.size.z)
   add_transform(rock_groups,Transform3D(Basis(Vector3.UP,ang).scaled(Vector3.ONE*factor),p-Vector3.UP*box.position.y*factor))
 if scanned_rock!=null:register_cells(scanned_rock,null,rock_groups,"rock")
 if scanned_fern!=null:
  for i in 140:
   var x=rng.randf_range(-45,45);var z=rng.randf_range(-45,45)
   if river_dist(x,z)<5.:continue
   var sc=rng.randf_range(.70,1.50);add_transform(fern_groups,Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*sc),surface(x,z)))
  register_cells(scanned_fern,null,fern_groups,"fern")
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
 lod_quality=level
 sun.shadow_enabled=level>0
 sun.directional_shadow_max_distance=27. if level==1 else 43.
 update_lod(last_lod_position if last_lod_position.x<1000 else surface(-6,6),true)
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
   if scanned_fern!=null:
    var plant=MeshInstance3D.new();plant.mesh=scanned_fern;n.add_child(plant);plant.scale=Vector3.ONE*1.45
    plant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   else:
    var o=mesh_obj(rock_mesh(),Vector3(0,.25,0),Color("637e37"),n);o.scale=Vector3(.3,.35,.3)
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
   if r.cooldown==0:r.node.visible=last_lod_position.distance_squared_to(r.node.position)<2304.
func nearest(p:Vector3,limit:=2.9)->Dictionary:
 var best:Dictionary={};var dist=limit*limit
 for r in resources:
  if r.cooldown>0:continue
  var n:Node3D=r.node;var d=p.distance_squared_to(n.position)
  if d<dist:dist=d;best=r
 return best
