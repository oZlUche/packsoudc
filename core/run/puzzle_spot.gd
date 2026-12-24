## SEARCH-01 三种要动脑子的搜索点（设计稿 docs/plans/2026-12-24-search-spots.md）：倒了的架子、枯井、睡着的兽窝。
##
## 普通搜索点里抽 [member ChapterDef.spot_share] 换成其中一种，开局落位时定死。换掉的只是拿法：
## 出什么照这个点原来的稀有度、深度、保底来，每动一次手和搜一次一样花时间、一样算搜了一次（[method NodeEvents.spot_act]）。
## 状态是 `node.content["spot"]` 这个字典，跟着图存；断不断、醒不醒按种子定，读档不能重来。这里只有规则，不碰事件和界面
class_name PuzzleSpot
extends RefCounted

const KEY := "spot"
const SHELF := "shelf"
const WELL := "dry_well"
const DEN := "den"
const KINDS: Array[String] = [SHELF, WELL, DEN]
## LINE-01 流水线：同一套打开、收起和站着再开，投放另算（[method LineTable.place]），规则在 [LineBoard]
const LINE := "line"
## 试用台里能挑的
const ALL: Array[String] = [SHELF, WELL, DEN, LINE]

## 架子：露几件、拿几件、其中几件最普通的材料
const SHELF_SHOWN := 6
const SHELF_TAKES := 4
const SHELF_PLAIN := 1
## 架子上最好的那件、其余几件，窝里的几件，下限比这个点平常的高几档；最多保到 [constant TOP]
const SHELF_BEST := 3
const SHELF_UP := 1
const DEN_UP := 1
const TOP := 4
## 枯井：第一层就高几档，往后每层再高一档。几层、往第几层放时绳子断的概率（第一层不断）、桶多大
const LAYERS := 4
const ROPE: Array[float] = [0.0, 0.07, 0.18, 0.32]
const WELL_UP := 1
const BUCKET := Vector2i(3, 4)
## 兽窝：第几次伸手惊醒它的概率
const WAKE: Array[float] = [0.0, 0.20, 0.45, 0.75, 0.90]

## 动手：拿第几件 / 往下放一层
const TAKE := &"take"
const LOWER := &"lower"
## 流水线：拉一次杆
const PULL := &"pull"
## 收获照「搜完」交出去时的理由（[signal NodeEvents.search_closed]）：东西都看见过了，直接落地
const REASON := &"spot"


#region 投放
## 开局落位、别的都挑完之后调。返回换掉几个
static func place(run: RunState) -> int:
	if run == null or run.map == null or run.chapter == null or run.chapter.spot_share <= 0.0 or _fixed_map(run.chapter):
		return 0
	var n := 0
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("search_spot:%d:%d" % [run.run_seed, id])     # 每个点自己一条，挑没挑中不影响别的点
		if rng.randf() >= run.chapter.spot_share or not _free(run, node):
			continue
		var kinds := KINDS.duplicate()
		if beasts(run.pool, run.enemies, node).is_empty():
			kinds.erase(DEN)
		put(node, kinds[rng.randi_range(0, kinds.size() - 1)])
		n += 1
	return n


## 试玩、测试用的固定地图不改；要哪种在图里写
static func _fixed_map(chapter: ChapterDef) -> bool:
	return chapter.map_source != null and chapter.map_source.mode == MapSource.Mode.PRESET


static func put(node: MapNode, kind: String) -> void:
	node.content[KEY] = {"kind": kind}


## 没有别的安排的普通搜索点
static func _free(run: RunState, node: MapNode) -> bool:
	if node.type != &"search" or node.is_visited() or ResourceNodes.is_resource(node) or not InvertedLibrary._ordinary(node):
		return false
	if node.content.has("search_kind") or node.content.has("caravan_until"):
		return false
	for area: Dictionary in [run.library, run.loft, run.ice_road, run.bunkhouse, run.cloud]:
		if int(area.get("node", -1)) == node.id:
			return false     # 搜完才认得出入口的隐藏区
	if node.id in [run.hourglass_station_node, run.guardian_rack_node, run.clock_vent_node, run.magus_lamp_node]:
		return false     # 首领的机关要等这个点了结才能用，不能逼人先掏完一个窝
	return node.id not in run.locked_store.get("sites", []) and node.id != int(run.race.get("target", -1))
#endregion


#region 读
static func state(node: MapNode) -> Dictionary:
	return node.content.get(KEY, {}) if node != null and node.content.get(KEY) is Dictionary else {}


## 这个点现在是不是三种之一（中途改成别的类型、挂上别的事件就不算了）
static func on(node: MapNode) -> bool:
	return not state(node).is_empty() and NodeEvents.effective_type(node) == &"search" and node.content.get("event", "") in ["", "search_default"]


static func kind_of(node: MapNode) -> String:
	return String(state(node).get("kind", "")) if on(node) else ""


## 还能动手
static func waiting(node: MapNode) -> bool:
	return on(node) and not node.is_visited() and not bool(state(node).get("done", false))


