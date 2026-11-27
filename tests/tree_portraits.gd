extends SceneTree
const UIFixture = preload("res://tests/support/gameplay_ui_case.gd")
var failed:=false
func _initialize(): call_deferred("run")
func check(ok: bool,message: String):
	if not ok: failed=true;printerr("FAIL portraits: ",message)
func run():
	var game=load("res://world.tscn").instantiate()
	game.progress.path="res://.godot/portrait_check_"+Crypto.new().generate_random_bytes(8).hex_encode()+".cfg"
	game.local_character.path=game.progress.path+".character"
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.progress.discoveries.fill(false)
	game.progress.discoveries[0]=true
	game.progress.discoveries[1]=true
	game.ui.toggle_panel("progression")
	var panel=UIFixture.control(game,"progression_view")
	panel.refresh()
	var tree=panel.tree
	var node: Dictionary=tree.node_at("0")
	check(node.icon is Texture2D,"discovered species has its actual model portrait")
	check(tree.hit_node(node.position)=="0","circle center is clickable")
	check(tree.hit_node(node.position+Vector2(30,30))!="0","rectangular corner outside circle is not clickable")
	var motion:=InputEventMouseMotion.new()
	motion.position=node.position
	tree._gui_input(motion)
	check(panel.previewed=="0" and panel.details.text.contains("Thorn Bloom") and panel.details.text.contains("Thorn primary affinity") and panel.details.text.contains("Thorn Line (Core)"),"hover immediately shows name and explicit affinity/Core effect")
	check(tree._get_tooltip(node.position).contains("Thorn Bloom"),"native tooltip also provides name")
	var click:=InputEventMouseButton.new()
	click.position=node.position
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	tree._gui_input(click)
	check(tree.selected=="0" and panel.chosen=="0" and panel.details.text.contains("Growth:"),"selection pins full species entry")
	tree.set_hover("")
	check(panel.details.text.contains("Thorn Bloom"),"selection survives mouse exit")
	var mystery: Dictionary=tree.node_at("2")
	tree.set_hover("2")
	check(not panel.details.text.contains("Veilcap") and tree._get_tooltip(mystery.position).contains("Undiscovered"),"locked species retain discovery mystery")
	for species in game.Seeds.DEFINITIONS:
		var texture: Texture2D=panel.portrait(species.id)
		check(texture!=null and texture.get_width()==256,"portrait exists for "+species.name)
	panel.tabs.current_tab=1
	panel.refresh()
	check(panel.tree_scroll.is_visible_in_tree() and panel.nodes.filter(func(n):return n.purchasable).size()==2,"Heart uses the current Garden Development tree")
	var roots: Dictionary=tree.node_at("heart_clearing_1")
	click.position=roots.position+Vector2(0,44)
	tree._gui_input(click)
	check(tree.selected=="heart_clearing_1" and panel.chosen=="heart_clearing_1","research captions are clickable as well as their circular nodes")
	check(panel.details.text.contains("Sheltered Heart") and panel.details.text.contains("Reaching Roots"),"shared Heart purchases show their actual prerequisite and effect in the selection details")
	check(tree._get_tooltip(roots.position).contains("Reaching Roots"),"research hover shows the real name and effect")
	tree.select("heart_heart")
	var key:=InputEventAction.new();key.action="ui_up";key.pressed=true
	tree._gui_input(key)
	check(panel.chosen in ["heart_clearing_1","heart_cultivation_grounds"],"keyboard/controller directional input traverses the tree")
	game.players[1].pos=game.Stage.HEART
	game.progress.knowledge=10
	panel.refresh()
	tree.select("heart_clearing_1")
	key.action="ui_accept"
	tree._gui_input(key)
	check(panel.heart_start_button.has_focus() and not game.progress.heart.has("clearing_1"),"controller Accept focuses the explicit purchase action without spending automatically")
	panel.research_tabs.current_tab=1
	await process_frame
	await process_frame
	panel.tree_scroll.scroll_horizontal=0
	var pan_button:=InputEventMouseButton.new();pan_button.button_index=MOUSE_BUTTON_MIDDLE;pan_button.pressed=true
	tree._gui_input(pan_button)
	var drag:=InputEventMouseMotion.new();drag.button_mask=MOUSE_BUTTON_MASK_MIDDLE;drag.relative=Vector2(-135,0)
	tree._gui_input(drag)
	pan_button.pressed=false;tree._gui_input(pan_button)
	check(panel.tree_scroll.scroll_horizontal>0,"drag pans the large Cultivation tree without selecting or purchasing another node")
	if not failed: print("PASS: circular hit targets, 24 model portraits, hover/selection descriptions and hidden discoveries")
	quit(1 if failed else 0)
