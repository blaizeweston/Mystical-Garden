extends SceneTree
## Run the collaborator's existing standalone native/reference checks through
## the ordinary strict validation runner. Literal script dependencies preserve
## their exact source fingerprints; no training entry points are invoked.
const SCRIPTS:=[
	"res://mob_sim/tests/mob_definition_checks.gd",
	"res://mob_sim/tests/mob_action_checks.gd",
	"res://mob_sim/tests/mob_sim_contracts.gd",
	"res://mob_sim/tests/mob_layer_checks.gd",
	"res://mob_sim/tests/mob_field_checks.gd",
	"res://mob_sim/tests/mob_handler_checks.gd",
	"res://mob_sim/tests/mob_native_parity.gd",
]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var fixture_root:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(fixture_root) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="enemy_framework_definition_contract":
		printerr("FAIL: disposable native contract profile required")
		quit(1)
		return
	for script in SCRIPTS:
		var output:Array=[]
		var code:=OS.execute(OS.get_executable_path(),PackedStringArray(["--headless","--path",ProjectSettings.globalize_path("res://"),"--script",script,"--quit-after","650"]),output,true)
		var evidence:="\n".join(output)
		print("NATIVE CONTRACT ",script," exit=",code,"\n",evidence)
		if code!=0 or not evidence.contains("PASSED:") or not evidence.contains("0 failures") or evidence.contains("ERROR:") or evidence.contains("FAIL "):
			printerr("FAIL: native contract child ",script)
			quit(1)
			return
	print("PASS: shared enemy definitions, legal actions, simulation contract, handlers and native/reference parity")
	quit()
