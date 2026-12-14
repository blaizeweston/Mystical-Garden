extends SceneTree
const Guidance=preload("res://ui/gameplay/world_guidance.gd")
const Enemies=preload("res://enemy_catalog.gd")
const Seeds=preload("res://seed_catalog.gd")
var failed:=false
func check(ok: bool, message: String) -> void:
	if not ok:failed=true;printerr("FAIL world guidance: ",message)
func facts() -> Dictionary:
	return {"wild":false,"position":Vector3.ZERO,"fallen":false,"floor":3,
		"role":"Solo","party_size":1,"host_port":24576,"cleared":true,"flora":{},"root":{},
		"leader":{"boss_kind":-1,"winding_up":false,"landing":Vector3(20,0,20),"attack_mode":"","position":Vector3(20,0,20),"radius":1.0},
		"scouts":PackedFloat32Array(),"campaign":PackedInt32Array(),"warnings":[],
		"gate":Vector3(1,0,2),"gate_distance":20.0,"upgrade_open":false,"extraction_open":false,
		"offer_floor":3,"cache":Vector3(2,0,0),"cache_near":false,"graft":Vector3(3,0,0),"graft_near":false,
		"garden":{"bed":{},"bed_position":Vector3(4,0,0),"altar":Vector3.ZERO,"gate":Vector3.ZERO,"heart":Vector3.ZERO,
			"dormant_near":false,"near_altar":false,"near_gate":false,"near_heart":false,"development":false,
			"deepest_clear":6,"best_extraction":3},
		"garden_interaction":{},"rescue":{},"pickup":{}}
