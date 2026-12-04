extends RefCounted
## Closed plates protect only between accepted attack phases. Recovery is a
## distinct deadline, not every readiness hold (e.g. interruption or stun).

static func closed(winding:bool,recovery_until:int,now:int)->bool:
	return not winding and now>=recovery_until

static func host_closed(body:Dictionary,now:int)->bool:
	# Legacy unmarked grazers and their historical saves retain their old
	# shelter and damage rules. The phase trait only serves admitted kits.
	if body.get("framework_kit","")!="botanical_base_v1":return false
	var kind:=int(body.get("kind",-1))
	var tables:RefCounted=load("res://mob_sim/definitions/definition_tables.gd").shared()
	return tables!=null and kind>=0 and kind<tables.species_count and tables.species_phase_shell[kind]!=0 and closed(int(body.get("windup",0))>0,int(body.get("framework_recovery",0)),now)
