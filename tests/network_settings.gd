extends SceneTree
const UIFixture = preload("res://tests/support/gameplay_ui_case.gd")

const SessionCase = preload("res://tests/support/session_case.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")
const Settings=preload("res://network_settings.gd")
var failed:=false
func check(ok: bool,message: String):
 if not ok: failed=true;printerr("FAIL networking: ",message)
func _initialize(): call_deferred("run")
func run():
 check(Settings.error("192.168.1.20",24576).is_empty() and Settings.error("[::1]",24576).is_empty() and Settings.address(" localhost ")=="127.0.0.1","IPv4, IPv6 and local addresses accepted")
 check(not Settings.error("https://example.com",24576).is_empty() and not Settings.error("127.0.0.1:24576",24576).is_empty() and not Settings.error("127.0.0.1",0).is_empty(),"invalid addresses and ports rejected before connection")
 var ipv6 := Settings.parse_endpoint("[2001:db8::1]:32123",24576)
 check(ipv6.address=="2001:db8::1" and ipv6.port==32123 and ipv6.error.is_empty() and Settings.format_endpoint(ipv6.address,ipv6.port)=="[2001:db8::1]:32123","bracketed IPv6 shares and parses a custom port")
 check(Settings.parse_endpoint("192.168.1.20:32124",24576).port==32124 and Settings.parse_endpoint("2001:db8::1",24576).port==24576,"pasted IPv4 endpoint and raw IPv6 use the intended ports")
 check(not Settings.parse_endpoint("127.0.0.1:",24576).error.is_empty() and not Settings.parse_endpoint("[::1]:65536",24576).error.is_empty(),"malformed pasted ports are rejected")
 var menu=load("res://main_menu.tscn").instantiate()
 menu.storage.root_path="res://.godot/net_settings_"+Crypto.new().generate_random_bytes(8).hex_encode();menu.import_legacy=false;menu.restore_last_selection=false
 root.add_child(menu);current_scene=menu
 menu.characters.create(0,"Fern",1,[]);menu.select_character(0)
 check(not menu.creator.visible and not menu.coop_setup.is_visible_in_tree(),"creation and connection pages start closed")
 menu.request_ip_join();menu.coop_setup.address_field.text="invalid";menu.join_button.pressed.emit()
 check(menu.coop_setup.is_visible_in_tree() and not menu.coop_setup.feedback.text.is_empty() and current_scene==menu,"invalid join remains reviewable without claiming character")
 menu.show_page(-1);menu.apply_network_settings("",Settings.DEFAULT_PORT+2,false)
 menu.request_ip_join()
 menu.coop_setup.address_field.text=Settings.format_endpoint("127.0.0.1",Settings.DEFAULT_PORT+5)
 menu.join_button.pressed.emit()
 var game=current_scene
 check(game.network_session.role()=="Connecting" and game.network_session.port()==Settings.DEFAULT_PORT+5 and not game.slot_claimed,"pasting host endpoint joins its port without claiming a world")
 var saved := Settings.load_settings(game.slot_storage_root)
 check(saved.port==Settings.DEFAULT_PORT+5 and saved.host_port==Settings.DEFAULT_PORT+2,"hosting port stays separate from the last join port")
 game.session_world.update()
 check(UIFixture.control(game,"crossing_traveler").text=="Fern" and UIFixture.control(game,"crossing_class").text=="Weaver"
  and UIFixture.control(game,"crossing_endpoint").text==Settings.format_endpoint("127.0.0.1",Settings.DEFAULT_PORT+5),
  "Crossing Card shows the selected traveler and the attempted endpoint")
 check(UIFixture.control(game,"cancel_connection").has_focus(),"the Crossing Card gives Cancel join keyboard focus")
 check(UIFixture.control(game,"connection_label").text.contains("1 of 4") and UIFixture.control(game,"connection_label").text.contains(str(game.network_session.port())),"initial connection names the endpoint")
 game.network_session.compatibility_started()
 game.session_world.update()
 check(UIFixture.control(game,"connection_label").text.contains("2 of 4"),"compatibility check has its own phase")
 var steps: VBoxContainer=UIFixture.control(game,"connection_steps")
 check(steps.visible and steps.get_child(0).text.begins_with("✓") and steps.get_child(1).text.begins_with("●"),"connection status marks the completed and active phases")
 var cancel: Button=UIFixture.control(game,"connection_panel").find_children("*","Button",true,false)[0]
 cancel.pressed.emit()
 await process_frame
 menu=current_scene
 check(not menu.characters.is_active(0) and menu.notice.text.contains("cancelled") and menu.pages[2].visible and not menu.coop_setup.feedback.visible,"cancel returns to co-op and releases the selected character")
 menu.join_game()
 game=current_scene
 game.session_world.update()
 var escape := InputEventKey.new()
 escape.pressed=true
 escape.keycode=KEY_ESCAPE
 escape.physical_keycode=KEY_ESCAPE
 game._input(escape)
 await process_frame
 menu=current_scene
 check(not menu.characters.is_active(0) and menu.notice.text.contains("cancelled") and menu.pages[2].visible and not menu.coop_setup.feedback.visible,"Escape follows the same cancellation path")
 menu.join_game();game=current_scene;game.session_world.update(game.network_session.deadline()+1);await process_frame;menu=current_scene
 check(not menu.characters.is_active(0) and menu.notice.text.contains("timed out"),"connection timeout preserves selected profile and releases character")
 check(menu.coop_setup.is_visible_in_tree() and menu.coop_setup.feedback.text.contains("timed out") and int(menu.coop_setup.join_port.value)==Settings.DEFAULT_PORT+5 and menu.join_button.text=="Retry","failure reopens the join form with the attempted endpoint and retry action")
 check(menu.coop_setup.traveler.title.text=="Fern" and menu.coop_setup.traveler.picker.selected==0,"retry retains the selected traveler")
 check(not FileAccess.file_exists(menu.storage.paths(0).garden),"join attempts never create a local Garden")
 menu.show_page(-1)
 menu.free()
 game=load("res://world.tscn").instantiate();game.progress.path="res://.godot/network_policy_"+Crypto.new().generate_random_bytes(8).hex_encode()+".cfg";game.local_character.path=game.progress.path+".character";root.add_child(game)
 game.progress.garden_name="Willowrest"
 game.network_session.configure_endpoint(game.network_session.address(),Settings.DEFAULT_PORT+4)
 UIFixture.control(game,"host_button").pressed.emit()
 check(game.network_session.role()=="Host" and game.network_dialog.visible and game.network_dialog.lan_choices.get_item_text(0).ends_with(":"+str(game.network_session.port())),"host opens a share panel for the live listening port")
 var invite: Window=game.network_dialog
 var port: int=game.network_session.port()
 check(invite.share_name.text=="Willowrest" and invite.share_tabs.current_tab==0 and invite.share_occupancy.text=="1 / 4 travelers","named Invite Card starts on the same-network tab with current occupancy")
 var test_addresses: Array[String]=["192.0.2.21","192.0.2.22"]
 invite.begin_host(port,test_addresses,"Willowrest",game._garden_invite_status)
 check(invite.lan_choices.visible and invite.lan_choices.item_count==2 and not invite.local_address.visible,"multiple LAN interfaces remain selectable")
 invite.lan_choices.select(1)
 invite.copy_endpoint(invite.lan_choices.get_item_text(invite.lan_choices.selected))
 check(invite.feedback.text.contains(Settings.format_endpoint("192.0.2.22",port)),"selected LAN address uses the bound host port")
 invite.share_tab_buttons[1].pressed.emit()
 check(invite.share_tabs.current_tab==1 and invite.share_tab_buttons[1].button_pressed and not invite.share_tab_buttons[0].button_pressed,"internet tab button opens its own view")
 invite.public_address.text="invalid"
 invite.public_address.text_submitted.emit(invite.public_address.text)
 check(invite.feedback.text.contains("valid IP"),"internet share refuses an invalid address")
 invite.public_address.text="[2001:db8::29]:32123"
 invite.public_address.text_submitted.emit(invite.public_address.text)
 check(invite.feedback.text.contains("[2001:db8::29]:32123"),"internet share preserves a bracketed IPv6 endpoint and explicit port")
 invite.public_address.text="203.0.113.24"
 invite.public_address.text_submitted.emit(invite.public_address.text)
 check(invite.feedback.text.contains(Settings.format_endpoint("203.0.113.24",port)),"internet share uses the live port when omitted")
 invite.dismiss()
 var identity:="a".repeat(32);var manifest: Dictionary=game.progress.ContentIDs.manifest()
 check(game.session_world.admission_error(identity,manifest,Settings.PROTOCOL).is_empty(),"compatible guest admitted in Garden")
 check(not game.session_world.admission_error(identity,manifest,0).is_empty() and not game.session_world.admission_error(identity,{},Settings.PROTOCOL).is_empty(),"protocol and content mismatch rejected")
 check(not game.session_world.admission_error(game.local_character.identity,manifest,Settings.PROTOCOL).is_empty(),"host character cannot join itself")
 ExpeditionCase.set_membership(game, game.players[1], true)
 check(game.session_world.admission_error(identity,manifest,Settings.PROTOCOL).contains("Wilds"),"late joining an expedition is explicitly blocked")
 ExpeditionCase.set_membership(game, game.players[1], false);game.add_player(2)
 game.request_host_session()
 check(invite.share_tabs.current_tab==0 and invite.public_address.text.is_empty(),"reopening clears old public address and selects same network")
 var no_addresses: Array[String]=[]
 invite.begin_host(port,no_addresses,"Willowrest",game._garden_invite_status)
 check(invite.local_address.visible and invite.local_address.text==Settings.format_endpoint("127.0.0.1",port) and invite.local_hint.text.contains("this computer"),"fallback address clearly names its local-only scope")
 check(not game.session_world.allow_remote(2,"action",30),"unregistered peers cannot issue gameplay actions")
 SessionCase.set_ready(game, game.players[2], true);SessionCase.set_identity(game, game.players[2], identity)
 check(not game.session_world.admission_error(identity,manifest,Settings.PROTOCOL).is_empty(),"duplicate connected character rejected")
 await create_timer(0.35).timeout
 check(invite.share_occupancy.text=="2 / 4 travelers" and invite.share_availability.text=="Open to guests","visible invite refreshes after admission")
 ExpeditionCase.set_membership(game,game.players[1],true)
 invite._refresh_share_status()
 check(invite.share_availability.text.contains("after the expedition"),"invite describes the late-join restriction")
 ExpeditionCase.set_membership(game,game.players[1],false)
 invite.close_button.pressed.emit()
 check(not invite.visible and invite.share_refresh.is_stopped(),"Done closes the card and stops refreshing it")
 for i in 30: check(game.session_world.allow_remote(2,"action",30),"normal action budget allowed")
 check(not game.session_world.allow_remote(2,"action",30),"request burst bounded")
 ExpeditionCase.remove_actor(game, 2);game.queue_free();await process_frame
 if not failed: print("PASS: direct-IP settings, validation, cancel, timeout, character safety, admission and request limits")
 quit(1 if failed else 0)
