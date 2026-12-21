extends Node3D
const Land=preload("res://scripts/land.gd")
const Human=preload("res://scripts/anatomy.gd")
const Progress=preload("res://scripts/progress.gd")
const NAMES={"stone":"Taş","wood":"Odun","fiber":"Lif","berries":"Meyve","meat":"Et","fish":"Balık","blade":"Taş bıçak","axe":"Balta","fire":"Ocak","shelter":"Barınak","spear":"Mızrak","rod":"Olta"}
var land:Node3D
var player:Node3D
var camera:Camera3D
var data:Dictionary
var people:Array[Node3D]=[]
var animals:Array[Dictionary]=[]
var rng=RandomNumberGenerator.new()
var yaw:=0.0
var pitch:=-.09
var move_vector:=Vector2.ZERO
var move_touch:=-1
var look_touch:=-1
var start_touch:=Vector2.ZERO
var last_look:=Vector2.ZERO
var working:=0.
var work_target:Dictionary={}
var state:="play"
var ui:Control
var stats:Label
var objective:Label
var prompt:Label
var toast:Label
var panel:PanelContainer
var contents:VBoxContainer
var action:Button
var stick:Control
var bars:Dictionary={}
var task_clock:=0.
var autosave:=0.
var weather_clock:=0.
var rain:=false
var notice_time:=0.
var knife_hits:=0
var timing:=0.
var timing_bar:ProgressBar
var timing_title:Label
var knife_quality:=0
var stone_work:SubViewportContainer
const StoneWork=preload("res://scripts/stone_work.gd")
var skill_mode:=""
var fire_save:=false
var quality:=1
var fps_limit:=120
var sprint:=false
var camera_distance:=3.15
var fps_label:Label
var settings_path:="user://graphics.cfg"
var camera_focus:=Vector3.ZERO
var camera_scan_clock:=0.
var camera_obstruction:=1.0
var camera_ready:=false
var camera_motion:=0.0
var performance_label:Label

func _ready()->void:
 rng.seed=7813
 data=Progress.load_data()
 land=Land.new();add_child(land)
 player=Human.new();add_child(player);player.build()
 var p=data.pos
 player.position=land.surface(clampf(float(p[0]),-65,65),clampf(float(p[2]),-65,65))
 camera=Camera3D.new();add_child(camera);camera.current=true;camera.fov=64;camera.far=115
 camera.position=player.position+Vector3(.28,2.0,3.15);camera.look_at(player.position+Vector3.UP*1.27)
 for i in 4:
  var n=Human.new();add_child(n);n.build(Color("a77c60").lightened(i*.06),Color("554733").lightened(i*.06),true);n.position=land.surface(-9+i*2.1,10+i*.7);people.append(n)
 for i in 5:
  var a=Node3D.new();add_child(a);a.position=land.surface(-20+i*4,-12-i*2);deer(a);animals.append({"node":a,"hp":2,"respawn":0.,"phase":i*1.1})
 make_ui()
 load_settings()
 sync_camp()
 update_ui()

func deer(n:Node3D)->void:
 # Slender ungulate, with tapered limbs and branching antlers.
 var m=SphereMesh.new();m.radial_segments=20;m.rings=12
 var body=land.mesh_obj(m,Vector3(0,.85,0),Color("936c43"),n);body.scale=Vector3(.67,.64,1.5)
 var neck=land.mesh_obj(m,Vector3(0,1.10,-.58),Color("a47d52"),n);neck.scale=Vector3(.34,.66,.38);neck.rotation.x=-.4
 var head=land.mesh_obj(m,Vector3(0,1.39,-.72),Color("936c43"),n);head.scale=Vector3(.34,.32,.62)
 for s in [-1,1]:
  for z in [-.45,.43]:
   land.branch(n,Vector3(s*.19,.68,z),Vector3(s*.20,.06,z+.07),.075,Color("795a3b"))
  land.branch(n,Vector3(s*.10,1.48,-.68),Vector3(s*.26,1.86,-.61),.035,Color("c5a778"))
  land.branch(n,Vector3(s*.20,1.69,-.63),Vector3(s*.39,1.78,-.63),.025,Color("c5a778"))
