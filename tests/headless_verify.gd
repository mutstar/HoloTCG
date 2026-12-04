extends SceneTree


func _initialize() -> void:
	print("=== HoloTCG v5 Headless Verification ===")
	var roster: Array = ContentDB.create_gen3_roster()
	assert(roster.size() == 4, "Expected 4 Gen 3 heroes")
	for m in roster:
		var deck: Array = ContentDB.create_starting_deck_for(m.id)
		assert(deck.size() == 10, "Expected 10 starter cards for " + m.id)

	# 1. Procedural Asymmetric 6-Story Tower Generator (Slay the Spire randomness inside a building)
	var pekora: MemberData = ContentDB.get_member_by_id("pekora")
	var noel: MemberData = ContentDB.get_member_by_id("noel")
	var flare: MemberData = ContentDB.get_member_by_id("flare")

	var run_a := RunState.new()
	run_a.rng.seed = 1042
	run_a.start_run(pekora, [noel, flare])
	assert(run_a.supporters.size() == 1, "Supporters must be strictly capped at 1")
	assert(run_a.floors.size() == 6, "Expected 6-story procedural tower")
	assert(run_a.current_node_id == "f1_c2", "Expected start in 1F Center Lobby (f1_c2)")
	assert(run_a.boss_node_id.begins_with("f6_"), "Expected Rooftop Boss on 6F")

	var run_b := RunState.new()
	run_b.rng.seed = 98765
	run_b.start_run(pekora, [noel])
	var same_spans := true
	for i in range(6):
		if run_a.floor_spans[i] != run_b.floor_spans[i]:
			same_spans = false
			break
	assert(not same_spans, "Expected different seeds to generate distinct building silhouettes")

	# Verify horizontal & bidirectional vertical (UP/DOWN) traversal on procedural tower
	var avail_start := run_a.get_available_next_node_ids()
	assert("f1_c1" in avail_start and "f1_c3" in avail_start, "Expected LEFT/RIGHT hallways from 1F lobby")

	var f1_stair_id := ""
	for nid_v in run_a.floors[0]:
		var nid := String(nid_v)
		if bool(run_a.map_nodes[nid].get("stairs_up", false)):
			f1_stair_id = nid
			break
	assert(f1_stair_id != "", "Expected at least one 1F->2F staircase")
	run_a.mark_node_completed(f1_stair_id)
	var up_id := "f2_c%d" % int(run_a.map_nodes[f1_stair_id]["col"])
	assert(up_id in run_a.get_available_next_node_ids(), "Expected UP staircase access to " + up_id)
	run_a.mark_node_completed(up_id)
	assert(f1_stair_id in run_a.get_available_next_node_ids(), "Expected DOWN staircase access back to " + f1_stair_id)
	print("[OK] Procedural 6-story asymmetric tower (seed variety + UP/DOWN/LEFT/RIGHT) verified!")

	# 2. Into the Breach Dynamic Stage Environment (Falling Stage Lights + Roaming Spotlight)
	run_a.add_relic(ContentDB.create_relic_pool()[6]) # golden_mic
	var engine := BattleEngine.new()
	engine.rng.seed = 2026
	engine.start_battle_from_run(run_a, GameTypes.MapNodeType.ELITE, 3)
	assert(engine.supporters.size() == 1, "Expected exactly 1 floating Paimon supporter")
	assert(engine.grid.falling_lights.size() == 2, "Expected 2 falling stage light telegraphs (ally + enemy)")

	var ally_spot_count := 0
	var enemy_spot_count := 0
	for c in range(3):
		for r in range(3):
			if engine.grid.get_tile_type(GameTypes.Side.ALLY, Vector2i(c, r)) == GameTypes.TileType.SPOTLIGHT:
				ally_spot_count += 1
			if engine.grid.get_tile_type(GameTypes.Side.ENEMY, Vector2i(c, r)) == GameTypes.TileType.SPOTLIGHT:
				enemy_spot_count += 1
	assert(ally_spot_count == 1 and enemy_spot_count == 1, "Expected 1 roaming spotlight per side on Turn 1")

	# Place enemy #0 directly underneath the enemy Falling Stage Light with 18 HP -> must die BEFORE acting!
	var enemy_fl_pos := Vector2i(-1, -1)
	for fl in engine.grid.falling_lights:
		if int(fl["side"]) == GameTypes.Side.ENEMY:
			enemy_fl_pos = fl["pos"]
			break
	assert(enemy_fl_pos.x >= 0, "Expected enemy falling light tile")
	var victim: UnitState = engine.grid.enemies[0]
	engine.grid.move_or_swap(victim, enemy_fl_pos)
	victim.hp = 18
	victim.block = 0

	# Move hero to a safe cell off the ally falling light so hero survives cleanly
	for c in range(3):
		for r in range(3):
			var p := Vector2i(c, r)
			if not engine.grid.has_falling_light(GameTypes.Side.ALLY, p):
				engine.hero.grid_pos = p
				break

	var turn_rep := engine.end_player_turn()
	assert(not victim.is_alive(), "Enemy under Falling Stage Light (18 dmg) must be crushed BEFORE acting")
	var crushed_acted := false
	for act in turn_rep["enemy_actions"]:
		if String(act["cutin"]["actor_uid"]) == victim.uid:
			crushed_acted = true
	assert(not crushed_acted, "Crushed enemy must NOT execute its turn intent")
	assert(not turn_rep["env_logs"].is_empty(), "Expected environment log entries for falling lights")
	print("[OK] Into the Breach Falling Stage Lights (crush before enemy act) verified!")

	# Advance to Turn 3 if battle is still ongoing to confirm Turn 3 roaming spotlight refresh
	if not engine.battle_over:
		engine.hero.hp = engine.hero.max_hp
		engine.end_player_turn()
		if not engine.battle_over:
			assert(engine.turn_number == 3, "Expected Turn 3")
			assert(engine.grid.falling_lights.size() == 2, "Expected fresh falling lights on Turn 3")
			print("[OK] Turn 3 Roaming Spotlight & Falling Light refresh verified!")

	# 3. Golden Key Roulette & Overwork Resolve Check
	var engine2 := BattleEngine.new()
	engine2.rng.seed = 4444
	engine2.start_battle_from_run(run_a, GameTypes.MapNodeType.BATTLE, 2)
	engine2.hand.clear()
	engine2.energy = 3
	engine2.hand.append(ContentDB.create_golden_key_card())
	var gk_res := engine2.play_card(0, Vector2i(1, 1))
	assert(gk_res["ok"] and gk_res["supporter_swoops"] == ["noel"], "Golden Key should swoop Noel")
	print("[OK] 1-Supporter Golden Key Roulette verified: %s" % str(gk_res["log_lines"]))

	engine2.energy = 0
	engine2.hero.stress = 85
	engine2.hand.clear()
	engine2.hand.append(ContentDB.create_starting_deck_for("pekora")[0])
	var ow_res := engine2.play_card(0, engine2.grid.enemies[0].grid_pos)
	assert(ow_res["ok"] and engine2.hero.resolve_state != GameTypes.ResolveState.NORMAL, "Overwork Resolve Check failed")
	print("[OK] Overwork Cast & Resolve Check verified: %s" % engine2.hero.resolve_label)

	# 4. Scene Load & Instantiation
	var packed: PackedScene = load("res://scenes/main/GameApp.tscn")
	assert(packed != null, "Failed to load GameApp.tscn")
	var app := packed.instantiate()
	root.add_child(app)
	print("[OK] GameApp.tscn loaded & instantiated cleanly!")

	print("=== ALL V5 VERIFICATION CHECKS PASSED ===")
	quit(0)
