extends RefCounted
const PREFIX="user://wagora-slot-"
static func load_slot(slot:int) -> Dictionary:
 if slot < 1 or slot > 10: return {}
 for suffix in [".json",".bak"]:
  var p=PREFIX+str(slot)+suffix
  if FileAccess.file_exists(p):
   var parsed=JSON.parse_string(FileAccess.get_file_as_string(p))
   if parsed is Dictionary and parsed.get("schema",0)==1:
    return parsed
 return {}
static func save(slot:int, state:Dictionary) -> bool:
 if slot < 1 or slot > 10: return false
 var p=PREFIX+str(slot)
 var f=FileAccess.open(p+".tmp",FileAccess.WRITE)
 if f==null:return false
 var payload=state.duplicate(true)
 payload["schema"]=1
 payload["saved_at"]=Time.get_unix_time_from_system()
 f.store_string(JSON.stringify(payload));f.flush();f.close()
 # Preserve the last known save until the replacement succeeds.
 if FileAccess.file_exists(p+".json"):
  if FileAccess.file_exists(p+".bak"):DirAccess.remove_absolute(p+".bak")
  if DirAccess.rename_absolute(p+".json",p+".bak")!=OK:return false
 return DirAccess.rename_absolute(p+".tmp",p+".json")==OK
static func latest() -> int:
 var best=0
 var stamp=0.0
 for i in range(1,11):
  var data=load_slot(i)
  if float(data.get("saved_at",0))>stamp:
   best=i;stamp=float(data.saved_at)
 return best
