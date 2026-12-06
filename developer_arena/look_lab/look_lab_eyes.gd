extends RefCounted
## Glowing eyes for a shader style's `eye_material`. A unit with its own eye
## mesh (the traveller's "Eyes") gets the material drawn over it; a unit
## without one gets a small pair of eyes on the front of its highest part,
## parented to that part so they follow its animation. Presentation-only: the
## added eyes are removed again when the style changes or Tab is held, and the
## game's meshes and materials are never edited.
const EYE_NAME:="LookLabEye"

var _added:Array[Node3D]=[]
var _anchors:Array[Node3D]=[]
var _covered:Array[GeometryInstance3D]=[]

## Shows `material` as eyes on every unit, or removes all eyes when null.
func show(cast:Node3D,material:Material)->void:
	clear()
	if material==null:return
	for unit in cast.units():
		var own:=_own_eyes(unit)
		if not own.is_empty():
			for mesh in own:mesh.material_overlay=material;_covered.append(mesh)
			continue
		_add_pair(cast,unit,material)

func clear()->void:
	for mesh in _covered:
		if is_instance_valid(mesh):mesh.material_overlay=null
	_covered.clear()
	for node in _added+_anchors:
		if is_instance_valid(node):node.get_parent().remove_child(node);node.free()
	_added.clear();_anchors.clear()

## Added eye meshes, for checks.
func added()->Array[Node3D]:
	return _added

## [average position, frontmost z, count] of a mesh's vertices above `floor_y`,
## in the unit's space.
static func _top_cluster(mesh:MeshInstance3D,to_unit:Transform3D,floor_y:float)->Array:
	var total:=Vector3.ZERO
	var front:=-INF
	var count:=0
	for surface in mesh.mesh.get_surface_count():
		var arrays:Array=mesh.mesh.surface_get_arrays(surface)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX]==null:continue
		for vertex in arrays[Mesh.ARRAY_VERTEX]:
			var at:Vector3=to_unit*vertex
			if at.y<floor_y:continue
			total+=at;front=maxf(front,at.z);count+=1
	return [total/maxf(count,1),front,count]

static func _own_eyes(unit:Node3D)->Array[GeometryInstance3D]:
	var result:Array[GeometryInstance3D]=[]
	for node in unit.find_children("*","GeometryInstance3D",true,false):
		if str(node.name).to_lower()=="eyes":result.append(node)
	return result

## Two small eyes on the front of the unit's head, sized to the unit. The head
## is the highest mesh on the unit's centre line, so a raised arm or a spell
## pose is not mistaken for it.
func _add_pair(cast:Node3D,unit:Node3D,material:Material)->void:
	var to_unit:=unit.global_transform.affine_inverse()
	var parts:Array=[]
	var unit_box:=AABB()
	for node in cast.surfaces():
		if not node is MeshInstance3D or not unit.is_ancestor_of(node) or node.mesh==null:continue
		var box:AABB=(to_unit*node.global_transform)*node.get_aabb()
		unit_box=box if parts.is_empty() else unit_box.merge(box)
		parts.append([node,box])
	if parts.is_empty():return
	var height:float=maxf(unit_box.end.y-maxf(unit_box.position.y,0.),.2)
	# The head reaches the unit's top; among such parts prefer one on the
	# centre line, so a raised arm or hand orb is not mistaken for it.
	var head:MeshInstance3D=null
	var head_box:=AABB()
	for pass_index in 2:
		for part in parts:
			var box:AABB=part[1]
			if box.end.y<unit_box.end.y-height*.12:continue
			var on_centre:=box.position.x<=0. and box.end.x>=0. and box.position.z<=0. and box.end.z>=0.
			if (on_centre or pass_index==1) and (head==null or box.end.y>head_box.end.y):head=part[0];head_box=box
		if head!=null:break
	if head==null:return
	var radius:=clampf(height*.02,.018,.045)
	var skeleton:Skeleton3D=head.get_node_or_null(head.skeleton) as Skeleton3D if head.skin!=null else null
	if skeleton!=null and skeleton.get_bone_count()>0:
		_add_to_bone(cast,unit,skeleton,material,radius,height)
		return
	# The head is where the head part's topmost vertices are; units face +Z, so
	# the eyes sit on the front of that cluster, a little below its top.
	var band:=minf(head_box.size.y*.3,height*.12)
	var top:=_top_cluster(head,to_unit*head.global_transform,head_box.end.y-band)
	var middle:Vector3=top[0] if top[2]>0 else head_box.get_center()
	var front:float=top[1] if top[2]>0 else head_box.end.z
	var spacing:=clampf(head_box.size.x*.25,radius*2.2,radius*4.)
	var centre:=Vector3(middle.x,head_box.end.y-band*.55,front-radius*.3)
	_place_pair(cast,unit,head,material,radius,spacing,centre)

## A skinned head (its vertices sit in their rest pose): the eyes ride on the
## skeleton's highest bone in the rest pose (the top of the body, not a limb
## raised in the current pose), just in front of it.
func _add_to_bone(cast:Node3D,unit:Node3D,skeleton:Skeleton3D,material:Material,radius:float,height:float)->void:
	var top_bone:=0
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_global_rest(bone).origin.y>skeleton.get_bone_global_rest(top_bone).origin.y:top_bone=bone
	var anchor:=BoneAttachment3D.new();anchor.name=EYE_NAME+"Anchor";anchor.bone_idx=top_bone
	skeleton.add_child(anchor)
	anchor.global_transform=skeleton.global_transform*skeleton.get_bone_global_pose(top_bone)
	_anchors.append(anchor)
	var at:=unit.global_transform.affine_inverse()*anchor.global_position
	var centre:=at+Vector3(0.,-height*.02,clampf(height*.06,.05,.14))
	_place_pair(cast,unit,anchor,material,radius,radius*3.,centre)

func _place_pair(cast:Node3D,unit:Node3D,parent:Node3D,material:Material,radius:float,spacing:float,centre:Vector3)->void:
	var sphere:=SphereMesh.new();sphere.radius=radius;sphere.height=radius*2.;sphere.radial_segments=10;sphere.rings=6
	for side in [-1.,1.]:
		var eye:=MeshInstance3D.new();eye.name=EYE_NAME+("Left" if side<0. else "Right");eye.mesh=sphere;eye.material_override=material
		eye.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eye.set_layer_mask_value(cast.UNIT_LAYER,true)
		parent.add_child(eye)
		# Setting the global transform cancels the parent's own scale and rotation.
		eye.global_transform=unit.global_transform*Transform3D(Basis(),centre+Vector3(spacing*.5*side,0,0))
		_added.append(eye)
