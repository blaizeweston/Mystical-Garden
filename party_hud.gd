extends Control

const Session = preload("res://network_session.gd")
# Compact cosmetic view of authoritative public player state. No input capture.
const Classes=preload("res://class_catalog.gd")
const PlayerVitals = preload("res://player_vitals.gd")
const PlayerLifecycle = preload("res://player_lifecycle.gd")
const ROW_SIZE:=Vector2(184,44)
const VOTING_ROW_HEIGHT:=58.0
const SPACING:=5.0
var rows: Array=[]
var row_height:=ROW_SIZE.y
var loadout_left:=INF
var panel_style: StyleBoxFlat
var palettes: Dictionary={}
var panels: Dictionary={}

static func members(players: Dictionary,local_id: int,travel_members: Array=[]) -> Array:
 var result: Array=[]
 if players.size()<2:return result
 var votes: Dictionary={}
 for voter in travel_members:
  if voter.has("id"): votes[voter.id]=voter.ready
 for id in players:
  if int(id)==local_id and not votes.has(id):continue
  var p: Dictionary=players[id]
  if not Session.ready_for(p,true) or Session.rejecting_for(p):continue
  var profile: Dictionary=p.get("character",{})
  var appearance=profile.get("appearance",p.get("appearance",[]))
  var display_name: String=str(profile.get("name",p.get("display_name","Wanderer"))).replace("\n"," ").replace("\r"," ").replace("\t"," ")
  var hp := PlayerVitals.current_hp(p)
  var row: Dictionary={"id":int(id),"slot":int(Session.slot_for(p,id)),"name":display_name,"hp":maxf(0,hp),"max_hp":maxi(1,PlayerVitals.maximum_hp(p)),"lost_health":int(p.get("lost_health",0)),"fallen":PlayerLifecycle.fallen(p) or hp<=0,"appearance":Array(appearance)}
  var class_id:=clampi(int(p.get("frame",0)),0,Classes.DEFINITIONS.size()-1)
  row.class_id=Classes.DEFINITIONS[class_id].id
  row.class_name=Classes.DEFINITIONS[class_id].name
  if votes.has(id):
   row.ready=votes[id]
   row.local=int(id)==local_id
  result.append(row)
 result.sort_custom(func(a,b):return a.slot<b.slot if a.slot!=b.slot else a.id<b.id)
 return result
func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE;position=Vector2(20,77)
 palettes=load("res://ui/gameplay/wilds_gate_art.gd").PALETTES
 panel_style=StyleBoxFlat.new();panel_style.bg_color=Color("#142019c9");panel_style.border_color=Color("#697853");panel_style.set_border_width_all(1);panel_style.set_corner_radius_all(6)
func update_party(party: Array,wild: bool) -> void:
 rows=party
 var voting:=rows.any(func(row):return row.has("ready"))
 var beside_workbench:=voting and is_finite(loadout_left)
 var width:=clampf(loadout_left-position.x-4.0,0.0,ROW_SIZE.x) if beside_workbench else ROW_SIZE.x
 visible=not rows.is_empty() and (wild or voting) and width>16
 z_index=1 if beside_workbench else 0
 row_height=VOTING_ROW_HEIGHT if voting and width==ROW_SIZE.x else ROW_SIZE.y
 size=Vector2(width,rows.size()*(row_height+SPACING))
 queue_redraw()
func _panel(class_id: String) -> StyleBoxFlat:
 if not panels.has(class_id):
  var colors: Dictionary=palettes[class_id]
  var style:=panel_style.duplicate() as StyleBoxFlat
  style.bg_color=colors.ground.lerp(Color("#151719"),.55)
  style.border_color=colors.line
  panels[class_id]=style
 return panels[class_id]

func _draw() -> void:
 if panel_style==null or rows.is_empty():return
 var font:=ThemeDB.fallback_font
 var compact:=size.x<ROW_SIZE.x
 for i in rows.size():
  var row: Dictionary=rows[i]
  var at:=Vector2(0,i*(row_height+SPACING))
  var class_id:=str(row.get("class_id","warden"))
  var colors: Dictionary=palettes[class_id]
  var ink: Color=colors.ink if class_id!="oracle" else Color("#ffe5bc")
  draw_style_box(_panel(class_id),Rect2(at,Vector2(size.x,row_height)))
  var display_name: String="You · "+str(row.name) if row.get("local",false) else row.name
  var vitals: String="Fallen" if row.fallen else "%d / %d"%[int(row.hp),row.max_hp]
  var vitals_width:=font.get_string_size(vitals,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
  var name_width:=maxf(1,size.x-16-vitals_width-5) if not compact else maxf(1,size.x-16)
  while font.get_string_size(display_name,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x>name_width and display_name.length()>1:
   display_name=display_name.left(display_name.length()-2)+"…"
  draw_string(font,at+Vector2(8,15),display_name,HORIZONTAL_ALIGNMENT_LEFT,int(name_width),12,ink)
  if not compact:
   draw_string(font,at+Vector2(size.x-8-vitals_width,15),vitals,HORIZONTAL_ALIGNMENT_LEFT,-1,11,ink)
   draw_string(font,at+Vector2(8,29),row.get("class_name",""),HORIZONTAL_ALIGNMENT_LEFT,int(size.x-16),10,ink.lerp(Color("#aaa9ab"),.55))
  elif not row.has("ready"):
   draw_string(font,at+Vector2(8,30),vitals,HORIZONTAL_ALIGNMENT_LEFT,int(size.x-16),11,ink)
  if row.has("ready"):
   var status: String="Ready" if row.ready else "Not ready"
   draw_string(font,at+Vector2(8,30 if compact else 44),status,HORIZONTAL_ALIGNMENT_LEFT,int(size.x-16),11,Color("#b6e59b") if row.ready else Color("#e0c49b"))
  var track:=Rect2(at+Vector2(8,row_height-8),Vector2(maxf(0,size.x-16),4))
  draw_rect(track,Color("#38282c"))
  var cap:=maxi(1,int(row.max_hp)+int(row.get("lost_health",0)))
  track.size.x*=0.0 if row.fallen else clampf(float(row.hp)/cap,0.0,1.0)
  draw_rect(track,Color("#b86067"))