static func taken(node: MapNode) -> Array:
	return state(node).get("taken", [])


## 还能拿几件（架子、兽窝）。架子的上限吃「多搜几次」的科技，兽窝不吃
static func takes_left(node: MapNode, extra: int) -> int:
	var all: Array = state(node).get("items", [])
	var most := mini(SHELF_TAKES + extra, all.size()) if kind_of(node) == SHELF else all.size()
	return maxi(0, most - taken(node).size())


static func layer(node: MapNode) -> int:
	return int(state(node).get("layer", 0))


## 往下一层放，绳子断的概率
static func rope_chance(node: MapNode) -> float:
	return ROPE[mini(layer(node), ROPE.size() - 1)]


## 再拿一件，它醒来的概率
static func wake_chance(node: MapNode) -> float:
	return WAKE[mini(taken(node).size(), WAKE.size() - 1)]


## 这一手能不能动
static func can_act(node: MapNode, act: StringName, arg: int, extra: int) -> bool:
	if not waiting(node):
		return false
	match kind_of(node):
		SHELF, DEN:
			return act == TAKE and arg >= 0 and arg < (state(node).get("items", []) as Array).size() \
				and not taken(node).has(arg) and takes_left(node, extra) > 0
		WELL:
			return act == LOWER and layer(node) < LAYERS
		LINE:
			return act == PULL
	return false
#endregion


#region 出什么
## 架子、兽窝里摆的几件：第一次看见时按种子定下来
static func items_of(kind: String, rules: SearchRules, items: ItemDatabase, depth: float, node: MapNode, floors: Array[int], rng: RandomNumberGenerator) -> Array[StringName]:
	var usual: int = floors.max() if not floors.is_empty() else 0
	var one := rules.duplicate() as SearchRules
	one.items_per_search = Vector2i(1, 1)
	var out: Array[StringName] = []
	if kind == DEN:
		for i in WAKE.size():
			out.append_array(_draw(one, items, depth, node, usual + DEN_UP, rng))
		return out
	out.append_array(_draw(one, items, depth, node, usual + SHELF_BEST, rng))
	var plain := plain_materials(rules, items)
	for i in SHELF_PLAIN if not plain.is_empty() else 0:
		out.append(plain[rng.randi_range(0, plain.size() - 1)])
	while out.size() < SHELF_SHOWN:
		out.append_array(_draw(one, items, depth, node, usual + SHELF_UP, rng))
	return MapRng.shuffled(out, rng)


static func _draw(rules: SearchRules, items: ItemDatabase, depth: float, node: MapNode, at_least: int, rng: RandomNumberGenerator) -> Array[StringName]:
	return SearchSession.draw_items(rules, items, depth, node.danger, rng, -1, [mini(at_least, TOP)] as Array[int], node.produce)


static func plain_materials(rules: SearchRules, items: ItemDatabase) -> Array[StringName]:
	return SearchSession.candidates(rules, items, 0).filter(func(id: StringName) -> bool: return SearchSession.is_material(items.get_def(id)))


## 枯井第 [param n] 层（从 1 数）的搜索规则：从高 [constant WELL_UP] 档起，每深一层，稀有度的权重整体再往上挪一档
static func layer_rules(base: SearchRules, n: int) -> SearchRules:
	var out := base.duplicate() as SearchRules
	var last := base.rarity_weights.size() - 1
	var moved: Array[float] = []
	moved.resize(last + 1)
	moved.fill(0.0)
	for r in last + 1:
		moved[mini(last, r + n - 1 + WELL_UP)] += base.rarity_weights[r]
	out.rarity_weights = moved
	return out


## 保底也跟着抬同样几档
static func layer_floors(floors: Array[int], n: int) -> Array[int]:
	var out: Array[int] = []
	for f in floors:
		out.append(mini(TOP, f + n - 1 + WELL_UP))
	return out


## 兽窝里能睡着谁：这个点打得到的普通野兽
static func beasts(pool: EnemyPool, enemies: EnemyDatabase, node: MapNode) -> Array[EnemyPoolEntry]:
	var out: Array[EnemyPoolEntry] = []
	if pool == null or enemies == null:
		return out
	var view := MapNode.from_dict(node.to_dict())
	view.type = &"battle"
	for e in pool.entries:
		var def := enemies.enemy(e.enemy) if e != null and e.weight > 0.0 else null
		if def != null and def.species == &"beast" and e.fits(view):
			out.append(e)
	return out
#endregion


#region 枯井的桶
## 这一层露出来的、桶里的，各是一块棋盘
static func box(node: MapNode, which: String, items: ItemDatabase) -> GridInventory:
	var d: Variant = state(node).get(which)
	if d is Dictionary:
		return GridInventory.from_dict(d, items)
	return GridInventory.new(BUCKET if which == "bucket" else Vector2i(6, 4), 0, false)


## 玩家在层和桶之间搬完记回去
static func keep_boxes(node: MapNode, found: GridInventory, bucket: GridInventory) -> void:
	state(node)["found"] = found.to_dict()
	state(node)["bucket"] = bucket.to_dict()
#endregion
