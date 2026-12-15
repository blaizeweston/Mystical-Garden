extends Node3D
const Sources = preload("res://enemy_scene_sources.gd")
## The source mesh remains a single authored surface. Sample only local
## morphs; the encounter owns all movement, commitments and damage.
const ART="res://assets/enemies/thornweft_presentation/thornweft_review.glb"
const MORPHS=["MantleLift","Gather","Reach","Curl","CrownLeft","CrownRight"]
## Grounded central runner tip measured on the released source morph.
const CENTRAL_TIP:=.75885
const BARK=Color(.59,.51,.45)
var body:MeshInstance3D
var surface:StandardMaterial3D
var indices:=PackedInt32Array()
var weights:=PackedFloat32Array()
var phase:="idle"
var loaded:=false
var gait:=0.

## Aim the actual central tip onto the captured curve, including scaled
## gate leaders. Find the first path crossing of the authored tip radius;
## this changes presentation yaw only, never the committed aim or path.
static func path_heading(event:Dictionary,body_scale:float)->Vector3:
	var points:Array=event.get("runner_points",[])
	var fallback:Vector3=event.get("runner_heading",Vector3.BACK)
	if points.size()<2:return fallback
	var origin:=Vector2(points[0][0],points[0][2])
	var radius:=CENTRAL_TIP*maxf(.01,body_scale)
	for i in range(1,points.size()):
		var a:=Vector2(points[i-1][0],points[i-1][2])-origin
		var b:=Vector2(points[i][0],points[i][2])-origin
		if a.length()<radius and b.length()>=radius:
			var d:=b-a;var aa:=d.length_squared();var dot:=a.dot(d)
			if aa<.000001:continue
			var t:=clampf((-dot+sqrt(maxf(0.,dot*dot-aa*(a.length_squared()-radius*radius))))/aa,0.,1.)
			var at:Vector2=a+d*t
			return Vector3(at.x,0,at.y).normalized()
	return fallback

func _ready()->void:
	var imported:Node3D=Sources.scene(ART).instantiate()
	add_child(imported)
	body=imported.find_children("*","MeshInstance3D",true,false)[0]
	body.name="ThornweftBody"
	surface=body.get_active_material(0).duplicate()
	surface.albedo_color=BARK
	body.material_override=surface
	for name in MORPHS:
		var index:=-1
		for i in body.mesh.get_blend_shape_count():
			if str(body.mesh.get_blend_shape_name(i))==name:index=i;break
		assert(index>=0,"Missing Thornweft morph "+name)
		indices.append(index)
	loaded=true
	sample("idle",0.,0.,0.,0.,0.)

## Deterministic values for both live and private playback, including seeking
## backwards. The opening stays low and the central tip feeds the actual
## captured ground path. No root translation or second attack actor.
func sample(next_phase:String,lift:float,gather:float,reach:float,curl:float,flex:float)->void:
	if not loaded:return
	phase=next_phase
	weights=PackedFloat32Array([lift,gather,reach,curl,maxf(0.,-flex),maxf(0.,flex)])
	for i in indices.size():
		if not is_equal_approx(body.get_blend_shape_value(indices[i]),weights[i]):
			body.set_blend_shape_value(indices[i],weights[i])

func static_pose(wind:float,recovery:float)->void:
	sample("warn" if wind>0. else "recover" if recovery>0. else "idle",wind*.9,wind,0.,recovery*.6,wind*.35-recovery*.24)

func pose_event(event:Dictionary,travel:Vector3,delta:float,hit:=false,idle_time:=0.)->void:
	if not loaded:return
	surface.albedo_color=Color(.83,.72,.61) if hit else BARK
	gait=fposmod(gait+travel.length()*5.0,TAU)
	var moving:=clampf(travel.length()/maxf(.001,delta),0.,1.)
	var sway:=sin(gait-.65)*.082*moving+.024*sin(idle_time*1.35)*(1.-moving)
	var state:int=event.get("runner_phase",-1)
	var progress:float=clampf(float(event.get("runner_progress",0.)),0.,1.)
	# Lean the crown away from the committed path, whip over the mouth
	# and spend the rest of the advance damping the bend. The ends of
	# each curve match the next phase, including a direct seek on rejoin.
	match state:
		0:
			var lift:=smoothstep(.02,.78,progress)
			var gather:=smoothstep(.16,.85,progress)
			var load_back:=.98*smoothstep(.04,.83,progress)-.04*smoothstep(.83,1.,progress)
			sample("warn",lift,gather,0.,0.,-load_back)
		1:
			var feed:=smoothstep(0.,.205,progress)
			var snap:=smoothstep(0.,.22,progress)
			var spring:=smoothstep(.22,.50,progress)
			var rebound:=smoothstep(.50,.75,progress)
			var settle:=smoothstep(.75,1.,progress)
			var bend:=-.94+1.91*snap-.88*spring+.15*rebound-.09*settle
			sample("extend",1.-.66*feed-.05*spring+.04*rebound-.03*settle,1.-feed,feed,0.,bend)
		2:
			var tension:=.5-.5*cos(progress*TAU)
			sample("hold",.30+.04*tension,0.,1.,0.,.15+.06*tension)
		3:
			var pull:=smoothstep(.02,.91,progress)
			var tuck:=sin(pull*PI) if pull<1. else 0.
			var lift:=.30*(1.-pull)+.27*tuck
			sample("retract",lift,0.,1.-pull,.92*tuck,.15*(1.-pull)-.32*tuck)
		_:
			sample("idle",0.,0.,0.,0.,sway)
