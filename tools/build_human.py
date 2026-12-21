# MakeHuman CC0 base and weights, reduced rig, original hide clothing and motion.
import bpy, json, math, sys, pathlib
from mathutils import Vector, Quaternion
from collections import defaultdict
D=pathlib.Path(sys.argv[sys.argv.index('--')+1]); CACHE=pathlib.Path(sys.argv[sys.argv.index('--')+2]); S=CACHE/'source'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
V=[];UV=[];F=[];group=''
for line in (S/'base.obj').read_text().splitlines():
    p=line.split()
    if not p:continue
    if p[0]=='v':V.append(tuple(map(float,p[1:4])))
    elif p[0]=='vt':UV.append(tuple(map(float,p[1:3])))
    elif p[0]=='g':group=p[1]
    elif p[0]=='f':F.append((group,[(int(x.split('/')[0])-1,int(x.split('/')[1])-1 if '/' in x and x.split('/')[1] else -1) for x in p[1:]]))
height=1.78;scale=height/(8.4913+8.1676)
def conv(p): return Vector((p[0]*scale,-p[2]*scale,(p[1]+8.1676)*scale))
J=json.loads((S/'default.mhskel').read_text());W=json.loads((S/'default_weights.mhw').read_text())['weights']
bones=J['bones']
def joint(k):
    ids=J['joints'][k];return sum((conv(V[i]) for i in ids),Vector())/len(ids)
names=['root','spine05','spine03','spine01','neck01','head']
for side in ['L','R']:names += [n+'.'+side for n in ['clavicle','upperarm01','lowerarm01','wrist','upperleg01','lowerleg01','foot']]
def mapped(name):
    while name and name not in names:name=bones.get(name,{}).get('parent')
    return name or 'root'
arm=bpy.data.armatures.new('HumanSkeleton');rig=bpy.data.objects.new('HumanRig',arm);bpy.context.collection.objects.link(rig);bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
for n in names:
    b=arm.edit_bones.new(n);b.head=joint(bones[n]['head']);b.tail=joint(bones[n]['tail'])
    if (b.tail-b.head).length<.015:b.tail=b.head+Vector((0,0,.05))
    if n!='root':
        parent=mapped(bones[n]['parent']);b.parent=arm.edit_bones[parent];b.use_connect=False
bpy.ops.object.mode_set(mode='OBJECT')
def material(n,c):
    m=bpy.data.materials.new(n);m.diffuse_color=(*c,1);m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*c,1);bs.inputs['Roughness'].default_value=.83
    return m
mats=[material('Skin',(.43,.20,.105)),material('Weathered hide',(.145,.082,.039)),material('Rawhide seams',(.28,.17,.065)),material('Dark hair',(.047,.028,.017)),material('Eyes',(.45,.38,.29)),material('Eye pupil',(.035,.024,.018))]
weights=defaultdict(lambda:defaultdict(float))
for n,values in W.items():
    tgt=mapped(n)
    for i,w in values:weights[i][tgt]+=w
# Body + eyes; fabric is assigned to covered torso, hips and upper thighs, avoiding any exposed intimate anatomy.
selected=[(g,face) for g,face in F if g in ('body','helper-l-eye','helper-r-eye')]
ids=sorted({i for g,face in selected for i,u in face}); remap={i:j for j,i in enumerate(ids)}
verts=[conv(V[i]) for i in ids]; faces=[[remap[i] for i,u in face] for g,face in selected]
mesh=bpy.data.meshes.new('MakeHuman body');mesh.from_pydata(verts,[],faces);mesh.update()
ob=bpy.data.objects.new('StoneAgeHuman',mesh);bpy.context.collection.objects.link(ob)
for m in mats:mesh.materials.append(m)
uv=mesh.uv_layers.new()
for p,(g,face) in zip(mesh.polygons,selected):
    x,y,z=(sum(V[i][j] for i,u in face)/len(face) for j in range(3))
    p.use_smooth=True
    if g!='body': p.material_index=5 if z>1.32 and abs(abs(x)-.31)<.065 else 4
    elif (y>7.75 or (y>6.8 and z<.35)) and abs(x)<1.15:p.material_index=3
    elif -2.25<y<5.45 and abs(x)<(2.1 if y>3.2 else 1.85):
        p.material_index=2 if .5<y<.83 else 1
    else:p.material_index=0
    for loop,(_,u) in zip(p.loop_indices,face):
        if u>=0:uv.data[loop].uv=UV[u]
    # Lift covered surfaces subtly to create a hide silhouette.