func text_label(parent:Control,caption:String,sz:int)->Label:
 var l=Label.new();l.text=caption;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",Color("f5ebd6"));l.add_theme_color_override("font_shadow_color",Color("151b17"));l.add_theme_constant_override("shadow_offset_x",1);l.add_theme_constant_override("shadow_offset_y",2);parent.add_child(l);return l
func styled(c:Color,edge:Color,r:=9)->StyleBoxFlat:
 var s=StyleBoxFlat.new();s.bg_color=c;s.border_color=edge;s.set_border_width_all(1);s.set_corner_radius_all(r);s.content_margin_left=14;s.content_margin_right=14;s.content_margin_top=8;s.content_margin_bottom=8;return s
func btn(parent:Control,caption:String,cb:Callable)->Button:
 var b=Button.new();b.text=caption;b.custom_minimum_size=Vector2(120,48);b.add_theme_font_size_override("font_size",16);b.add_theme_stylebox_override("normal",styled(Color("253327e8"),Color("91a07b")));b.add_theme_stylebox_override("pressed",styled(Color("52613f"),Color("e0cf9b")));parent.add_child(b);b.pressed.connect(cb);return b
func dock(c:Control,anchor:Vector2,offset:Vector2)->void:
 c.anchor_left=anchor.x;c.anchor_right=anchor.x;c.anchor_top=anchor.y;c.anchor_bottom=anchor.y;c.position=offset
func make_ui()->void:
 var layer=CanvasLayer.new();add_child(layer)
 ui=Control.new();layer.add_child(ui);ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var left=PanelContainer.new();ui.add_child(left);left.position=Vector2(22,20);left.add_theme_stylebox_override("panel",styled(Color("17261cdb"),Color("727d5b")))
 var v=VBoxContainer.new();left.add_child(v)
 text_label(v,"TAŞ DEVRİ",19)
 stats=text_label(v,"",16)
 for key in ["health","hunger","thirst","energy"]:
  var r=HBoxContainer.new();v.add_child(r);var label=text_label(r,{"health":"Can","hunger":"Açlık","thirst":"Su","energy":"Güç"}[key],15);label.custom_minimum_size.x=62
  var b=ProgressBar.new();b.custom_minimum_size=Vector2(112,10);b.show_percentage=false;b.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  var bg=StyleBoxFlat.new();bg.bg_color=Color("192019");bg.set_corner_radius_all(5)
  var fill=StyleBoxFlat.new();fill.bg_color={"health":Color("cf6d55"),"hunger":Color("ddb05d"),"thirst":Color("65b8cf"),"energy":Color("a7c76b")}[key];fill.set_corner_radius_all(5)
  b.add_theme_stylebox_override("background",bg);b.add_theme_stylebox_override("fill",fill);r.add_child(b);bars[key]=b
 objective=text_label(ui,"",18);objective.position=Vector2(22,191)
 toast=text_label(ui,"",22);toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;toast.anchor_left=.5;toast.anchor_right=.5;toast.offset_left=-310;toast.offset_right=310;toast.offset_top=38;toast.offset_bottom=75
 var bottom=HBoxContainer.new();ui.add_child(bottom);bottom.anchor_left=1;bottom.anchor_right=1;bottom.anchor_top=1;bottom.anchor_bottom=1;bottom.offset_left=-390;bottom.offset_right=-20;bottom.offset_top=-75;bottom.offset_bottom=-18;bottom.add_theme_constant_override("separation",10)
 btn(bottom,"ÇANTA",open_bag);btn(bottom,"ÜRET",open_craft);action=btn(bottom,"ETKİLEŞİM",interact)
 action.add_theme_stylebox_override("normal",styled(Color("ab7946e8"),Color("edc28b"),18))
 var top=HBoxContainer.new();ui.add_child(top);top.anchor_left=1;top.anchor_right=1;top.offset_left=-270;top.offset_right=-20;top.offset_top=20;top.offset_bottom=70
 btn(top,"YAŞAM",open_skills);btn(top,"AYAR",open_settings)
 fps_label=text_label(ui,"",14);fps_label.anchor_left=1.;fps_label.anchor_right=1.;fps_label.offset_left=-160;fps_label.offset_right=-22;fps_label.offset_top=78;fps_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 var run=btn(ui,"KOŞ",toggle_sprint);run.toggle_mode=true;run.anchor_left=1.;run.anchor_right=1.;run.anchor_top=1.;run.anchor_bottom=1.;run.offset_left=-157;run.offset_right=-22;run.offset_top=-145;run.offset_bottom=-91
 prompt=text_label(ui,"",20);prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;prompt.anchor_left=.5;prompt.anchor_right=.5;prompt.anchor_top=1;prompt.anchor_bottom=1;prompt.offset_left=-300;prompt.offset_right=300;prompt.offset_top=-145;prompt.offset_bottom=-105
 var hint=text_label(ui,"SOL: Hareket   •   SAĞ: Kamera",15);hint.anchor_top=1;hint.anchor_bottom=1;hint.offset_left=24;hint.offset_top=-34;hint.offset_bottom=-10
 stick=Control.new();ui.add_child(stick);stick.mouse_filter=Control.MOUSE_FILTER_IGNORE;stick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);stick.draw.connect(draw_stick)
 panel=PanelContainer.new();ui.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER);panel.grow_horizontal=Control.GROW_DIRECTION_BOTH;panel.grow_vertical=Control.GROW_DIRECTION_BOTH;panel.custom_minimum_size=Vector2(560,0);panel.add_theme_stylebox_override("panel",styled(Color("1e2c22fa"),Color("adab7b"),14));contents=VBoxContainer.new();panel.add_child(contents);contents.add_theme_constant_override("separation",8);panel.hide()
