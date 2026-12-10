extends SceneTree

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")
const SessionCase = preload("res://tests/support/session_case.gd")

const Codec = preload("res://world_snapshot.gd")
const Encounter = preload("res://encounter_config.gd")
const Network = preload("res://network_settings.gd")
var failed := false


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL snapshot: ", message)


func run() -> void:
	var game := preload("res://world.tscn").instantiate()
	game.progress.path = "user://snapshot-codec/garden.cfg"
	game.local_character.path = "user://snapshot-codec/profile.cfg"
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)

	var people: Dictionary = {}
	var appearance := PackedByteArray([3, 2, 1, 2, 1, 1, 100, 0, 37, 83, 75, 41, 98, 0, 1, 0, 1])
	var p: Dictionary = game.player_snapshot(1, false)[1]
	for i in Network.MAX_PLAYERS:
		people[i + 1] = p.duplicate(true)
		var actor: Dictionary = people[i + 1]
		actor.pos = Vector3(i+.125, 0, i-.25)
		actor.velocity = Vector3(-2.5, 0, 3.125)
		actor.appearance = appearance
		actor.motion_ack = {"ack":65537, "partial":.03125, "partial_sequence":65538}
		actor.pose = 12350
		actor.party_slot = i
		actor.wild = i > 0
		if i>0: actor.erase("garden_layout_revision")
		actor.wallet = i * 7
		actor.fallen = i == 3
		actor.hp = 87.5
		actor.lost_health = 15
		actor.vitals_revision = 10
		actor.damage_seq = 7
		actor.damage_amount = 11
	actor_attack(people[2], false)
	actor_attack(people[3], true)
	people[1].garden_layout_revision = -1
	for profile in preload("res://weapon_motion.gd").PROFILES.values():
		check(Codec.CLIPS.has(profile.clip) and Codec.DELIVERIES.has(profile.delivery), "weapon presentation IDs are in the wire dictionary")
		for clip in profile.get("variants", {}).values():
			check(Codec.CLIPS.has(clip), "weapon variant clip is in the wire dictionary")
		for variant: Dictionary in profile.get("basic_variants",[]):
			check(Codec.CLIPS.has(variant.clip),"basic variant clip has a compact snapshot ID")
	for clip in preload("res://subclass_combat.gd").CLIPS.values():
		check(Codec.CLIPS.has(clip), "class presentation IDs are in the wire dictionary")

	var campaign: PackedInt32Array = game.campaign_snapshot()
	campaign[8] = 2147483647
	campaign[9] = 74
	var scouts := PackedFloat32Array()
	for i in Encounter.MAX_SCOUTS:
		scouts.append_array(PackedFloat32Array([i+.125,-i-.25,99-i,i%2,i%4,(i+1)%2,i+.5,-i-.5]))
	var leader := Vector3(2.5, 0, -3.125)
	var drop := Vector3(-8.5, 0, 4.25)
	var frame := Codec.encode(10, people, campaign, scouts, leader, 487, 500, drop, 74, 25)
	check(Codec.CLIPS.find("Attack_spear_sweep")==24 and Codec.CLIPS.find("Attack_whip_sweep")==25,
		"existing protocol-41 clip IDs retain their indices")
	var established_attacks := ["Attack_wand_forward", "Attack_wand_sweep", "Attack_focus_push", "Attack_focus_gather", "Attack_bow_upright", "Attack_bow_canted", "Attack_crossbow_raised", "Attack_crossbow_low", "Attack_ring_sidearm", "Attack_ring_rising", "Attack_knives_right", "Attack_knives_left"]
	for index in established_attacks.size():
		check(Codec.CLIPS.find(established_attacks[index])==28+index, "existing multiplayer attack keeps its published clip ID")
	for clip in ["Attack_rootblade_forehand","Attack_rootblade_backhand","Attack_staff_forward","Attack_staff_side"]:
		var named_people:=people.duplicate(true)
		named_people[1].attack_anim.clip=clip
		var named_frame:=Codec.encode(10,named_people,campaign,scouts,leader,487,500,drop,74,25)
		var named:=Codec.decode(named_frame)
		check(named_frame.size()==frame.size() and not named.is_empty() and named.people[1].attack_anim.clip==clip,
			"Reviewed weapon clip round-trips without changing snapshot size")
	var held_people:=people.duplicate(true)
	held_people[2].attack_anim.merge({"maintaining":true,"delivery":"crescent","reach":1.7,"span":1.407,"clip":""},true)
	var held_frame:=Codec.encode(10,held_people,campaign,scouts,leader,487,500,drop,74,25)
	var held:=Codec.decode(held_frame)
	check(held_frame.size()==frame.size() and not held.is_empty() and held.people[2].attack_anim.maintaining and held.people[2].attack_anim.delivery=="crescent" and is_equal_approx(held.people[2].attack_anim.reach,1.7),"maintained front round-trips at the original frame size")
	held_people[2].attack_anim.merge({"maintaining":true,"delivery":"tether","reach":3.3,"span":0.0,"clip":"Attack_wand_forward","tether_point":Vector3(1.25,0,-2.75),"tether_pulsed":true},true)
	var tether_frame:=Codec.encode(10,held_people,campaign,scouts,leader,487,500,drop,74,25)
	var tether:=Codec.decode(tether_frame)
	check(tether_frame.size()==frame.size() and not tether.is_empty() and tether.people[2].attack_anim.tether_pulsed and tether.people[2].attack_anim.tether_point==Vector3(1.25,0,-2.75) and tether.people[2].attack_anim.direction.is_equal_approx(Vector3(held_people[2].pos).direction_to(Vector3(1.25,0,-2.75))),"tether endpoint and derived direction round-trip without extra bytes")
	held_people[2].frame=2;held_people[2].weapon_kind=2
	held_people[2].attack_anim.merge({"maintaining":false,"delivery":"projectile","span":0.0,"clip":"Attack_ring_sidearm","direction":Vector3.RIGHT,"disc_away":true,"disc_point":Vector3(1.237,0,-2.754)},true)
	var disc_frame:=Codec.encode(11,held_people,campaign,scouts,leader,487,500,drop,74,25)
	var disc:=Codec.decode(disc_frame)
	check(disc_frame.size()==frame.size() and not disc.is_empty() and disc.people[2].attack_anim.disc_away and disc.people[2].attack_anim.disc_point.distance_to(Vector3(1.237,0,-2.754))<.01 and disc.people[2].attack_anim.direction==Vector3.RIGHT and disc.people[2].attack_anim.span==0.0,"away disc coordinates retain actual aim and packet size")
	var retired_route := frame.duplicate()
	retired_route.encode_s32(Codec.HEADER, 3)
	check(Codec.decode(retired_route).is_empty(), "retired route fails before any actor projection")
	var present_altar := frame.duplicate()
	var altar_offset := Codec.HEADER + Encounter.GRAFT_ALTAR_PRESENT * 4
	present_altar.encode_s32(altar_offset, 1)
	check(Codec.decode(present_altar).campaign[Encounter.GRAFT_ALTAR_PRESENT] == 1, "the host's altar flag fits the existing packet")
	present_altar.encode_s32(altar_offset, 2)
	check(Codec.decode(present_altar).is_empty(), "non-boolean altar flags fail before guest projection")
	check(campaign[2] == 0 and campaign[3] == 0 and campaign[4] == 0 and campaign[5] == 0 and campaign[Encounter.BOSS_DISCOVERED] == 0, "retired fields stay reserved and ordinary encounter has no boss reveal")
	for kind in [20,21,22,23]:
		var boss_campaign := campaign.duplicate()
		boss_campaign[Encounter.BOSS_KIND]=kind
		boss_campaign[Encounter.BOSS_DISCOVERED]=1
		var boss_frame := Codec.encode(10,people,boss_campaign,scouts,leader,487,500,drop,74,25)
		check(boss_frame.size()==frame.size() and Codec.decode(boss_frame).get("campaign",PackedInt32Array()) == boss_campaign,"boss discovery round-trips without expanding the frame")
		var invalid := boss_frame.duplicate()
		invalid.encode_s32(Codec.HEADER+4*Encounter.BOSS_DISCOVERED,2)
		check(Codec.decode(invalid).is_empty(),"nonboolean boss discovery rejected")
		invalid=boss_frame.duplicate();invalid.encode_s32(Codec.HEADER+4*Encounter.BOSS_KIND,-1)
		check(Codec.decode(invalid).is_empty(),"nonboss reveal rejected")
		invalid=boss_frame.duplicate();invalid.encode_s32(32,0)
		check(Codec.decode(invalid).is_empty(),"defeated boss cannot be revealed")
	var viewer := Codec.for_viewer(frame, 317, true, true)
	check(frame.size() == Codec.MAX_FRAME and frame.size() <= Codec.PAYLOAD_BUDGET, "full four-player and twenty-scout frame fits the budget")
	var decoded := Codec.decode(viewer)
	if not decoded.is_empty():
		check(decoded.enemy == leader and decoded.drop == drop and decoded.hp == 487 and decoded.depth == 74
			and decoded.scouts == scouts and decoded.campaign == campaign, "world and all twenty scout states round-trip")
		check(decoded.carried == 317 and decoded.flags == 31 and Codec.decode(frame).flags == 25, "private drop, pouch and inventory stay recipient-specific")
		var actor: Dictionary = decoded.people[4]
		check(actor.pos == people[4].pos and actor.velocity == people[4].velocity and actor.motion_ack == people[4].motion_ack
			and actor.motion_epoch == str([campaign[0],74,2147483647,true,true]), "motion inputs and reconstructed epoch match")
		check(actor.appearance == appearance and actor.pose == 12350 and actor.hp == 87.5 and actor.damage_seq == 7
			and actor.damage_amount == 11 and actor.enemy_max_hp == 500, "all appearance controls, vitals and maximum round-trip")
		check(actor.wallet == 21 and decoded.people[2].wallet == 7, "per-player wallets use the existing fast-frame field")
		check(decoded.people[2].attack_anim == people[2].attack_anim and decoded.people[3].attack_anim == people[3].attack_anim,
			"weapon and class pose fields including null direction round-trip")
		check(decoded.people[1].garden_layout_revision == -1 and not actor.has("garden_layout_revision"), "Garden reveal sentinel is distinct from an absent layout")
	else:
		check(false, "valid full frame decodes")

	game.receive_state(viewer)
	check(game.guest_replication.sequence() == 10 and game.guest_replication.enemy_hp() == 487 and game.encounter.hp() != 487, "production receive commits a valid snapshot")
	var events: int = game.combat_event_serial
	# Application-level loss/reorder injection through the production receiver.
	# Sequence 11 is missed, then arrives late. An invalid 13 must not poison the sequence.
	game.receive_vitals({1:{"revision":11,"hp":61,"max_hp":100,"damage_seq":8,"damage_amount":12}})
	var newest_people := people.duplicate(true)
	newest_people[1].wild = true
	newest_people[1].wallet = 11
	var newest := Codec.for_viewer(Codec.encode(12, newest_people, campaign, scouts, leader, 455, 500, drop, 74, 25), 317, true, true)
	game.receive_state(newest)
	var late := viewer.duplicate()
	late.encode_u64(0, 11)
	game.receive_state(late)
	game.receive_state(newest)
	var invalid := newest.duplicate()
	invalid.encode_u64(0, 13)
	game.receive_state(invalid.slice(0, -1))
	check(game.guest_replication.sequence() == 12 and game.guest_replication.gap_count() == 1 and game.guest_replication.rejected_count() == 2,
		"skipped, reordered, duplicate and truncated frames are distinguished")
	check(game.guest_replication.enemy_hp() == 455 and game.players[1].hp == 61 and game.players[1].damage_seq == 8
		and game.players[1].wallet == 11, "latest wallet and newer reliable vitals survive reordered frames")
	game.receive_state(invalid)
	check(game.guest_replication.sequence() == 13 and game.combat_event_serial == events, "valid successor applies without replaying combat events")
	newest_people[1].wild = false
	newest_people[1].wallet = 0
	var recovered := Codec.for_viewer(Codec.encode(16, newest_people, campaign, scouts, leader, 314, 500, drop, 74, 25), 317, true, true)
	# The reliable receiver now requires an accepted connection binding. Keep
	# codec actors above as detached wire data, then set up this receiving guest.
	SessionCase.set_role(game,"Guest")
	var connection: String = game.network_session.accepted_connection_key()
	var owner_details := {"snapshot_recovery":recovered, "snapshot_roster":{1:"Recovered name"},"session_binding":connection}
	var details := var_to_bytes(owner_details).compress(FileAccess.COMPRESSION_DEFLATE)
	var garden_state: Array = game.garden_snapshot()
	if game.stage.experimental_garden != null: garden_state.append(game.stage.experimental_garden.snapshot())
	var garden := var_to_bytes(garden_state).compress(FileAccess.COMPRESSION_DEFLATE)
	var old_details := owner_details.duplicate(true)
	old_details.session_binding = "obsolete-connection-binding"
	game.receive_details(var_to_bytes(old_details).compress(FileAccess.COMPRESSION_DEFLATE),garden,[],"obsolete")
	check(game.guest_replication.sequence() == 13 and not game.guest_replication.has_details() and game.guest_replication.details_key().is_empty(),
		"old connection details cannot replace the owner view or apply recovery")
	game.receive_details(details, garden, [], "fixture")
	check(game.guest_replication.sequence() == 16 and game.guest_replication.enemy_hp() == 314 and game.players[1].hp == 61
		and game.players[1].display_name == "Recovered name" and game.players[1].wallet == 0,
		"reliable details recover the latest wallet after fast-channel silence")
	game.receive_state(recovered)
	game.receive_details(details, garden, [], "fixture")
	game.apply_world_snapshot(newest, true)
	check(game.guest_replication.sequence() == 16 and game.combat_event_serial == events
		and not ExpeditionCase.is_wild(game.players[1]) and game.players[1].wallet == 0,
		"duplicate and stale frames cannot replay effects or restore a departed wallet")
	invalid[49] = Network.MAX_PLAYERS + 1
	check(Codec.decode(invalid).is_empty(), "impossible player count refused")
	var over := scouts.duplicate()
	over.append_array(PackedFloat32Array([0,0,0,0,0,0,0,0]))
	check(Codec.encode(1, people, campaign, over, leader, 1, 1, drop, 1, 0).is_empty(), "oversized occupancy is never silently truncated")
	game.session_world.offline()
	game.queue_free()
	await process_frame
	if not failed:
		print("PASS: bounded full world snapshot, receiver convergence, sequence and reliable-vitals isolation")
	quit(int(failed))


func actor_attack(player: Dictionary, cast: bool) -> void:
	player.attack_anim = {"active":true, "phase":.25, "combo":321, "duration":550,
		"clip":"Attack_whip" if cast else "Attack_blade_line", "form":"cast" if cast else "weapon",
		"direction":null if cast else Vector3(-.5, 0, .25)}
	if not cast:
		player.attack_anim.merge({"aim_live":true, "charging":false, "maintaining":false, "delivery":"projectile", "reach":8.25, "span":1.5})
