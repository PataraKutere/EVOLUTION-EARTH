extends RefCounted
const PATH="user://evolution-earth-v1.json"
const ROLES={"craft":"Taş ustası","gather":"Toplayıcı","build":"İnşaatçı","hunt":"Avcı","fish":"Balıkçı"}
const RANKS=["Acemi","Çırak","Kalfa","Usta","Başusta"]
const THRESHOLDS=[0,6,16,32,55]
const RECIPES={
 "blade":{"needs":{"stone":3},"skill":"craft","xp":3},
 "axe":{"needs":{"blade":1,"wood":2,"fiber":2},"skill":"craft","xp":5},
 "fire":{"needs":{"wood":3,"stone":2},"skill":"craft","xp":5},
 "shelter":{"needs":{"wood":8,"fiber":4},"skill":"build","xp":9},
 "spear":{"needs":{"blade":1,"wood":2},"skill":"hunt","xp":4},
 "rod":{"needs":{"wood":2,"fiber":2},"skill":"fish","xp":4},
 "basket":{"needs":{"fiber":4,"wood":1},"skill":"gather","xp":6,"rank":2},
 "hammer":{"needs":{"stone":4,"wood":2},"skill":"craft","xp":8,"rank":2},
 "storehouse":{"needs":{"wood":10,"fiber":6,"stone":4},"skill":"build","xp":12,"rank":2},
 "hoe":{"needs":{"stone":4,"wood":3,"fiber":2},"skill":"craft","xp":6,"chapter":4},
 "garden":{"needs":{"hoe":1,"berries":3,"wood":4},"skill":"gather","xp":8,"chapter":4}
}
const TRADES=[
 {"give":"stone","amount":4,"get":"fiber","quantity":3},
 {"give":"wood","amount":4,"get":"berries","quantity":3},
 {"give":"berries","amount":3,"get":"stone","quantity":4},
 {"give":"fish","amount":2,"get":"wood","quantity":5},
 {"give":"meat","amount":2,"get":"fiber","quantity":5}
]
static func fresh()->Dictionary:
 return {"version":2,"day":1,"hour":8.0,"health":100.0,"hunger":100.0,"thirst":100.0,"energy":100.0,"items":{"stone":0,"wood":0,"fiber":0,"berries":0,"meat":0,"fish":0,"blade":0,"axe":0,"fire":0,"shelter":0,"spear":0,"rod":0,"basket":0,"hammer":0,"storehouse":0,"hoe":0,"garden":0,"grain":0},"skills":{"craft":0,"build":0,"gather":0,"hunt":0,"fish":0},"flags":{"fire":false,"shelter":false,"storehouse":false,"garden":false,"drank":false,"ate":false,"rested":false,"blade_made":false,"axe_made":false,"complete":false},"profession":"","tribe":{"trust":0,"members":1,"worker":"","last_day":0,"stock":0,"planted_day":0,"harvested":0},"trade_count":0,"pos":[-6.0,0.0,6.0]}
static func count(d:Dictionary,k:String)->int:return int(d.items.get(k,0))
static func gain(d:Dictionary,k:String,n:int)->void:d.items[k]=maxi(0,count(d,k)+n)
static func rank(d:Dictionary,k:String)->int:
 var result=1
 for i in THRESHOLDS.size():
  if int(d.skills.get(k,0))>=THRESHOLDS[i]:result=i+1
 return result
static func xp(d:Dictionary,k:String,n:int)->void:
 d.skills[k]=int(d.skills.get(k,0))+n+(ceili(n*.5) if d.profession==k else 0)
static func choose(d:Dictionary,k:String)->bool:
 if not ROLES.has(k) or d.profession!="":return false
 d.profession=k;return true
static func chapter(d:Dictionary)->int:
 if d.flags.complete:return 6
 if not(d.flags.blade_made and d.flags.axe_made and d.flags.drank and d.flags.ate):return 0
 if not(d.flags.fire and d.flags.shelter and d.flags.rested):return 1
 if d.profession=="" or rank(d,d.profession)<3:return 2
 if d.trade_count<2 or d.tribe.members<3 or not d.flags.storehouse or d.tribe.stock<4:return 3
 if not d.flags.garden or d.tribe.harvested<4:return 4
 return 5
static func can_craft(d:Dictionary,id:String)->bool:
 if not RECIPES.has(id):return false
 var r=RECIPES[id]
 if rank(d,r.skill)<r.get("rank",1) or chapter(d)<r.get("chapter",0):return false
 if id in ["fire","shelter","storehouse","garden"] and d.flags[id]:return false
 for k in r.needs:
  if count(d,k)<r.needs[k]:return false
 return true
