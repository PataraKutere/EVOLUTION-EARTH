extends Node3D
const Land=preload("res://scripts/land.gd")
const Human=preload("res://scripts/anatomy.gd")
const Progress=preload("res://scripts/progress.gd")
const NAMES={"stone":"Taş","wood":"Odun","fiber":"Lif","berries":"Meyve","meat":"Et","fish":"Balık","blade":"Taş bıçak","axe":"Balta","fire":"Ocak","shelter":"Barınak","spear":"Mızrak","rod":"Olta","basket":"Sepet","hammer":"Taş çekiç","storehouse":"Ambar","hoe":"Çapa","garden":"Tarla","grain":"Tahıl"}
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
var guide:Label
var crafting_job:=""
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
var timing_fill:StyleBoxFlat
var knife_quality:=0
var stone_work:SubViewportContainer
const StoneWork=preload("res://scripts/stone_work.gd")
var skill_mode:=""
var fire_save:=false
var quality:=1
var fps_limit:=120
var sprint:=false
var camera_distance:=3.15
var camera_distance_label:Label
var settlement_nodes:Dictionary={}
var last_chapter:=-1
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
 build_settlement_visuals()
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
 objective=text_label(ui,"",18);objective.position=Vector2(22,191);objective.custom_minimum_size.x=340;objective.size.x=340;objective.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 guide=text_label(ui,"",16);guide.position=Vector2(22,285);guide.add_theme_color_override("font_color",Color("f5d488"))
 toast=text_label(ui,"",22);toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;toast.anchor_left=.5;toast.anchor_right=.5;toast.offset_left=-310;toast.offset_right=310;toast.offset_top=38;toast.offset_bottom=75
 var bottom=HBoxContainer.new();ui.add_child(bottom);bottom.anchor_left=1;bottom.anchor_right=1;bottom.anchor_top=1;bottom.anchor_bottom=1;bottom.offset_left=-390;bottom.offset_right=-20;bottom.offset_top=-75;bottom.offset_bottom=-18;bottom.add_theme_constant_override("separation",10)
 btn(bottom,"ÇANTA",open_bag);btn(bottom,"ÜRET",open_craft);action=btn(bottom,"ETKİLEŞİM",interact)
 action.add_theme_stylebox_override("normal",styled(Color("ab7946e8"),Color("edc28b"),18))
 var top=HBoxContainer.new();ui.add_child(top);top.anchor_left=1;top.anchor_right=1;top.offset_left=-270;top.offset_right=-20;top.offset_top=20;top.offset_bottom=70
 btn(top,"YAŞAM",open_skills);btn(top,"AYAR",open_settings)
 var zoom=HBoxContainer.new();ui.add_child(zoom);zoom.anchor_left=1;zoom.anchor_right=1;zoom.offset_left=-270;zoom.offset_right=-20;zoom.offset_top=105;zoom.offset_bottom=155
 btn(zoom,"KAMERA +",zoom_camera.bind(-.75));btn(zoom,"KAMERA −",zoom_camera.bind(.75))
 fps_label=text_label(ui,"",14);fps_label.anchor_left=1.;fps_label.anchor_right=1.;fps_label.offset_left=-160;fps_label.offset_right=-22;fps_label.offset_top=78;fps_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 var run=btn(ui,"KOŞ",toggle_sprint);run.toggle_mode=true;run.anchor_left=1.;run.anchor_right=1.;run.anchor_top=1.;run.anchor_bottom=1.;run.offset_left=-157;run.offset_right=-22;run.offset_top=-145;run.offset_bottom=-91
 prompt=text_label(ui,"",20);prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;prompt.anchor_left=.5;prompt.anchor_right=.5;prompt.anchor_top=1;prompt.anchor_bottom=1;prompt.offset_left=-300;prompt.offset_right=300;prompt.offset_top=-145;prompt.offset_bottom=-105
 var hint=text_label(ui,"SOL: Hareket   •   SAĞ: Kamera",15);hint.anchor_top=1;hint.anchor_bottom=1;hint.offset_left=24;hint.offset_top=-34;hint.offset_bottom=-10
 stick=Control.new();ui.add_child(stick);stick.mouse_filter=Control.MOUSE_FILTER_IGNORE;stick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);stick.draw.connect(draw_stick)
 panel=PanelContainer.new();ui.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER);panel.grow_horizontal=Control.GROW_DIRECTION_BOTH;panel.grow_vertical=Control.GROW_DIRECTION_BOTH;panel.custom_minimum_size=Vector2(650,0);panel.add_theme_stylebox_override("panel",styled(Color("1e2c22fa"),Color("adab7b"),14));var scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(620,560);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;panel.add_child(scroll);contents=VBoxContainer.new();contents.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(contents);contents.add_theme_constant_override("separation",8);panel.hide()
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
 elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  zoom_camera(-.5 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .5)
 elif e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
  yaw-=e.relative.x*.004;pitch=clampf(pitch-e.relative.y*.003,-.72,.25)
 elif e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_E:interact()
  elif e.keycode==KEY_C:open_craft()
  elif e.keycode==KEY_B:open_bag()
  elif e.keycode==KEY_F5:save_game()
  elif e.keycode==KEY_MINUS:zoom_camera(.75)
  elif e.keycode==KEY_EQUAL:zoom_camera(-.75)
 stick.queue_redraw()
