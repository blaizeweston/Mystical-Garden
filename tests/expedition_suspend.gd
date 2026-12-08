extends SceneTree
## A real process boundary catches invalid saved object references and wall-clock deadlines.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="expedition_suspend" or not DirAccess.dir_exists_absolute("user://release-fixtures"):
		printerr("FAIL: isolated validation profile required")
		quit(1)
		return
	if not rejoin_rewards():
		printerr("FAIL: rejoin attribution preserves the newer profile and awards only verified pending rewards")
		quit(1)
		return
	for phase in ["write","read","reopen"]:
		var output := []
		var args := PackedStringArray(["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tests/support/suspended_process.gd","--quit-after","1500","--",phase])
		var code := OS.execute(OS.get_executable_path(),args,output,true)
		var log_text := "\n".join(output)
		if code!=0 or not ("verified "+phase in log_text) or "ERROR:" in log_text or "FAIL:" in log_text:
			printerr("FAIL: expedition restart ",phase," ",log_text)
			quit(1)
			return
	print("PASS: expedition saved, resumed and consumed across separate game processes")
	quit()


func rejoin_rewards() -> bool:
	const Profile = preload("res://character_profile.gd")
	const GuestProjection = preload("res://guest_profile_projection.gd")
	const Rewards = preload("res://monster_rewards.gd")
	var baseline := Profile.blank()
	baseline.xp[0] = 100
	baseline.monsters[0] = 5
	var receipt := {"revision":3,"digest":GuestProjection.digest(baseline)}
	var origin := "a".repeat(32)
	var parked := baseline.duplicate(true)
	parked.xp[0] += 10
	parked.monsters[0] += 2
	parked.plants[0] += 1
	var record := {"profile":parked,"projection":GuestProjection.build(parked,4,receipt),"manifest":Profile.ContentIDs.manifest()}
	var newer := baseline.duplicate(true)
	newer.active_class = 2
	newer.xp[0] += 800
	newer.monsters[0] += 7
	if not GuestProjection.admit(origin,newer.duplicate(true),{origin:receipt},record).is_empty(): return false
	var reconciled := GuestProjection.admit(origin,newer.duplicate(true),{origin:receipt},record,GuestProjection.reward_base(baseline,receipt))
	if reconciled.is_empty() or reconciled.profile.active_class != 2 or reconciled.profile.xp[0] != 910 or reconciled.profile.monsters[0] != 14 or reconciled.profile.plants[0] != 1:
		return false
	var ledger := Rewards.new()
	if not ledger.begin_expedition("guest",1,baseline.xp,baseline.monsters): return false
	ledger.rebase_expedition("guest",1,parked,reconciled.profile)
	var forfeited := ledger.forfeit_expedition("guest",1)
	return forfeited.xp == newer.xp and forfeited.monsters == newer.monsters