func draw_stick()->void:
 var o=start_touch if move_touch>=0 else Vector2(105,ui.size.y-125)
 stick.draw_circle(o,57,Color(.04,.08,.06,.30));stick.draw_arc(o,57,0,TAU,48,Color(.78,.83,.67,.62),2,true);stick.draw_circle(o+move_vector*43,24,Color(.80,.83,.65,.58))
func _unhandled_input(e:InputEvent)->void:
 if state!="play":
  if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:close_panel()
  return
 if e is InputEventScreenTouch:
  if e.pressed:
   if e.position.x<ui.size.x*.45 and move_touch<0:move_touch=e.index;start_touch=e.position
   elif look_touch<0:look_touch=e.index;last_look=e.position
  else:
   if e.index==move_touch:move_touch=-1;move_vector=Vector2.ZERO
   if e.index==look_touch:look_touch=-1
 elif e is InputEventScreenDrag:
  if e.index==move_touch:move_vector=((e.position-start_touch)/65.).limit_length()
  elif e.index==look_touch: yaw-=e.relative.x*.004;pitch=clampf(pitch-e.relative.y*.003,-.72,.25)
 elif e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
  yaw-=e.relative.x*.004;pitch=clampf(pitch-e.relative.y*.003,-.72,.25)
 elif e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_E:interact()
  elif e.keycode==KEY_C:open_craft()
  elif e.keycode==KEY_B:open_bag()
  elif e.keycode==KEY_F5:save_game()
 stick.queue_redraw()
