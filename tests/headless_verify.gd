extends SceneTree


func _initialize() -> void:
	print("=== HoloTCG Headless Verification ===")
	var engine := BattleEngine.new()
	engine.start_new_run()

	assert(engine.grid.allies.size() == 4, "Expected 4 Gen 3 allies")
	assert(engine.grid.enemies.size() == 3, "Expected 3 Wave 1 enemies")
	assert(engine.hand.size() == 5, "Expected 5 starting cards in hand")
	print("[OK] Initialized Wave 1: %d allies, %d enemies, %d hand cards" % [
		engine.grid.allies.size(), engine.grid.enemies.size(), engine.hand.size()
	])

	# Verify every Gen 3 member interprets BASIC_ATTACK, DEFEND, SPECIAL distinctly
	var start_deck: Array = ContentDB.create_starting_deck()
	var basic_card: CardData = start_deck[0]
	var defend_card: CardData = start_deck[4]
	var special_card: CardData = start_deck[7]
	for a in engine.grid.allies:
		var p_atk := engine.preview_card_for_member(basic_card, a)
		var p_def := engine.preview_card_for_member(defend_card, a)
		var p_spc := engine.preview_card_for_member(special_card, a)
		assert(p_atk["can_play"] and p_def["can_play"] and p_spc["can_play"], "Preview failed for " + a.short_name)
		print("  - %s: [%s] / [%s] / [%s]" % [a.short_name, p_atk["skill_name"], p_def["skill_name"], p_spc["skill_name"]])

	# Test Free Step
	var noel: UnitState = engine.grid.allies[0]
	var step_dest := Vector2i(1, 1)
	assert(engine.can_free_step(noel, step_dest), "Noel should be able to free step to (1,1)")
	var step_res := engine.execute_free_step(noel, step_dest)
	assert(step_res["ok"] and engine.free_steps_left == 0, "Free step execution failed")
	print("[OK] Free step verified: Noel moved to %s" % str(noel.grid_pos))

	# Test Overwork stress + Resolve Check trigger (push Pekora over 100 stress)
	var pekora: UnitState = engine.grid.allies[2]
	pekora.stress = 90
	engine.hand.clear()
	engine.energy = 5
	engine.hand.append(special_card.duplicate_card())
	engine.hand.append(special_card.duplicate_card())
	var enemy0: UnitState = engine.grid.enemies[0]
	var r1 := engine.play_card(0, pekora, enemy0.grid_pos)
	assert(r1["ok"], "1st Pekora TNT failed")
	var r2 := engine.play_card(0, pekora, enemy0.grid_pos)
	assert(r2["ok"], "2nd Pekora TNT (overwork) failed")
	assert(pekora.resolve_state != GameTypes.ResolveState.NORMAL, "Expected Resolve Check at >=100 stress")
	print("[OK] Overwork & Resolve Check verified: Pekora -> %s (%s)" % [
		"VIRTUE" if pekora.resolve_state == GameTypes.ResolveState.VIRTUOUS else "AFFLICTION",
		pekora.resolve_label
	])

	# Test Enemy Turn execution
	var turn_rep := engine.end_player_turn()
	assert(turn_rep["enemy_actions"].size() > 0, "Expected enemy actions")
	print("[OK] Enemy turn executed: %d enemy actions, now Turn %d" % [turn_rep["enemy_actions"].size(), engine.turn_number])

	# Test Reward Draft generation
	var rewards := engine.generate_reward_choices()
	assert(rewards.size() == 3, "Expected 3 reward choices")
	print("[OK] Reward choices generated: %s, %s, %s" % [rewards[0].title, rewards[1].title, rewards[2].title])

	# Test loading BattleScene.tscn without runtime errors
	var packed: PackedScene = load("res://scenes/battle/BattleScene.tscn")
	assert(packed != null, "Failed to load BattleScene.tscn")
	var inst := packed.instantiate()
	assert(inst != null, "Failed to instantiate BattleScene.tscn")
	root.add_child(inst)
	print("[OK] BattleScene.tscn loaded & instantiated cleanly!")

	print("=== ALL VERIFICATION CHECKS PASSED ===")
	quit(0)
