extends Node3D
## Private motion study on the exact runtime mesh; no combat outcomes.
const Art=preload("res://brambleknot_presentation.gd")
const ACTIONS={"idle":"Early knot · idle","roll":"Early roll / hook brake","large_roll":"Large knot / longer brake study","mat":"Large net · compact leap, airborne spread, land and recoil (visual only)"}
const LARGE:=1.45
const SMALL:=.73
const MAT_LAUNCH:=1.28
const MAT_FLIGHT:=.78
const MAT_LAND:=MAT_LAUNCH+MAT_FLIGHT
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
		var flight:=clampf((clock-MAT_LAUNCH)/MAT_FLIGHT,0.,1.)
		position.z=flight*2.7-1.35
		var tight:=smoothstep(.035,1.17,clock)*(1.-smoothstep(.05,.49,flight))
		var spread:=smoothstep(.165,.906,flight)*(1.-smoothstep(2.45,3.21,clock))
		var bow:=spread*(1.-smoothstep(.6,.93,flight))
		var phase:="mat_gather" if clock<MAT_LAUNCH else "mat_launch" if clock<MAT_LAND else "mat_land" if clock<2.34 else "mat_recoil"
		rig.study(207.+clock*Art.FPS,phase,Vector4(tight,0.,spread-bow,bow),sin(flight*PI)*.82/size)
		return
	position.z=clampf((clock-.75)/.60,0.,1.)*3.6-1.8
	var load_amount:=smoothstep(0.,.75,clock)*(1.-smoothstep(.75,.87,clock))
	var brake_amount:=smoothstep(1.33,1.487,clock)*(1.-smoothstep(duration(action)-.368,duration(action)-.045,clock))
	var frame:=minf(clock*Art.FPS,86.) if action=="roll" else 96.+minf(clock*Art.FPS,103.)
	rig.study(frame,"load" if clock<.75 else "roll" if clock<1.35 else "brake",Vector4(load_amount,brake_amount,0,0))
