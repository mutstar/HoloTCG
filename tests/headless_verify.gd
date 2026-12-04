extends SceneTree


func _initialize() -> void:
	print("=== HoloTCG v4 Headless Verification ===")
	var roster: Array = ContentDB.create_gen3_roster()
	assert(roster.size() == 4, "Expected 4 Gen 3 heroes")
	for m in roster:
		var deck: Array = ContentDB.create_starting_deck_for(m.id)
		assert(deck.size() == 10, "Expected 10 starter cards for " + m.id)

	# Strictly 1 Paimon Supporter + 5-story x 3-room building cutaway
	var run := RunState.new()
	var pekora: MemberData = ContentDB.get_member_by_id("pekora")
	var noel: MemberData = ContentDB.get_member_by_id("noel")
	var flare: MemberData = ContentDB.get_member_by_id("flare")
	run.start_run(pekora, [noel, flare])
	assert(run.supporters.size() == 1, "Supporters must be capped at 1")
	assert(run.floors.size() == 5 and run.map_nodes.size() == 15, "Expected 5x3=15 tower rooms")
	assert(run.current_node_id == "f1_c1", "Expected start in 1F Center Lobby (f1_c1)")
	var avail := run.get_available_next_node_ids()
	assert("f1_c0" in avail and "f1_c2" in avail, "Expected horizontal left/right rooms from 1F lobby")
	# Move left -> check vertical stair UP to 2F (f2_c0) AND back right to f1_c1!
	run.mark_node_completed("f1_c0")
	var avail2 := run.get_available_next_node_ids()
	assert("f2_c0" in avail2 and "f1_c1" in avail2, "Expected UP stair to 2F and RIGHT hallway back to lobby")
	# Move up to 2F -> check DOWN stair back to 1F!
	run.mark_node_completed("f2_c0")
	var avail3 := run.get_available_next_node_ids()
	assert("f1_c0" in avail3 and "f2_c1" in avail3, "Expected DOWN stair to 1F and RIGHT hallway on 2F")
	print("[OK] 5-story x 3-room tower cutaway (UP/DOWN/LEFT/RIGHT movement) verified!")

	# Battle + Golden Key Roulette + Overwork Cast
	run.add_relic(ContentDB.create_relic_pool()[6]) # golden_mic
	var engine := BattleEngine.new()
	engine.start_battle_from_run(run, GameTypes.MapNodeType.BATTLE, 2)
	assert(engine.supporters.size() == 1, "Expected exactly 1 floating Paimon supporter")

	engine.hand.clear()
	engine.energy = 3
	engine.hand.append(ContentDB.create_golden_key_card())
	var gk_res := engine.play_card(0, Vector2i(1, 1))
	assert(gk_res["ok"] and gk_res["supporter_swoops"] == ["noel"], "Golden Key should swoop Noel")
	print("[OK] 1-Supporter Golden Key Roulette verified: %s" % str(gk_res["log_lines"]))

	engine.energy = 0
	engine.hero.stress = 85
	engine.hand.clear()
	engine.hand.append(ContentDB.create_starting_deck_for("pekora")[0])
	var ow_res := engine.play_card(0, engine.grid.enemies[0].grid_pos)
	assert(ow_res["ok"] and engine.hero.resolve_state != GameTypes.ResolveState.NORMAL, "Overwork Resolve Check failed")
	print("[OK] Overwork Cast & Resolve Check verified: %s" % engine.hero.resolve_label)

	var packed: PackedScene = load("res://scenes/main/GameApp.tscn")
	assert(packed != null, "Failed to load GameApp.tscn")
	var app := packed.instantiate()
	root.add_child(app)
	print("[OK] GameApp.tscn loaded & instantiated cleanly!")

	print("=== ALL V4 VERIFICATION CHECKS PASSED ===")
	quit(0)
