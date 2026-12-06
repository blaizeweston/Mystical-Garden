extends Node3D
## Presentation-only scene fixture: no encounters or player actors enter it.
const Models=preload("res://enemy_redesign_prototype_models.gd")
const Nightbloom=preload("res://nightbloom_presentation.gd")
const FX=preload("res://nightbloom_fx.gd")
const CAST:=1.078 # Floor-one nominal presentation; real combat uses its warning clock.
const FLIGHT:=.5
const RECOVERY:=2.0
const SECOND:=CAST+RECOVERY
const RADIUS:=1.45
const LANDINGS=[Vector3(-.55,.055,3.1),Vector3(.55,.055,3.1)]
const ACTIONS={"idle":"Living idle","advance":"Advance","diagonal":"Forward diagonal","right":"Strafe right","retreat":"Retreat","left":"Strafe left","lob_left":"Left vine cast","lob_right":"Right vine cast","pair":"Two cast beats"}
var model:Node3D
var rig:Node3D
var receipt:Node3D
var mark:MeshInstance3D
var clock:=0.

func _ready()->void:
	model=Models.make_model("nightbloom");add_child(model)
	rig=model.get_node("NightbloomPresentation")
	receipt=FX.new();add_child(receipt)
	mark=MeshInstance3D.new();var torus:=TorusMesh.new();torus.inner_radius=RADIUS-.035;torus.outer_radius=RADIUS+.035;torus.rings=36;torus.ring_segments=6
	var paint:=StandardMaterial3D.new();paint.albedo_color=Color("#dac0f8");paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;torus.material=paint;mark.mesh=torus;add_child(mark)
	mark.hide()

func duration(action:String)->float:
	return SECOND+CAST+FLIGHT+.85 if action=="pair" else CAST+FLIGHT+.85 if action.begins_with("lob") else 2.5

func configure_styles(shaders:Dictionary,particles:Dictionary)->void:
	rig.configure_styles(shaders,particles);receipt.configure(shaders,particles)

func seek(action:String,time:float)->void:
	clock=time;mark.hide();receipt.begin();receipt.end();model.position=Vector3.ZERO;model.rotation.y=0.
	var direction:Vector3={"advance":Vector3.BACK,"diagonal":Vector3(1,0,1).normalized(),"right":Vector3.RIGHT,"retreat":Vector3.FORWARD,"left":Vector3.LEFT}.get(action,Vector3.ZERO)
	if not direction.is_zero_approx():
		var distance:=time*.85;model.position=direction*(distance-1.0)
		rig.pose_at(time,direction,distance/.70,1.);return
	if action=="idle":rig.pose_at(time,Vector3.ZERO,0.,0.);return
	var side:=1 if action=="lob_right" or (action=="pair" and time>=SECOND) else 0
	var age:=time-SECOND if action=="pair" and side==1 else time
	var landing:Vector3=LANDINGS[side]
	model.rotation.y=atan2(landing.x,landing.z)
	var origin:=Nightbloom.emitter(Vector3.ZERO,landing,0,side)
	var progress:=age/CAST if age<=CAST else -1.
	var release_age:=age-CAST if age>CAST and age-CAST<.85 else -1.
	rig.pose_at(time,Vector3.ZERO,0.,0.,progress,side,release_age)
	if age<CAST+FLIGHT:
		mark.position=landing;mark.show()
	if age>=CAST and age<CAST+FLIGHT:receipt.flight(origin,landing,(age-CAST)/FLIGHT)
	elif age>=CAST+FLIGHT and age<CAST+FLIGHT+.42:receipt.burst(landing,RADIUS,(age-CAST-FLIGHT)/.42)
