extends PanelContainer
const Items=preload("res://item_catalog.gd")
const Grafts=preload("res://expedition_grafts.gd")
const UI=preload("res://root_ui.gd")
const STORAGE_NAMES := {"stash":"Personal stash","shared":"Shared Garden","carry":"Backpack","pouch":"Safe pouch"}
const QUICK_TAG_WIDTH := 228.0
const QUICK_TAG_INK := Color("#f4e5ce")
const QUICK_TAG_MUTED := Color("#d7bda6")
var view: Control
var entry: Dictionary={}
var bucket: String=""
var texture: Texture2D
var selected := false
func setup(owner_view: Control,value: Dictionary,source: String,dimension: int=64) -> void:
 view=owner_view;entry=value;bucket=source
 custom_minimum_size=Vector2(dimension,dimension)
 mouse_filter=Control.MOUSE_FILTER_STOP
 focus_mode=Control.FOCUS_NONE if entry.is_empty() else Control.FOCUS_ALL
 focus_entered.connect(func():
  if not entry.is_empty():view.select_entry(entry)
  queue_redraw())
 focus_exited.connect(queue_redraw)
 var style:=StyleBoxFlat.new();style.bg_color=Color("#152016");style.set_corner_radius_all(3);style.set_border_width_all(2)
 style.border_color=Items.color(str(entry.item)) if not entry.is_empty() else Color("#43543c")
 add_theme_stylebox_override("panel",style)
 if not entry.is_empty():
  var definition:=Items.get_item(str(entry.item))
  tooltip_text=str(definition.get("name",""))
  var icon:=str(definition.get("icon",""))
  if not icon.is_empty() and ResourceLoader.exists(icon): texture=load(icon)
 queue_redraw()
func _make_custom_tooltip(text: String) -> Control:
 var definition:=Items.get_item(str(entry.get("item","")))
 var width:=get_viewport_rect().size.x
 if definition.is_empty():
  return UI.item_tooltip(text,width)
 var rarity_color:=Items.color(str(definition.id))
 var box:=PanelContainer.new()
 box.name="ItemQuickTag"
 var wild: bool=bucket in ["carry","pouch"] or (bucket=="equipment" and bool(view.state.get("wild",false)))
 var background:=Color("#211f18") if wild else Color("#281c17")
 var frame:=UI.flat_style(background,rarity_color.darkened(.23),1,6,7)
 frame.set_border_width(SIDE_TOP,2)
 box.add_theme_stylebox_override("panel",frame)
 var content:=VBoxContainer.new()
 content.custom_minimum_size.x=minf(QUICK_TAG_WIDTH,maxf(1.0,width-44.0))
 content.add_theme_constant_override("separation",4)
 box.add_child(content)

 var category:=str(definition.category)
 var kind: String={"plant_part":"Plant part","monster_part":"Trophy"}.get(category,category.capitalize())
 _quick_line(content,"QuickTagName",str(definition.name),18,QUICK_TAG_INK)
 _quick_line(content,"QuickTagKind","%s · %s"%[definition.rarity,kind],12,rarity_color.lightened(.2))
 var source: String=STORAGE_NAMES.get(bucket,text)
 _quick_line(content,"QuickTagSource",source,12,QUICK_TAG_MUTED)
 if bucket!="equipment":
  var amount:=int(entry.quantity)
  var available:=clampi(int(entry.get("free",amount)),0,amount)
  var stock:="%d available"%available if bucket in ["stash","shared"] else "%d in stack"%amount
  if available<amount:stock+=" · %d reserved"%(amount-available)
  _quick_line(content,"QuickTagStock",stock,13,QUICK_TAG_INK)
 if category in ["plant_part","monster_part"]:
  if not definition.tags.is_empty():
   _quick_line(content,"QuickTagAttributes","Attributes · "+display_tags(definition.tags),13,QUICK_TAG_INK)
  if not str(definition.get("source_name", "")).is_empty():
   _quick_line(content,"QuickTagMonsterSource","From "+str(definition.source_name),12,QUICK_TAG_MUTED)
  elif not definition.monster_tags.is_empty():
   _quick_line(content,"QuickTagMonsterTags","Monster tags · "+display_tags(definition.monster_tags),12,QUICK_TAG_MUTED)
 if bucket!="equipment":
  var use_hint: String={
   "plant_part":"Fits Core, Form or Catalyst.",
   "monster_part":"Spend at a Wilds Grafting Altar.",
   "seed":"Plant in an empty Garden bed."
  }.get(category,"")
  if category=="monster_part":
   var graft := Grafts.adaptation_for_item(str(definition.id))
   if not graft.is_empty():
    use_hint="Grafting Altar · "+str(graft.name)
  if category=="seed" and "unidentified" in definition.tags:
   use_hint="Identify at the Garden altar."
  if not use_hint.is_empty():
   _quick_line(content,"QuickTagUse",use_hint,12,QUICK_TAG_MUTED)
 return box

