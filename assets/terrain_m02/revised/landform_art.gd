extends RefCounted
## Sculptural presentation of existing generated spans and enclosing terrain.
## Every planar vertex and bridge core belongs to the original layout.
const BANK=preload("res://assets/terrain_m02/revised/bank.gdshader")
const CROSSING=preload("res://assets/terrain_m02/revised/crossing.gdshader")
const E=preload("res://assets/terrain_m02/revised/ground/E.png")
const F=preload("res://assets/terrain_m02/revised/ground/F.png")
const G=preload("res://assets/terrain_m02/revised/ground/G.png")
const H=preload("res://assets/terrain_m02/revised/ground/H.png")

static func coat(weights:Vector3,deck:bool=false)->ShaderMaterial:
	var material=ShaderMaterial.new()
	material.shader=BANK
	material.set_shader_parameter("earth",G if weights.z>.5 or deck else E)
	material.set_shader_parameter("moss",H if weights.z>.5 or deck else F)
	material.set_shader_parameter("tint",Color("#60573a")*weights.x+Color("#3e4735")*weights.y+Color("#504c5b")*weights.z)
	material.set_shader_parameter("deck",deck)
	return material

static func weathered_mesh(source:Mesh,offset:Vector3,weights:Vector3)->Mesh:
	# Preserve every projected x/z coordinate; modify presentation only.
	var result=ArrayMesh.new()
	for surface in source.get_surface_count():
		var arr=source.surface_get_arrays(surface)
		var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var c=arr[Mesh.ARRAY_COLOR]
		var idx=arr[Mesh.ARRAY_INDEX]
		var indices=PackedInt32Array()
		if idx==null or idx.is_empty():
			for i in v.size():indices.append(i)
		else:indices=idx
		# Weld position keys for height-only smoothing across face-color seams.
		var neighbors={}
		for i in range(0,indices.size()-2,3):
			var tri=[v[indices[i]],v[indices[i+1]],v[indices[i+2]]]
			for j in 3:
				var pt:Vector3=tri[j]
				var key=pt.snapped(Vector3.ONE*.001)
				if not neighbors.has(key):neighbors[key]={}
				for k in 3:
					if j!=k:neighbors[key][tri[k].snapped(Vector3.ONE*.001)]=true
		var smoothed={}
		for key:Vector3 in neighbors:
			var sum=0.
			for adjacent:Vector3 in neighbors[key]:sum+=adjacent.y
			var avg=sum/maxi(1,neighbors[key].size())
			smoothed[key]=key.y+clampf(avg-key.y,-.36,.36)*smoothstep(.04,.7,key.y)*.68
		var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0,indices.size()-2,3):
			var a=v[indices[i]];var b=v[indices[i+1]];var d=v[indices[i+2]]
			a.y=smoothed[a.snapped(Vector3.ONE*.001)];b.y=smoothed[b.snapped(Vector3.ONE*.001)];d.y=smoothed[d.snapped(Vector3.ONE*.001)]
			var ca:Color=c[indices[i]] if c!=null and not c.is_empty() else Color.WHITE
			var cb:Color=c[indices[i+1]] if c!=null and not c.is_empty() else Color.WHITE
			var cd:Color=c[indices[i+2]] if c!=null and not c.is_empty() else Color.WHITE
			var points=[a,b,d,(a+b)*.5,(b+d)*.5,(d+a)*.5]
			var colors=[ca,cb,cd,ca.lerp(cb,.5),cb.lerp(cd,.5),cd.lerp(ca,.5)]
			for j in [0,3,5,3,1,4,5,4,2,3,4,5]:
				var pt:Vector3=points[j]
				var q=pt+offset
				var amplitude=.16 if weights.z>.5 else .12
				pt.y+=smoothstep(.06,.65,q.y)*amplitude*(sin(q.x*2.1+cos(q.z*.8))+sin(q.z*2.7+q.x*.53)*.45)
				tool.set_color(colors[j]);tool.add_vertex(pt)
		tool.index();tool.generate_normals();tool.commit(result)
	return result

