## FORD-BOSS-03：百科「冰下的人」一页 —— 第一次打赢它时用的那套摆法。没赢过就没有这一页
class_name TwinPage
extends RefCounted

const PAGE := &"ice_reflection"


## 打赢了记一次，之后的不改；返回这次记没记
static func record(meta: MetaState, enemy: StringName, player: CombatantSpec) -> bool:
	if meta == null or enemy != IceTwin.ENEMY or not meta.twin_layout.is_empty() or player == null or player.board == null:
		return false
	meta.twin_layout = {"size": [player.board.size.x, player.board.size.y], "layout": RunState.layout_of(player.board)}
	return true


## 存档里读回来的；认不出的当没有
static func clean(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw.get("size") is Array) or (raw["size"] as Array).size() != 2 or not (raw.get("layout") is Array):
		return {}
	return {"size": [int(raw["size"][0]), int(raw["size"][1])], "layout": (raw["layout"] as Array).duplicate(true)}


static func board_of(meta: MetaState, items: ItemDatabase) -> GridInventory:
	if meta == null or meta.twin_layout.is_empty():
		return null
	var size: Array = meta.twin_layout["size"]
	var board := GridInventory.new(Vector2i(int(size[0]), int(size[1])), 0, true)
	var mark := ItemInstance._next_uid     # 只给人看：编号用完还回去
	RunState.place_layout(board, meta.twin_layout["layout"], items)
	ItemInstance._next_uid = mark
	return board


static func page() -> HelpPageDef:
	var p := HelpPageDef.new()
	p.id = PAGE
	p.category = &"map"
	p.group = &"map_place"
	p.order = 900
	p.display_name = UiText.TEXT["twin.title"]["zh"]
	p.display_names = {"en": UiText.TEXT["twin.title"]["en"]}
	p.text = UiText.TEXT["twin.text"]["zh"]
	p.texts = {"en": UiText.TEXT["twin.text"]["en"]}
	return p