static func craft(d:Dictionary,id:String)->bool:
 if not can_craft(d,id):return false
 for k in RECIPES[id].needs:gain(d,k,-RECIPES[id].needs[k])
 gain(d,id,1);xp(d,RECIPES[id].skill,RECIPES[id].xp)
 if id in ["blade","axe"]:d.flags[id+"_made"]=true
 if id in ["fire","shelter","storehouse","garden"]:d.flags[id]=true
 if id=="garden":d.tribe.planted_day=d.day
 return true
static func eat(d:Dictionary,id:String)->bool:
 if id not in ["berries","meat","fish","grain"] or count(d,id)==0:return false
 if id in ["meat","fish"] and not d.flags.fire:return false
 gain(d,id,-1);d.hunger=minf(100,d.hunger+(16 if id=="berries" else 38));d.flags.ate=true
 return true
static func trade(d:Dictionary,index:int)->bool:
 if index<0 or index>=TRADES.size():return false
 var t=TRADES[index]
 if count(d,t.give)<t.amount:return false
 gain(d,t.give,-t.amount);gain(d,t.get,t.quantity);d.trade_count+=1;d.tribe.trust+=1
 return true
static func recruit(d:Dictionary)->bool:
 if not d.flags.shelter or d.tribe.members>=4 or d.tribe.trust<d.tribe.members or count(d,"berries")<2:return false
 gain(d,"berries",-2);d.tribe.members+=1;return true
static func assign(d:Dictionary,k:String)->bool:
 if d.tribe.members<2 or k not in ["wood","stone","fiber","berries"]:return false
 d.tribe.worker=k;return true
static func deposit(d:Dictionary,k:String)->bool:
 if not d.flags.storehouse or k not in ["berries","fish","meat","grain"] or count(d,k)<1:return false
 gain(d,k,-1);d.tribe.stock+=1;return true
static func new_day(d:Dictionary)->void:
 d.day+=1
 if d.tribe.last_day<d.day and d.tribe.worker!="":
  gain(d,d.tribe.worker,d.tribe.members-1);d.tribe.last_day=d.day
static func advance(d:Dictionary,hours:float)->void:
 d.hour+=hours
 while d.hour>=24:d.hour-=24;new_day(d)
static func harvest(d:Dictionary)->bool:
 if not d.flags.garden or d.day<=d.tribe.planted_day:return false
 gain(d,"grain",4);d.tribe.harvested+=4;d.tribe.planted_day=d.day;xp(d,"gather",5);return true
static func finish_era(d:Dictionary)->bool:
 if chapter(d)!=5:return false
 d.flags.complete=true;return true
static func tick(d:Dictionary,delta:float,moving:bool)->void:
 advance(d,delta*.035)
 d.hunger=maxf(0,d.hunger-delta*.038)
 d.thirst=maxf(0,d.thirst-delta*.065)
 d.energy=maxf(0,d.energy-delta*(.085 if moving else .012))
 if d.hunger<=0 or d.thirst<=0:d.health=maxf(0,d.health-delta*.35)
 elif d.hunger>60 and d.thirst>60:d.health=minf(100,d.health+delta*.025)
static func save(d:Dictionary)->bool:
 var f=FileAccess.open(PATH+".tmp",FileAccess.WRITE)
 if f==null:return false
 f.store_string(JSON.stringify(d));f.close()
 return DirAccess.rename_absolute(PATH+".tmp",PATH)==OK
static func migrate(parsed:Dictionary)->Dictionary:
 var d=fresh()
 if int(parsed.get("version",0)) not in [1,2]:return d
 for k in d:
  if k=="version" or not parsed.has(k):continue
  if d[k] is Dictionary and parsed[k] is Dictionary:
   for sub in d[k]:
    if parsed[k].has(sub) and (typeof(parsed[k][sub])==typeof(d[k][sub]) or (parsed[k][sub] is float and d[k][sub] is int)):d[k][sub]=parsed[k][sub]
  elif typeof(parsed[k])==typeof(d[k]) or (parsed[k] is float and d[k] is int):d[k]=parsed[k]
 if int(parsed.version)==1:
  d.flags.blade_made=count(d,"blade")+count(d,"axe")+count(d,"spear")>0
  d.flags.axe_made=count(d,"axe")>0
 return d
static func load_data()->Dictionary:
 if not FileAccess.file_exists(PATH):return fresh()
 var f=FileAccess.open(PATH,FileAccess.READ)
 if f==null:return fresh()
 var parsed=JSON.parse_string(f.get_as_text())
 return migrate(parsed) if parsed is Dictionary else fresh()
