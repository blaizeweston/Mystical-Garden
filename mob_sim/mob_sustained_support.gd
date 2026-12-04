extends RefCounted
## Derived support membership, shared by the simulation and the live-world
## port. Recomputed from living actors before decisions; never saved as a
## recipient timer. The existing locomotion executor owns actual movement.
const Support=preload("res://mob_sim/abilities/sustained_support.gd")
const Pool=preload("res://mob_sim/mob_pool.gd")
const Party=preload("res://mob_sim/mob_party.gd")
const Species=preload("res://mob_sim/mob_species.gd")
const Locomotion=preload("res://mob_sim/mob_locomotion.gd")

var pool:Pool
var party:Party
var species:Species
var locomotion:Locomotion
var field_sources:Dictionary={}
var goals:Dictionary={}
var fields:Array=[]

func _init(mobs:Pool,players:Party,table:Species,mover:Locomotion)->void:
	pool=mobs;party=players;species=table;locomotion=mover

func point(slot:int)->Vector2:return Vector2(pool.xz[slot*2],pool.xz[slot*2+1])

func clear(from:Vector2,to:Vector2)->bool:
	return locomotion.world.line_clear(from.x,from.y,to.x,to.y,0.0)!=0

func preferred(slot:int,perception:RefCounted)->int:
	var choice:int=pool.ally_target[slot]
	if choice==0:return -999
	if choice<=perception.ally_count:return perception.ally(slot,choice-1)
	return pool.leader_of(slot)

func refresh_native(perception:RefCounted)->void:
	var sources:Array=[]
	for slot in pool.active:
		var kind:int=pool.species[slot]
		if pool.support_strain[slot]>=0:
			sources.append({"key":slot,"point":point(slot),"radius":float(species.tables.species_escort_radius[kind]),"strain":int(pool.support_strain[slot]),"preferred":preferred(slot,perception)})
	if sources.is_empty():
		refresh({"fields":[],"goals":{}},clear);return
	var fighters:Array=[]
	for slot in pool.active:
		if pool.copy_parent[slot]<0 and species.support[pool.species[slot]]==0:
			fighters.append({"key":slot,"point":point(slot)})
	refresh(Support.project(sources,fighters,clear),clear)

func refresh(projection:Dictionary,sight:Callable)->void:
	if goals.is_empty() and projection.goals.is_empty():return
	fields=projection.fields
	goals=projection.goals
	field_sources.clear()
	for field:Dictionary in fields:
		field_sources[field.key]=field.point
	for slot in pool.active:
		var active:=field_sources.has(slot)
		var fighter:=species.support[pool.species[slot]]==0
		pool.support_rooted[slot]=int(active)
		var goal:Vector2=goals.get(slot,Vector2.INF)
		pool.support_mode[slot]=(1 if active or not goal.is_finite() else 2) if pool.support_strain[slot]>=0 else 0
		pool.support_goal_xz[slot*2]=goal.x if goal.is_finite() else 0.0
		pool.support_goal_xz[slot*2+1]=goal.y if goal.is_finite() else 0.0
		var mask:=Support.coverage_mask(fields,point(slot),sight) if fighter else 0
		pool.support_move[slot]=Support.Catalog.HASTE_SPEED_SCALE if mask&(1<<Support.Strain.MOVEMENT) else 1.0
		pool.support_recovery[slot]=Support.RECOVERY_SCALE if mask&(1<<Support.Strain.RECOVERY) else 1.0

## A temporary movement projection, not a persistent slow application. Use
## the strongest actual sustained region, including a separate moving trail.
func refresh_players(sight:Callable,additional:Callable)->void:
	for player in party.count:
		var slow:=1.0
		if party.targetable(player):
			var at:=Vector2(party.x[player],party.z[player])
			slow=minf(Support.player_scale(fields,at,sight),float(additional.call(at)))
		party.set_field_slow(player,slow)

## Crowd separation must not slide a genuinely planted flower. On the host,
## the current roster position takes precedence over the prior step sample
## if a real external displacement was admitted before locomotion.
func constrain(authoritative:Callable=Callable())->void:
	for slot:int in field_sources:
		if pool.alive[slot]==0 or pool.support_strain[slot]<0:continue
		var planted:Vector2=authoritative.call(slot) if authoritative.is_valid() else field_sources[slot]
		if planted.is_finite() and not point(slot).is_equal_approx(planted):locomotion.snap(slot,planted)
