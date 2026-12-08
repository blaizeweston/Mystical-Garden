extends SceneTree
const View=preload("res://garden_interaction_view.gd")
const Shell=preload("res://ui/gameplay/gameplay_ui.tscn")
const Catalog=preload("res://garden_interaction_catalog.gd")
const Crops=preload("res://garden_crop_catalog.gd")
const Parts=preload("res://weapon_parts.gd")
var failed:=false
var requests:Array=[]
var frames:Dictionary={}

class DisplayStage extends Node3D:
	const PLOTS=preload("res://stage.gd").PLOTS
	const HEART=preload("res://stage.gd").HEART
	var garden_edge:=Node3D.new()
	var heart_tree:Node3D
	var heart_unlocked:Array=["heart"]
	var experimental_garden:Node3D
	var bed_locations:Array=PLOTS.slice(0,3)
	var wet_slots:Dictionary={}
	func _ready():add_child(garden_edge)
	func bed_position(slot:int)->Vector3:return bed_locations[slot]
	func bed_positions()->Array:return bed_locations.duplicate()
	func display_plot_water(slot:int,wet:bool)->void:wet_slots[slot]=wet
	func station_position(_station:String)->Vector3:return Vector3(6,0,1)
	func root_tube(surface:SurfaceTool,_points:Array[Vector3],_start:float,_end:float):
		for point in [Vector3.ZERO,Vector3(.02,0,0),Vector3(0,.02,0)]:
			surface.set_normal(Vector3.UP);surface.set_uv(Vector2.ZERO);surface.add_vertex(point)

func _initialize():call_deferred("run")
func check(ok:bool,message:String):
	if not ok:failed=true;printerr("FAIL Garden view ports: ",message)
