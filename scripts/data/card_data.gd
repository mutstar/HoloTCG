class_name CardData
extends RefCounted

var id: String = ""
var title: String = ""
var cost: int = 1
var category: int = GameTypes.CardCategory.MAIN
var owner_id: String = ""       # Character id ("noel", "marine", "pekora", "flare") or ""
var icon_type: String = "sword" # sword, shield, star, swap, key, fire, heart, curse
var upgraded: bool = false
var exhaust: bool = false

var target_mode: int = GameTypes.TargetMode.ENEMY_CELL
var aoe_shape: int = GameTypes.AoeShape.SINGLE
var cutin_line: String = ""
var description: String = ""

# Data-driven effect payload
var power: int = 0
var hits: int = 1
var block: int = 0
var heal: int = 0
var stress_delta: int = 0       # Negative reduces stress, positive adds stress
var knockback: int = 0
var status_type: String = ""    # "burn" or "bleed"
var status_amount: int = 0
var evade: int = 0
var counter: int = 0
var atk_buff: int = 0
var next_atk_mult: float = 1.0
var draw_cards: int = 0
var energy_gain: int = 0
var gold_gain: int = 0
var risky_chance: float = 0.0
var risky_stress: int = 0
var random_hop: bool = false
var move_to_front: bool = false
var cleanse_affliction: bool = false

# Special build-around flags
var special_tag: String = ""
# Supported special_tags:
#   "golden_key"      -> triggers random selected Paimon supporter assist!
#   "double_collab"   -> triggers ALL selected Paimon supporters!
#   "support_direct"  -> triggers owner_id supporter assist directly!
#   "block_as_damage" -> adds current block to attack power (Noel Body Slam)
#   "detonate_burn"   -> deals bonus damage equal to 2x target burn
#   "double_bleed"    -> doubles bleed on target
#   "stress_to_block" -> converts stress*0.4 into block and reduces stress by 15
#   "gamble_dice"     -> draw 2 + 50% energy +1 / 50% stress +10
#   "burn_chain"      -> bonus AoE if any target has burn
#   "move_to_target"  -> moves main hero to selected ALLY_CELL
#   "accident_mute"   -> unplayed end-of-turn +6 stress
#   "accident_ponkotsu" -> random hop + stress +8 + draw 1
#   "accident_panic"  -> block +5 + stress +10


func get_display_title() -> String:
	return (title + "+") if upgraded else title


func can_upgrade() -> bool:
	return not upgraded and category != GameTypes.CardCategory.ACCIDENT and category != GameTypes.CardCategory.AWAKENING


func apply_upgrade() -> void:
	if not can_upgrade():
		return
	upgraded = true
	if power > 0:
		power += 4 if hits == 1 else 2
	if block > 0:
		block += 4
	if heal > 0:
		heal += 4
	if stress_delta < 0:
		stress_delta -= 6
	if status_amount > 0:
		status_amount += 2
	if counter > 0:
		counter += 3
	if special_tag == "golden_key" or special_tag == "move_to_target":
		draw_cards += 1
	elif power == 0 and block == 0 and heal == 0 and cost > 0:
		cost = maxi(0, cost - 1)
	description = description + " [강화+]"


func duplicate_card() -> CardData:
	var c := CardData.new()
	c.id = id
	c.title = title
	c.cost = cost
	c.category = category
	c.owner_id = owner_id
	c.icon_type = icon_type
	c.upgraded = upgraded
	c.exhaust = exhaust
	c.target_mode = target_mode
	c.aoe_shape = aoe_shape
	c.cutin_line = cutin_line
	c.description = description
	c.power = power
	c.hits = hits
	c.block = block
	c.heal = heal
	c.stress_delta = stress_delta
	c.knockback = knockback
	c.status_type = status_type
	c.status_amount = status_amount
	c.evade = evade
	c.counter = counter
	c.atk_buff = atk_buff
	c.next_atk_mult = next_atk_mult
	c.draw_cards = draw_cards
	c.energy_gain = energy_gain
	c.gold_gain = gold_gain
	c.risky_chance = risky_chance
	c.risky_stress = risky_stress
	c.random_hop = random_hop
	c.move_to_front = move_to_front
	c.cleanse_affliction = cleanse_affliction
	c.special_tag = special_tag
	return c