func _physics_process(dt:float)->void:
 if state=="knap" or state=="fish":
  timing=fmod(timing+dt*.72,1.)
  timing_bar.value=timing*100
  return
 if state!="play":return
 var m=move_vector+Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
 m=m.limit_length()
 var d=Vector3(m.x,0,m.y).rotated(Vector3.UP,yaw)
 var speed= ((5.6 if sprint or Input.is_physical_key_pressed(KEY_SHIFT) else 3.15) if data.energy>10 else 1.7)*(0.5 if land.river_dist(player.position.x,player.position.z)<4 else 1.0)
 if working>0:
  working-=dt;d=Vector3.ZERO
  if working<=0:finish_work()
 var next=player.position+d*speed*dt
 next.x=clampf(next.x,-64,64);next.z=clampf(next.z,-64,64)
 next.y=land.height(next.x,next.z)
 if d.length_squared()>.01:
  var blocked=land.tree_blocked(next,.56)
  if not blocked:player.position=next
  player.rotation.y=lerp_angle(player.rotation.y,atan2(-d.x,-d.z),minf(dt*12.,1.))
 player.animate(dt,d.length()*speed,working>0)
 player.equip("spear" if Progress.count(data,"spear")>0 else ("axe" if Progress.count(data,"axe")>0 else ""))
 Progress.tick(data,dt,d.length_squared()>.01)
 land.update_resources(dt)
 animate_people(dt)
 animate_animals(dt)
 task_clock+=dt;autosave+=dt;weather_clock+=dt;notice_time-=dt
 if notice_time<=0:toast.text=""
 if task_clock>.18:task_clock=0;update_ui();land.lighting(data.hour);land.update_lod(player.position);fps_label.text="%d FPS"%Engine.get_frames_per_second()
 if autosave>25:autosave=0;save_game(false)
 if weather_clock>100:
  weather_clock=0;rain=not rain;land.env.fog_density=.019 if rain else .007
  message("Yağmur başladı" if rain else "Gökyüzü açıldı")
 if data.health<=0: data.health=35;data.hunger=50;data.thirst=65;data.energy=45;player.position=land.surface(-6,6);message("Kabile seni kampa taşıdı")
func _process(dt:float)->void:
 if state=="play":update_camera(dt)
func update_camera(dt:float)->void:
 var pivot=player.position+Vector3.UP*1.22
 if not camera_ready:camera_focus=pivot;camera_ready=true
 camera_focus=camera_focus.lerp(pivot,1.-exp(-dt*12.))
 var off=Vector3(.28,.62,camera_distance).rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw)
 var target=camera_focus+off
 camera_scan_clock+=dt
 # Terrain and tree-aware camera boom, prevents nearby scenery hiding the player.
 if camera_scan_clock>=.035:
  camera_scan_clock=0.
  camera_obstruction=1.
  for i in range(2,11):
   var point=camera_focus.lerp(target,float(i)/10.)
   if point.y<land.height(point.x,point.z)+.36:
    camera_obstruction=maxf(.2,(i-1)/10.);break
   if land.tree_blocked(point,.49):camera_obstruction=maxf(.2,(i-1)/10.);break
 target=camera_focus.lerp(target,camera_obstruction)
 target.y=maxf(target.y,land.height(target.x,target.z)+.42)
 var old_dist=camera.position.distance_to(camera_focus)
 var new_dist=target.distance_to(camera_focus)
 camera.position=camera.position.lerp(target,1.-exp(-dt*(22. if new_dist<old_dist else 7.)))
 camera.look_at(camera_focus+Vector3.UP*.12)
func toggle_sprint()->void:sprint=not sprint
func load_settings()->void:
 var cf=ConfigFile.new()
 if cf.load(settings_path)==OK:
  quality=clampi(int(cf.get_value("video","quality",1)),0,2)
  fps_limit=clampi(int(cf.get_value("video","fps",120)),30,120)
  camera_distance=clampf(float(cf.get_value("video","distance",3.15)),2.55,5.6)
  if int(cf.get_value("video","camera_revision",0))<1:camera_distance=3.15
 apply_settings()
func apply_settings()->void:
 Engine.max_fps=fps_limit
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if fps_limit>60 else DisplayServer.VSYNC_ENABLED)
 land.set_quality(quality)
 get_viewport().scaling_3d_scale=[.75,1.,1.][quality]
