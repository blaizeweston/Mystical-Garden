extends "res://tests/guarded_garden_actions.gd"
## Reuses only the disposable guarded title/lease fixture and disk assertions.
const Placement = preload("res://tests/support/garden_placement_case.gd")

func target_for(garden: Node, id: int) -> Vector2:
	var at: Vector2 = garden.construction.records[id].at
	return Placement.find(garden.construction, "bed", at, 0.2, garden.planar(world.players[1].pos), id)

func run() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("/.godot/vd/") or OS.get_environment("MYSTICAL_VALIDATION_RUN").is_empty():
		printerr("FAIL: this fixture requires the validation runner's disposable save root")
		quit(1)
		return
	set_meta(Gate.VALIDATION_ROUTE, true)
	if not open_world(true): quit(1); return
	world.players[1].pos = Vector3(0, 0, 1.5)
	var garden = world.stage.experimental_garden
	var id: int = garden.bed_ids[0]
	var before: Dictionary = garden._capture_development()
	var original := disk()
	var target := target_for(garden, id)
	check(target.is_finite(), "starting bed has a legal relocation")
	world.set_meta(&"guarded_gameplay_test_fault", fail_stage)
	check(not garden.place("bed", target, 0.2, id), "failed guarded stage refuses relocation")
	world.remove_meta(&"guarded_gameplay_test_fault")
	check(garden._capture_development() == before and disk() == original, "rollback restores live Garden and disk together")
	check(garden.place("bed", target, 0.2, id), "a confirmed rollback permits retry")
	var committed_position: Vector3 = world.stage.bed_position(0)
	# Receipt cleanup failure is a committed save, not permission to retry spending.
	target = target_for(garden, id)
	world.set_meta(&"guarded_gameplay_test_fault", func(phase, _path): return ERR_CANT_CREATE if phase == "publish_receipt" else OK)
	check(garden.place("bed", target, 0.2, id), "committed cleanup-pending relocation is applied")
	world.remove_meta(&"guarded_gameplay_test_fault")
	committed_position = garden.world(target)
	check(world.stage.bed_position(0).is_equal_approx(committed_position) and not world.persistence_session.can_write(),
		"live position follows committed bytes while pending recovery blocks further placement")
	var committed := disk()
	check(not garden.place("bed", target, 0.2, id) and disk() == committed, "pending cleanup cannot replay the transaction")
	check(Ops.recover(PackedStringArray([garden_path])).value.verified and disk()[garden_path] == committed[garden_path],
		"cleanup preserves committed layout")
	close_world()
	await process_frame
	if not open_world(): quit(1); return
	world.players[1].pos = Vector3(0, 0, 1.5)
	garden = world.stage.experimental_garden
	check(world.stage.bed_position(0).is_equal_approx(committed_position), "reopen retains committed relocation")
	id = garden.bed_ids[0]
	before = garden._capture_development()
	original = disk()
	target = target_for(garden, id)
	world.set_meta(&"guarded_gameplay_test_fault", func(phase, _path):
		return ERR_CANT_CREATE if phase in ["publish_commit_marker", "restore"] else OK)
	check(not garden.place("bed", target, 0.2, id), "uncertain outcome withholds success")
	world.remove_meta(&"guarded_gameplay_test_fault")
	check(garden._capture_development() == before and world.persistence_session.pending_notice().contains("uncertain"),
		"uncertainty retains last confirmed live layout and blocks unsafe replay")
	var uncertain := disk()
	check(not garden.place("bed", target, 0.2, id) and disk() == uncertain, "uncertain request cannot repeat")
	check(Ops.recover(PackedStringArray([garden_path])).value.verified and disk() == original, "reverse recovery restores original saved layout")
	close_world()
	await process_frame
	if not open_world(): quit(1); return
	check(world.stage.bed_position(0).is_equal_approx(committed_position) and world.persistence_session.can_write(),
		"reconciled reopen restores safe construction without tentative relocation")
	await check_batch_transactions()
	await check_direct_purchase()
	close_world()
	await process_frame
	if not failed: print("PASS: guarded Garden layout rollback, committed cleanup, uncertain outcome, replay refusal and reconciled reopen")
	quit(1 if failed else 0)