func _physics_process(dt:float)->void:
 if state=="knap" or state=="fish":
  timing=fmod(timing+dt*(.42 if state=="knap" else .60),1.)
  timing_bar.value=timing*100
  if is_instance_valid(timing_fill):timing_fill.bg_color=Color("8dc65f") if (timing>=.25 and timing<=.80 if state=="knap" else timing>=.35 and timing<=.85) else Color("c37550")
  return
 if state!="play":return
 var m=move_vector+Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
 m=m.limit_length()
 var d=Vector3(m.x,0,m.y).rotated(Vector3.UP,yaw)
 var speed= ((5.6 if sprint or Input.is_physical_key_pressed(KEY_SHIFT) else 3.15) if data.energy>10 else 1.7)*(0.5 if land.river_dist(player.position.x,player.position.z)<4 else 1.0)
 if working>0:
  working-=dt;d=Vector3.ZERO
  if working<=0:
   if crafting_job!="":finish_production()
   else:finish_work()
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
 if state in ["play","settings"]:update_camera(dt)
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
  camera_distance=clampf(float(cf.get_value("video","distance",3.15)),2.2,8.0)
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
  "distance":camera_distance=clampf(value,2.2,8.0);camera_scan_clock=1.0
 apply_settings()
 var cf=ConfigFile.new();cf.set_value("video","quality",quality);cf.set_value("video","fps",fps_limit);cf.set_value("video","distance",camera_distance);cf.set_value("video","camera_revision",1);cf.save(settings_path)
func zoom_camera(delta:float)->void:
 change_setting("distance",camera_distance+delta)
 if is_instance_valid(camera_distance_label):camera_distance_label.text="Kamera: %.1f m"%camera_distance
 if state=="settings":update_camera(.2)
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
 var slider=HSlider.new();slider.min_value=2.2;slider.max_value=8.0;slider.step=.1;slider.value=camera_distance;contents.add_child(slider);slider.value_changed.connect(func(v):change_setting("distance",v))
 camera_distance_label=text_label(contents,"Kamera: %.1f m"%camera_distance,16)
 var zoom=HBoxContainer.new();contents.add_child(zoom);btn(zoom,"Yakınlaştır",zoom_camera.bind(-.75));btn(zoom,"Uzaklaştır",zoom_camera.bind(.75))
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
 if working>0:return ("Üretim: "+NAMES[crafting_job]) if crafting_job!="" else "İşleniyor..."
 if land.river_dist(player.position.x,player.position.z)<4.4:return "Su iç"
 if data.flags.shelter and player.position.distance_to(land.shelter_node.position)<3.:return "Dinlen"
 if not nearest_game().is_empty() and Progress.count(data,"spear")>0:return "Avlan"
 var r=land.nearest(player.position)
 if not r.is_empty():return NAMES[r.kind]+" topla"
 if near_villager():return "Kabile ile konuş"
 return "Yakında kaynak yok"