static func dress(features:Node3D,layout:Dictionary,weights:Vector3,scenery)->void:
	var dressing=Node3D.new();dressing.name="EmbeddedBankScenery";features.boundary_view.add_child(dressing)
	var groups={}
	var rim_mesh:Mesh=features.boundary_view.get_child(0).mesh if features.boundary_view.get_child_count()>0 and features.boundary_view.get_child(0) is MeshInstance3D else null
	if rim_mesh!=null:
		var index:Dictionary=scenery.surface_index(rim_mesh)
		for strip in layout.get("boundary",{}).get("rim",[]):
			if strip.wet:continue
			for i in range(1,strip.inner.size()-1,2):
				var a:Vector2=strip.inner[i];var b:Vector2=strip.outer[i]
				var width=a.distance_to(b)
				var at=a.lerp(b,.39+.12*sin(i*2.31))
				var y=scenery.surface_at(index,at)
				if not is_finite(y) or y<.25:continue
				var id="rock_b" if weights.z>.5 else ("roots" if i%3==1 else "rock_a")
				bank_piece(scenery,groups,id,at,y,minf(width*.60,2.0),float(hash(at)%360)*PI/180.)
	for i in layout.get("masses",[]).size():
		var wall=layout.masses[i]
		if i>=features.massing.get_child_count():continue
		var body=features.massing.get_child(i)
		if not body is MeshInstance3D:continue
		var index:Dictionary=scenery.surface_index(body.mesh)
		for k in range(1,wall.spine.size()-1,3):
			var at:Vector2=wall.spine[k]
			var width:float=wall.half_widths[k]
			var y=scenery.surface_at(index,at)
			if not is_finite(y) or y<.3:continue
			var id:="rock_c" if k%2==0 else "rock_b"
			if wall.family!=2 and weights.z<.5:id="roots" if wall.family==0 else "log"
			bank_piece(scenery,groups,id,at,y,minf(2.0,width*1.15),float(hash(at)%360)*PI/180.)
	for id in groups:
		var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=scenery.asset(id).mesh;mm.instance_count=groups[id].size()
		for i in mm.instance_count:mm.set_instance_transform(i,groups[id][i])
		var node=MultiMeshInstance3D.new();node.multimesh=mm;node.material_override=scenery.skin(id,"rock" if id.begins_with("rock") else "root_arch",true)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dressing.add_child(node)

static func bank_piece(scenery,groups:Dictionary,id:String,at:Vector2,y:float,width:float,yaw:float)->void:
	var box:AABB=scenery.asset(id).bounds
	var scale=width/maxf(box.size.x,box.size.z)
	var basis=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale)
	var pose=Transform3D(basis,Vector3(at.x,y-box.size.y*scale*.60-box.position.y*scale,at.y)-basis*Vector3(box.get_center().x,0,box.get_center().z))
	if not groups.has(id):groups[id]=[]
	groups[id].append(pose)

static func crossing(parent:Node3D,span:PackedVector2Array,weights:Vector3,scenery)->void:
	if span.size()!=2 or span[0].distance_squared_to(span[1])<.0001: return
	var shelf=Node3D.new()
	shelf.name="NaturalCrossing"
	parent.add_child(shelf)
	shelf.set_meta("span",span)
	var delta=span[1]-span[0]
	var side=delta.normalized().orthogonal()
	var roots:bool=weights.y>.5
	var stone:bool=weights.z>.5
	var count=maxi(6,ceili(delta.length()/.28))
	var surface_material=coat(weights,true)
	if not stone:
		surface_material=ShaderMaterial.new();surface_material.shader=CROSSING
		surface_material.set_shader_parameter("wood",scenery.asset("log").material.albedo_texture)
		surface_material.set_shader_parameter("axis",delta.normalized())
		surface_material.set_shader_parameter("mire",roots)
	var sections=[]
	for i in count+1:
		var t=float(i)/count
		var phase=t*TAU
		var center=span[0]+delta*t
		var row=[]
		# 1.52m of uninterrupted near-level crown across the generated
		# span; all irregular widening and curvature occurs beyond that core.
		for j in 13:
			var x=lerpf(-.76,.76,float(j)/12.)
			var crest=.115
			if roots:
				crest+=.065*pow(absf(sin(x*PI*2.05+sin(phase)*.42)),1.7)
			elif stone:
				crest+=.035*sin(i*1.7+j*.58)+.018*cos(i*.9-j*1.2)
			else:
				crest+=.075*(1.-pow(absf(x)/.76,2.))
			var pos=center+side*x
			row.append(Vector3(pos.x,crest,pos.y))
		# Rounded bark and rock shoulders descend toward water, not a box.
		var right=maxf(.80,.92+.14*sin(phase*1.3+.6)+.11*cos(phase*3.))
		var left=maxf(.80,.94+.12*cos(phase*1.4)+.08*sin(phase*3.6))
		for item in [Vector2(right,.075),Vector2(right+.06,-.10),Vector2(.67,-.28),Vector2(-.67,-.28),Vector2(-left-.06,-.10),Vector2(-left,.075)]:
			var pos=center+side*item.x
			row.append(Vector3(pos.x,item.y,pos.y))
		sections.append(row)
	var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		for j in 19:
			var next=(j+1)%19
			var a:Vector3=sections[i][j];var b:Vector3=sections[i+1][j];var c:Vector3=sections[i+1][next];var d:Vector3=sections[i][next]
			for item in [[a,Vector2(j/18.,i/float(count))],[b,Vector2(j/18.,(i+1)/float(count))],[c,Vector2(next/18.,(i+1)/float(count))],[a,Vector2(j/18.,i/float(count))],[c,Vector2(next/18.,(i+1)/float(count))],[d,Vector2(next/18.,i/float(count))]]:
				tool.set_uv(item[1]);tool.set_color(Color("#6c665e") if stone else Color.WHITE);tool.add_vertex(item[0])
	for i in [0,count]:
		var center=Vector3(span[0 if i==0 else 1].x,-.06,span[0 if i==0 else 1].y)
		for j in 19:
			tool.set_color(Color("#686050"))
			for pt in [center,sections[i][j],sections[i][(j+1)%19]]:tool.set_uv(Vector2.ZERO);tool.add_vertex(pt)
	tool.index();tool.generate_normals()
	var deck=MeshInstance3D.new();deck.mesh=tool.commit();deck.material_override=surface_material;shelf.add_child(deck)
	# The continuous deck is the silhouette support underneath the actual
	# sculpted delivered wood or stone pieces. The project has no natural
	# crossing-specific mesh, so these are reshaped presentation instances.
	if stone:
		var pieces=maxi(2,ceili(delta.length()/1.15))
		for k in pieces:
			var t=(k+.5)/pieces
			sculpt_crossing(scenery,shelf,"rock_c" if k%2==0 else "rock_a",span[0]+delta*t,delta.normalized(),delta.length()/pieces*1.35,1.95+.20*sin(k*2.2),.36)
	elif roots:
		braid_roots(shelf,span,surface_material)
		for end in [0,1]:
			sculpt_crossing(scenery,shelf,"roots",span[end]+delta.normalized()*(.44 if end==0 else -.44),delta.normalized(),2.1,2.45,.40)
	else:
		sculpt_crossing(scenery,shelf,"log",span[0]+delta*.5,delta.normalized(),delta.length()*1.13,2.10,.52)
		for end in [0,1]:
			sculpt_crossing(scenery,shelf,"roots",span[end]+delta.normalized()*(.27 if end==0 else -.27),delta.normalized(),1.55,2.30,.37)
	for endpoint in [0,1]:
		var at=span[endpoint]
		var outward=delta.normalized()*(-1. if endpoint==0 else 1.)
		for turn in [-1.,1.]:
			# Source-root flares (or slabs) planted in the bank at the
			# shoulder. Kept outside the uninterrupted walkable deck.
			var id="rock_b" if stone else "roots" if roots else "log"
			var asset:Dictionary=scenery.asset(id)
			var scale=1.35/maxf(asset.bounds.size.x,asset.bounds.size.z)
			var branch=MeshInstance3D.new();branch.mesh=asset.mesh
			branch.material_override=scenery.skin(id,"rock" if stone else "root_arch",false)
			shelf.add_child(branch)
			var p=at+outward*.36+side*turn*.89
			branch.transform=bank_pose(asset.bounds,p,atan2(outward.x,outward.y)+turn*.46,scale)

