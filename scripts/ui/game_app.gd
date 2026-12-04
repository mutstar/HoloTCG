extends Control

var run_state := RunState.new()
var active_battle_node_id: String = ""

var setup_screen: SetupScreen
var zone_map_screen: ZoneMapScreen
var battle_screen: BattleScreen


func _ready() -> void:
	theme = UITheme.build_korean_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	setup_screen = SetupScreen.new()
	setup_screen.run_requested.connect(_on_run_requested)
	add_child(setup_screen)

	zone_map_screen = ZoneMapScreen.new()
	zone_map_screen.visible = false
	zone_map_screen.battle_node_selected.connect(_on_battle_node_selected)
	zone_map_screen.new_run_requested.connect(_show_setup)
	add_child(zone_map_screen)

	battle_screen = BattleScreen.new()
	battle_screen.visible = false
	battle_screen.battle_completed.connect(_on_battle_completed)
	battle_screen.return_to_setup_requested.connect(_show_setup)
	add_child(battle_screen)

	_show_setup()


func _show_setup() -> void:
	setup_screen.visible = true
	zone_map_screen.visible = false
	battle_screen.visible = false


func _on_run_requested(main_member: MemberData, supporters: Array) -> void:
	run_state.start_run(main_member, supporters)
	zone_map_screen.bind_run(run_state)
	setup_screen.visible = false
	battle_screen.visible = false
	zone_map_screen.visible = true


func _on_battle_node_selected(node_id: String, node_type: int, floor_num: int) -> void:
	active_battle_node_id = node_id
	setup_screen.visible = false
	zone_map_screen.visible = false
	battle_screen.visible = true
	battle_screen.start_encounter(run_state, node_type, floor_num)


func _on_battle_completed(won: bool, is_boss: bool) -> void:
	if won and not is_boss:
		run_state.mark_node_completed(active_battle_node_id)
		battle_screen.visible = false
		zone_map_screen.visible = true
		zone_map_screen.refresh_map()
	else:
		_show_setup()
