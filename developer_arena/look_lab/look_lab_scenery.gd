extends RefCounted
## Backdrop scenery for the Look Lab, so each look can be judged on more than
## units: a row of the game's Wilds trees behind the arena and a winding river
## with muddy banks, stones and ferns down the left side. Presentation only:
## nothing here collides, blocks movement or joins the shared simulation.
const MODELS:="res://assets/terrain_m02/revised/models/%s.glb"
## [model, position, turn, scale]. Trees stand behind the arena (far from the
## gameplay camera), so they frame the scene without hiding the units.
const BACKDROP:=[["tree_a",Vector3(-6.5,0,-10.),.3,5.],["tree_c",Vector3(.5,0,-11.5),2.1,5.6],["tree_d",Vector3(6.5,0,-10.),-.8,4.8],
	["tree_b",Vector3(11.5,0,-8.),1.2,4.2],["tree_a",Vector3(-2.5,0,-8.6),-1.9,3.6],["sapling_a",Vector3(3.6,0,-8.2),.6,2.4],
	["shrub_c",Vector3(-4.2,0,-7.4),.2,1.6],["thicket",Vector3(10.,0,-11.),.9,1.6],["tree_d",Vector3(-14.5,0,-5.),2.6,5.2],["tree_b",Vector3(-15.,0,3.5),-.4,4.4]]
## Along the river's banks.
const BANKS:=[["rock_a",Vector3(-8.1,0,-2.8),.4,.8],["rock_b",Vector3(-12.6,0,1.6),1.9,.9],["fern_e",Vector3(-8.4,0,4.2),.8,1.1],
	["fern_e",Vector3(-13.2,0,-4.6),-1.3,1.],["log",Vector3(-8.,0,7.4),.35,.7],["rock_c",Vector3(-8.6,0,.9),2.7,.5]]
const RIVER_X:=-10.4
const RIVER_WIDTH:=2.1
const BANK_WIDTH:=3.
const RIVER_LENGTH:=36.
const WATER_COLOUR:=Color(.13,.25,.25)
const MUD_COLOUR:=Color(.17,.15,.11)

## The river's centre line at depth `z`.
static func river_x(z:float)->float:
	return RIVER_X+.9*sin(z*.33)+.35*sin(z*.81+1.3)

## Adds the backdrop under `parent` and returns its root nodes, which the cast
## lists as props so every look draws over them.
static func build(parent:Node3D)->Array[Node3D]:
	var result:Array[Node3D]=[]
	for entry in BACKDROP+BANKS:
		var model:Node3D=load(MODELS%entry[0]).instantiate()
		model.name="Scenery_"+str(entry[0]);model.position=entry[1];model.rotation.y=entry[2];model.scale=Vector3.ONE*float(entry[3])
		parent.add_child(model);result.append(model)
	var mud:=StandardMaterial3D.new();mud.albedo_color=MUD_COLOUR;mud.roughness=.75;mud.cull_mode=BaseMaterial3D.CULL_DISABLED
	var bank:=_strip("RiverBank",BANK_WIDTH,.004,mud);parent.add_child(bank);result.append(bank)
	var water:=StandardMaterial3D.new();water.resource_name="LookLabRiver"
	water.albedo_color=WATER_COLOUR;water.roughness=.08;water.metallic_specular=.9;water.cull_mode=BaseMaterial3D.CULL_DISABLED
	var ripples:=NoiseTexture2D.new();ripples.seamless=true;ripples.as_normal_map=true;ripples.bump_strength=6.;ripples.width=256;ripples.height=256
	var noise:=FastNoiseLite.new();noise.frequency=.03;noise.seed=7;ripples.noise=noise
	water.normal_enabled=true;water.normal_texture=ripples;water.normal_scale=.45;water.uv1_scale=Vector3(1.,9.,1.)
	var river:=_strip("River",RIVER_WIDTH,.02,water);parent.add_child(river);result.append(river)
	return result

## Slides the river's ripples downstream (the game material, not a look's copy).
static func flow(river:MeshInstance3D,time:float)->void:
	var water:=river.mesh.surface_get_material(0) as StandardMaterial3D
	if water!=null:water.uv1_offset.y=-fposmod(time*.05,1.)

## A flat strip following the river's centre line.
static func _strip(name:String,width:float,height:float,material:Material)->MeshInstance3D:
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps:=72
	for i in steps:
		var rows:=[]
		for j in [i,i+1]:
			var z:=-RIVER_LENGTH*.5+RIVER_LENGTH*float(j)/steps
			var centre:=river_x(z)
			rows.append([Vector3(centre-width*.5,height,z),Vector3(centre+width*.5,height,z),float(j)/steps])
		var corners:=[[rows[0][0],Vector2(0,rows[0][2])],[rows[0][1],Vector2(1,rows[0][2])],[rows[1][1],Vector2(1,rows[1][2])],[rows[1][0],Vector2(0,rows[1][2])]]
		for index in [0,1,2,0,2,3]:
			tool.set_normal(Vector3.UP);tool.set_uv(corners[index][1]);tool.add_vertex(corners[index][0])
	tool.set_material(material)
	var mesh:=MeshInstance3D.new();mesh.name=name;mesh.mesh=tool.commit()
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh
