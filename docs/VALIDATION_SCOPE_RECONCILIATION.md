# Validation scope retirement ledger

Committed reference: a92f32680acfe0b34a729b2f7db9d736fadafb2e.

All rows transfer the declared consumer set to the listed live methods and the shared file contract. Historical cumulative text snapshots are removed; several applied in sequence only after older regions had rewritten the file, and many no longer matched. New method scopes fingerprint the actual body. The contract keeps the original signatures and declaration coverage. A newly changed contract selects every listed scope consumer. No unmatched rule is silently ignored.

The old labels combat_readability and mouse_combat were no longer systems. The named readability suites remain registered and declare presentation; mouse input suites declare ability_aim and combat. The retained class_catalog.gd/censer_attack_pattern and ability_aim.gd/vital_aim_2–4 records now name those live systems; no fixture is retired.

### 2026-12-10 · Dedicated title pages and return focus

| Previous scope | Current owner and retained coverage |
|---|---|
| `main_menu.gd` `play_layout_ready`, `coop_setup_navigation`, `coop_setup_focus`, `experimental_coop_4`, `experimental_terrain_9` | The dedicated title pages replaced the shared sidebar and its character return-page marker. `_ready` owns title composition. `show_page` keeps the menu, roster, Co-op, experimental terrain, Garden and persistence consumers for return routing. |
| `main_menu.gd` `coop_setup_escape`, `play_layout_back_from_characters`, `title_play_unhandled_key_input` | `_input` handles Escape from an active page’s text field. `_unhandled_key_input` returns the other page controls to the title. Both retain title, layout, menu, character and Co-op coverage. |

The Settings footer and the title’s Back caption select both title and Settings fixtures. The developer-context and experimental-terrain checks still have their own scopes.

### 2026-12-09: Title, Settings, party HUD, shader, and Field Guide scopes

The scoped snapshot on local main at `2a0f7db` produced 22 unmatched anchors after the UI and Garden Vista changes. Large text captures still described earlier layouts, connection dialogs, and save review code. The older Wilds ambient block failed when Garden Vista added a local clock, which also interrupted the normalization expected by the subsequent Garden surface capture. The planner correctly blocked on those missing matches. Gameplay, fixture behavior, and verdict handling stayed the same during this repair.

| Previous scope | Current owner and retained coverage |
|---|---|
| `main_menu.gd` `play_layout_fields`, `title_play_fields_2` | The shared menu file owns the live title, sidebar, and page declarations under `title_play`. |
| `main_menu.gd` `title_play_ready`, `title_play_ready_2`, `play_layout_show_page`, `title_play_show_page`, `shared_button_roots` | `_ready` builds the Garden Vista navigation. `show_page` and `_sync_title_settings` own its visibility and return focus. `_style_title_action`, `_refresh_title_motion`, and `_title_motion_enabled` own the landing style and motion preference wiring. |
| `main_menu.gd` `experimental_coop_6`, `experimental_terrain_5`, `join_return_panel` | `_ready` preserves terrain, Garden, persistence, and connection consumers through inline Co-op setup and retry/rejoin routing. `show_page` and the existing `title_coop_setup.gd` ownership cover the live page and return behavior. |
| `main_menu.gd` `production_route_2`, `production_route_13` | The live declarations for guarded recovery remain scoped. `select_slot`, the guarded review/apply methods, and `_older_save_review` carry the original persistence, authorization, menu, character, Developer Garden, and connection consumers. |
| `settings_panel.gd` `settings_preview_readability`, `local_graphics_106`, `scrollable_settings_pages`, `settings_layout`, `_ready_growth`, `garden_motion_create` | `_ready` owns composition and the Garden toggles. `graphics_rows`, `edit_graphics`, and `refresh_graphics` cover graphics settings. The related `settings_preview_sections` capture also moved to the named display, layout, and HUD preview helpers so a legacy replacement cannot mask their signatures. |
| `party_hud.gd` `ar08_lifecycle_2` | `members` owns the combined party projection, health readout, and fallen and disconnected rows under `player_lifecycle`, `party_ui`, and `player_vitals`. |
| `terrain_natural.gdshader` `wilds_habitat_336`, `saved_garden_layout_2` | The first capture follows the live Wilds ambient block and adds its title consumer. Normalizing that block restores the unchanged later Garden layout match. |
| `gameplay_ui.tscn` `field_guide_resource` | The exact Field Guide script binding keeps the existing Field Guide and gameplay UI coverage. The unrelated scene resource count stays in the shared scene fingerprint. |

The existing resolver selects the adjacent Godot 4.7.2 console binary by default and honors an explicit binary for worktrees. No test, execution policy, or acceptance requirement was retired.

### 2026-12-04: Orchard compatibility scopes

The new Orchard dispatcher initially broke ten existing normalized matches in `boss_encounters.gd` (Oracle release, recovery, legacy lair and phase boss routes), `boss_lair_visuals.gd` (seeded lair layout), `enemy_attack.gd` (scout warning projection) and `outgoing_hit_context.gd` (Wiltshade anchored copy). The additive `orchard_*` regions are applied before the historical normalizations. They identify the current new branch, restoring the original normalized text for the existing scopes without changing those scopes' consumers. New region ownership includes the Orchard-specific system and the shared combat, terrain, presentation, Oracle, wave, snapshot and continuation owners. No older fixture or scope was retired. See [Orchard evidence](ORCHARD_IMPLEMENTATION_STATUS.md) for the focused planner recheck.

### 2026-12-04: Nameless Bloom compatibility scopes

The initial source snapshot reported thirteen unmatched retained scopes: legacy boss hint and tick routes (`phase_boss_4`, `lair_fights_5`, `lair_fights_4`), seeded lair visuals, seven historical status label/tint regions, and two anchored outgoing-hit regions (Orchard and Wiltshade). The new `bloom_*` exact regions restore the original normalized text before processing those historical scopes; they retain the actual new admission, tick, timeline, hints, terrain setup, recovery label, visual tint and anchoring inputs. The existing method scopes and dispatcher ownership now include the new `bloom_encounter` consumers. No old scopes or suites were retired; the quick owned-source snapshot returned zero unmatched warnings and the human-readable map was regenerated. See [Bloom evidence](NAMELESS_BLOOM_IMPLEMENTATION_STATUS.md) for the final plan and actual executed suites.

### 2026-12-04: Hollow Matriarch compatibility scopes

Ten new exact `matriarch_*` regions precede the retained historical boss dispatch, Bloom warning branch, Nest visual selection, combat status and cooperative motion regions. The additional guest mask guard initially broke `network_movement.gd::#experimental_coop_2`; its narrow exact scope restores that historic baseline without erasing the live guard or its Matriarch, guest-replication, world-snapshot, terrain and presentation consumers. The existing Game and Stage method scopes include the new encounter; the quick owned-source audit has zero unmatched regions. Historic Nest regression fixtures explicitly select the old phase-0–2 regime after testing ordinary new admission. No old scopes or tests were retired.

### `assets/terrain_m02/experimental/experiment_garden.gd`

| Retired region | Current body or declaration owner | Retained consumer systems |
|---|---|---|
| `root_attachment_expand_5` | `expand`, `expansion_route` | garden_cinematics, garden_development, garden_heart_view |
| `root_attachment_connection_sites_6` | `connection_sites`, `_refresh_connections` | garden_cinematics, garden_development, garden_heart_view |
| `heart_awake_irrigation_8` | `connection_sites`, `_refresh_connections` | actor_collision, garden_cinematics, garden_development, garden_heart_view |
| `heart_awake_configure_2` | `configure` | actor_collision, garden_cinematics, garden_development, garden_heart_view |
| `hg03_configure_1` | `configure` | cultivation_growth, garden, garden_development, world_snapshot |
| `retire_hidden_heart` | `configure` | garden_heart_view |
| `forest_query_boundary` | `configure` | garden_canopy |
| `imported_heart_binding` | `configure` | garden_heart_view |
| `canopy_configuration` | `configure` | garden_canopy |
| `canopy_initial_boundary` | `configure` | garden_canopy |
| `heart_awake_may_place_6` | `_may_place` | actor_collision, garden_cinematics, garden_development, garden_heart_view |
| `ar08_lifecycle_2` | `_may_place` | player_lifecycle |
| `heart_awake_project_inventory_7` | `_project_inventory` | actor_collision, garden_cinematics, garden_development, garden_heart_view |
| `hg04__project_inventory_6` | `_project_inventory` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg03__project_inventory_4` | `_project_inventory` | cultivation_growth, garden, garden_development, world_snapshot |
| `build_stack_placement_state` | `$contract` | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `build_stack_inventory_control` | `$contract` | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `hg04_construction_scrolling_3` | `$contract` | gameplay_ui, garden_development |
| `hg04_definitions_1` | `$contract` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `saved_garden_layout_1` | `$contract` | garden_development |
| `canopy_import` | `$contract` | garden_canopy |
| `canopy_view_fields` | `$contract` | garden_canopy |
| `ar08_lifecycle_1` | `$contract` | player_lifecycle |
| `build_stack_guest_review` | `_refresh_guest_review` | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `hg04__refresh_guest_review_4` | `_refresh_guest_review` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg03__refresh_guest_review_3` | `_refresh_guest_review` | cultivation_growth, garden, garden_development, world_snapshot |
| `build_stack_inventory_refund_action` | `_initialize_controls` | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `hg04_construction_scrolling_2` | `_initialize_controls` | gameplay_ui, garden_development |
| `hg04__initialize_controls_11` | `_initialize_controls` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg04__initialize_controls_10` | `_initialize_controls` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg04__initialize_controls_9` | `_initialize_controls` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg03__initialize_controls_5` | `_initialize_controls` | cultivation_growth, garden, garden_development, world_snapshot |
| `build_stack_selection_and_refund` | `_place_selected`, `_confirm_refund` | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `build_stack_stack_entries` | `_show_inventory_info`, `_stored_groups`, `_stored_ids`, `_refundable_ids`, `_stack_label`, `_selected_kind`, `_refresh_build_choices` | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `build_stack_begin_placement` | `begin_placement` | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `build_stack_repeat_and_cancel` | `_placement_players`, `_confirm_placement`, `_return_to_build`, `build_input`, `placement_input` | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `build_stack_ghost_and_labels` | `_show_ghost`, `_cancel_placement`, `_building_name`, `_placed_name` | gameplay_ui, garden_cultivation_structures, garden_development, persistence_operations, world_snapshot |
| `archive_contribute` | `contribute` | living_archive |
| `saved_garden_layout_6` | `contribute` | garden_development, knowledge, persistence_operations |
| `archive_construct` | `construct` | living_archive |
| `hg04_construction_scrolling_1` | `open_development` | gameplay_ui, garden_development |
| `hg04_open_development_14` | `open_development` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg02_open_development_11` | `open_development` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `hg04__show_placed_info_17` | `_show_placed_info` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg04__refresh_connections_16` | `_refresh_connections`, `_effect_text`, `_coverage_info` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg04__show_ghost_15` | `_show_ghost` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg04__refresh_build_choices_13` | `_refresh_build_choices`, `_show_inventory_info` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg03__refresh_build_choices_8` | `_refresh_build_choices`, `_show_inventory_info` | cultivation_growth, garden, garden_development, world_snapshot |
| `hg04__show_cost_12` | `_show_cost`, `_structure_summary`, `configure_sanctuary` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg04_place_8` | `place` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg04__commit_structure_7` | `_commit_structure` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `playtest9_transaction_acceptance_3` | `_commit_structure` | garden, knowledge, persistence_operations |
| `hg04_sync_inventory_5` | `sync_inventory`, `_project_inventory` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg04__apply_layout_3` | `_apply_layout` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `saved_garden_layout_9` | `_apply_layout` | garden_canopy, garden_cinematics, garden_development |
| `canopy_apply_layout` | `_apply_layout` | garden_canopy |
| `hg04_snapshot_2` | `snapshot` | cultivation_growth, gameplay_ui, garden_cultivation_structures, garden_development, world_snapshot |
| `hg03__commit_development_10` | `_commit_development`, `_irrigation`, `connection_sites`, `_refresh_connections`, `_show_placed_info`, `_refresh_structure_views` | cultivation_growth, garden, garden_development, world_snapshot |
| `hg03__show_cost_7` | `_show_cost` | cultivation_growth, garden, garden_development, world_snapshot |
| `hg03__show_cost_6` | `_show_cost` | cultivation_growth, garden, garden_development, world_snapshot |
| `hg03_expand_2` | `expand`, `_refresh_connections` | cultivation_growth, garden, garden_development, world_snapshot |
| `hg02__refresh_structure_views_20` | `_refresh_structure_views` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `hg02__commit_development_19` | `_commit_development` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `playtest9_transaction_acceptance_1` | `_commit_development` | garden, knowledge, persistence_operations |
| `hg02__restore_development_18` | `_restore_development`, `_commit_development` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `hg02__restore_development_17` | `_restore_development`, `_commit_development` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `hg02__cancel_placement_16` | `_cancel_placement`, `_building_name`, `_capture_development`, `_restore_development` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `hg02__initialize_controls_9` | `_initialize_controls`, `_add_recipe_preview`, `_tab`, `_button`, `_place_selected`, `_confirm_refund`, `_show_cost`, `_refresh_build_choices` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `hg02__may_place_7` | `_may_place`, `sync_inventory`, `_project_inventory`, `_commit_structure`, `construct`, `_affordable`, `_apply_payment`, `_price`, `place`, `retire_structure` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `hg02__apply_layout_6` | `_apply_layout`, `_refresh_guest_review`, `_placement_refusal`, `_build_refusal`, `_build_issue`, `_may_place` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `hg02_receive_snapshot_5` | `receive_snapshot`, `_apply_layout` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `hg02__generate_habitat_3` | `_generate_habitat`, `configure` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `hg02_definitions_1` | `$contract`, `_generate_habitat` | garden_development, knowledge, persistence_operations, terrain, world_snapshot |
| `saved_garden_layout_2` | `_generate_habitat`, `configure` | garden_development |
| `saved_garden_layout_4` | `$contract` | garden_development |
| `saved_garden_layout_5` | `contribute`, `expand` | garden_development, knowledge, persistence_operations |
| `saved_garden_layout_8` | `expand`, `expansion_route`, `_animate_expansion` | garden_canopy, garden_cinematics, garden_development |
| `saved_garden_layout_10` | `_placement_refusal` | garden_development |
| `saved_garden_layout_11` | `_may_place`, `place` | garden_development |
| `saved_garden_layout_12` | `place`, `_commit_structure`, `_commit_development` | garden_development |
| `saved_garden_layout_13` | `_refresh_build_choices` | garden_development |
| `saved_garden_layout_14` | `_refresh_build_choices` | garden_development |
| `canopy_reveal` | `_refresh_revealed_props`, `_update_rim` | garden_canopy |
| `canopy_expand` | `_animate_expansion` | garden_canopy |
| `playtest9_transaction_acceptance_4` | `expand`, `_commit_development` | garden, knowledge, persistence_operations |

### `stage.gd`

| Retired region | Current body or declaration owner | Retained consumer systems |
|---|---|---|
| `build_camera_focus` | `focus` | actor_presentation, garden_cinematics, garden_development |
| `experimental_terrain_9` | `focus` | garden, hex_terrain, persistence_operations, terrain |
| `focus_growth` | `focus` | garden_cinematics |
| `hg02_altar_position_3` | `bed_position`, `altar_position` | garden_development, knowledge |
| `saved_garden_layout_1` | `altar_position` | garden_development |
| `saved_garden_layout_2` | `$contract` | garden_development |
| `garden_scenery_import` | `$contract` | garden_life |
| `experimental_seed_rewards_1` | `show_seed_cache`, `redraw_terrain`, `draw_state` | hex_terrain, loot, terrain |
| `experimental_terrain_11` | `draw_state` | garden, hex_terrain, persistence_operations, terrain |
| `preview_fallen_caption` | `draw_state` | combat_balance_preview |
| `suppress_duplicate_enemy_ring` | `draw_state` | enemy_move_feedback |
| `rendered_lair_key` | `draw_state` | boss_phase_fights |
| `lair_warning_ring` | `draw_state` | boss_lair_fights |
| `enemy_attack_plan_1` | `draw_state` | enemy_attack_plan |
| `enemy_attack_plan_0` | `draw_state` | enemy_attack_plan |
| `experimental_terrain_33` | `update_plots` | garden, hex_terrain, persistence_operations, terrain |
| `experimental_terrain_35` | `update_plots` | garden, hex_terrain, persistence_operations, terrain |
| `experimental_crop_soil_height` | `update_plots` | garden, hex_terrain, terrain |
| `snap_glasscap_swap` | `animate_enemy` | glasscap_feints |
| `canopy_shift_windup_pose` | `animate_enemy` | enemy_move_feedback |
| `phase_actor_target` | `animate_enemy` | boss_phase_fights |
| `phase_actor_pose` | `animate_enemy` | boss_phase_fights |
| `lair_boss_pose` | `animate_enemy` | boss_lair_fights |
| `heavy_support` | `animate_enemy` | enemy_attack_plan |
| `species_variants_2` | `animate_enemy` | enemy_attack_plan |
| `species_variants_1` | `animate_enemy` | enemy_attack_plan |
| `species_variants_0` | `animate_enemy` | enemy_attack_plan |
| `enemy_attack_plan_2` | `animate_enemy` | enemy_attack_plan |
| `local_ranged_direction` | `update_avatar` | ranged_release |
| `gait_facing` | `update_avatar` | avatar_motion_view |
| `gait_velocity_hint` | `update_avatar` | avatar_motion_view |
| `field_secondary_weapon_tree` | `update_avatar` | avatar_motion_view |
| `field_primary_weapon_tree` | `update_avatar` | avatar_motion_view |
| `field_aim_yaw` | `update_avatar` | avatar_motion_view |
| `field_travel_sample` | `update_avatar` | avatar_motion_view |
| `build_garden_plot_growth` | `build_garden_plot` | garden_cinematics |
| `garden_growth_growth` | `garden_growth` | garden_cinematics |

### `weapon_contact.gd`

| Retired region | Current body or declaration owner | Retained consumer systems |
|---|---|---|
| `wr_talon_mark_receipt` | `melee`, `tether_contact` | combat, reaper_progression, weapon_attacks, weapons |
| `ct04_reaper_1` | `melee`, `tether_contact` | combat, reaper_progression |
| `ct03_ranger_1` | `melee`, `tether_contact` | combat, ranger_progression |
| `cr04b_thorn_1` | `melee`, `tether_contact` | combat_affinity_contracts, thorn_affinity |
| `cr03_melee` | `melee`, `tether_contact` | frost_affinity |
| `cr02_melee` | `melee`, `tether_contact` | combat_affinity_contracts |
| `cr05_grafts_1` | `secondary` | classes, combat_affinity_contracts, life, weapons |
| `cr05_grafts_2` | `secondary` | classes, combat_affinity_contracts, life, weapons |
| `cr02_secondary` | `secondary` | combat_affinity_contracts |

### `combat_effects.gd`

| Retired region | Current body or declaration owner | Retained consumer systems |
|---|---|---|
| `wr_omen_effect_1` | `sync`, `pose` | oracle_progression, presentation, weapon_attacks |
| `wr_bell_effect_1` | `sync`, `pose` | oracle_progression, presentation, weapon_attacks |
| `wr_scythe_echo_creation` | `sync`, `pose` | presentation, reaper_progression, weapon_attacks |
| `wr_omen_effect_2` | `pose` | oracle_progression, presentation, weapon_attacks |
| `wr_omen_effect_3` | `pose` | oracle_progression, presentation, weapon_attacks |
| `wr_bell_effect_2` | `pose` | oracle_progression, presentation, weapon_attacks |
| `wr_bell_effect_3` | `pose` | oracle_progression, presentation, weapon_attacks |
| `wr_scythe_echo_mesh` | `pose` | presentation, reaper_progression, weapon_attacks |
| `vfx05b_tide_color` | `pose` | presentation |
| `vfx05b_tide_geometry` | `pose` | presentation |
| `vfx04_flight_wake` | `pose` | presentation |
| `ct03_ranger_3` | `pose` | presentation, ranger_progression |
| `blood_return` | `pose` | core_combat |
| `core_shape_animation` | `pose` | core_combat |
| `wave_visibility` | `pose` | core_combat |
| `signature_release_shapes` | `pose` | core_combat, presentation |
| `individual_petal` | `pose` | presentation, ranged_release |
| `weapon_action_shapes` | `pose` | presentation, ranged_release |
| `field_feedback` | `pose` | ability_aim, presentation, warden_progression |
| `subclass_pose` | `pose` | warden_progression |
| `confirmed_enemy_move_shapes` | `pose` | enemy_move_feedback |
| `strike_mark_burst_visual` | `pose` | core_combat |
| `vfx06_165` | `sync` | presentation |
| `vfx06_163` | `sync` | presentation |
| `vfx05c_148` | `sync` | presentation |
| `vfx05b_tide_captions` | `sync` | presentation |
| `vfx05b_affinity_captions` | `sync` | presentation |
| `vfx05b_healing_art` | `sync` | presentation |
| `affinity_phase_captions` | `sync` | presentation |
| `local_rupture_labels` | `sync` | presentation |
| `ct03_ranger_2` | `sync` | presentation, ranger_progression |
| `cb07_0` | `sync` | expedition_sustain |
| `omit_decoy_from_warnings` | `sync` | glasscap_feints |
| `remove_legacy_decoy` | `sync` | glasscap_feints |
| `skip_visual_audio` | `sync` | event_audio |
| `core_phase_feedback` | `sync` | core_combat, presentation |
| `audio_has_own_player` | `sync` | event_audio |
| `subclass_release_text` | `sync` | warden_progression |
| `confirmed_enemy_move_callouts` | `sync` | enemy_move_feedback |
| `strike_mark_burst_label` | `sync` | core_combat |
| `growth_snapshot_skip` | `sync` | boss_phase_fights |
| `vfx05b_dewfall_mount` | `sync`, `mount_projectile_glyph` | presentation |
| `vfx04_shared_flight_models` | `sync`, `mount_projectile_glyph` | presentation |
| `thrown_plant_models` | `sync`, `mount_projectile_glyph` | avatar_motion_view |
| `vfx05c_479` | `draw_hint`, `step` | presentation |
| `affinity_field_projection` | `draw_hint`, `step` | presentation |
| `vfx04_circular_warning` | `draw_hint` | presentation |
| `vfx04_sweep_warning` | `draw_hint` | presentation |
| `orchard_fruit_palette` | `draw_hint` | boss_lair_fights |
| `orchard_warning_label` | `draw_hint` | boss_lair_fights |
| `orchard_warning_countdown` | `draw_hint` | boss_lair_fights |
| `orchard_warning_geometry` | `draw_hint` | boss_lair_fights |
| `anchor_star_guide` | `draw_hint` | core_combat |
| `dream_lure_pursuit` | `draw_hint` | core_combat |
| `regular_hazard_palette` | `draw_hint` | enemy_move_feedback |
| `destination_warning_labels` | `draw_hint` | enemy_move_feedback |
| `regular_hazard_shapes` | `draw_hint` | enemy_move_feedback |
| `regular_hazard_lookup` | `draw_hint` | enemy_move_feedback |
| `expanded_core_field` | `draw_hint` | core_combat |
| `core_star_marker` | `draw_hint` | core_combat |
| `core_footprint` | `draw_hint` | core_combat |
| `phase_warnings` | `draw_hint` | boss_phase_fights |
| `boss_warnings` | `draw_hint` | boss_lair_fights |
| `heavy_support` | `draw_hint` | enemy_attack_plan |
| `species_variants_3` | `draw_hint` | enemy_attack_plan |
| `species_variants_2` | `draw_hint` | enemy_attack_plan |
| `species_variants_1` | `draw_hint` | enemy_attack_plan |
| `species_variants_0` | `draw_hint` | enemy_attack_plan |
| `enemy_attack_plan_1` | `draw_hint` | enemy_attack_plan |
| `enemy_attack_plan_0` | `draw_hint` | enemy_attack_plan |
| `reinforcement_warning` | `draw_hint` | expedition_pressure |
| `ct03_ranger_1` | `$contract` | presentation, ranger_progression |
| `core_effects_renderer` | `$contract` | core_combat |
| `enemy_move_effects_renderer` | `$contract` | enemy_move_feedback |
| `centralized_combat_playback` | `sync`, `clear`, `step`, `_process` | event_audio |
| `centralized_voice_cleanup` | `sync`, `clear`, `step`, `_process` | event_audio |
| `voice_budget_migration` | `sync`, `clear`, `step`, `_process` | event_audio |
| `shape_field_renderer` | `draw_hint`, `pose` | core_combat |
| `draw_snare_roots` | `snare_roots`, `pose` | ability_aim, core_combat, presentation |

### `altar_service.gd`

| Retired region | Current body or declaration owner | Retained consumer systems |
|---|---|---|
| `guarded_garden_actions_1` | `$contract`, `combine` | garden_care, items, persistence_operations, seeds |

Live call-site supplements preserve the terrain wildcard's original reach after making the Garden file explicit, as well as Garden view/station, Stage snapshot/presentation, outgoing-hit/weapon action and developer replay consumers. The concrete scopes are in the registry, not a parallel catalog. The baseline and working-tree audits reproduced the same configure error; even a matching fragment is unsafe if it rewrites a named declaration. The new guard rejects a fragment that changes a scoped header, including multiline headers; missing and duplicate named methods still fail closed. Unknown system names are rejected.

Acceptance: the overlap regression checks actual fingerprint invalidation and Focused/Connected previews for a body edit, signature edit and an independent body control. See [continuity evidence](CONTINUITY_EVIDENCE.md) for actual project plans and fixture results. Whole-file contract fingerprints are intentionally broader than individual body fingerprints. These changes replace historic normalization boundaries and require separate current-input acceptance for evidence no longer reusable; they do not waive the Full-suite policy.
