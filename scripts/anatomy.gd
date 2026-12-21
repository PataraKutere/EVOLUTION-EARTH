extends Node3D
# Original parametric humanoid mesh. Each tapered section is built from shaped cross sections.
var limbs:Array[Node3D]=[]
var torso:Node3D
var phase:=0.0
var skill_motion:=0.0
static var mats:Dictionary={}
static func mat(c:Color)->StandardMaterial3D:
 if not mats.has(c):
  var m=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.82;mats[c]=m
 return mats[c]
func segment(parent:Node3D, rings:Array, color:Color, sides:=12)->MeshInstance3D:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(rings.size()-1):
  for i in sides:
   var k=(i+1)%sides
   var a=ring_vertex(rings[j],i,sides);var b=ring_vertex(rings[j],k,sides)
   var c=ring_vertex(rings[j+1],i,sides);var d=ring_vertex(rings[j+1],k,sides)
   for p in [a,b,c,b,d,c]: st.add_vertex(p)
 st.generate_normals()
 var obj=MeshInstance3D.new();obj.mesh=st.commit();obj.material_override=mat(color);parent.add_child(obj);return obj
func ring_vertex(r:Array,i:int,n:int)->Vector3:
 var a=TAU*i/n
 return Vector3(cos(a)*r[1],r[0],sin(a)*r[2]+(r[3] if r.size()>3 else 0.0))
func pivot(parent:Node3D,p:Vector3)->Node3D:
 var n=Node3D.new();parent.add_child(n);n.position=p;return n
func detail(parent:Node3D,p:Vector3,s:Vector3,c:Color)->MeshInstance3D:
 var m=SphereMesh.new();m.radial_segments=12;m.rings=8
 var obj=MeshInstance3D.new();obj.mesh=m;obj.material_override=mat(c);parent.add_child(obj);obj.position=p;obj.scale=s;return obj
func build(skin:=Color("ad7754"),hide:=Color("594735"))->void:
 torso=pivot(self,Vector3.ZERO)
 segment(torso,[[.88,.14,.09],[.99,.17,.12],[1.13,.16,.11],[1.31,.23,.13],[1.43,.23,.10],[1.48,.13,.08],[1.50,.07,.065]],skin)
 # Fur tunic with irregular ring contours and belt.
 segment(torso,[[.78,.20,.15],[.91,.20,.135],[1.05,.17,.12],[1.17,.18,.12],[1.34,.23,.14],[1.46,.19,.10]],hide)
 segment(torso,[[.96,.198,.142],[1.00,.198,.142]],Color("302b22"))
 var neck=pivot(torso,Vector3(0,1.49,0))
 segment(neck,[[0,.075,.065],[.14,.071,.066]],skin)
 var head=pivot(torso,Vector3(0,1.58,0))
 segment(head,[[0,.055,.06,-.01],[.055,.09,.075,-.02],[.12,.105,.09,-.02],[.21,.098,.09],[.28,.065,.065],[.30,.012,.018]],skin,16)
 segment(head,[[.12,.107,.095,.014],[.22,.11,.098,.016],[.29,.07,.07,.008],[.31,.005,.005]],Color("302720"),16)
 for side in [-1,1]:
  detail(head,Vector3(side*.11,.115,0),Vector3(.048,.075,.042),skin)
  detail(head,Vector3(side*.041,.15,-.101),Vector3(.033,.019,.012),Color("342922"))
 detail(head,Vector3(0,.11,-.115),Vector3(.036,.061,.052),skin)
 for side in [-1,1]:
  var arm=pivot(torso,Vector3(side*.23,1.37,0))
  segment(arm,[[-.30,.056,.056],[-.22,.065,.06],[-.085,.087,.078],[.02,.076,.074]],skin)
  var fore=pivot(arm,Vector3(0,-.29,0))
  segment(fore,[[-.28,.032,.032],[-.16,.05,.048],[-.04,.058,.05],[0,.049,.045]],skin)
  detail(fore,Vector3(0,-.32,0),Vector3(.076,.14,.065),skin)
  limbs.append(arm);limbs.append(fore)
  var leg=pivot(torso,Vector3(side*.095,.9,0))
  segment(leg,[[-.41,.057,.06],[-.29,.075,.079],[-.085,.105,.10],[.02,.09,.09]],skin)
  var shin=pivot(leg,Vector3(0,-.41,0))
  segment(shin,[[-.38,.046,.045],[-.21,.068,.068],[-.03,.059,.057],[0,.052,.054]],skin)
  detail(shin,Vector3(0,-.40,-.045),Vector3(.13,.10,.24),Color("82614a"))
  limbs.append(leg);limbs.append(shin)
func animate(delta:float,speed:float,working:bool)->void:
 phase+=delta*(3.+speed*2.5)
 var stride=clampf(speed/3.4,0,1)*.65
 for i in [0,4]:
  var signf_=1. if i==0 else -1.
  limbs[i].rotation.x=sin(phase)*stride*signf_
  limbs[i+1].rotation.x=-.17-abs(sin(phase))*stride*.44
  limbs[i+2].rotation.x=-sin(phase)*stride*signf_
  limbs[i+3].rotation.x=maxf(0,sin(phase)*stride*signf_)*.85
 if working:
  limbs[0].rotation.x=-.8+sin(phase*2)*.6;limbs[1].rotation.x=-.6
 torso.position.y=abs(sin(phase))*stride*.035