static func braid_roots(parent:Node3D,span:PackedVector2Array,coat:ShaderMaterial)->void:
	var axis=(span[1]-span[0]).normalized()
	var side=axis.orthogonal()
	var length=span[1].distance_to(span[0])
	var count=maxi(18,ceili(length/.20))
	var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strand in 5:
		var rings=[]
		for i in count+1:
			var t=float(i)/count
			# Interlaced organic roots, with the original continuous visible
			# support beneath them. All shape shifts stay within the shoulders.
			var offset=lerpf(-.67,.67,strand/4.)+.18*sin(t*TAU*1.55+strand*1.45)+.07*sin(t*TAU*3.1+strand*.9)
			var center=span[0].lerp(span[1],t)+side*offset
			var radius=.29+.05*sin(t*TAU*1.7+strand)
			var elevation=.075+.042*sin(t*TAU*1.55+strand*1.45+1.)
			var ring=[]
			for j in 12:
				var a=j*TAU/12.
				var p=center+side*cos(a)*radius
				ring.append(Vector3(p.x,elevation+sin(a)*(.18+.03*cos(t*TAU+strand)),p.y))
			rings.append(ring)
		for i in count:
			for j in 12:
				var k=(j+1)%12
				for v in [[i,j],[i+1,j],[i+1,k],[i,j],[i+1,k],[i,k]]:
					tool.set_uv(Vector2(float(v[1])/12.,float(v[0])/count))
					tool.add_vertex(rings[v[0]][v[1]])
	tool.index();tool.generate_normals()
	var node=MeshInstance3D.new();node.mesh=tool.commit();node.material_override=coat;parent.add_child(node)

static func sculpt_crossing(scenery,parent:Node3D,id:String,at:Vector2,heading:Vector2,length:float,width:float,height:float)->void:
	var asset:Dictionary=scenery.asset(id)
	var box:AABB=asset.bounds
	var axial_x=box.size.x>box.size.z
	var yaw=atan2(heading.x,heading.y)-(PI*.5 if axial_x else 0.)
	var scale=Vector3(length/box.size.x if axial_x else width/box.size.x,height/box.size.y,width/box.size.z if axial_x else length/box.size.z)
	var basis=Basis(Vector3.UP,yaw)*Basis.from_scale(scale)
	var center=Vector3(at.x,.31-height*.5,at.y)
	var view=MeshInstance3D.new();view.mesh=asset.mesh
	view.material_override=scenery.skin(id,"rock" if id.begins_with("rock") else "root_arch",false)
	parent.add_child(view)
	view.transform=Transform3D(basis,center-basis*box.get_center())

static func bank_pose(box:AABB,at:Vector2,yaw:float,scale:float)->Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale),Vector3(at.x,-.12-box.position.y*scale,at.y))
