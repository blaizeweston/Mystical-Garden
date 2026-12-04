extends RefCounted
## Framework data for one catalog species: its ability kit, movement options and traits.
## Identity, base stats, models and loot stay in the enemy catalog.

const Enums = preload("res://mob_sim/definitions/definition_enums.gd")
const Reader = preload("res://mob_sim/definitions/definition_reader.gd")
const Traits = preload("res://mob_sim/definitions/trait_set.gd")

const FIELDS := ["id", "kit", "movement", "traits", "sequence", "sustained_support", "dormant_wake_ms", "opening_slot", "directional_screen", "phase_shell", "stationary_followup"]

## Catalog species id, such as "rootbound".
var id := ""
## Ability id per slot, in Slot order. An empty id leaves the slot unused.
var kit := PackedStringArray(["", "", "", ""])
var movement := PackedInt32Array()
## Optional base sequence. Every beat is a distinct existing ability slot.
## The next beat becomes legal only when its predecessor actually releases.
var sequence := PackedInt32Array()
## Escort-bound passive base kit. Unmarked legacy world actors retain their
## old resolver; spawned support strains replace the legacy timed attack.
var sustained_support:=false
var dormant_wake_ms:=0
## Optional one-shot ground-certified opening leap. It is only enabled when
## a spawn owner supplies an actual stationary starting condition.
var opening_slot:=-1
var directional_screen:=false
var phase_shell:=false
var stationary_followup:=false
var traits: Traits


static func parse(data: Dictionary, reader: Reader) -> RefCounted:
	var species: RefCounted = new()
	reader.only(data, FIELDS)
	species.id = reader.text(data, "id", "", true)
	species.sustained_support=reader.flag(data,"sustained_support")
	species.directional_screen=reader.flag(data,"directional_screen")
	species.phase_shell=reader.flag(data,"phase_shell")
	species.stationary_followup=reader.flag(data,"stationary_followup")
	if data.has("dormant_wake_ms"):
		species.dormant_wake_ms=int(reader.number(data,"dormant_wake_ms",0,100,2500,true))
	if data.has("opening_slot"):
		species.opening_slot=Enums.value_of(Enums.SLOT_NAMES,reader.text(data,"opening_slot","",true))
		if species.opening_slot!=Enums.Slot.SPECIAL:reader.fail("opening_slot must use the unconditional special slot")
	var kit := reader.dictionary(data, "kit", true)
	reader.push("kit")
	reader.only(kit, Enums.SLOT_NAMES)
	for slot in Enums.SLOTS:
		species.kit[slot] = reader.text(kit, Enums.SLOT_NAMES[slot], "", slot == Enums.Slot.BASIC)
	reader.pop()
	for name in reader.list(data, "sequence"):
		var slot := Enums.value_of(Enums.SLOT_NAMES, str(name))
		if slot < 0 or species.sequence.has(slot):
			reader.fail("sequence contains unknown or repeated slot '%s'" % name)
		else:
			species.sequence.append(slot)
	if data.has("sequence") and not (species.sequence == PackedInt32Array([Enums.Slot.BASIC, Enums.Slot.SPECIAL])):
		# Initial contract uses the two unconditional base slots; slots with
		# later unlocks cannot strand an otherwise valid base kit.
		reader.fail("base sequence must be [basic, special]")
	for name in reader.list(data, "movement"):
		var value := Enums.value_of(Enums.MOVEMENT_NAMES, str(name))
		if value < 0:
			reader.fail("movement '%s' is not one of %s" % [name, ", ".join(PackedStringArray(Enums.MOVEMENT_NAMES))])
		elif species.movement.has(value):
			reader.fail("movement '%s' is listed twice" % name)
		else:
			species.movement.append(value)
	reader.push("traits")
	species.traits = Traits.parse(reader.dictionary(data, "traits"), reader)
	reader.pop()
	return species


func has_movement(kind: int) -> bool:
	return movement.has(kind)