func interact()->void:
 if state!="play" or working>0:return
 if land.river_dist(player.position.x,player.position.z)<4.4:
  data.thirst=minf(100.,data.thirst+35.);data.flags.drank=true;message("Su içtin");return
 if data.flags.shelter and player.position.distance_to(land.shelter_node.position)<3.:
  data.energy=minf(100.,data.energy+65.);data.flags.rested=true;Progress.advance(data,2.)
  message("Dinlendin");return
 var a=nearest_game()
 if not a.is_empty() and Progress.count(data,"spear")>0:
  a.hp-=1
  if a.hp<=0:a.node.hide();a.respawn=90.;Progress.gain(data,"meat",3);Progress.xp(data,"hunt",8);message("Av başarılı • +3 et")
  else:message("Av yaralandı")
  return
 var r=land.nearest(player.position)
 if r.is_empty():
  if near_villager():open_tribe();return
  message("Bir kaynağa yaklaş");return
 if data.energy<3:message("Önce dinlen");return
 work_target=r;working=.6 if r.kind=="wood" and Progress.count(data,"axe")>0 else 1.2
func finish_work()->void:
 if work_target.is_empty():return
 var kind:String=work_target.kind
 var quantity=3 if (kind=="wood" and Progress.count(data,"axe")>0) or Progress.count(data,"basket")>0 else 2
 Progress.gain(data,kind,quantity);Progress.xp(data,"gather",2);data.energy=maxf(0,data.energy-1.8)
 work_target.node.hide();work_target.cooldown=50.;work_target={};message("+%d %s"%[quantity,NAMES[kind]])
func message(t:String)->void:toast.text=t;notice_time=2.7;update_ui()
func sync_camp()->void:
 land.fire_node.visible=data.flags.fire;land.shelter_node.visible=data.flags.shelter
 for key in settlement_nodes:settlement_nodes[key].visible=data.flags[key]
func update_ui()->void:
 if not is_instance_valid(stats):return
 stats.text="Gün %d  •  %02d:%02d   %s"%[data.day,int(data.hour),int(fmod(data.hour,1.)*60),"Yağmurlu" if rain else "Açık"]
 for k in bars:bars[k].value=data[k]
 var chapter=Progress.chapter(data)
 objective.text=chapter_text()
 update_guide()
 if last_chapter>=0 and chapter>last_chapter:toast.text="Yeni bölüm açıldı!";notice_time=3.
 last_chapter=chapter
 prompt.text=get_context()
 action.text="İŞLEM..." if working>0 else ("TOPLA" if prompt.text.ends_with("topla") else ("KONUŞ" if prompt.text=="Kabile ile konuş" else ("ETKİLEŞİM" if prompt.text=="Yakında kaynak yok" else prompt.text.to_upper())))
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
 for k in ["berries","meat","fish","grain"]:
  btn(row,NAMES[k]+" ye",eat.bind(k)).disabled=Progress.count(data,k)==0
 btn(contents,"Kapat",close_panel)
func eat(k:String)->void:
 if Progress.eat(data,k):message("Beslendin")
 else:message("Eti/balığı pişirmek için önce ateş kur")
 open_bag()
func open_craft()->void:
 if working>0:message("Mevcut işin bitmesini bekle");return
 show_panel("ÜRETİM & İŞÇİLİK","craft")
 var grid=GridContainer.new();grid.columns=2;contents.add_child(grid)
 for k in Progress.RECIPES:
  var need:Array[String]=[]
  for r in Progress.RECIPES[k].needs:need.append("%d %s"%[Progress.RECIPES[k].needs[r],NAMES[r]])
  var req=Progress.RECIPES[k];var locked=""
  if Progress.rank(data,req.skill)<req.get("rank",1):locked=" • Lv %d"%req.rank
  if Progress.chapter(data)<req.get("chapter",0):locked=" • İleri bölüm"
  var b=btn(grid,NAMES[k]+locked+"\n"+", ".join(need),begin_craft.bind(k));b.add_theme_font_size_override("font_size",14);b.disabled=not Progress.can_craft(data,k)
 btn(contents,"Balık tut",begin_fish).disabled=Progress.count(data,"rod")==0 or land.river_dist(player.position.x,player.position.z)>7.
 btn(contents,"Kapat",close_panel)
