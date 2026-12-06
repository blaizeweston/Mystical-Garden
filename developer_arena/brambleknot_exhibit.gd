extends Node3D
## Private motion study on the exact runtime mesh; no combat outcomes.
const Art=preload("res://brambleknot_presentation.gd")
const ACTIONS={"idle":"Early knot · idle","roll":"Early roll / hook brake","large_roll":"Large knot / longer brake study","mat":"Large mat · unwind, bow, launch, land and recoil (visual only)"}
const LARGE:=1.45
const SMALL:=.73
var rig:Node3D
var clock:=0.

func _ready()->void:
	rig=Art.new();add_child(rig)
	seek("idle",0.)

func duration(action:String)->float:
	return 3.6 if action=="mat" else 3.45 if action=="large_roll" else 2.9 if action=="roll" else 2.

func configure_styles(_shaders:Dictionary,_particles:Dictionary)->void:
	# This asset has its baked bark material and no independent VFX
	# emitters. Style presets do not mutate the mesh or its ordinary color.
	pass

func seek(action:String,time:float)->void:
	clock=clampf(time,0.,duration(action))
	var size:=LARGE if action in ["large_roll","mat"] else SMALL
	scale=Vector3.ONE*size
	position=Vector3.ZERO
	if action=="idle":
		rig.sample("idle",Vector4.ZERO,Quaternion.IDENTITY);return
	if action=="mat":
		var t:=clock
		var span:=0.;var bow:=0.;var rise:=0.;var travel:=0.
		var phase:="mat_unwind"
		if t<.90:span=smoothstep(0.,.90,t)
		elif t<1.28:
			bow=smoothstep(.90,1.28,t);span=1.-bow;phase="mat_bow"
		elif t<1.88:
			var flight:float=(t-1.28)/.60
			travel=smoothstep(0.,1.,flight)*2.7
			rise=sin(flight*PI)*.72
			bow=1.-smoothstep(0.,.22,flight);span=1.-bow;phase="mat_launch"
		elif t<2.17:travel=2.7;span=1.;phase="mat_land"
		else:travel=2.7;span=1.-smoothstep(2.17,3.3,t);phase="mat_recoil"
		position.z=travel-1.35
		rig.sample(phase,Vector4(0,0,span,bow),Quaternion.IDENTITY,rise)
		return
	var distance:=clampf((clock-.75)/.60,0.,1.)*3.6
	position.z=distance-1.8
	var angle:float=distance/(Art.RADIUS*size)
	var load_amount:=smoothstep(0.,.75,clock)*(1.-smoothstep(.75,.87,clock))
	var brake_start:=1.35
	var brake_amount:=smoothstep(brake_start,brake_start+.18,clock)*(1.-smoothstep(duration(action)-.24,duration(action),clock))
	rig.sample("load" if clock<.75 else "roll" if clock<brake_start else "brake",Vector4(load_amount,brake_amount,0,0),Quaternion(Vector3.RIGHT,angle))
