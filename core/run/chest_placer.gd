## 宝箱点（154，作者定）：生成地图之后的一遍，给每个 `chest` 点定好稀有度与皮肤，写进 `node.content.chest`（5.10：内容生成时就定）。
##
## 稀有度按节点档位掷（[method ChestRules.roll_rarity]），皮肤跟章节走（[member ChapterDef.chest_skin]）。
## 已经写好的（预设图里画死的）不动。随机点踩上去揭成宝箱时，[NodeEvents] 用 [method roll_one] 补同一步。
## 随机数只用节点的 `content_seed`：同一张图每次一样。
class_name ChestPlacer
extends RefCounted

## 节点内容里的键
const KEY := "chest"
## HUNTER-BAG-01：打赢猎手留下的那一只。和点自己的宝箱（地图上本来就有的、精英留下的）分开放，两只都在时先开它
const FOE_KEY := "foe_chest"


## 给图上全部宝箱点定稀有度与皮肤（[param rules] 为空用默认），返回定过的点的 id
static func roll(graph: MapGraph, rules: ChestRules, skin: StringName, tempers: bool = false, deeper: int = 0) -> Array[int]:
	var out: Array[int] = []
	if graph == null:
		return out
	var r := rules if rules != null else ChestRules.new()
	for id in graph.node_ids():
		var node := graph.get_node(id)
		if node.type == &"chest" and roll_one(node, r, skin, tempers, deeper):
			out.append(id)
	return out


## 给一个点定宝箱（已经有了就不动，返回 false）。[param tempers]：这张图的宝箱会不会换成特别的（CHEST-01）；[param deeper]：按更深几环掷（LINK-01）
static func roll_one(node: MapNode, rules: ChestRules, skin: StringName, tempers: bool = false, deeper: int = 0) -> bool:
	if node == null or node.content.get(KEY, null) is Dictionary:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:chest" % node.content_seed)
	var r := rules if rules != null else ChestRules.new()
	var rarity := r.roll_rarity(node.tier + deeper, node.danger, rng)
	node.content[KEY] = {"rarity": rarity, "skin": String(skin if skin != &"" else &"ruins")}
	var temper := ChestTemper.roll(node, r, rarity) if tempers else &""
	if temper != &"":
		ChestTemper.put(node, ChestTemper.KEY, String(temper))
	return true


## 这个点的宝箱：{rarity, skin, opened}；不是宝箱或还没定返回空字典
static func chest_of(node: MapNode) -> Dictionary:
	return foe_of(node) if has_foe(node) else own_of(node)


## 点自己的那一只，不看猎手留下的
static func own_of(node: MapNode) -> Dictionary:
	if node == null:
		return {}
	var c = node.content.get(KEY, null)
	return c if c is Dictionary else {}


## 猎手留下、还没开的那一只（开了就从点上抹掉）
static func foe_of(node: MapNode) -> Dictionary:
	if node == null:
		return {}
	var c = node.content.get(FOE_KEY, null)
	return c if c is Dictionary else {}


static func has_foe(node: MapNode) -> bool:
	return not foe_of(node).is_empty()


static func place_foe(node: MapNode, rarity: int, skin: StringName, prize: StringName, seed_: int) -> void:
	if node != null:
		node.content[FOE_KEY] = {"rarity": clampi(rarity, 0, 5), "skin": String(skin if skin != &"" else &"ruins"), "prize": String(prize), "seed": seed_}


static func rarity_of(node: MapNode) -> int:
	return clampi(int(chest_of(node).get("rarity", 0)), 0, 5)


static func skin_of(node: MapNode) -> StringName:
	return StringName(String(chest_of(node).get("skin", "ruins")))


## 锁开过了（开锁后的搜索会话可能还没结束，或者存档时视为离开）
static func is_opened(node: MapNode) -> bool:
	return bool(chest_of(node).get("opened", false))


## 404：打赢精英点，原地留一个精英宝箱：档 [param rarity]、皮肤跟章节，必出的那一件 [param prize] 打赢时就定好（空 = 这一档没东西可挑）
## 413：[param bonus] = 精英多给的那一件（稀有及以上，空 = 没有）
static func place_elite(node: MapNode, rarity: int, skin: StringName, prize: StringName, bonus: StringName = &"") -> void:
	if node == null:
		return
	node.content[KEY] = {"rarity": clampi(rarity, 0, 5), "skin": String(skin if skin != &"" else &"ruins"), "elite": true, "prize": String(prize),
		"bonus": String(bonus)}


## 404：这是精英打赢后留下的宝箱
static func is_elite(node: MapNode) -> bool:
	return bool(own_of(node).get("elite", false))


## 404：精英宝箱里必出的那一件
static func prize_of(node: MapNode) -> StringName:
	return StringName(String(own_of(node).get("prize", "")))


## 413：精英宝箱里多给的那一件（稀有及以上）
static func bonus_of(node: MapNode) -> StringName:
	return StringName(String(own_of(node).get("bonus", "")))


## 走开再回来还能接着开的：精英、猎手留下的，夹层没撬的
static func stays(node: MapNode) -> bool:
	return has_foe(node) or is_elite(node) or ChestTemper.lower_waiting(node)


## 这个点上有没开锁的宝箱：宝箱点还没用过，或者精英打赢后留下的（点已经用过也算，回来还能开）
static func waiting(node: MapNode) -> bool:
	if has_foe(node) or ChestTemper.lower_waiting(node):
		return true     # CHEST-01：上层拿完了，夹层还没撬
	if node == null or is_opened(node):
		return false
	if is_elite(node):
		return true
	return NodeEvents.effective_type(node) == &"chest" and not node.is_visited()
