extends RefCounted
## The supplied GLB is a visual motion prototype, not a physics or hit owner.
const Rules=preload("res://orchard_moves.gd")
const Motion=preload("res://orchard_motion.gd")
const Clock=preload("res://combat_clock.gd")
const BARK=preload("res://assets/enemies/orchard_walking_grove_Bark albedo.png")
static var crown:ArrayMesh

static func make()->Node3D:
	return Motion.make()

static func pose(actor:Dictionary,cue:Dictionary,world_position:Vector3,world_offset:Vector3,delta:float)->void:
	Motion.pose(actor,cue,world_position,world_offset,delta)

static func angle_to(direction:Vector3)->float:
	return atan2(direction.x,direction.z)

## One shared mesh. UV2.x identifies the seven hooked fingers, fixed root
## socket (2) and exposed sap (3). Only the shader parameters are per actor.
static func tendril_mesh()->ArrayMesh:
	if crown!=null:return crown
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_uv2(Vector2(2,0))
	for i in 5:
		var k:=float(i-2)
		var x:=k*.27
		Motion.Earth.root_tube(tool,[Vector3(k*.69,-.25,-2.59),Vector3(k*.48,.23,-1.85),Vector3(x,.14,-1.05),Vector3(x*.48,.43,-.26),Vector3(x*.36,.47,.13)],[.035,.19,.25,.31,.17],k*.37)
	for i in 9:
		var angle:=TAU*i/9.
		var axis:=Vector3(sin(angle),0,cos(angle))
		var side:=axis.cross(Vector3.UP)
		Motion.Earth.root_tube(tool,[axis*.89-Vector3.UP*.18,axis*.57+Vector3.UP*.18,axis*.32+side*.21+Vector3.UP*.56,axis*.45+side*.18+Vector3.UP*(.75+.21*sin(4.*i))],[.05,.19,.18,.014],i*.36)
	tool.set_uv2(Vector2(3,0))
	for i in 5:
		var angle:=TAU*i/5.
		var axis:=Vector3(sin(angle),0,cos(angle))
		Motion.Earth.root_tube(tool,[axis*.46+Vector3.UP*.2,axis*.51+Vector3.UP*.38,axis*.33+Vector3.UP*.73],[.031,.092,.01],.2)
	for i in 7:
		var lane:=(i-3)/3.
		tool.set_uv2(Vector2(lane,0))
		var path:Array[Vector3]=[]
		var widths:Array[float]=[]
		for j in 23:
			var u:=j/22.
			path.append(Vector3(0,0,Rules.WALL_REACH*u))
			widths.append((.22+.042*cos(PI*(i+1)))*pow(1.-u,.71)+.009)
		Motion.Earth.root_tube(tool,path,widths,i*.371)
		for j in 3:
			var side:=1. if (i+j)%2==0 else -1.
			if absf(lane)>.99:side=-signf(lane)
			var start:=path[6+j*5+posmod(i+2*j,3)]
			var length:=.49+.14*sin(i+j*3.1)
			var hook:Array[Vector3]=[]
			var taper:Array[float]=[]
			for k in 7:
				var t:=k/6.
				hook.append(start+Vector3(side*sin(t*1.96)*length*.68,.17*sin(t*2.95),t*t*length))
				taper.append(.089*(1.-t)+.004)
			Motion.Earth.root_tube(tool,hook,taper,lane)
	tool.index()
	crown=tool.commit()
	crown.custom_aabb=AABB(Vector3(-6,-2,-6),Vector3(12,7,12))
	return crown

static func make_wall()->MeshInstance3D:
	var model:=MeshInstance3D.new()
	model.name="OrchardWallTendril"
	model.mesh=tendril_mesh()
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://assets/shaders/orchard_lash.gdshader")
	finish.set_shader_parameter("bark",BARK)
	finish.set_shader_parameter("reach",Rules.WALL_REACH)
	finish.set_shader_parameter("half_span",Rules.WALL_SPAN*.5)
	model.material_override=finish
	Motion.Earth.surface(model)
	return model

static func set_anchor(model:MeshInstance3D,at:Vector3)->void:
	model.rotation=Vector3(0,angle_to(-at),0)
	model.material_override.set_shader_parameter("sway",fposmod(Clock.now()*.002+at.x*.54+at.z*.31,TAU))

static func pose_wall(actor:Dictionary,cue:Dictionary,world_position:Vector3,world_offset:Vector3,_delta:float)->void:
	var model:MeshInstance3D=actor.model
	var at:=world_position-world_offset
	set_anchor(model,at)
	# This actor shares the small scout mount. The lash is authored in
	# metres just like the warning and the buds on the ground.
	var mount:=model.get_parent_node_3d()
	model.scale=Vector3.ONE/mount.scale if mount!=null else Vector3.ONE
	var finish:ShaderMaterial=model.material_override
	var beat:=1.
	match cue.get("mode",""):
		"orchard_wall":beat=-float(cue.remaining)
		"orchard_wall_recover":beat=float(cue.elapsed)
	var ray:=Vector3(cue.get("target",Vector3.ZERO))-at
	var turn:=(-at).signed_angle_to(ray,Vector3.UP) if beat<1. else 0.
	finish.set_shader_parameter("turn",turn)
	var soil:MeshInstance3D=model.get_node("LoosenedEarth")
	soil.visible=beat>=0. and beat<.40
	if soil.visible:
		soil.rotation.y=turn
		var mesh:ImmediateMesh=soil.mesh
		mesh.clear_surfaces()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 42:
			var angle:=Rules.WALL_SPAN*(i/41.-.5)
			var axis:=Vector3(sin(angle),0.,cos(angle))
			var p:=minf(1.,beat*(3.1+.6*sin(i*2.8)))
			var distance:=Rules.WALL_REACH*(.72+.18*sin(i*2.1)+.08*p)
			var point:=axis*distance+Vector3.UP*(.085+sin(PI*p)*(.49+.21*cos(i*2.6)))
			Motion.Earth.clod(mesh,point,axis,(.117+.03*cos(i))*(1.-p),Color("#966849"))
		mesh.surface_end()
	finish.set_shader_parameter("beat",beat)
	finish.set_shader_parameter("bruised",clampf((int(actor.get("hit_until",0))-Clock.now())/115.,0.,1.))
