extends VBoxContainer
## Live controls generated from the uniforms of the selected shader's
## materials: sliders for ranged floats, number boxes, checkboxes and colour
## pickers. Any shader gets its controls without extra code; add
## `hint_range(min, max)` to a float uniform to get a slider. Edits change
## only the lab's private material copies, never the style's .tres.
signal changed
## Uniforms with this prefix are filled by the lab from each original
## material and are not shown.
const MATERIAL_PREFIX:="material_"
## Uniforms with this prefix are set by the lab itself (e.g. lab_pixel_size)
## and are not shown.
const LAB_PREFIX:="lab_"
var sections:Array[Dictionary]=[]
## "Section title/uniform" -> the Control editing it.
var controls:Dictionary={}

## `entries`: {title, key, material, post}. `extras`: whole-number lab
## settings that are not uniforms, {title, key, name, value, min, max, apply};
## they copy as `name = value` lines for the shader style's .tres. `key` names
## the section in presets (look_lab_presets.gd) and defaults to the title.
func show_materials(entries:Array,extras:Array=[])->void:
	for child in get_children():remove_child(child);child.queue_free()
	sections.clear();controls.clear()
	var title:=Label.new();title.text="Shader settings";add_child(title)
	for extra in extras:
		var header:=Label.new();header.text=extra.title;header.add_theme_color_override("font_color",Color("#c9d79a"));add_child(header)
		var grid:=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",8);add_child(grid)
		var values:Dictionary={extra.name:int(extra.value)}
		var apply:Callable=extra.apply
		var box:=_number(float(extra.value),1.,func(number):values[extra.name]=int(number);apply.call(int(number));changed.emit())
		box.min_value=float(extra.min);box.max_value=float(extra.max);box.allow_greater=false;box.allow_lesser=false;box.value=float(extra.value)
		var label:=Label.new();label.text=str(extra.name).capitalize();grid.add_child(label);grid.add_child(box)
		controls[extra.title+"/"+extra.name]=box
		sections.append({"title":extra.title,"key":extra.get("key",extra.title),"values":values,"names":PackedStringArray([extra.name]),"apply":apply})
	if entries.is_empty() and extras.is_empty():
		var empty:=Label.new();empty.text="The selected shader has no adjustable shader materials.";empty.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(empty)
		return
	for entry in entries:
		var material:ShaderMaterial=entry.material
		var header:=Label.new();header.text="%s · %s"%[entry.title,material.shader.resource_path.get_file()];header.add_theme_color_override("font_color",Color("#c9d79a"));add_child(header)
		var grid:=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",8);add_child(grid)
		var names:PackedStringArray=[]
		for uniform in material.shader.get_shader_uniform_list(true):
			if int(uniform.usage)&(PROPERTY_USAGE_GROUP|PROPERTY_USAGE_SUBGROUP):
				var group:=Label.new();group.text=str(uniform.name).capitalize();group.modulate=Color(1,1,1,.65);grid.add_child(group);grid.add_child(Control.new())
				continue
			var name:String=uniform.name
			if name.begins_with(MATERIAL_PREFIX) or name.begins_with(LAB_PREFIX):continue # Filled by the lab.
			var control:=_control_for(uniform,value_of(material,name),func(value):material.set_shader_parameter(name,value);changed.emit())
			if control==null:continue
			var label:=Label.new();label.text=name.capitalize();grid.add_child(label);grid.add_child(control)
			controls[entry.title+"/"+name]=control;names.append(name)
		sections.append({"title":entry.title,"key":entry.get("key",entry.title),"material":material,"names":names,"post":entry.get("post",false)})

static func value_of(material:ShaderMaterial,name:String)->Variant:
	var value:Variant=material.get_shader_parameter(name)
	return value if value!=null else RenderingServer.shader_get_parameter_default(material.shader.get_rid(),name)

