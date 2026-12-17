extends RefCounted
## Shared bedding geometry, followed by the animated flower actors.
const Rules=preload("res://bloom_moves.gd")
static var petal_mesh:ArrayMesh
static var stem_mesh:CylinderMesh
static var root_material:StandardMaterial3D

static func material(tint:Color,glow:float=0.0,translucent:=false)->StandardMaterial3D:
	var result:=StandardMaterial3D.new();result.albedo_color=tint;result.roughness=.71
	if translucent:
		result.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;result.cull_mode=BaseMaterial3D.CULL_DISABLED
		result.vertex_color_use_as_albedo=true
	if glow>0.0:result.emission_enabled=true;result.emission=tint;result.emission_energy_multiplier=glow
	return result

static func petal_point(t:float,u:float)->Vector3:
	var envelope:float=pow(maxf(0.0,sin(PI*(t*.96+.02))),.70)
	var x:float=u*.45*envelope
	var y:float=sin(t*PI*.48)*.53-t*.19+absf(u)*absf(u)*.15*envelope+sin(t*11.0+u*2.4)*.025*envelope
	return Vector3(x,y,t)

static func petal_vertex(tool:SurfaceTool,t:float,u:float)->void:
	var hue:=Color("#544168").lerp(Color("#c5a8d7"),clampf(t*.80+(.20*(1.0-absf(u))),0.0,1.0))
	hue.a=lerpf(.91,.70,clampf((t-.68)*3.0+absf(u)*.15,0.0,1.0))
	tool.set_color(hue);tool.set_uv(Vector2(u*.5+.5,t));tool.add_vertex(petal_point(t,u))

static func resources()->void:
	if petal_mesh!=null:return
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var t:float=float(i)/10.0;var next:float=float(i+1)/10.0
		for j in 6:
			var u:float=-1.0+float(j)/3.0;var v:float=-1.0+float(j+1)/3.0
			petal_vertex(tool,t,u);petal_vertex(tool,t,v);petal_vertex(tool,next,v)
			petal_vertex(tool,t,u);petal_vertex(tool,next,v);petal_vertex(tool,next,u)
	tool.index();tool.generate_normals();petal_mesh=tool.commit()
	stem_mesh=CylinderMesh.new();stem_mesh.top_radius=.24;stem_mesh.bottom_radius=.38;stem_mesh.height=1.0;stem_mesh.radial_segments=12
	root_material=material(Color("#766675"))
	root_material.albedo_texture=preload("res://assets/enemies/orchard_walking_grove_Bark albedo.png")
	root_material.normal_enabled=true;root_material.normal_texture=preload("res://assets/enemies/orchard_walking_grove_Bark normal.png")
	root_material.uv1_scale=Vector3(1.0,1.4,1.0)

static func mesh(parent:Node3D,shape:Mesh,mat:Material,at:Vector3,scale_value:Vector3=Vector3.ONE)->MeshInstance3D:
	var result:=MeshInstance3D.new();result.mesh=shape;result.material_override=mat
	parent.add_child(result);result.position=at;result.scale=scale_value
	return result

const STAR := "res://assets/enemies/nameless_bloom/mourning_star.glb"
const GUARD := "res://assets/enemies/nameless_bloom/bed_guardian.glb"
const SILK := "res://assets/enemies/nameless_bloom/silk.gdshader"

static func make(guardian:bool)->Node3D:
	# Keep the packed scene shared for this encounter, without pinning both
	# full sets of morphs through the title/menu script graph.
	var source:PackedScene=load(GUARD if guardian else STAR)
	var plant:Node3D=source.instantiate()
	plant.set_meta("bloom_scene",source)
	var pigment:=ShaderMaterial.new()
	pigment.shader=load(SILK)
	var veil:=material(Color(1,1,1,.45),0.,true)
	var parts:Array[MeshInstance3D]=[]
	for surface:MeshInstance3D in plant.find_children("*","MeshInstance3D",true,false):
		parts.append(surface)
		surface.extra_cull_margin=1.2
		if surface.name.ends_with("_Seed"):
			surface.name="EnemyCore"
			surface.material_override=material(Color("#cca3ff"),.55)
		elif surface.name.ends_with("_Moonveil"):
			surface.material_override=veil
			surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			surface.material_override=pigment
	plant.set_meta("parts",parts)
	plant.set_meta("silk",pigment)
	plant.scale=Vector3.ONE*(.99 if guardian else .80)
	return plant