func _initialize():call_deferred("run")
func run() -> void:
	var f:=facts()
	var result:=Guidance.project(f)
	check(result.interaction.is_empty() and result.prompt=="" and result.session_text=="Solo  |  1 player(s)\nDeepest clear 6  ·  Best extraction 3","Garden session and empty guidance")
	f.garden.near_gate=true;f.garden.near_altar=true
	check(Guidance.project(f).interaction.name=="Wilds Gate","Garden Gate takes precedence as it does in interact")
	f.garden.dormant_near=true
	f.pickup=Guidance.cue("Root Fiber","Pick up",Vector3.ZERO,.7,.4)
	check(Guidance.project(f).interaction.name=="Dormant Heart","the opening awakening takes precedence over all other targets")
	f.garden.dormant_near=false;f.garden.near_gate=false;f.pickup={}
	check(Guidance.project(f).interaction.name=="Altar","Garden altar exposes a local action")
	f.garden.near_altar=false;f.garden.bed={"species":0,"stage":3,"flowering":false}
	result=Guidance.project(f)
	check(result.interaction.name==Seeds.NAMES[0] and result.interaction.position==f.garden.bed_position and result.interaction.actions[1].binding=="flower",
		"mature plant name, target point, and alternate seed harvest")
	f.garden.bed={"species":0,"stage":1,"flowering":true}
	check(Guidance.project(f).interaction.actions.size()==1 and Guidance.project(f).interaction.actions[0].text=="Inspect","growing crop opens its inspector")
	f.garden.water_shortcut=true
	result=Guidance.project(f)
	check(result.interaction.position==f.garden.bed_position and result.interaction.actions[1].binding=="water_plant",
		"direct watering is a second action on the same reachable crop")
	f.garden.bed={"species":-1}
	check(Guidance.project(f).interaction.actions[0].text=="Plant","empty bed invites planting")
	f.garden.bed={};f.garden.near_heart=true;f.garden.development=true
	check(Guidance.project(f).interaction.actions[1].key=="B","Heart development has its available shortcut")
	f.garden_interaction=Guidance.cue("Living Archive","Use",Vector3.ZERO,1.85,1.1)
	check(Guidance.project(f).interaction.name=="Living Archive","station focus takes precedence over the Heart")
	f.wild=true;f.garden_interaction={}
	check(Guidance.project(f).interaction.is_empty(),"a cleared Wilds floor does not show a distant checkpoint prompt")
	f.root={"position":Vector3(4,0,1)}
	f.flora={"species":0,"position":Vector3(2,0,2)}
	f.cleared=false
	check(Guidance.project(f).interaction.name==Seeds.NAMES[0],"flora can be harvested before the encounter clears and precedes the root")
	f.leader.winding_up=true;f.leader.position=Vector3.ZERO
	check(Guidance.project(f).prompt=="Dodge out of the marked attack!" and Guidance.project(f).interaction.actions[0].text=="Harvest",
		"local interaction and danger warning can coexist")
	f.leader.winding_up=false;f.flora={}
	check(Guidance.project(f).interaction.name=="Returning Root","an available root offers the deposit")
	f.root={};f.cleared=true;f.upgrade_open=true;f.offer_floor=2
	check(Guidance.project(f).interaction.is_empty(),"a distant upgrade is quiet")
	f.gate_distance=2.0;f.extraction_open=true
	result=Guidance.project(f)
	check(result.interaction.actions[0].text=="Choose upgrade" and result.interaction.actions[1].binding=="extract" and result.prompt.is_empty(),
		"near gate offers separate bound upgrade and extraction actions")
	f.graft_near=true;f.cache_near=true
	check(Guidance.project(f).interaction.name=="Abandoned Seed Pod","cache interacts before a grafting altar")
	f.cache_near=false
	check(Guidance.project(f).interaction.name=="Grafting Altar","native grafting uses its own position")
	f.rescue={"name":"Ally","allowed":true,"cost":20,"position":Vector3(1,0,2)}
	f.pickup=Guidance.cue("Root Fiber","Pick up",Vector3.ZERO,.7,.4)
	var rescue: Dictionary = Guidance.project(f).interaction
	check(rescue.actions[0].text=="Revive" and rescue.actions[0].binding=="interact"
		and rescue.revival=={"cost":20,"allowed":true} and not rescue.show_name
		and rescue.position==f.rescue.position,"revival takes priority and provides the ground anchor and cost")
	f.rescue.allowed=false
	rescue = Guidance.project(f).interaction
	check(rescue.actions[0].binding.is_empty() and not rescue.revival.allowed
		and rescue.actions[0].text=="Ally’s max HP is too low","unavailable revival explains the limit without a key")
	f.fallen=true
	check(Guidance.project(f).interaction.is_empty() and Guidance.project(f).prompt=="Fallen · awaiting revival","fallen guidance prevents interaction cues")
	f.spectator_visible=true
	var watching:=Guidance.project(f)
	check(watching.prompt.is_empty() and watching.details.is_empty(),"the Follow Strip owns fallen guidance while visible")
	f.rescue={};f.fallen=false
	check(Guidance.project(f).interaction.name=="Root Fiber","eligible pickup takes precedence over other targets")
	var before:=f.duplicate(true)
	var rendered:=Guidance.project(f)
	rendered.interaction.name="Changed by view"
	check(f==before and Guidance.project(f).interaction.name=="Root Fiber","the projection cannot change its facts")

	f=facts();f.wild=true;f.cleared=false;f.leader.winding_up=true;f.leader.position=Vector3.ZERO
	check(Guidance.project(f).prompt=="Dodge out of the marked attack!","leader warning at the player")
	f.leader.attack_mode="vault";f.leader.landing=Vector3(20,0,20)
	check(Guidance.project(f).prompt=="","vault warning uses the committed landing")
	f.leader.boss_kind=22;f.warnings=[{"role":"nursery_exit"}]
	check(Guidance.project(f).prompt=="","boss hatch sites use their world markings")
	f.leader.winding_up=false;f.leader.boss_kind=-1;f.warnings=[]
	f.scouts=PackedFloat32Array([0,0,100,1,0,0,0,0]);f.campaign.resize(20)
	check(Guidance.project(f).prompt=="Dodge out of the marked attack!","living committed scout warning")
	for kind in Enemies.all().size():
		if Enemies.get_kind(kind).role=="chant":
			f.campaign[19]=Enemies.encode(kind,0,0)
			check(Guidance.project(f).prompt=="","native support chant does not become a hit warning")
			break
	f.scouts[2]=0
	check(Guidance.project(f).prompt=="","dead scout cannot warn")
	# The active ring's safe center is not the legacy scout disk. Test
	# actual lobes, their overlap and the center's UI counterplay.
	f.scouts[2]=100;f.campaign[19]=Enemies.encode(8,0,0)
	var ring_points:Array=[]
	for i in 8:ring_points.append([cos(i*TAU/8.0)*1.6,0,sin(i*TAU/8.0)*1.6])
	f.warnings=[{"role":"shell_ring","actor":0,"ring_points":ring_points,"width":.75}]
	f.position=Vector3.ZERO
	check(Guidance.project(f).prompt=="","shell ring leaves its center safe in guidance")
	f.position=Vector3(1.3656854,0,.5656854)
	check(Guidance.project(f).prompt=="Dodge out of the marked attack!","shell ring warns on the actual overlapping band")
	f.position=Vector3(2.55,0,0)
	check(Guidance.project(f).prompt=="","shell ring outside stays safe in guidance")
	f.scouts[2]=0
	f.warnings=[{"role":"charge","from":[-2,0,0],"to":[2,0,0],"width":0.3}];f.position=Vector3(0,0,0.6)
	check(Guidance.project(f).prompt=="Dodge out of the marked attack!","charge uses segment distance and existing margin")
	f.position=Vector3(0,0,2)
	check(Guidance.project(f).prompt=="","outside charge corridor has no warning")
	f.leader.boss_kind=20;f.leader.winding_up=true;f.campaign[18]=Enemies.encode(20,0,0)|Enemies.ORCHARD_PRESENTATION
	f.scouts=PackedFloat32Array();f.warnings=[{"role":"orchard_cage_rise","from":[0,0,0],"to":[0,0,0],"radius":13.8}];f.position=Vector3(20,0,0)
	check(Guidance.project(f).prompt=="","closing roots use world cues")
	f.position=Vector3.ZERO
	check(Guidance.project(f).prompt=="","inside final cage needs no extra warning")
	for kind in [20,21,22,23]:
		f.leader.boss_kind=kind;f.leader.position=Vector3.ZERO
		f.warnings=[{"role":"charge","from":[-1,0,0],"to":[1,0,0],"width":1.0}]
		check(Guidance.project(f).prompt=="","boss danger avoids a context caption for kind %d"%kind)
		f.rescue={"name":"Ally","allowed":true,"cost":20,"position":f.position}
		rescue=Guidance.project(f).interaction
		check(rescue.actions[0].text=="Revive" and rescue.actions[0].binding=="interact" and rescue.position==f.position,"boss fights still show actionable prompts")
		f.rescue={}
	f.role="Host";f.party_size=4
	check(Guidance.project(f).session_text=="Host  ·  4 player(s)\nHosting on UDP 24576","host port remains host-only presentation")
	f.role="Guest"
	check(not Guidance.project(f).session_text.contains("UDP"),"guest label does not claim to host")
	if not failed:print("PASS: pure world guidance, native warning geometry, prompt priorities, Garden crops, checkpoint, graft, Returning Root and revival hints and detached facts")
	quit(1 if failed else 0)