func check_batch_transactions() -> void:
	var garden=world.stage.experimental_garden
	world.players[1].pos=Vector3(0,0,1.5)
	world.progress.knowledge=100
	world.progress.garden_development.energy=100
	world.garden_action(1,"heart_start_cultivation_grounds")
	check(garden.construct("bed",world.progress.structures.revision),"prepare a second stored member")
	var ids: Array=garden._stored_ids("bed")
	if ids.size()!=2:check(false,"two owned members available for guarded placement");return
	garden.open_development();garden.build_button.pressed.emit()
	var at:=Placement.find(garden.construction,"bed",Vector2(2.34,-4.58),0.0,Vector2(0,1.5))
	check(at.is_finite(),"guarded stack has a legal destination")
	garden.build_target=at
	var before:=disk()
	var revision: int=world.progress.structures.revision
	world.set_meta(&"guarded_gameplay_test_fault",fail_stage)
	garden._confirm_placement()
	world.remove_meta(&"guarded_gameplay_test_fault")
	check(garden.build_moving==ids[0] and garden.build_remaining==2 and world.progress.structures.revision==revision and disk()==before,
		"verified rollback leaves the same selected stack member, count and save bytes")
	world.set_meta(&"guarded_gameplay_test_fault",func(phase,_path):return ERR_CANT_CREATE if phase=="publish_receipt" else OK)
	garden._confirm_placement()
	world.remove_meta(&"guarded_gameplay_test_fault")
	check(world.progress.structures.instances[ids[0]].placed and not world.progress.structures.instances[ids[1]].placed and not garden.placement_active() and not world.persistence_session.can_write(),
		"committed cleanup-pending placement consumes exactly one member and closes the batch")
	var committed:=disk()
	garden._confirm_placement()
	check(disk()==committed,"stale confirmation cannot continue the committed cleanup-pending batch")
	check(Ops.recover(PackedStringArray([garden_path])).value.verified,"recover the completed placement")
	close_world();await process_frame
	if not open_world():return
	garden=world.stage.experimental_garden
	world.players[1].pos=Vector3(0,0,1.5)
	check(garden._stored_ids("bed")==[ids[1]] and world.progress.structures.instances[ids[0]].placed,"reopening preserves the exact remaining stack")
	garden.open_development();garden.build_button.pressed.emit()
	at=Placement.find(garden.construction,"bed",Vector2(0.17,5.58),0.0,Vector2(0,1.5))
	check(at.is_finite() and garden.placement_active() and garden.build_moving==ids[1],"remaining stack has a valid placement after recovery")
	garden.build_target=at
	before=disk()
	world.set_meta(&"guarded_gameplay_test_fault",func(phase,_path):return ERR_CANT_CREATE if phase in ["publish_commit_marker","restore"] else OK)
	garden._confirm_placement()
	world.remove_meta(&"guarded_gameplay_test_fault")
	# The transaction owner intentionally holds tentative serializer state
	# frozen until recovery. The projected layout must remain confirmed.
	check(not garden.placement_active() and not world.persistence_session.can_simulate() and not world.persistence_session.can_write() and not garden.construction.records.has(ids[1]),"uncertain durability closes placement and keeps the last confirmed layout")
	var uncertain:=disk()
	garden._confirm_placement()
	check(disk()==uncertain,"uncertain placement cannot replay before recovery")
	check(Ops.recover(PackedStringArray([garden_path])).value.verified and disk()==before,"recovery returns the remaining member to its confirmed state")
	close_world();await process_frame
	if not open_world():return
	check(world.stage.experimental_garden._stored_ids("bed")==[ids[1]] and world.persistence_session.can_write(),"reconciled reopen exposes the remaining member once")


func check_direct_purchase() -> void:
	var garden = world.stage.experimental_garden
	world.players[1].pos = Vector3(0,0,1.5)
	var progress = world.progress
	var cost: Dictionary = garden.Build.CATALOG.bed.cost
	var opened: Dictionary = progress.structures.duplicate(true)
	var before := disk()
	var energy: int = progress.garden_development.energy
	var built: int = progress.archive.garden.get("built", 0)
	var plot_count: int = progress.plots.size()
	var target := Placement.find(garden.construction,"bed",Vector2(2.34,-4.58),0.0,Vector2(0,1.5))
	check(target.is_finite(), "direct construction fixture finds a legal site")
	garden.open_development()
	garden.management_tabs.current_tab = 1
	check(not garden.construct_button.disabled and not garden.construct_place_button.disabled, "Construct offers both store and place for an affordable recipe")
	garden.construct_place_button.pressed.emit()
	check(garden.placement_active() and garden.build_purchase and not garden.build_repeat and progress.structures == opened and disk() == before,
		"opening direct placement creates only a ghost")
	garden.build_target = Vector2.ZERO
	garden._confirm_placement()
	check(garden.placement_active() and progress.structures == opened and progress.garden_development.energy == energy and disk() == before,
		"invalid ground does not debit or store a structure")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	garden.build_input(escape)
	await process_frame
	check(garden.development_dialog.visible and garden.management_tabs.current_tab == 1 and not garden.placement_active() and progress.structures == opened and disk() == before,
		"cancelling direct placement returns to Construct without a purchase")

	garden.construct_place_button.pressed.emit()
	garden.build_target = target
	world.set_meta(&"guarded_gameplay_test_fault", fail_stage)
	garden._confirm_placement()
	world.remove_meta(&"guarded_gameplay_test_fault")
	check(garden.placement_active() and progress.structures == opened and progress.garden_development.energy == energy and progress.plots.size() == plot_count and disk() == before,
		"guarded rollback restores payment, instance, plot and save bytes together")
	garden._confirm_placement()
	await process_frame
	var id: int = opened.next_id
	var placed: Dictionary = progress.structures.instances.get(id, {})
	check(placed.get("placed", false) and placed.get("paid", {}) == cost and placed.get("slot", -1) == plot_count and progress.plots.size() == plot_count + 1,
		"direct construction creates a placed bed with its own slot and payment receipt")
	check(not garden.placement_active() and garden.development_dialog.visible and progress.structures.revision == opened.revision + 1 and progress.garden_development.energy == energy - cost.energy and progress.archive.garden.built == built + 1,
		"successful confirmation debits exactly once and returns to Construct")
	var committed := disk()
	garden._confirm_placement()
	check(disk() == committed, "a repeated confirmation cannot replay the purchase")
	garden.development_dialog.hide()