# All three surfaces were sampled at identical Blender frames. Blend in rest
# space so petals, hook and suspended seed keep their attachment throughout.
static func bend(model:Node3D,gather:float,recoil:float,answer:float,breath:float,enhanced:bool,closed:=0.)->void:
	var silk:ShaderMaterial=model.get_meta("silk")
	silk.set_shader_parameter("charge",maxf(gather,answer))
	silk.set_shader_parameter("restored",float(enhanced))
	var idle:float=breath*maxf(0.,1.-gather-recoil-answer-closed)
	for part:MeshInstance3D in model.get_meta("parts"):
		part.set_blend_shape_value(0,gather)
		part.set_blend_shape_value(1,recoil)
		part.set_blend_shape_value(2,answer)
		part.set_blend_shape_value(3,idle)
		if part.get_blend_shape_count()>4:part.set_blend_shape_value(4,closed)

static func pose(actor:Dictionary,cue:Dictionary,world_position:Vector3,world_offset:Vector3)->void:
	var model:Node3D=actor.model
	var mode:String=cue.get("mode","")
	var elapsed:float=cue.get("elapsed",0.)
	var total:=maxf(.001,float(cue.get("total",1.)))
	var progress:=clampf(elapsed/total,0.,1.)
	var enhanced:bool=int(actor.get("bloom_phase",Rules.OPENING))==Rules.FINAL
	var guardian:bool=int(actor.kind)==Rules.GUARDIAN_KIND
	var aim:=world_offset-world_position
	model.position=Vector3.ZERO
	model.rotation=Vector3(0,atan2(aim.z,-aim.x) if guardian else 0.,0)
	model.scale=Vector3.ONE*(.99 if guardian else .80)
	var gather:=0.
	var recoil:=0.
	var answer:=0.
	if mode in ["bloom_rings","bloom_petals"]:
		var beat:=total/(2.0 if mode=="bloom_petals" else float(Rules.RINGS.size()-1))
		var t:=fmod(elapsed,beat)
		gather=smoothstep(.28,beat,t)
		if elapsed>=beat:recoil=1.-smoothstep(0.,.36,t)
	elif mode=="bloom_restore":
		gather=smoothstep(0.,.85,progress)
	elif mode.begins_with("bloom_lane_") or mode=="bloom_cones":
		answer=smoothstep(0.,.95,progress)*(1.-smoothstep(total,total+.25,elapsed))
	elif mode=="bloom_recovery":
		recoil=1.-smoothstep(0.,.55,elapsed)
	bend(model,gather,recoil,answer,.5+.49*sin(float(actor.phase)*1.35),enhanced)
	var tint:StandardMaterial3D=actor.tint
	if int(actor.get("hit_until",0))<=preload("res://combat_clock.gd").now():
		tint.albedo_color=Color("#a1fbe3") if enhanced else Color("#9961ee")
	tint.emission_enabled=true
	tint.emission=Color("#75e8cd") if enhanced else Color("#8955df")
	tint.emission_energy_multiplier=.18+maxf(gather,answer)*.60

static func bud(model:Node3D,progress:float,enhanced:bool)->void:
	model.scale=Vector3.ONE*lerpf(.10,.99,smoothstep(0.,.85,progress))
	model.rotation.y=atan2(-model.position.z,model.position.x)
	bend(model,0.,0.,0.,0.,enhanced,1.-smoothstep(.30,1.,progress))