func begin_craft(k:String)->void:
 if working>0:return
 if not Progress.can_craft(data,k):return
 if k=="blade":
  knife_hits=0;knife_quality=0;timing=0.;show_panel("TAŞ YONTMA","knap")
  timing_title=text_label(contents,"3 başarılı vuruş • 0 / 3",20)
  stone_work=StoneWork.new();contents.add_child(stone_work);stone_work.setup(land.scanned_rock if land.scanned_rock!=null else land.rock_mesh())
  timing_bar=ProgressBar.new();timing_bar.custom_minimum_size=Vector2(520,30);timing_bar.show_percentage=false;contents.add_child(timing_bar);timing_fill=styled(Color("c37550"),Color("d1b583"));timing_bar.add_theme_stylebox_override("fill",timing_fill)
  text_label(contents,"Taşı sürükle veya işareti hizala. Gösterge %25–80 aralığındayken vur.",16);var choices=HBoxContainer.new();contents.add_child(choices);btn(choices,"İŞARETİ HİZALA",align_stone);btn(choices,"VUR",knap_hit);btn(choices,"Vazgeç",open_craft)
  return
 crafting_job=k;working=3.0 if k in ["fire","shelter","storehouse","garden"] else 1.6
 close_panel();message(NAMES[k]+" yapılıyor...")
func finish_production()->void:
 var k=crafting_job;crafting_job=""
 if Progress.craft(data,k):
  sync_camp();message(NAMES[k]+" üretildi");save_game(false)
 else:message("Üretim tamamlanamadı")
func align_stone()->void:
 if is_instance_valid(stone_work):stone_work.align_target();timing_title.text="Hedef hizalı • Vur! (%d / 3)"%knife_quality
func knap_hit()->void:
 if state!="knap":return
 knife_hits+=1
 var aligned=is_instance_valid(stone_work) and stone_work.aligned()
 var timed=timing>=.25 and timing<=.80
 var success=aligned and timed
 if is_instance_valid(stone_work):stone_work.strike(success)
 if success:knife_quality+=1
 if knife_quality>=3:
  if Progress.craft(data,"blade"):message("Taş bıçak hazır!")
  open_craft()
 else:
  timing_title.text="%d / 3 • %s"%[knife_quality,"İsabet! Yeni işareti hizala." if success else ("Taşı işarete çevir" if not aligned else "Zamanlama: %25–80 arası vur")]
func begin_fish()->void:
 if Progress.count(data,"rod")==0 or land.river_dist(player.position.x,player.position.z)>7:return
 timing=0.;show_panel("BALIKÇILIK","fish");text_label(contents,"Oltayı doğru zamanda çek",20)
 timing_bar=ProgressBar.new();timing_bar.custom_minimum_size=Vector2(520,30);timing_bar.show_percentage=false;contents.add_child(timing_bar);timing_fill=styled(Color("c37550"),Color("d1b583"));timing_bar.add_theme_stylebox_override("fill",timing_fill);text_label(contents,"Gösterge %35–85 aralığındayken çek.",18);btn(contents,"ÇEK",fish_hit);btn(contents,"Vazgeç",open_craft)
func fish_hit()->void:
 if timing>=.35 and timing<=.85:Progress.gain(data,"fish",1);Progress.xp(data,"fish",5);message("Balık yakaladın")
 else:message("Balık kaçtı")
 open_craft()
func update_guide()->void:
 var chapter=Progress.chapter(data)
 var target=land.shelter_node.position
 var label="Kamp"
 if chapter==0 and not data.flags.drank and data.flags.axe_made:
  target=land.surface(land.river_x(player.position.z)-3.,player.position.z);label="Nehir"
 elif chapter==0 and not data.flags.axe_made:
  var kind="stone"
  if data.flags.blade_made and Progress.count(data,"blade")>0:
   if Progress.count(data,"wood")<2:kind="wood"
   elif Progress.count(data,"fiber")<2:kind="fiber"
   else:kind=""
  elif Progress.count(data,"stone")>=3:kind=""
  if kind=="":
   guide.text="ÜRET menüsünü aç";return
  var best=INF
  for r in land.resources:
   if r.kind==kind and r.cooldown<=0:
    var dist=r.node.position.distance_squared_to(player.position)
    if dist<best:best=dist;target=r.node.position;label=NAMES[kind]
 elif chapter==0 and not data.flags.ate:
  if Progress.count(data,"berries")>0:guide.text="ÇANTA > Meyve ye";return
  var best=INF
  for r in land.resources:
   if r.kind=="berries" and r.cooldown<=0:
    var dist=r.node.position.distance_squared_to(player.position)
    if dist<best:best=dist;target=r.node.position;label="Meyve"
 elif chapter==2:
  if data.profession=="":guide.text="YAŞAM > Meslek seç";return
  guide.text="Meslek: %s • %s"%[Progress.ROLES[data.profession],Progress.RANKS[Progress.rank(data,data.profession)-1]];return
 elif chapter>=5:guide.text="YAŞAM > Çağ özeti";return
 var diff=target-player.position;diff.y=0.
 var local=diff.rotated(Vector3.UP,-yaw)
 var angle=atan2(local.x,-local.z)
 var arrows=["↑","↗","→","↘","↓","↙","←","↖"]
 var index=posmod(roundi(angle/(PI/4.)),8)
 guide.text="%s %s • %d m"%[arrows[index],label,roundi(diff.length())]
