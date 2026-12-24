## 后果（CHAIN-02）：几件里挑一件 —— 一个选项发其中一件。同一个 [member key] 的几个选项抽的是同一组，互不重样，
## [member slot] 是第几件。候选是营地集市肯收的装备里正好这个稀有度的，等机会抽；抽好就冻结（[EventRewards]），读档不重抽。
class_name GivePickItem
extends GivePoolItem

@export var rarity: int = 3
@export var slot: int = 0
## EVENT-MORE-03：只从带齐这些标签的里挑（空 = 上面说的那批装备）
@export var tags: Array[StringName] = []


func reward_key() -> StringName:
	return StringName("%s:%d" % [key, slot])


func draw(ctx: EventContext) -> Array[StringName]:
	var out: Array[StringName] = []
	if ctx.items == null or ctx.node == null:
		return out
	var rules := Market.load_rules()
	var left: Array[StringName] = []
	for id in ctx.items.ids():
		var d := ctx.items.get_def(id)
		if d.rarity == rarity and (Market._sellable(rules, d) and d.has_any_tag(rules.battle_tags) if tags.is_empty() else not d.is_bag and EventContext.has_tags(d, tags)):
			left.append(id)
	Ids.sort(left)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:pick:%s" % [ctx.node.content_seed, key])
	for i in slot + 1:
		if left.is_empty():
			return out
		var id: StringName = left.pop_at(rng.randi_range(0, left.size() - 1))
		if i == slot:
			out.append(id)
	return out


func describe() -> String:
	return "几件里挑的第 %d 件（稀有度 %d）" % [slot + 1, rarity]