func change_setting(key:String,value:float)->void:
 match key:
  "quality":quality=int(value)
  "fps":fps_limit=int(value)
  "distance":camera_distance=value
 apply_settings()
 var cf=ConfigFile.new();cf.set_value("video","quality",quality);cf.set_value("video","fps",fps_limit);cf.set_value("video","distance",camera_distance);cf.set_value("video","camera_revision",1);cf.save(settings_path)
func select_setting(key:String,value:float)->void:
 change_setting(key,value);open_settings()
func open_settings()->void:
 show_panel("GÖRÜNTÜ VE KONTROL","settings")
 text_label(contents,"Grafik kalitesi: "+["Düşük","Dengeli","Yüksek"][quality],18)
 text_label(contents,"Aktif çevre: %d / %d örnek"%[land.active_instances,land.total_instances],16)
 var row=HBoxContainer.new();contents.add_child(row)
 for i in 3:btn(row,["Düşük","Dengeli","Yüksek"][i],select_setting.bind("quality",i))
 text_label(contents,"Kare hızı sınırı: %d"%fps_limit,18)
 var fps_row=HBoxContainer.new();contents.add_child(fps_row)
 for limit in [30,60,120]:btn(fps_row,"%d FPS"%limit,select_setting.bind("fps",limit))
 var slider=HSlider.new();slider.min_value=2.55;slider.max_value=5.6;slider.step=.1;slider.value=camera_distance;contents.add_child(slider);slider.value_changed.connect(func(v):change_setting("distance",v))
 text_label(contents,"Kamera uzaklığı",16)
 btn(contents,"Oyunu kaydet",save_game)
 btn(contents,"Kapat",close_panel)
func animate_people(dt:float)->void:
 for i in people.size():
  var n=people[i];var a=float(data.hour)*1.7+i*1.5;var target=land.surface(-8.+cos(a)*4.,9.+sin(a)*3.)
  var diff=target-n.position;var step=diff.limit_length(dt*1.05);n.position+=step;n.position.y=land.height(n.position.x,n.position.z)
  if diff.length()>.2:n.rotation.y=atan2(-diff.x,-diff.z)
  n.visible=n.position.distance_squared_to(player.position)<3600.
  if n.visible:n.animate(dt,1.05 if diff.length()>.2 else 0.,false)
func animate_animals(dt:float)->void:
 for a in animals:
  var n:Node3D=a.node
  if a.respawn>0:
   a.respawn=maxf(0,a.respawn-dt)
   if a.respawn==0:a.hp=2;n.show()
   continue
  a.phase+=dt*.3
  var away=n.position-player.position;away.y=0
  var d=away.normalized() if away.length()<6.0 else Vector3(cos(a.phase),0,sin(a.phase))
  n.position+=d*dt*(2.1 if away.length()<6 else .55)
  n.position.x=clampf(n.position.x,-60,60);n.position.z=clampf(n.position.z,-60,60);n.position.y=land.height(n.position.x,n.position.z);n.rotation.y=atan2(-d.x,-d.z)
func nearest_game()->Dictionary:
 for a in animals:
  if a.respawn==0 and a.node.position.distance_to(player.position)<4.0:return a
 return {}
func get_context()->String:
 if working>0:return "İşleniyor..."
 if land.river_dist(player.position.x,player.position.z)<4.4:return "Su iç"
 if data.flags.shelter and player.position.distance_to(land.shelter_node.position)<3.:return "Dinlen"
 if not nearest_game().is_empty() and Progress.count(data,"spear")>0:return "Avlan"
 var r=land.nearest(player.position)
 if not r.is_empty():return NAMES[r.kind]+" topla"
 return "Yakında kaynak yok"
