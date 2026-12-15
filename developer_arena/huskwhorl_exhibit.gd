extends Node3D
## Private presentation clock; no actor, action admission, or gameplay outcome.
const Art=preload("res://huskwhorl_presentation.gd")
const ACTIONS={"idle":"Vertical-axis flight","drop":"Gather / seed drop / pause","ring":"Outward roll and low spin","cycle":"Drop, grounded ring, reprise"}
const SIZE:=.73
var rig:Node3D

func _ready()->void:
	scale=Vector3.ONE*SIZE
	rig=Art.new();add_child(rig)
	seek("idle",0.)

func duration(action:String)->float:
	return 2.4 if action=="idle" else 2.35 if action=="drop" else 2.25 if action=="ring" else 6.32

func configure_styles(shaders:Dictionary,_particles:Dictionary)->void:
	rig.configure_styles(shaders)

func seek(action:String,time:float)->void:
	var t:=clampf(time,0.,duration(action))
	position=Vector3.ZERO
	if action=="idle":rig.hover(t,Vector3.ZERO,SIZE);return
	if action=="ring":
		if t<.85:rig.ring(t,SIZE,0.,true,t/.85,.85)
		else:rig.ring(t,SIZE,0.,false,t-.85,1.4)
		return
	var release:=1.05 if action=="drop" else 1.85
	var gather_start:=release-1.05
	position.z=-1.05 if t<release else 1.05
	if t<release:rig.hover(t,Vector3.ZERO,SIZE,clampf((t-gather_start)/1.05,0.,1.));return
	var age:=t-release
	if action=="drop" or age<1.35:rig.grounded(t,SIZE,Vector3.FORWARD*2.1,age);return
	var ring_t:=age-1.35
	if ring_t<.85:rig.ring(t,SIZE,0.,true,ring_t/.85,.85)
	elif ring_t<2.25:rig.ring(t,SIZE,0.,false,ring_t-.85,1.4)
	else:rig.hover(t,Vector3.ZERO,SIZE,0.,clampf((ring_t-2.25)/Art.LIFT_SECONDS,0.,1.),Art.ring_yaw(0.,1.,1.4))
