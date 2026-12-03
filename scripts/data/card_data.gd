class_name CardData
extends RefCounted

var id: String = ""
var title: String = ""
var cost: int = 1
var category: int = GameTypes.CardCategory.COMMON
var action_type: int = GameTypes.CardActionType.BASIC_ATTACK
var description: String = ""
var owner_id: String = ""   # For SIGNATURE / AWAKENING cards
var exhaust: bool = false
var unplayable: bool = false


func duplicate_card() -> CardData:
	var c := CardData.new()
	c.id = id
	c.title = title
	c.cost = cost
	c.category = category
	c.action_type = action_type
	c.description = description
	c.owner_id = owner_id
	c.exhaust = exhaust
	c.unplayable = unplayable
	return c