## Text to paste into the style's .tres: shader_parameter lines for a
## material, or a post_parameters dictionary for the post-process.
func export_text()->String:
	var lines:PackedStringArray=[]
	for section in sections:
		if section.has("values"):
			lines.append("# "+section.title)
			for name in section.names:lines.append("%s = %s"%[name,var_to_str(section.values[name])])
			continue
		var material:ShaderMaterial=section.material
		lines.append("# %s (%s)"%[section.title,material.shader.resource_path])
		if section.post:
			var values:Dictionary={}
			for name in section.names:values[name]=value_of(material,name)
			lines.append("post_parameters = "+var_to_str(values))
		else:
			for name in section.names:lines.append("shader_parameter/%s = %s"%[name,var_to_str(value_of(material,name))])
	return "\n".join(lines)

func _control_for(uniform:Dictionary,value:Variant,apply:Callable)->Control:
	var ranged:=int(uniform.hint)==PROPERTY_HINT_RANGE and str(uniform.hint_string).split(",").size()>=2
	var bounds:=str(uniform.hint_string).split(",")
	match int(uniform.type):
		TYPE_FLOAT:
			if not ranged:return _number(float(value if value!=null else 0.),.01,apply)
			var row:=HBoxContainer.new();row.custom_minimum_size.x=190.
			var slider:=HSlider.new();slider.min_value=float(bounds[0]);slider.max_value=float(bounds[1])
			slider.step=float(bounds[2]) if bounds.size()>2 else (slider.max_value-slider.min_value)/200.
			slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL;slider.focus_mode=Control.FOCUS_NONE;slider.value=float(value if value!=null else slider.min_value)
			var shown:=Label.new();shown.custom_minimum_size.x=44.;shown.text="%.2f"%slider.value
			slider.value_changed.connect(func(number):shown.text="%.2f"%number;apply.call(number))
			row.add_child(slider);row.add_child(shown)
			return row
		TYPE_INT:
			var box:=_number(float(value if value!=null else 0),1.,func(number):apply.call(int(number)))
			if ranged:box.min_value=float(bounds[0]);box.max_value=float(bounds[1]);box.allow_greater=false;box.allow_lesser=false
			return box
		TYPE_BOOL:
			var check:=CheckBox.new();check.button_pressed=value is bool and value;check.focus_mode=Control.FOCUS_NONE;check.toggled.connect(apply)
			return check
		TYPE_COLOR:
			var picker:=ColorPickerButton.new();picker.color=value if value is Color else Color.WHITE;picker.custom_minimum_size=Vector2(90,24);picker.focus_mode=Control.FOCUS_NONE
			picker.color_changed.connect(apply)
			return picker
		TYPE_VECTOR2,TYPE_VECTOR3,TYPE_VECTOR4:
			var size:int={TYPE_VECTOR2:2,TYPE_VECTOR3:3,TYPE_VECTOR4:4}[int(uniform.type)]
			var start:Array=[0.,0.,0.,0.]
			if value!=null:
				for i in size:start[i]=float(value[i])
			# Stacked so the panel stays narrow.
			var row:=VBoxContainer.new();var boxes:Array[SpinBox]=[]
			for i in size:
				var box:=_number(start[i],.01,func(_number):apply.call(_vector(boxes)))
				box.prefix="xyzw"[i];boxes.append(box);row.add_child(box)
			return row
	return null # Textures and matrices stay in the .tres.

func _number(value:float,step:float,apply:Callable)->SpinBox:
	var box:=SpinBox.new();box.step=step;box.allow_greater=true;box.allow_lesser=true;box.min_value=-1000.;box.max_value=1000.;box.value=value
	box.custom_minimum_size.x=90.;box.value_changed.connect(apply)
	return box

static func _vector(boxes:Array[SpinBox])->Variant:
	var v:=boxes.map(func(box):return box.value)
	match v.size():
		2:return Vector2(v[0],v[1])
		3:return Vector3(v[0],v[1],v[2])
	return Vector4(v[0],v[1],v[2],v[3])