func interact()->void:
 if state!="play" or working>0:return
 if land.river_dist(player.position.x,player.position.z)<4.4:
  data.thirst=minf(100.,data.thirst+35.);message("Su içtin");return
 if data.flags.shelter and player.position.distance_to(land.shelter_node.position)<3.:
  data.energy=minf(100.,data.energy+65.);data.hour+=2.;if data.hour>=24:data.day+=1;data.hour-=24
  message("Dinlendin");return
 var a=nearest_game()
 if not a.is_empty() and Progress.count(data,"spear")>0:
  a.hp-=1
  if a.hp<=0:a.node.hide();a.respawn=90.;Progress.gain(data,"meat",3);data.skills.hunt+=4;message("Av başarılı • +3 et")
  else:message("Av yaralandı")
  return
 var r=land.nearest(player.position)
 if r.is_empty():message("Bir kaynağa yaklaş");return
 if data.energy<3:message("Önce dinlen");return
 work_target=r;working=.6 if r.kind=="wood" and Progress.count(data,"axe")>0 else 1.2
func finish_work()->void:
 if work_target.is_empty():return
 var kind:String=work_target.kind
 var quantity=3 if kind=="wood" and Progress.count(data,"axe")>0 else 2
 Progress.gain(data,kind,quantity);data.skills.gather+=1;data.energy=maxf(0,data.energy-1.8)
 work_target.node.hide();work_target.cooldown=50.;work_target={};message("+%d %s"%[quantity,NAMES[kind]])
func message(t:String)->void:toast.text=t;notice_time=2.7;update_ui()
func sync_camp()->void:
 land.fire_node.visible=data.flags.fire;land.shelter_node.visible=data.flags.shelter
func update_ui()->void:
 if not is_instance_valid(stats):return
 stats.text="Gün %d  •  %02d:%02d   %s"%[data.day,int(data.hour),int(fmod(data.hour,1.)*60),"Yağmurlu" if rain else "Açık"]
 for k in bars:bars[k].value=data[k]
 if Progress.count(data,"blade")==0 and Progress.count(data,"axe")==0 and Progress.count(data,"spear")==0:objective.text="İlk hedef: 3 taş bul ve bıçak yont"
 elif Progress.count(data,"axe")==0:objective.text="Hedef: Taş balta üret"
 elif not data.flags.fire:objective.text="Hedef: Kamp ateşi kur"
 elif not data.flags.shelter:objective.text="Hedef: Barınak inşa et"
 else:objective.text="Kamp hazır • Mesleğini geliştir"
 prompt.text=get_context()
 action.text="İŞLEM..." if working>0 else ("TOPLA" if prompt.text.ends_with("topla") else ("ETKİLEŞİM" if prompt.text=="Yakında kaynak yok" else prompt.text.to_upper()))
func show_panel(title:String,mode:String)->void:
 state=mode;move_vector=Vector2.ZERO;move_touch=-1;look_touch=-1;stick.queue_redraw()
 for c in contents.get_children():contents.remove_child(c);c.queue_free()
 var l=text_label(contents,title,28);l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;panel.show()
func close_panel()->void:
 panel.hide();state="play"
func open_bag()->void:
 show_panel("ENVANTER","bag")
 var grid=GridContainer.new();grid.columns=3;contents.add_child(grid)
 for k in data.items:text_label(grid,"%s  %d"%[NAMES[k],Progress.count(data,k)],18)
 var row=HBoxContainer.new();contents.add_child(row)
 for k in ["berries","meat","fish"]:
  btn(row,NAMES[k]+" ye",eat.bind(k)).disabled=Progress.count(data,k)==0
 btn(contents,"Kapat",close_panel)
func eat(k:String)->void:
 if Progress.eat(data,k):message("Beslendin")
 else:message("Eti/balığı pişirmek için önce ateş kur")
 open_bag()
