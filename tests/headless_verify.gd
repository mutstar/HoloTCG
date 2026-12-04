extends SceneTree


func _initialize() -> void:
	print("=== HoloTCG v3 Headless Verification ===")
	var roster: Array = ContentDB.create_gen3_roster()
	assert(roster.size() == 4, "Expected 4 Gen 3 heroes")
	for m in roster:
		var deck: Array = ContentDB.create_starting_deck_for(m.id)
		var exp_pool: Array = ContentDB.create_character_pool(m.id)
		assert(deck.size() == 10, "Expected 10 starter cards for " + m.id)
		assert(exp_pool.size() == 5, "Expected 5 expansion cards for " + m.id)
		print("  - Hero %s: starter %d cards, expansion %d cards, support=%s" % [m.short_name, deck.size(), exp_pool.size(), m.support_title])

	# Start Run with Pekora + Paimon Supporters (Noel, Flare)
	var run := RunState.new()
	var pekora: MemberData = ContentDB.get_member_by_id("pekora")
	var noel: MemberData = ContentDB.get_member_by_id("noel")
	var flare: MemberData = ContentDB.get_member_by_id("flare")
	run.start_run(pekora, [noel, flare])
	assert(run.floors.size() == 7, "Expected 7 floors in Zone 1 map")
	assert(run.get_available_next_node_ids().size() == 2, "Expected 2 starting floor-1 nodes")
	print("[OK] 7-floor Zone 1 map generated (%d total nodes)" % run.map_nodes.size())

	# Test card upgrade & shop inventory
	var c0: CardData = run.master_deck[0]
	assert(c0.can_upgrade(), "Starter attack should be upgradable")
	c0.apply_upgrade()
	assert(c0.upgraded, "Upgrade failed")
	var shop := run.generate_shop_inventory()
	assert(shop["cards"].size() >= 3 and shop["relics"].size() >= 2, "Shop inventory incomplete")
	print("[OK] Card upgrade (+) and Shop inventory verified")

	# Add Golden Mic relic & test battle engine
	run.add_relic(ContentDB.create_relic_pool()[6])  # golden_mic
	var engine := BattleEngine.new()
	engine.start_battle_from_run(run, GameTypes.MapNodeType.BATTLE, 1)
	assert(engine.hero != null and engine.grid.allies.size() == 1, "Expected 1 main hero on ally 3x3")
	assert(engine.supporters.size() == 2, "Expected 2 floating Paimon supporters")
	print("[OK] 1-Main + 2 Paimon Supporters battle started: %s" % engine.encounter_title)

	# Test Golden Key card execution + Golden Mic draw
	engine.hand.clear()
	engine.energy = 3
	engine.hand.append(ContentDB.create_golden_key_card())
	var gk_res := engine.play_card(0, Vector2i(1, 1))
	assert(gk_res["ok"] and gk_res["supporter_swoops"].size() == 1, "Golden Key supporter assist failed")
	assert(engine.hand.size() == 1, "Golden Mic relic should draw 1 card on Golden Key")
	print("[OK] Golden Key supporter assist & Golden Mic relic verified: swoop=%s" % str(gk_res["supporter_swoops"]))

	# Test Overwork Casting at 0 energy pushing stress to 100 -> Resolve Check
	engine.energy = 0
	engine.hero.stress = 85
	engine.hand.clear()
	engine.hand.append(ContentDB.create_starting_deck_for("pekora")[0])
	var ow_res := engine.play_card(0, engine.grid.enemies[0].grid_pos)
	assert(ow_res["ok"], "Overwork cast at 0 energy failed")
	assert(engine.hero.resolve_state != GameTypes.ResolveState.NORMAL, "Expected Resolve Check at >=100 stress")
	print("[OK] Overwork Cast (0 energy -> +20 stress) & Resolve Check verified: %s" % engine.hero.resolve_label)

	# Test Enemy turn
	var rep := engine.end_player_turn()
	assert(rep["enemy_actions"].size() > 0, "Expected enemy actions")
	print("[OK] Enemy turn executed cleanly (Turn %d)" % engine.turn_number)

	# Test full GameApp.tscn instantiation
	var packed: PackedScene = load("res://scenes/main/GameApp.tscn")
	assert(packed != null, "Failed to load GameApp.tscn")
	var app := packed.instantiate()
	assert(app != null, "Failed to instantiate GameApp.tscn")
	root.add_child(app)
	print("[OK] GameApp.tscn loaded & instantiated cleanly!")

	print("=== ALL V3 VERIFICATION CHECKS PASSED ===")
	quit(0)
