extends RefCounted
## Approved render assets. Logical footprints, ownership and access remain with
## the construction and expedition owners.
const DATA=preload("res://assets/structures/anchors.json")
const Receiver=preload("res://assets/structures/receiver.gdshader")
const Ambient=preload("res://assets/terrain_m02/garden_ambient.gd")
const Portal=preload("res://assets/structures/portal.res")
static var _scenes := {}
static var _skins := {}

static func key(art:String)->String:
	return {"starter_bed":"bed","seed_archive":"archive","monster_studies":"study"}.get(art,art)

static func vector(values:Array)->Vector3:
	return Vector3(values[0],values[1],values[2])

static func asset_path(kind:String,file:String)->String:
	return "res://assets/structures/"+kind+"/"+file

static func mount(parent:Node3D,kind:String)->Node3D:
	kind=key(kind)
	if not _scenes.has(kind):
		_scenes[kind]=load(asset_path(kind,"model.glb"))
	var art:Node3D=_scenes[kind].instantiate()
	art.name="StructureArt"
	parent.add_child(art)
	for body in art.find_children("*","MeshInstance3D",true,false):
		for surface in body.mesh.get_surface_count():
			var base:Material=body.mesh.surface_get_material(surface)
			if not base is StandardMaterial3D or base.resource_name!=kind+"_Surface":continue
			if not _skins.has(kind):
				var skin:StandardMaterial3D=base.duplicate()
				var path=asset_path(kind,"pigment.png")
				if ResourceLoader.exists(path):
					skin.albedo_texture=load(path)
					var pack:Texture2D=load(asset_path(kind,"surface.png"))
					if skin.roughness_texture:skin.roughness_texture=pack
					if skin.metallic_texture:skin.metallic_texture=pack
				_skins[kind]=skin
			body.set_surface_override_material(surface,_skins[kind])
	return art

static func replace(parent:Node3D,kind:String)->Node3D:
	var previous=parent.get_node_or_null("StructureArt")
	if previous!=null:previous.free()
	return mount(parent,kind)

static func anchor(kind:String,name:String)->Vector3:
	return vector(DATA.data[kind].anchors[name])

static func pose(at:Vector2,yaw:float)->Transform3D:
	return Transform3D(Basis(Vector3.UP,-yaw),Vector3(at.x,0,at.y))

static func socket(kind:String,at:Vector2,yaw:float)->Vector3:
	return pose(at,yaw)*vector(DATA.data[kind].contact)

static func set_fan(owner:Node3D,weight:float)->void:
	for body in owner.find_children("*","MeshInstance3D",true,false):
		var idx:int=body.find_blend_shape_by_name("RootFlare")
		if idx>=0:body.set_blend_shape_value(idx,weight)

static func set_wet(owner:Node3D,wet:bool)->void:
	for body in owner.find_children("*","MeshInstance3D",true,false):
		for surface in body.mesh.get_surface_count():
			var mat:Material=body.mesh.surface_get_material(surface)
			if mat!=null and mat.resource_name=="DryLoam":
				body.set_surface_override_material(surface,load(asset_path("bed","watered.res")) if wet else null)
				return

static func soil_surface(owner:Node3D)->Dictionary:
	for body in owner.find_children("*","MeshInstance3D",true,false):
		for surface in body.mesh.get_surface_count():
			var base:Material=body.mesh.surface_get_material(surface)
			if base!=null and base.resource_name=="DryLoam":
				return {"body":body,"surface":surface,"dry":base,"current":body.get_active_material(surface)}
	return {}

static func is_wet(owner:Node3D)->bool:
	var soil:=soil_surface(owner)
	return not soil.is_empty() and soil.current==load(asset_path("bed","watered.res"))