func chapter_text()->String:
 match Progress.chapter(data):
  0: return "1/6 • İlk yaşam\n"+("Taş bıçak ve balta üret. " if not data.flags.axe_made else "")+("Nehirden su iç. " if not data.flags.drank else "")+("Çantadan meyve ye." if not data.flags.ate else "")
  1: return "2/6 • Kamp\nAteş ve barınak kur, barınakta dinlen."
  2: return "3/6 • Meslek\nYAŞAM menüsünden meslek seç; 3. seviyeye ulaş."
  3: return "4/6 • Kabile\n2 takas • 3 üye • Ambar • 4 erzak. YAŞAM > KABİLE."
  4: return "5/6 • Tarım\nÇapa ve tarla yap. Ertesi gün hasat et."
  5: return "6/6 • Yeni çağ\nYAŞAM menüsünden Taş Devri'ni tamamla."
  6: return "Taş Devri tamamlandı!\nNeolitik Çağ keşfedildi."
 return ""
func open_skills()->void:
 show_panel("YAŞAM & MESLEKLER","skills")
 text_label(contents,chapter_text(),18)
 text_label(contents,"Mesleğin: "+Progress.ROLES.get(data.profession,"Henüz seçilmedi"),20)
 for k in Progress.ROLES:
  var r=Progress.rank(data,k);var next_xp=Progress.THRESHOLDS[r] if r<5 else Progress.THRESHOLDS[4]
  var row=HBoxContainer.new();contents.add_child(row)
  text_label(row,"%s • Lv %d %s • %d/%d XP"%[Progress.ROLES[k],r,Progress.RANKS[r-1],data.skills[k],next_xp],16).size_flags_horizontal=Control.SIZE_EXPAND_FILL
  if data.profession=="":btn(row,"Seç",choose_role.bind(k))
 text_label(contents,"Seçili meslekte +%50 XP. Taş ustası: bıçak/balta; avcı: mızrakla av; balıkçı: nehirde olta; inşaatçı: barınak/ambar; toplayıcı: kaynaklar.",14).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 btn(contents,"KABİLE VE YERLEŞİM",open_tribe)
 if Progress.chapter(data)==5:btn(contents,"ÇAĞI TAMAMLA",complete_era)
 if data.flags.complete:btn(contents,"Çağ sonu özeti",show_ending)
 btn(contents,"Kapat",close_panel)
func choose_role(k:String)->void:
 if Progress.choose(data,k):message(Progress.ROLES[k]+" seçildi");save_game(false)
 open_skills()
func near_villager()->bool:
 for n in people:
  if n.position.distance_squared_to(player.position)<6.25:return true
 return false
func at_camp()->bool:return player.position.distance_to(land.shelter_node.position)<12. or near_villager()
func open_tribe()->void:
 show_panel("KABİLE VE YERLEŞİM","tribe")
 text_label(contents,"Üye: %d/4   Güven: %d   Takas: %d   Erzak: %d/4"%[data.tribe.members,data.tribe.trust,data.trade_count,data.tribe.stock],18)
 var nearby=at_camp()
 if not nearby:text_label(contents,"Takas ve yerleşim için başlangıç kampına dön (barınak çevresi).",16)
 var trades=GridContainer.new();trades.columns=2;contents.add_child(trades)
 for i in Progress.TRADES.size():
  var t=Progress.TRADES[i];btn(trades,"%d %s → %d %s"%[t.amount,NAMES[t.give],t.quantity,NAMES[t.get]],tribe_trade.bind(i)).disabled=not nearby or Progress.count(data,t.give)<t.amount
 btn(contents,"Üye davet et • 2 meyve + güven",tribe_recruit).disabled=not nearby or not data.flags.shelter or data.tribe.members>=4 or data.tribe.trust<data.tribe.members or Progress.count(data,"berries")<2
 text_label(contents,"Günlük iş: "+NAMES.get(data.tribe.worker,"Atanmadı"),16)
 var jobs=HBoxContainer.new();contents.add_child(jobs)
 for k in ["wood","stone","fiber","berries"]:btn(jobs,NAMES[k],tribe_assign.bind(k)).disabled=not nearby or data.tribe.members<2
 var stock=HBoxContainer.new();contents.add_child(stock)
 for k in ["berries","fish","meat","grain"]:btn(stock,NAMES[k]+" depola",tribe_deposit.bind(k)).disabled=not nearby or not data.flags.storehouse or Progress.count(data,k)<1
 btn(contents,"Sabaha kadar uyu",sleep_day).disabled=not nearby or not data.flags.shelter
 if data.flags.garden:btn(contents,"Hasat et • 4 tahıl",tribe_harvest).disabled=not nearby or data.day<=data.tribe.planted_day
 btn(contents,"Geri",open_skills);btn(contents,"Kapat",close_panel)
