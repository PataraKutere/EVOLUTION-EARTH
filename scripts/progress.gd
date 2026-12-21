extends RefCounted
const PATH="user://evolution-earth-v1.json"
const RECIPES={
 "blade":{"needs":{"stone":3},"skill":"craft","xp":3},
 "axe":{"needs":{"blade":1,"wood":2,"fiber":2},"skill":"craft","xp":5},
 "fire":{"needs":{"wood":3,"stone":2},"skill":"craft","xp":5},
 "shelter":{"needs":{"wood":8,"fiber":4},"skill":"build","xp":9},
 "spear":{"needs":{"blade":1,"wood":2},"skill":"hunt","xp":4},
 "rod":{"needs":{"wood":2,"fiber":2},"skill":"fish","xp":4}
}
static func fresh()->Dictionary:
 return {"version":1,"day":1,"hour":8.0,"health":100.0,"hunger":100.0,"thirst":100.0,"energy":100.0,"items":{"stone":0,"wood":0,"fiber":0,"berries":0,"meat":0,"fish":0,"blade":0,"axe":0,"fire":0,"shelter":0,"spear":0,"rod":0},"skills":{"craft":0,"build":0,"gather":0,"hunt":0,"fish":0},"flags":{"fire":false,"shelter":false},"pos":[-6.0,0.0,6.0]}
static func count(d:Dictionary,k:String)->int: return int(d.items.get(k,0))
static func gain(d:Dictionary,k:String,n:int)->void: d.items[k]=maxi(0,count(d,k)+n)
static func can_craft(d:Dictionary,id:String)->bool:
 if not RECIPES.has(id): return false
 for k in RECIPES[id].needs:
  if count(d,k)<RECIPES[id].needs[k]: return false
 return true
static func craft(d:Dictionary,id:String)->bool:
 if not can_craft(d,id): return false
 for k in RECIPES[id].needs: gain(d,k,-RECIPES[id].needs[k])
 gain(d,id,1)
 d.skills[RECIPES[id].skill]+=RECIPES[id].xp
 return true
static func eat(d:Dictionary,id:String)->bool:
 if id not in ["berries","meat","fish"] or count(d,id)==0: return false
 if id!="berries" and not d.flags.fire: return false
 gain(d,id,-1)
 d.hunger=minf(100,d.hunger+(16 if id=="berries" else 38))
 return true
static func tick(d:Dictionary,delta:float,moving:bool)->void:
 d.hour+=delta*.035
 if d.hour>=24: d.day+=1; d.hour-=24
 d.hunger=maxf(0,d.hunger-delta*.038)
 d.thirst=maxf(0,d.thirst-delta*.065)
 d.energy=maxf(0,d.energy-delta*(.085 if moving else .012))
 if d.hunger<=0 or d.thirst<=0: d.health=maxf(0,d.health-delta*.35)
 elif d.hunger>60 and d.thirst>60: d.health=minf(100,d.health+delta*.025)
static func save(d:Dictionary)->bool:
 var f=FileAccess.open(PATH+".tmp",FileAccess.WRITE)
 if f==null: return false
 f.store_string(JSON.stringify(d));f.close()
 return DirAccess.rename_absolute(PATH+".tmp",PATH)==OK
static func load_data()->Dictionary:
 if not FileAccess.file_exists(PATH): return fresh()
 var f=FileAccess.open(PATH,FileAccess.READ)
 if f==null:return fresh()
 var parsed=JSON.parse_string(f.get_as_text())
 if not parsed is Dictionary or parsed.get("version")!=1:return fresh()
 var d=fresh()
 for k in d:
  if parsed.has(k):
   if d[k] is Dictionary:
    if parsed[k] is Dictionary:
     for sub in d[k]:
      if parsed[k].has(sub) and typeof(parsed[k][sub]) in [TYPE_INT,TYPE_FLOAT,TYPE_BOOL]: d[k][sub]=parsed[k][sub]
   else:d[k]=parsed[k]
 return d