static func fit_intake(owner:Node3D,shore:Vector2)->void:
	var art:Node3D=owner.get_node_or_null("StructureArt")
	if art==null:return
	var correction:=Vector3.ZERO
	var rotation:=0.0
	if shore.is_finite():
		var lip:=anchor("intake","Mouth")
		# Resolve against the placed base, not the imported art's temporary
		# growth scale. The mouth must never stretch as formation progresses.
		var q:=owner.to_local(Vector3(shore.x,0.0,shore.y))
		rotation=atan2(q.x,q.z)-atan2(lip.x,lip.z)
		correction=q-lip.rotated(Vector3.UP,rotation)
	for body in art.find_children("*","MeshInstance3D",true,false):
		for pair in [["ReachRight",correction.x],["ReachUp",correction.y],["ReachForward",correction.z],["SwivelCos",cos(rotation)-1.],["SwivelSin",sin(rotation)]]:
			var idx:int=body.find_blend_shape_by_name(pair[0])
			if idx>=0:body.set_blend_shape_value(idx,pair[1])

static func tint_preview(owner:Node3D,material:Material)->void:
	for body in owner.find_children("*","MeshInstance3D",true,false):
		body.material_override=material

static func release_receivers(owner:Node3D)->void:
	# Restore shared resources while the geometry is still alive. A
	# per-instance additive pass must never outlive its material owner.
	for body in owner.find_children("*","MeshInstance3D",true,false):
		for surface in body.mesh.get_surface_count():
			var current=body.get_surface_override_material(surface)
			if current==null or not current.next_pass is ShaderMaterial or current.next_pass.shader!=Receiver:continue
			var base:Material=body.mesh.surface_get_material(surface)
			var kind:=str(base.resource_name).trim_suffix("_Surface")
			body.set_surface_override_material(surface,_skins.get(kind,base))

static func receiver(owner:Node3D,kind:String,connection:Dictionary,values:Dictionary,moving:bool,opacity:float)->void:
	if connection.is_empty():return
	set_fan(owner,1.0 if connection.exposed else .4)
	for body in owner.find_children("*","MeshInstance3D",true,false):
		for surface in body.mesh.get_surface_count():
			var base:Material=body.mesh.surface_get_material(surface)
			if not base is StandardMaterial3D or base.resource_name!=kind+"_Surface":continue
			var current=body.get_surface_override_material(surface)
			if current==null:continue
			var accent:ShaderMaterial
			if current.next_pass is ShaderMaterial and current.next_pass.shader==Receiver:
				accent=current.next_pass
			else:
				var skin:StandardMaterial3D=current.duplicate()
				accent=ShaderMaterial.new()
				accent.shader=Receiver
				accent.set_shader_parameter("wood_mask",load(asset_path(kind,"mask.png")))
				accent.set_shader_parameter("pigment",skin.albedo_texture)
				skin.next_pass=accent
				body.set_surface_override_material(surface,skin)
			Ambient.configure(accent,"root",values)
			if not moving or values.get("heart.intensity",Ambient.CONTROLS["heart.intensity"][0])<=0.:
				accent.set_shader_parameter("intensity",0.)
			accent.set_shader_parameter("visibility",opacity)
			accent.set_shader_parameter("socket",connection.socket)
			accent.set_shader_parameter("arrival",connection.arrival)
			accent.set_shader_parameter("support_arrival",connection.get("support_arrival",-1.))
			accent.set_shader_parameter("reach",.78 if kind=="bed" else clampf(body.get_aabb().size.length()*.43,.75,1.75))

static func gate(parent:Node3D)->void:
	var dormant:=mount(parent,"wilds_gate")
	dormant.name="Weathered"
	var restored:=mount(parent,"garden_gate")
	restored.name="Restored"
	restored.hide()

static func set_gate(parent:Node3D,active:bool)->void:
	var weathered:Node3D=parent.get_node_or_null("Weathered")
	var restored:Node3D=parent.get_node_or_null("Restored")
	if weathered==null or restored==null:return
	var known=parent.has_meta("gate_active")
	var changed=not known or bool(parent.get_meta("gate_active"))!=active
	if not changed:return
	weathered.visible=not active
	restored.visible=active
	parent.set_meta("gate_active",active)
	if active and known:
		var light:=OmniLight3D.new()
		light.light_color=Color("#eaa751")
		light.light_energy=1.25
		light.omni_range=3.2
		light.position.y=1.4
		parent.add_child(light)
		var fade=parent.create_tween()
		fade.tween_property(light,"light_energy",0.,.75)
		fade.tween_callback(light.queue_free)