func tribe_trade(i:int)->void:
 if at_camp() and Progress.trade(data,i):message("Takas tamamlandı");save_game(false)
 open_tribe()
func tribe_recruit()->void:
 if at_camp() and Progress.recruit(data):message("Kabileye yeni üye katıldı");save_game(false)
 open_tribe()
func tribe_assign(k:String)->void:
 if at_camp() and Progress.assign(data,k):save_game(false)
 open_tribe()
func tribe_deposit(k:String)->void:
 if at_camp() and Progress.deposit(data,k):save_game(false)
 open_tribe()
func sleep_day()->void:
 if at_camp() and data.flags.shelter:
  Progress.advance(data,24.-data.hour+8.);data.energy=100.;data.hunger=maxf(10.,data.hunger-12.);data.thirst=maxf(10.,data.thirst-12.);data.flags.rested=true;save_game(false);message("Yeni gün • Kabile üretimi tamamlandı")
 open_tribe()
func tribe_harvest()->void:
 if at_camp() and Progress.harvest(data):message("İlk hasat! +4 tahıl");save_game(false)
 open_tribe()
func complete_era()->void:
 if Progress.finish_era(data):save_game(false);show_ending()
func show_ending()->void:
 show_panel("TAŞ DEVRİ TAMAMLANDI","ending")
 text_label(contents,"Bir avuç taşla başladın. Artık bir yerleşimin, mesleğin ve ilk hasadın var.",22).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 text_label(contents,"Gün %d • %s • %d kabile üyesi • %d takas"%[data.day,Progress.ROLES.get(data.profession,""),data.tribe.members,data.trade_count],18)
 text_label(contents,"Neolitik Çağ keşfedildi. Sonraki çağ henüz geliştirilmedi.",18)
 btn(contents,"Yerleşimde yaşamaya devam et",close_panel)
func build_settlement_visuals()->void:
 for key in ["storehouse","garden"]:
  var site=Node3D.new();land.add_child(site);site.position=land.surface(-13 if key=="storehouse" else -16,7);settlement_nodes[key]=site
  if key=="storehouse":
   for i in 4:
    var b=BoxMesh.new();b.size=Vector3(.65,.55,.65);land.mesh_obj(b,Vector3((i%2)*.8,.28,(i/2)*.7),Color("826039"),site)
   for x in [-.3,1.1]:land.branch(site,Vector3(x,0,-.4),Vector3(x,1.5,-.4),.07,Color("75513a"))
   var roof=BoxMesh.new();roof.size=Vector3(2,.15,1.8);land.mesh_obj(roof,Vector3(.4,1.5,.3),Color("967d50"),site)
  else:
   var soil=BoxMesh.new();soil.size=Vector3(3,.1,3);land.mesh_obj(soil,Vector3(0,.04,0),Color("684a31"),site)
   for i in 4:
    for j in 4:
     land.mesh_obj(land.cylinder(.02,.035,.4,5),Vector3(i*.65-.95,.23,j*.65-.95),Color("b6a04e"),site)
  site.hide()
func save_game(notify:=true)->void:
 data.pos=[player.position.x,player.position.y,player.position.z]
 var ok=Progress.save(data)
 if notify:message("Oyun kaydedildi" if ok else "Kayıt başarısız")
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(player):save_game(false)