for i,j in remap.items():
    x,y,z=V[i]
    if -2.25<y<5.45 and abs(x)<(2.1 if y>3.2 else 1.85):
        mesh.vertices[j].co.x*=1.07 if y>1 else 1.11;mesh.vertices[j].co.y*=1.10 if y>1 else 1.17
for n in names:ob.vertex_groups.new(name=n)
for i,j in remap.items():
    ws=sorted(weights[i].items(),key=lambda q:-q[1])[:4] or [('head' if V[i][1]>6 else 'root',1.)]
    total=sum(w for n,w in ws)
    for n,w in ws:
        if w>0:ob.vertex_groups[n].add([j],w/total,'REPLACE')
mod=ob.modifiers.new('Deform','ARMATURE');mod.object=rig;ob.parent=rig
# World-axis rotations are transformed into local bone coordinates.
def rot(n,axis,angle):
    b=rig.pose.bones[n];local=b.bone.matrix_local.to_3x3().inverted()@Vector(axis)
    return Quaternion(local.normalized(),angle)
def pose(t,mode):
    walk=mode in ('Walk','Run'); work=mode=='Work';amp=.55 if mode=='Walk' else .92 if mode=='Run' else 0.
    for b in rig.pose.bones:b.rotation_mode='QUATERNION';b.rotation_quaternion=Quaternion();b.location=(0,0,0)
    for side,sgn in [('L',1),('R',-1)]:
        wave=math.sin(t)*sgn
        # MakeHuman A pose: return upper arm to an informal resting stance.
        b=rig.pose.bones['upperarm01.'+side]
        b.rotation_quaternion=rot(b.name,(0,1,0),sgn*.44)@rot(b.name,(1,0,0),wave*amp*.64 if not work else -.45+math.sin(t)*.38)
        b=rig.pose.bones['lowerarm01.'+side];b.rotation_quaternion=rot(b.name,(1,0,0),.16-max(0.,wave)*amp*.26 if not work else -.70)
        b=rig.pose.bones['upperleg01.'+side];b.rotation_quaternion=rot(b.name,(1,0,0),wave*amp)@rot(b.name,(0,1,0),sgn*.12)
        b=rig.pose.bones['lowerleg01.'+side];b.rotation_quaternion=rot(b.name,(1,0,0),max(0.,-wave)*amp*.75)
    b=rig.pose.bones['spine03'];b.rotation_quaternion=rot(b.name,(1,0,0),.16 if work else .05 if walk else math.sin(t)*.015)
    b=rig.pose.bones['root'];b.location=b.bone.matrix_local.to_3x3().inverted()@Vector((0,0,(abs(math.sin(t))*amp*.028 if walk else -.025 if work else math.sin(t)*.004)))
for mode,frames in [('Idle',48),('Walk',32),('Run',24),('Work',32)]:
    action=bpy.data.actions.new(mode);rig.animation_data_create();rig.animation_data.action=action
    for f in sorted(set(list(range(1,frames+1,3))+[frames])):
        pose((f-1)/(frames-1)*math.tau,mode)
        for b in rig.pose.bones:b.keyframe_insert('rotation_quaternion',frame=f,group=b.name)
        rig.pose.bones['root'].keyframe_insert('location',frame=f,group='root')
    track=rig.animation_data.nla_tracks.new();track.name=mode;track.strips.new(mode,1,action)
    rig.animation_data.action=None