func _quick_line(parent: VBoxContainer, node_name: String, text: String, font_size: int, color: Color) -> void:
 var line:=UI.label(parent,font_size,color)
 line.name=node_name
 # Give the label its wrap width before Godot measures the detached tooltip.
 line.size.x=parent.custom_minimum_size.x
 line.text=text
 line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

static func display_tags(tags: Array) -> String:
 return " · ".join(tags.map(func(tag):return str(tag).capitalize()))
func set_selected(value: bool) -> void:
 selected=value;queue_redraw()
func _draw() -> void:
 if entry.is_empty():
  draw_string(ThemeDB.fallback_font,Vector2(size.x/2-5,size.y/2+5),"+" if bucket=="pouch" else "",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#66735a"));return
 var id:=str(entry.item);var definition:=Items.get_item(id);var color:=Items.color(id)
 var middle:=Vector2(size.x/2,size.y/2-3)
 if texture!=null: draw_texture_rect(texture,Rect2(middle-Vector2(22,22),Vector2(44,44)),false)
 elif definition.category=="monster_part":
  for i in 3:
   var start:=middle+Vector2(-13+i*10,12)
   var points:=PackedVector2Array([start,start+Vector2(-2,-12),start+Vector2(6,-25)])
   draw_polyline(points,color,4,true)
 else:
  draw_set_transform(middle,-.25,Vector2(.7,1))
  draw_circle(Vector2.ZERO,15,color.darkened(.2));draw_arc(Vector2.ZERO,13,-PI/2,PI/2,16,color,2,true)
  draw_set_transform(Vector2.ZERO)
  if id=="unidentified_seed": draw_string(ThemeDB.fallback_font,middle+Vector2(-4,5),"?",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#132014"))
 var marker: String="Shared" if bucket=="shared" else "Personal" if bucket=="stash" else "Trophy" if definition.category=="monster_part" else "Seed" if definition.category=="seed" else "Part"
 if bucket!="equipment":draw_string(ThemeDB.fallback_font,Vector2(4,12),marker,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("#ddd8bd"))
 var reserved:=int(entry.quantity)-int(entry.get("free",entry.quantity))
 if reserved>0:
  draw_string_outline(ThemeDB.fallback_font,Vector2(4,size.y-5),"R%d"%reserved,HORIZONTAL_ALIGNMENT_LEFT,-1,10,3,Color.BLACK)
  draw_string(ThemeDB.fallback_font,Vector2(4,size.y-5),"R%d"%reserved,HORIZONTAL_ALIGNMENT_LEFT,-1,10,UI.ACCENT)
 var text:=str(entry.quantity)
 var width:=ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
 draw_string_outline(ThemeDB.fallback_font,Vector2(size.x-width-5,size.y-5),text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,3,Color.BLACK)
 draw_string(ThemeDB.fallback_font,Vector2(size.x-width-5,size.y-5),text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#eee7cb"))
 if selected or has_focus():draw_rect(Rect2(Vector2(1,1),size-Vector2(2,2)),UI.ACCENT,false,3.0)
func _gui_input(event: InputEvent) -> void:
 if entry.is_empty(): return
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  grab_focus();view.select_entry(entry)
 elif event.is_action_pressed("ui_accept"):
  view.select_entry(entry);accept_event()
func _get_drag_data(_at: Vector2):
 if entry.is_empty() or bucket=="equipment": return null
 var data:=drag_payload()
 if int(data.quantity)<=0:return null
 var label:=Label.new();label.text="%s × %d"%[Items.get_item(str(entry.item)).name,int(data.quantity)]
 label.add_theme_color_override("font_color",Items.color(str(entry.item)))
 set_drag_preview(label)
 return data
func drag_payload() -> Dictionary:
 var free:=int(entry.get("free",entry.get("quantity",0)))
 return {"type":"garden_item_stack","source":bucket,"item":entry.get("item",""),"quantity":mini(1,free) if Input.is_key_pressed(KEY_SHIFT) else free,"key":entry.get("key","")}
func _can_drop_data(_at: Vector2,data) -> bool:
 return view.can_accept(bucket,data)
func _drop_data(_at: Vector2,data) -> void:
 view.move_stack(bucket,data,str(entry.get("key","")))