func payload(index:int)->Dictionary:return JSON.parse_string(requests[index].data.action.trim_prefix("garden:"))
func run():
	# No Game, actor registry, gameplay owner or persistence context is installed.
	var stage:=DisplayStage.new();root.add_child(stage)
	var ui=Shell.instantiate();root.add_child(ui)
	var view=View.new();view.configure(stage,ui)
	view.refresh_requested.connect(func(kind:String,_selection:Dictionary):view.present_feature(kind,frames.get(kind,{})))
	view.requested.connect(func(command:String,data:Dictionary):requests.append({"command":command,"data":data.duplicate(true)}))
	root.add_child(view);view.set_process(false)
	for child in view.get_children():child.set_process(false)
	var point:Dictionary=Catalog.point("heart_root_scar")
	frames.interaction={"context":"solo:1:a","present":true,"position":point.position,"wild":false,"nearest":point.id,
		"near_stations":[],"nearest_station":"","development":false,"motion":true,
		"data":{"version":1,"catalog":Catalog.signature,"revision":7,"available":[point.id],"observations":[],"clues":{},"focus":{"serial":1,"point":point.id}}}
	frames.crop={"context":"solo:1:a","present":true,"wild":false,"nearby_plot":-1,"position":point.position,"development":false,"motion":true,"data":{"version":2,"catalog":Crops.signature,"beds":[],"focus":{}}}
	var untouched:=frames.duplicate(true)
	view._process(0)
	check(view.panel.visible and view.title.text==point.name and view.cue_until==0,"first display opens the requested inspection without replaying an old cue")
	view.observe.pressed.emit();view.observe.pressed.emit()
	check(requests.size()==1 and payload(0).revision==7 and payload(0).point==point.id and payload(0).action=="observe","one pending observation emits only its current revision-bound request")
	check(frames==untouched,"views cannot mutate the supplied world facts")
	var relationship:Dictionary=Catalog.POINTS.filter(func(entry):return entry.get("visual","")=="relationship")[0]
	var old_roots:Mesh=view.points[relationship.id].get_node("Roots").mesh
	stage.bed_locations[0]+=Vector3(1,0,0)
	frames.interaction.structure_revision=1
	view._process(0)
	check(view.points[relationship.id].get_node("Roots").mesh!=old_roots,"a detached placement revision refreshes relationship art using current bed positions")
	frames.interaction.data.revision=8;frames.interaction.data.observations=[point.observation]
	view._process(0)
	check(view.cue_until>0 and view.observe.disabled and view.observe.text=="Recorded in this Garden","a new revision shows its cue and recorded state without granting anything")
	ui.close_panels();frames.interaction.context="guest:2:b";frames.interaction.data.focus={}
	view._process(0)
	check(view.cue_until==0 and not view.pending and not view.panel.visible,"a new session establishes a baseline without reopening or replaying the old observation")
	var known:Array=[];known.resize(24);known.fill(false);known[0]=true
	var counts:Array=Parts.empty_counts();counts[Parts.HOOK]=1
	var costs:Array=[];costs.resize(24);costs.fill(2)
	var shared_trophy := Parts.index_of("monster:root_shepherd")
	var reserved_trophy := Parts.index_of("monster:lantern_lure")
	var free_stash := counts.duplicate()
	var free_shared := Parts.empty_counts()
	free_shared[shared_trophy]=2
	counts[shared_trophy]=2
	counts[reserved_trophy]=3
	frames.station={"present":true,"status":"Ready","counts":counts,"knowledge":12,
		"available":{"stash":free_stash,"shared":free_shared},"discoveries":known,"reclamation_costs":costs}
	frames.interaction.near_stations=["monster_studies"];frames.interaction.nearest_station="monster_studies"
	frames.interaction.data.focus={"serial":2,"point":"monster_studies"}
	view._process(0)
	var ledger = view.station_controls
	check(view.station_panel.visible and not ledger.apply.disabled,"a stored trophy enables the Offering Altar view")
	check(ledger.trophy_list.get_child_count()==2 and ledger.trophies.has(Parts.HOOK)
		and ledger.trophies.has(shared_trophy) and not ledger.trophies.has(reserved_trophy),
		"the ledger lists positive free stock from either source and hides reserved-only or absent trophies")
	check(ledger.offering_knowledge.text.ends_with("12"),"the player sees current available Knowledge")
	for row in ledger.trophy_list.get_children():
		if row.get_meta("trophy_part")==Parts.HOOK:
			row.pressed.emit()
	check(ledger.source_pick.get_selected_metadata()=="stash" and ledger.offering_reward.text=="+4 Knowledge"
		and "1 → 0" in ledger.offering_balance.text,"a first offering previews the sole available source and its cost")
	ledger.apply.pressed.emit()
	check(requests.size()==2 and requests[1].data.action=="care_offer_"+str(Parts.HOOK)+"_stash" and frames.station.available.stash[Parts.HOOK]==1 and frames.station.counts[Parts.HOOK]==1,"station UI requests an offering from its explicit source without spending its displayed inventory")
	free_stash[Parts.HOOK]=0
	frames.station.studied=[shared_trophy]
	ledger.refresh()
	check(ledger.trophy_list.get_child_count()==1 and ledger.selected_trophy==shared_trophy
		and ledger.source_pick.get_selected_metadata()=="shared" and ledger.offering_reward.text=="+1 Knowledge",
		"depleted selections disappear and the replacement uses its current repeat reward")
	free_shared[shared_trophy]=0
	ledger.refresh()
	check(ledger.trophy_list.get_child_count()==0 and ledger.trophy_empty.visible
		and not ledger.trophy_offer.visible and ledger.apply.disabled,
		"empty stock leaves no rows or payable offering")
	ui.close_panels()
	var bed:Dictionary={"slot":0,"species":0,"cycle":"crop-a","revision":3,"stage":2,"opportunity":"patient_bud","compatible":true,"available":true,"preserved":false,
		"remaining":30.0,"growth_rate":1.0,"garden_remaining":30.0,"wild_remaining":15.0,"chance":.1,"base_chance":.1,"preserve_chance":.25,"extra_seconds":15.0,
		"watered":false,"spring_ready":true,"water_available":true,"flower_enabled":true}
	frames.crop.position=stage.bed_position(0);frames.crop.nearby_plot=0;frames.crop.data.beds=[bed];frames.crop.data.spring_water=true;frames.crop.data.focus={"serial":1,"slot":0}
	var crop=view.get_node("Crops");crop._process(0)
	check(crop.panel.visible and crop.bed_caption.text=="Cultivation Bed 1" and crop.outcome.text.contains("30s"),"crop inspector resolves its content labels and supplied growth times")
	crop.preserve.pressed.emit()
	check(requests.size()==2 and not crop.confirm.disabled,"selecting a crop card is a local preview")
	crop.confirm.pressed.emit();crop.confirm.pressed.emit()
	check(requests.size()==3 and payload(2).cycle=="crop-a" and payload(2).stage==2 and payload(2).revision==3
		and payload(2).action=="preserve_bud","confirmed crop choice captures its cycle, stage and revision and refuses a repeated pending click")
	ui.close_panels();crop.refresh_quick_water()
	check(crop.quick_water.visible,"watering control follows the nearby eligible crop and carried water facts")
	crop.quick_water.pressed.emit()
	check(payload(3).action=="water_crop" and payload(3).revision==3,"quick watering emits an ordinary Garden request")
	bed.sprinkler=true;bed.water_available=false;crop._process(0);crop.refresh_quick_water()
	check(stage.wet_slots[0] and not crop.quick_water.visible,"sprinkler coverage darkens soil and removes the quick watering action")
	crop.water_nearby()
	check(requests.size()==4,"sprinkler coverage suppresses a stale quick water action")
	bed.sprinkler=false;bed.water_available=true;crop._process(0)
	check(not stage.wet_slots[0],"the soil dries when automatic coverage ends")
	bed.stage=3;bed.revision=4;crop.flower_shortcut()
	check(requests.size()==5 and payload(4).action=="flower_crop" and payload(4).stage==3 and payload(4).revision==4 and frames.crop.data.beds[0].stage==3,"the seed harvest shortcut requests the mature crop without changing its displayed maturity")
	frames.crop.context="guest:2:new";frames.crop.data.focus={};crop._process(0)
	check(crop.waiting_until==0 and crop.last_bed.is_empty() and not crop.panel.visible,"a new crop context retires pending inspector state")
	frames.ambience={"wild":false,"motion":true,"water_position":Vector3(6.6,0,-.15),"position":Vector3(6.6,0,-.15),"development":false,"data":{"available":["spring_water"]}}
	var ambience=view.get_node("Ambience");ambience._process(.2)
	check(ambience.colonies.sheltered_spring.visible and ambience.colonies.sheltered_spring.multimesh.instance_count==8,"ambience uses the bounded authored local colony")
	frames.ambience.motion=false;ambience._process(.2)
	check(not ambience.colonies.sheltered_spring.visible,"ambient-motion settings hide local life without affecting gameplay")
	var cabinet = view.station_controls
	var personal_parts := Parts.empty_counts()
	var shared_parts := Parts.empty_counts()
	var definitions = preload("res://seed_catalog.gd").DEFINITIONS
	var thorn: int = definitions[0].part
	var moss: int = definitions[1].part
	var veil: int = definitions[2].part
	var undiscovered: int = definitions[3].part
	known[1]=true;known[2]=true
	costs[0]=3;costs[1]=3;costs[2]=4
	shared_parts[thorn]=2;personal_parts[thorn]=2
	shared_parts[moss]=1;personal_parts[veil]=4
	shared_parts[undiscovered]=20
	counts[thorn]=4;counts[moss]=3;counts[veil]=4;counts[undiscovered]=20
	frames.station.available={"stash":personal_parts,"shared":shared_parts}
	cabinet.open("seed_archive")
	check(cabinet.cabinet_grid.get_child_count()==2 and not cabinet.reclaimable.has(1) and not cabinet.reclaimable.has(3),
		"Seed Cabinet hides unaffordable or undiscovered species using free stock rather than stored totals")
	check(cabinet.cabinet_grid.get_child(0).get_meta("seed_species")==2 and cabinet.selected_seed==2,
		"rarity sort is the default and selects the rarest reclaimable seed")
	shared_parts[moss]=3
	cabinet.refresh()
	check(cabinet.cabinet_grid.get_children().map(func(card):return card.get_meta("seed_species"))==[2,1,0],
		"seeds of the same rarity are ordered by name")
	shared_parts[moss]=1
	cabinet.refresh()
	cabinet.cabinet_grid.get_child(1).pressed.emit()
	check(cabinet.reclaim_sources.item_count==2 and "Shared Garden" in cabinet.balance.text,
		"mixed stock produces both valid splits and routes the seed to the Garden")
	cabinet.reclaim_sources.select(1)
	cabinet.reclaim_sources.item_selected.emit(1)
	cabinet.cabinet_sort.select(1)
	cabinet.cabinet_sort.item_selected.emit(1)
	check(cabinet.cabinet_grid.get_child(0).get_meta("seed_species")==0 and cabinet.selected_seed==0
		and cabinet.reclaim_sources.get_selected_metadata()==2 and cabinet.cabinet_grid.get_child_count()==2,
		"name sort keeps the current seed and source split without exposing filtered plants")
	cabinet.reclaim_button.pressed.emit()
	check(requests.back().data.action=="care_reclaim_0_2" and personal_parts[thorn]==2 and shared_parts[thorn]==2,
		"confirmation submits the selected split without mutating the view's inventory")
	shared_parts[thorn]=0
	cabinet.refresh()
	check(cabinet.cabinet_grid.get_child_count()==1 and cabinet.selected_seed==2
		and "Personal stash" in cabinet.balance.text,
		"spent stock removes the card and falls forward to an affordable personal exchange")
	personal_parts[veil]=0
	cabinet.refresh()
	check(cabinet.cabinet_grid.get_child_count()==0 and cabinet.cabinet_empty.visible and cabinet.reclaim_button.disabled,
		"depleted stock displays an empty cabinet and disables reclamation")
	view.free();stage.free();ui.free()
	if not failed:print("PASS: standalone Garden views, detached frames, observation and crop identities, station intentions, context cleanup and ambient motion")
	quit(1 if failed else 0)
