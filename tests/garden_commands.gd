extends SceneTree
## These decisions need no Game, profile, actor or active network session.
const Commands=preload("res://garden_commands_world.gd")
class ProgressFacts extends RefCounted:
 var garden_interactions: Dictionary={}
var failed:=false
func check(ok: bool, message: String) -> void:
 if not ok:failed=true;printerr("FAIL Garden commands: ",message)
func _initialize() -> void:
 var request: Dictionary={"point":"bed_1","action":"water_crop","request":"one","revision":0}
 for invalid in ["[]","{",JSON.stringify({"point":"bed_1"}),JSON.stringify({"point":"bed_1","action":"water_crop","request":"x","revision":.5}),"x".repeat(401)]:
  check(Commands.parse_request(invalid).has("error"),"invalid request rejected without a world")
 var parsed: Dictionary=Commands.parse_request(JSON.stringify(request)).request
 check(parsed.point==request.point and parsed.request==request.request and parsed.action==request.action and int(parsed.revision)==0,"valid request retains exact identity and revision")
 var returns=preload("res://garden_return_service.gd")
 var owner:=ProgressFacts.new();owner.garden_interactions={"version":1}
 returns.begin(owner)
 var run: String=returns.join(owner,"departed-character")
 var member=returns.Member.new("departed-character",run,true)
 returns.outcome(owner,member,"disconnected")
 var facts: Dictionary=returns.state(owner)
 check(facts.active.closed and facts.history.size()==1 and facts.history[0].outcomes.disconnected==1,"frozen return identity finishes after its peer is absent")
 facts.history.clear()
 check(returns.state(owner).history.size()==1,"return inspection cannot mutate authoritative records")
 if not failed:print("PASS: Garden crop request validation and detached return history")
 quit(1 if failed else 0)
