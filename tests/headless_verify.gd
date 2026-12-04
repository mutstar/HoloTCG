extends SceneTree


func _bfs_reachable(nodes: Dictionary, start_id: String) -> Dictionary:
	var visited: Dictionary = {start_id: true}
	var queue: Array = [start_id]
	while not queue.is_empty():
		var cur := String(queue.pop_front())
		for nxt_v in nodes[cur]["neighbors"]:
			var nxt := String(nxt_v)
			if not visited.has(nxt):
				visited[nxt] = true
				queue.append(nxt)
	return visited


func _initialize() -> void:
	print("=== HoloTCG v6 (10-Story Tower) Headless Verification ===")
	var roster: Array = ContentDB.create_gen3_roster()
	assert(roster.size() == 4, "Expected 4 Gen 3 heroes")
	for m in roster:
		var deck: Array = ContentDB.create_starting_deck_for(m.id)
		assert(deck.size() == 10, "Expected 10 starter cards for " + m.id)

	# 1. Procedural Asymmetric 10-Story Tower Generator (20-seed stress & BFS reachability check!)
	var pekora: MemberData = ContentDB.get_member_by_id("pekora")
	var noel: MemberData = ContentDB.get_member_by_id("noel")
	var flare: MemberData = ContentDB.get_member_by_id("flare")

	var distinct_silhouettes: Dictionary = {}
	for seed_i in range(20):
		var test_run := RunState.new()
		test_run.rng.seed = 1000 + seed_i * 7919
		test_run.start_run(pekora, [noel, flare])
		assert(test_run.supporters.size() == 1, "Supporters must be strictly capped at 1")
		assert(test_run.floors.size() == 10, "Expected 10-story procedural tower")
		assert(test_run.current_node_id == "f1_c2", "Expected start in 1F Center Lobby (f1_c2)")
		assert(test_run.boss_node_id.begins_with("f10_"), "Expected Rooftop Boss on 10F")
		var reached := _bfs_reachable(test_run.map_nodes, test_run.current_node_id)
		assert(reached.size() == test_run.map_nodes.size(), "Every room must be reachable from 1F lobby (seed %d)" % seed_i)
		assert(reached.has(test_run.boss_node_id), "10F Boss must be reachable (seed %d)" % seed_i)
		distinct_silhouettes[str(test_run.floor_spans)] = true
	assert(distinct_silhouettes.size() >= 15, "Expected high procedural silhouette variety across seeds")

	# Verify horizontal & bidirectional vertical (UP/DOWN) traversal on 10-story tower
	var run_a := RunState.new()
	run_a.rng.seed = 202610
	run_a.start_run(pekora, [noel])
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
	print("[OK] 10-story procedural tower (%d/20 distinct silhouettes, 100%% BFS reachable, UP/DOWN/LEFT/RIGHT) verified!" % distinct_silhouettes.size())

	# 2. Into the Breach Dynamic Stage Environment (Falling Stage Lights + Roaming Spotlight)
	run_a.add_relic(ContentDB.create_relic_pool()[6]) # golden_mic
	var engine := BattleEngine.new()
	engine.rng.seed = 2026
	engine.start_battle_from_run(run_a, GameTypes.MapNodeType.ELITE, 5)
	assert(engine.supporters.size() == 1, "Expected exactly 1 floating Paimon supporter")
	assert(engine.grid.falling_lights.size() == 2, "Expected 2 falling stage light telegraphs (ally + enemy)")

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
	print("[OK] Into the Breach Falling Stage Lights (crush before enemy act) verified!")

	# 3. 10F Boss Encounter + Golden Key Roulette + Overwork Resolve Check
	var boss_engine := BattleEngine.new()
	boss_engine.rng.seed = 4444
	boss_engine.start_battle_from_run(run_a, GameTypes.MapNodeType.BOSS, 10)
	assert(boss_engine.encounter_title.contains("10층"), "Expected 10F Boss title")
	boss_engine.hand.clear()
	boss_engine.energy = 3
	boss_engine.hand.append(ContentDB.create_golden_key_card())
	var gk_res := boss_engine.play_card(0, Vector2i(1, 1))
	assert(gk_res["ok"] and gk_res["supporter_swoops"] == ["noel"], "Golden Key should swoop Noel")
	print("[OK] 10F Boss + 1-Supporter Golden Key Roulette verified!")

	# 4. Scene Load & Instantiation
	var packed: PackedScene = load("res://scenes/main/GameApp.tscn")
	assert(packed != null, "Failed to load GameApp.tscn")
	var app := packed.instantiate()
	root.add_child(app)
	print("[OK] GameApp.tscn loaded & instantiated cleanly!")

	print("=== ALL V6 (10-STORY TOWER) VERIFICATION CHECKS PASSED ===")
	quit(0)
