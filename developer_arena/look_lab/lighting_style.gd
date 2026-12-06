extends Resource
## One lighting setup for the Look Lab's Lighting dropdown. Save a .tres of
## this script under developer_arena/look_styles/<author>/ and press Refresh;
## no registry edit is needed. Every field defaults to the in-game Garden
## lighting, so a lighting style only has to change what it cares about.
const ID_PATTERN:="^[a-z0-9][a-z0-9_-]{0,47}$"

@export var author_namespace:String=""
@export var stable_id:String=""
@export var display_name:String=""
@export_multiline var notes:String=""

@export_group("Environment")
## A complete Environment (sky, ambient, tonemap, glow, fog, adjustments).
## Leave empty to use the game's Garden environment from stage.gd.
@export var environment:Environment

@export_group("Sun")
@export var sun_color:Color=Color("#fff4dc")
@export_range(0.,4.) var sun_energy:float=1.05
@export var sun_rotation_degrees:Vector3=Vector3(-60,-35,0)
@export var sun_shadows:bool=true
@export_range(0.,1.) var sun_shadow_opacity:float=1.
@export_range(0.,1.) var shadow_bias:float=.04
@export_range(0.,10.) var shadow_blur:float=1.4
@export_range(0.,10.) var sun_angular_distance:float=1.2
@export_enum("Orthogonal:0","PSSM 2 splits:1","PSSM 4 splits:2") var shadow_mode:int=2
@export_range(1.,500.) var shadow_max_distance:float=100.

@export_group("Fill light")
@export var fill_enabled:bool=false
## Light only the units (the game's Wilds actor fill does this).
@export var fill_units_only:bool=true
@export var fill_color:Color=Color("#e6e2d5")
@export_range(0.,4.) var fill_energy:float=.42
@export var fill_rotation_degrees:Vector3=Vector3(-54.4,22.3,0)

@export_group("Surfaces")
## Units, props and the ground answer light with a hard light/shadow edge
## (toon diffuse, no shine) instead of a smooth falloff. Only standard
## materials change, and only in private copies.
@export var cel_shading:bool=false
## Width of the cel edge: 0 is a hard line, higher values soften it.
@export_range(0.,1.) var cel_softness:float=.04

@export_group("Renderer")
@export_enum("Game default:-1","1024:1024","2048:2048","4096:4096","8192:8192") var shadow_atlas_size:int=-1
@export_enum("Game default:-1","Hard:0","Very low:1","Low:2","Medium:3","High:4","Ultra:5") var soft_shadow_quality:int=-1
@export_enum("Game default:-1","Off:0","2x:1","4x:2","8x:3") var msaa:int=-1

func key()->String:return author_namespace+":"+stable_id

## Empty when usable, otherwise a short reason. `folder_name` is the author
## folder the file was found in; a bundled lighting passes its own namespace.
func issue(folder_name:String)->String:
	var allowed:=RegEx.create_from_string(ID_PATTERN)
	if author_namespace!=folder_name:return "author_namespace must equal its folder name"
	if allowed.search(author_namespace)==null or allowed.search(stable_id)==null:return "namespace and stable_id use lowercase a-z, digits, _ and -"
	if display_name.strip_edges().is_empty() or display_name.length()>80:return "display_name needs 1-80 characters"
	if not is_finite(cel_softness) or cel_softness<0. or cel_softness>1.:return "cel_softness must be 0-1"
	for value in [sun_energy,sun_shadow_opacity,shadow_bias,shadow_blur,sun_angular_distance,shadow_max_distance,fill_energy]:
		if not is_finite(float(value)) or float(value)<0.:return "light values must be finite and non-negative"
	if sun_energy>4. or fill_energy>4. or sun_shadow_opacity>1. or shadow_max_distance<1.:return "light value out of range"
	for color in [sun_color,fill_color]:
		for channel in [color.r,color.g,color.b,color.a]:
			if not is_finite(float(channel)) or float(channel)<0.:return "colors must be finite"
	if shadow_mode<0 or shadow_mode>2:return "unknown shadow mode"
	if shadow_atlas_size not in [-1,1024,2048,4096,8192]:return "unknown shadow atlas size"
	if soft_shadow_quality<-1 or soft_shadow_quality>5 or msaa<-1 or msaa>3:return "unknown renderer setting"
	return ""
