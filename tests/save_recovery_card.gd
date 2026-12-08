extends SceneTree

const Gate = preload("res://persistence_writer_integration.gd")
const Ops = preload("res://persistence_operations.gd")
const Batch = preload("res://save_batch.gd")
const Backup = preload("res://persistence_save_backup.gd")
const G := "user://saves/slot_1/garden.cfg"
const P := "user://saves/characters/slot_1/character.cfg"
const DAMAGE := "[damaged]\nvalue = 1\n"
var failed := false

func _initialize() -> void:
 call_deferred("run")

func check(ok: bool, message: String) -> void:
 if not ok:
  failed = true
  printerr("FAIL: ", message)

func commit_pair(garden: PackedByteArray, traveler: PackedByteArray, fault := Callable()) -> Dictionary:
 return Ops._run_batch(PackedStringArray([G, P]), G, func(stage, _context):
  stage.call(G, garden)
  stage.call(P, traveler), false, fault)

func change(path: String, section: String, key: String, value: Variant) -> PackedByteArray:
 var file := ConfigFile.new()
 check(file.load(path) == OK, "fixture reads existing save")
 file.set_value(section, key, value)
 return file.encode_to_text().to_utf8_buffer()

func run() -> void:
 set_meta(Gate.VALIDATION_ROUTE, true)
 var menu = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
 root.add_child(menu)
 current_scene = menu
 await process_frame
 check(menu.production_route and menu.production_backend_ready, "production title and native backend")
 check(Ops.Layout.is_canonical(G, Ops.Layout.directories()), "fixture path is canonical")
 check(menu.characters.create_guarded(0, "Rowan", 1, []).value.error == OK, "create real traveler")
 check(menu.storage.new_world_guarded(0, false, "", "Willowrest").value.error == OK, "create real Garden")
 var garden := change(G, "garden", "knowledge", 55)
 var profile := change(P, "character", "last_played", 123)
 var written := commit_pair(garden, profile)
 check(written.ran and written.value.outcome.outcome == Batch.Outcome.COMMITTED, "pair committed")
 check(Backup.read(G).get("bytes") == garden and Backup.read(P).get("bytes") == profile, "both copies match committed bytes")

 var pending_garden := change(G, "garden", "knowledge", 79)
 var pending_profile := change(P, "character", "last_played", 456)
 var interrupted := commit_pair(pending_garden, pending_profile, func(phase, path):
  return ERR_FILE_CANT_WRITE if phase == "save_backup" and path == P + Backup.SUFFIX else OK)
 check(interrupted.ran and interrupted.value.outcome.outcome == Batch.Outcome.COMMITTED_CLEANUP_PENDING, "copy failure leaves durable commit evidence")
 check(FileAccess.file_exists(G + ".transaction") and Backup.read(P).get("bytes") == profile and Ops.review_save_backup(P).is_empty(), "previous copy cannot authorize a restore during newer transaction")
 menu.review_recovery(G)
 check(menu.recovery_confirmation.get_ok_button().text == "Verify and recover" and menu.recovery_confirmation.affected.get_child_count() == 2, "transaction card lists the affected Garden and traveler")
 check(not menu.recovery_confirmation.file_scroll.visible, "file details start collapsed")
 menu.recovery_confirmation.disclosure.set_pressed(true)
 check(menu.recovery_confirmation.file_scroll.visible and menu.recovery_confirmation.file_details.text.contains(P), "disclosure shows linked files")
 menu.recovery_confirmation.confirmed.emit()
 check(Backup.read(G).get("bytes") == pending_garden and Backup.read(P).get("bytes") == pending_profile, "recovery completes exact latest copies")

 check(Batch._write_bytes(G, DAMAGE.to_utf8_buffer()) == OK, "damage Garden primary")
 menu.select_slot(0)
 check(not menu.garden_recovery_button.disabled and menu.continue_button.disabled, "normal title flags damaged Garden")
 menu.garden_recovery_button.pressed.emit()
 check(menu.recovery_confirmation.get_ok_button().text == "Restore backup" and not menu.recovery_confirmation.get_ok_button().disabled, "valid copy is offered")
 check(menu.recovery_confirmation.affected.get_child(0).get_child(0).text.contains("Willowrest"), "Recovery Card names the Garden")
 check(Batch._write_bytes(G, "[damaged]\nvalue = 2\n".to_utf8_buffer()) == OK, "change Garden after review")
 menu.recovery_confirmation.confirmed.emit()
 check(FileAccess.get_file_as_string(G) == "[damaged]\nvalue = 2\n" and menu.recovery_confirmation.get_ok_button().disabled, "stale review cannot overwrite")
 menu.recovery_confirmation.hide()
 menu.review_recovery(G)
 menu.recovery_confirmation.confirmed.emit()
 check(FileAccess.get_file_as_bytes(G) == pending_garden and FileAccess.get_file_as_bytes(P) == pending_profile, "recover Garden without changing traveler")
 var archives := G.get_base_dir().path_join("backups")
 var damaged_copy := false
 for directory in DirAccess.get_directories_at(archives):
  if directory.begins_with("recovery-"):
   damaged_copy = FileAccess.get_file_as_string(archives.path_join(directory).path_join(G.get_file())) == "[damaged]\nvalue = 2\n"
 check(damaged_copy and Backup.read(G).get("bytes") == pending_garden, "retain damaged original and verified copy")

 check(DirAccess.remove_absolute(P) == OK, "remove traveler primary")
 menu.select_character(0)
 check(menu.character_summary(0).state == "invalid" and not menu.character_recovery_button.disabled, "missing traveler with backup is flagged")
 menu.character_recovery_button.pressed.emit()
 check(menu.recovery_confirmation.affected.get_child(0).get_child(0).text.contains("Rowan"), "Recovery Card names the traveler")
 menu.recovery_confirmation.confirmed.emit()
 check(FileAccess.get_file_as_bytes(P) == pending_profile and menu.character_summary(0).name == "Rowan", "restore missing traveler from its exact copy")

 var mirror := FileAccess.get_file_as_bytes(P + Backup.SUFFIX)
 check(Batch._write_bytes(P, DAMAGE.to_utf8_buffer()) == OK, "damage traveler primary")
 check(Batch._write_bytes(P + Backup.SUFFIX, mirror + PackedByteArray([0])) == OK, "damage the checksum of the copy")
 menu.review_recovery(P)
 check(menu.recovery_confirmation.get_ok_button().disabled and menu.recovery_confirmation.status.text == "Recovery unavailable", "corrupt copy cannot authorize restore")
 check(FileAccess.get_file_as_string(P) == DAMAGE, "both damaged files are left in place")
 menu.recovery_confirmation.hide()
 check(Batch._write_bytes(P, pending_profile) == OK, "restore disposable fixture for deletion")
 var removed = menu.characters.delete_character_guarded(0, true, FileAccess.get_sha256(P))
 check(removed.value.error == OK and not FileAccess.file_exists(P + Backup.SUFFIX) and menu.character_summary(0).state == "empty", "intentional deletion retires mirror and leaves the slot empty")
 print("FAIL: Save Recovery Card" if failed else "PASS: Save Recovery Card")
 quit(1 if failed else 0)
