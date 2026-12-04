class_name RunState
extends RefCounted

var rng := RandomNumberGenerator.new()

var zone_name: String = "1구역: 네온 라이브 스테이지"
var main_member: MemberData = null
var supporters: Array = []          # Array[MemberData] (1..2 floating Paimon supporters)

var max_hp: int = 74
var hp: int = 74
var stress: int = 0
var gold: int = 90

var master_deck: Array = []         # Array[CardData]
var relics: Array = []              # Array[RelicData]

var map_nodes: Dictionary = {}      # node_id -> Dictionary
var floors: Array = []              # Array[Array[String]] (node_ids per floor 1..7)
var current_node_id: String = ""
var visited_nodes: Array = []
var run_cleared: bool = false
var run_failed: bool = false


func _init() -> void:
	rng.randomize()


func start_run(p_main: MemberData, p_supporters: Array) -> void:
	main_member = p_main
	supporters = p_supporters.duplicate()
	if supporters.is_empty():
		for m in ContentDB.create_gen3_roster():
			if m.id != main_member.id:
				supporters.append(m)
				if supporters.size() >= 2:
					break

	max_hp = main_member.max_hp
	hp = max_hp
	stress = 0
	gold = 90
	relics.clear()
	master_deck = ContentDB.create_starting_deck_for(main_member.id)
	current_node_id = ""
	visited_nodes.clear()
	run_cleared = false
	run_failed = false

	var gen := ZoneMapGenerator.generate_zone1_map(rng)
	map_nodes = gen["nodes"]
	floors = gen["floors"]


func has_relic(relic_id: String) -> bool:
	for r in relics:
		if r.id == relic_id:
			return true
	return false


func add_relic(relic: RelicData) -> void:
	if relic != null and not has_relic(relic.id):
		relics.append(relic)


func grant_random_relic() -> RelicData:
	var pool := ContentDB.create_relic_pool()
	var avail: Array = []
	for r in pool:
		if not has_relic(r.id):
			avail.append(r)
	if avail.is_empty():
		return null
	var picked: RelicData = avail[rng.randi_range(0, avail.size() - 1)]
	add_relic(picked)
	return picked


func get_available_next_node_ids() -> Array:
	if run_cleared or run_failed:
		return []
	if current_node_id == "":
		return floors[0].duplicate() if floors.size() > 0 else []
	var cur: Dictionary = map_nodes.get(current_node_id, {})
	return cur.get("next", []).duplicate()


func mark_node_completed(node_id: String) -> void:
	current_node_id = node_id
	if node_id not in visited_nodes:
		visited_nodes.append(node_id)
	if map_nodes.has(node_id):
		map_nodes[node_id]["visited"] = true


func generate_card_rewards(count: int = 3) -> Array:
	# Mix: 1 Main Hero expansion card + 1 Zone 1 special card + 1 Supporter / Character bonus card!
	var char_pool := ContentDB.create_character_pool(main_member.id)
	var zone_pool := ContentDB.create_zone1_card_pool()
	var sup_pool: Array = [ContentDB.create_golden_key_card()]
	for s in supporters:
		sup_pool.append(ContentDB.create_direct_support_card(s))

	_shuffle(char_pool)
	_shuffle(zone_pool)
	_shuffle(sup_pool)

	var out: Array = []
	if not char_pool.is_empty():
		out.append(char_pool[0])
	if not zone_pool.is_empty():
		out.append(zone_pool[0])
	if count >= 3:
		if rng.randf() < 0.55 and not sup_pool.is_empty():
			out.append(sup_pool[0])
		elif char_pool.size() >= 2:
			out.append(char_pool[1])
		elif zone_pool.size() >= 2:
			out.append(zone_pool[1])
	return out


func generate_shop_inventory() -> Dictionary:
	var char_pool := ContentDB.create_character_pool(main_member.id)
	var zone_pool := ContentDB.create_zone1_card_pool()
	var sup_pool: Array = []
	for s in supporters:
		sup_pool.append(ContentDB.create_direct_support_card(s))
	_shuffle(char_pool)
	_shuffle(zone_pool)
	_shuffle(sup_pool)

	var cards_for_sale: Array = []
	if char_pool.size() >= 2:
		cards_for_sale.append({"card": char_pool[0], "price": 55, "sold": false})
		cards_for_sale.append({"card": char_pool[1], "price": 60, "sold": false})
	if zone_pool.size() >= 1:
		cards_for_sale.append({"card": zone_pool[0], "price": 50, "sold": false})
	if sup_pool.size() >= 1:
		cards_for_sale.append({"card": sup_pool[0], "price": 65, "sold": false})

	var relic_pool := ContentDB.create_relic_pool()
	_shuffle(relic_pool)
	var relics_for_sale: Array = []
	for r in relic_pool:
		if not has_relic(r.id):
			relics_for_sale.append({"relic": r, "price": r.price, "sold": false})
			if relics_for_sale.size() >= 2:
				break

	return {
		"cards": cards_for_sale,
		"relics": relics_for_sale,
		"remove_price": 50,
		"removed_used": false,
	}


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
