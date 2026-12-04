extends SceneTree

const Roster = preload("res://encounter_roster.gd")

var failed := false


func check(ok: bool, description: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL encounter roster: ", description)


func spawn_plan(roster, hp: int) -> Dictionary:
	return {"spawn_token": roster.reserve_token(), "hp": hp, "pos": Vector3(2, 0, 3),
		"windup": 0, "rooted_until": 0, "ranged": true, "blast": Vector3.ZERO,
		"traits": {"slow": 100}}


func _initialize() -> void:
	var roster := Roster.new(20)
	var plan := spawn_plan(roster, 10)
	check(roster.register_scout(plan) == 0 and roster.scout_count() == 1,
		"spawn enters the active roster in its packet seat")
	var first := roster.token(0)
	check(not plan.has("hp") and not plan.has("spawn_token"), "tactics cannot write authoritative HP or identity")
	var view := roster.scout_view(0)
	view.hp = 200
	view.traits.slow = 500
	check(roster.hp(0) == 10 and roster.scout(0).traits.slow == 100,
		"detached views cannot change health or nested tactics")
	var savepoint := roster.savepoint()

	check(roster.apply_damage(0, 100, first) == 10 and roster.death_pending(0) and not roster.cleared(),
		"resolved damage clamps to remaining HP and a living leader holds the gate")
	check(roster.confirm_death(0) and not roster.confirm_death(0), "a death is published once")
	var replacement := spawn_plan(roster, 12)
	roster.register_scout(replacement, 0)
	var second := roster.token(0)
	check(second != first and roster.apply_damage(0, 5, first) == 0 and roster.hp(0) == 12,
		"delayed damage cannot cross a reused scout seat")
	check(roster.scout_pack(0) == PackedFloat32Array([2, 3, 12, 0, 0, 1, 0, 0]),
		"the roster supplies detached scalar projections in existing packet order")
	check(roster.apply_damage(-1, 20) == 20 and not roster.cleared(),
		"a surviving scout holds clearance after the leader dies")
	roster.despawn(0)
	check(roster.cleared() and not roster.death_pending(0), "despawn clears membership without creating a kill")

	roster.restore_savepoint(savepoint)
	check(roster.token(0) == first and roster.hp(0) == 10 and not roster.cleared(),
		"rollback restores the original occupancy and hit points")
	var replay := roster.scout_view(0)
	roster.register_scout(replay, 0)
	var replay_identity := roster.token(0)
	check(replay_identity > second and roster.apply_damage(0, 5, first) == 0,
		"a copied view cannot replay a consumed spawn token")
	roster.begin_floor(30)
	check(roster.scout_count() == 0 and roster.hp(-1) == 30,
		"the next floor replaces active membership and leader health")
	roster.register_scout(spawn_plan(roster, 10))
	check(roster.token(0) > replay_identity and roster.apply_damage(0, 5, first) == 0,
		"floor travel and rollback never recycle a consumed identity")

	var leader_identity := roster.spawn_identity(-1)
	var leader_hp := roster.hp(-1)
	roster.register_leader_tactics(spawn_plan(roster,99))
	check(roster.spawn_identity(-1)==leader_identity and roster.hp(-1)==leader_hp,
		"late role-body attachment preserves the same leader identity and health")

	# Gravegraft's actual resource debit and fresh combat token are one
	# roster operation. A rollback restores both with no token reuse.
	roster.begin_floor(30)
	var source:=spawn_plan(roster,20);source.kind=15;source.max_hp=20
	var fallen:=spawn_plan(roster,10);fallen.kind=0;fallen.max_hp=10
	roster.register_scout(source);roster.register_scout(fallen)
	var source_token:=roster.token(0);var dead_token:=roster.token(1)
	roster.apply_damage(1,10,dead_token)
	check(not roster.can_reanimate(1,dead_token),"unconfirmed HP loss is not a genuine defeated life")
	roster.confirm_death(1)
	check(roster.can_reanimate(1,dead_token),"confirmed original defeat eligible")
	var before_rite:=roster.savepoint()
	var historical:=before_rite.duplicate(true)
	for row in historical.scouts:
		row.erase("defeated");row.erase("revived_from")
	roster.restore_savepoint(historical)
	check(not roster.can_reanimate(1,dead_token),"historical ended body without defeat proof is not fabricated as an eligible corpse")
	roster.restore_savepoint(before_rite)
	var returned:=spawn_plan(roster,4);returned.kind=0;returned.max_hp=10
	check(not roster.reanimate(0,source_token,1,dead_token,returned,20,4) and roster.hp(0)==20 and roster.hp(1)==0,"fatal self cost refused atomically")
	check(roster.reanimate(0,source_token,1,dead_token,returned,4,4) and roster.hp(0)==16 and roster.hp(1)==4 and roster.reanimated(1),"actual fresh restored life and exact caster debit")
	var revived_token:=roster.token(1)
	check(revived_token>dead_token and roster.apply_damage(1,100,dead_token)==0 and not roster.reanimate(0,source_token,1,dead_token,returned,4,4),"stale contact and duplicate rite cannot target the fresh life")
	roster.restore_savepoint(before_rite)
	check(roster.hp(0)==20 and roster.can_reanimate(1,dead_token),"verified rollback restores original corpse and caster health together")
	returned=spawn_plan(roster,4);returned.kind=0;returned.max_hp=10
	check(roster.reanimate(0,source_token,1,dead_token,returned,4,4) and roster.token(1)>revived_token and roster.valid_reanimation_records(),"retry admits a fresh non-recycled combat token once")
	roster.apply_damage(1,4,roster.token(1));roster.confirm_death(1)
	check(not roster.can_reanimate(1) and roster.valid_reanimation_records(),"second life never yields another eligible corpse")

	if not failed:
		print("PASS: encounter roster membership, detached projections, damage, death, stale token, clearance and rollback")
	quit(int(failed))
