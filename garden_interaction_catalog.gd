extends RefCounted
# The location hierarchy is content; cross-system dependencies live in test_map.json.
const ZONES: Array=[
 {"id":"sanctuary","parent":"","requires":[]},
 {"id":"sheltered_spring","parent":"sanctuary","requires":["clearing_1","irrigation"],
  "footprint":Rect2(2.1,-3.0,6.5,7.2),
  "water_access":true,
  "ambience":{"family":"moth","count":8,"range":11.0}},
 {"id":"cultivation_terrace","parent":"sanctuary","requires":[],
  "name":"The cultivation terrace opens","footprint":Rect2(-8.6,-7.3,4.8,3.6),"reveal":{"position":Vector3(-7,0,-5.5)}}
]
static func requirements(entry: Dictionary) -> Array:
 var result: Array=entry.get("requires",[]).duplicate();var parent: String=entry.get("parent","");var seen: Array=[]
 while not parent.is_empty() and not seen.has(parent):
  seen.append(parent)
  var found:=false
  for zone in ZONES:
   if zone.id==parent:
    result.append_array(zone.get("requires",[]));parent=zone.get("parent","");found=true;break
  if not found:break
 return result
static func errors(zones: Array=ZONES) -> Array[String]:
 var result: Array[String]=[];var ids: Dictionary={};var parents: Dictionary={}
 for zone in zones:
  var id: String=zone.get("id","")
  if id.is_empty() or ids.has(id):result.append("Duplicate/empty Garden zone: "+id)
  ids[id]=true;parents[id]=str(zone.get("parent",""))
 for id in parents:
  var visited: Array=[id];var parent: String=parents[id]
  while not parent.is_empty():
   if not parents.has(parent):result.append("Unknown parent: "+parent);break
   if visited.has(parent):result.append("Cyclic Garden hierarchy: "+id);break
   visited.append(parent);parent=parents[parent]
 for zone in zones:
  if zone.has("ambience"):
   if zone.ambience.get("family","")!="moth" or not zone.ambience.get("count") is int or int(zone.ambience.count)<1 or int(zone.ambience.count)>8:result.append("Invalid ambient family/budget: "+str(zone.id))
  for tech in zone.get("requires",[]):
   if preload("res://heart_catalog.gd").get_node(str(tech)).is_empty():result.append("Unknown zone technology: "+str(tech))
 return result