func open_craft()->void:
 show_panel("ÜRETİM & İŞÇİLİK","craft")
 var grid=GridContainer.new();grid.columns=2;contents.add_child(grid)
 for k in Progress.RECIPES:
  var need:Array[String]=[]
  for r in Progress.RECIPES[k].needs:need.append("%d %s"%[Progress.RECIPES[k].needs[r],NAMES[r]])
  var b=btn(grid,NAMES[k]+"  |  "+", ".join(need),begin_craft.bind(k));b.disabled=not Progress.can_craft(data,k) or (k in ["fire","shelter"] and data.flags[k])
 btn(contents,"Balık tut",begin_fish).disabled=Progress.count(data,"rod")==0 or land.river_dist(player.position.x,player.position.z)>7.
 btn(contents,"Kapat",close_panel)
func begin_craft(k:String)->void:
 if not Progress.can_craft(data,k):return
 if k=="blade":
  knife_hits=0;knife_quality=0;timing=0.;show_panel("TAŞ YONTMA","knap")
  timing_title=text_label(contents,"Taşın hassas noktasına vur: 0 / 4",20)
  stone_work=StoneWork.new();contents.add_child(stone_work);stone_work.setup(land.scanned_rock if land.scanned_rock!=null else land.rock_mesh())
  timing_bar=ProgressBar.new();timing_bar.custom_minimum_size=Vector2(520,30);timing_bar.show_percentage=false;contents.add_child(timing_bar)
  text_label(contents,"İşaretli noktayı öne çevir. %40–65 aralığında vur.",16);var choices=HBoxContainer.new();contents.add_child(choices);btn(choices,"VUR",knap_hit);btn(choices,"Vazgeç",open_craft)
  return
 if Progress.craft(data,k):
  if k in ["fire","shelter"]:data.flags[k]=true;sync_camp()
  message(NAMES[k]+" üretildi");open_craft()
func knap_hit()->void:
 if state!="knap":return
 knife_hits+=1
 var success=timing>=.40 and timing<=.65 and (not is_instance_valid(stone_work) or stone_work.aligned())
 if is_instance_valid(stone_work):stone_work.strike(success)
 if success:knife_quality+=1
 if knife_hits>=4:
  if knife_quality>=2 and Progress.craft(data,"blade"):message("Taş bıçak hazır! El becerisi +3")
  else:message("Yontma başarısız • tekrar dene")
  open_craft()
 else:timing_title.text="Vuruş %d / 4  •  İsabet %d  •  %s"%[knife_hits,knife_quality,"İsabet" if success else "Iskaladın"]
func begin_fish()->void:
 if Progress.count(data,"rod")==0 or land.river_dist(player.position.x,player.position.z)>7:return
 timing=0.;show_panel("BALIKÇILIK","fish");text_label(contents,"Oltayı doğru zamanda çek",20)
 timing_bar=ProgressBar.new();timing_bar.custom_minimum_size=Vector2(520,30);timing_bar.show_percentage=false;contents.add_child(timing_bar);text_label(contents,"Gösterge %50–80 aralığındayken çek.",18);btn(contents,"ÇEK",fish_hit);btn(contents,"Vazgeç",open_craft)
func fish_hit()->void:
 if timing>=.5 and timing<=.8:Progress.gain(data,"fish",1);data.skills.fish+=2;message("Balık yakaladın")
 else:message("Balık kaçtı")
 open_craft()
func open_skills()->void:
 show_panel("YAŞAM & MESLEKLER","skills")
 for k in data.skills:text_label(contents,"%s   •   %d XP"%[{"craft":"Taş ustası","gather":"Toplayıcı","build":"İnşaatçı","hunt":"Avcı","fish":"Balıkçı"}[k],data.skills[k]],20)
 text_label(contents,"Çağ: Taş Devri   |   Nesil: 1",18)
 btn(contents,"Kapat",close_panel)
func save_game(notify:=true)->void:
 data.pos=[player.position.x,player.position.y,player.position.z]
 var ok=Progress.save(data)
 if notify:message("Oyun kaydedildi" if ok else "Kayıt başarısız")
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(player):save_game(false)