for track in rig.animation_data.nla_tracks:track.mute=True
pose(0,'Idle')
bpy.context.scene.render.fps=30
bpy.ops.export_scene.gltf(filepath=str(D/'human.glb'),export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_yup=True)
print('HUMAN mesh:',len(verts),'vertices,',len(names),'bones')
# Reduced NPC mesh shares the exact skeleton, materials and four animation clips.
bpy.context.view_layer.objects.active=ob;ob.select_set(True)
lod=ob.modifiers.new('NPC LOD','DECIMATE');lod.ratio=.26
bpy.ops.object.modifier_apply(modifier=lod.name)
bpy.ops.export_scene.gltf(filepath=str(D/'human_lod.glb'),export_format='GLB',export_animations=True,export_animation_mode='NLA_TRACKS',export_yup=True)


# Mobile-ready scan: simplify original rock from 14,844 triangles to ~1,800.
for asset,out,ratio in [('rock_07','rock',.12),('fern_02','fern',.55)]:
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(CACHE/asset/(asset+'_1k.gltf')))
    objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
    if asset=='fern_02':
        keep=min(objs,key=lambda o:len(o.data.polygons))
        for obj in objs:
            if obj!=keep:bpy.data.objects.remove(obj,do_unlink=True)
        objs=[keep]
    for obj in objs:
        bpy.context.view_layer.objects.active=obj
        mod=obj.modifiers.new('Mobile LOD','DECIMATE');mod.ratio=ratio;bpy.ops.object.modifier_apply(modifier=mod.name)
        print(out,'triangles',len(obj.data.polygons))
    bpy.ops.export_scene.gltf(filepath=str(D/(out+'.glb')),export_format='GLB',export_animations=False)

# Scanned pine and grass, trimmed to a single variant with two explicit LOD budgets.
for asset,out,budget,lod_budget in [('pine_sapling_small','pine',6200,850),('grass_medium_02','grass',280,0)]:
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(CACHE/asset/(asset+'_1k.gltf')))
    objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
    keep=min(objs,key=lambda o:len(o.data.polygons))
    for obj in objs:
        if obj!=keep:bpy.data.objects.remove(obj,do_unlink=True)
    bpy.ops.object.select_all(action='DESELECT');keep.select_set(True);bpy.context.view_layer.objects.active=keep
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    # Normalize pivot to ground, retain natural proportions.
    low=min(v.co.z for v in keep.data.vertices);high=max(v.co.z for v in keep.data.vertices)
    box=keep.bound_box;cx=(min(v[0] for v in box)+max(v[0] for v in box))/2;cy=(min(v[1] for v in box)+max(v[1] for v in box))/2
    sc=(5.7 if out=='pine' else .48)/max(.01,high-low)
    for v in keep.data.vertices:v.co=(v.co-Vector((cx,cy,low)))*sc
    # Preserve material separation by simplifying each separated material independently.
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.separate(type='MATERIAL');bpy.ops.object.mode_set(mode='OBJECT')
    parts=[o for o in bpy.context.scene.objects if o.type=='MESH']
    for obj in parts:
        bpy.context.view_layer.objects.active=obj
        total=len(obj.data.polygons)
        target= min(total, 500 if out=='pine' and total<3000 else budget)
        mod=obj.modifiers.new('Mobile LOD','DECIMATE');mod.ratio=min(1.,target/max(1,total));bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();keep=bpy.context.object
    bpy.ops.export_scene.gltf(filepath=str(D/(out+'.glb')),export_format='GLB',export_animations=False)
    print(out,'triangles',len(keep.data.polygons))
    if lod_budget:
        mod=keep.modifiers.new('Far LOD','DECIMATE');mod.ratio=lod_budget/max(1,len(keep.data.polygons));bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.ops.export_scene.gltf(filepath=str(D/(out+'_lod.glb')),export_format='GLB',export_animations=False)
        print(out,'far triangles',len(keep.data.polygons))
