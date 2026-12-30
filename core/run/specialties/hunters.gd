## 北境猎盟 · 追迹者：出发时挑一种这张图的普通战斗里真有的野兽，开局就知道它最近在哪个战斗点活动。
## 每次打赢它，尸体里的每件兽材都备好两样同稀有度的兽材，每件都能换成其中一样，不限次数（在背包里点那件兽材）。
## 打完接着指下一处。这张图没有野兽就不能选。
##
## 声望到 50 的【辨迹】：状态牌多一行，写它的一种抗性和一种可能掉的兽材；
## 没有抗性好写的，改为再标一处最近的同类
extends SpecialtyEffect

const Bundle := preload("res://core/run/scavenger_bundle.gd")
const TRAIL := &"trail"
const PART := &"beast_part"
const CHOICES := 2


func asks_pick() -> bool:
	return true


func picks_in(ctx: Dictionary) -> Array[StringName]:
	var chapter := ctx.get("chapter") as ChapterDef
	var enemies := ctx.get("enemies") as EnemyDatabase
	var pool := enemies.pool(chapter.enemy_pool) if chapter != null and enemies != null else null
	if pool == null:
		return []
	var graph := ctx.get("graph") as MapGraph
	if graph == null:
		return CommissionTracks.beasts_of(pool, enemies)     # 还没有预览：先列敌人池里的，开局再核
	return _beasts_ahead(graph, pool, enemies, chapter.difficulty, StringName(String(ctx.get("scale", ""))))


## 开局会放在普通战斗点上的野兽：和 [method EnemyPlacer.fill] 同一套算法、同一个种子，只看不放
static func _beasts_ahead(graph: MapGraph, pool: EnemyPool, enemies: EnemyDatabase, difficulty: int, scale: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var depth := EnemyPlacer.depths_of(graph)
	for id in graph.node_ids():
		var n := graph.get_node(id)
		if n.type != &"battle":
			continue
		var who := StringName(String(n.content.get("enemy", "")))
		if who == &"":
			var rng := RandomNumberGenerator.new()
			rng.seed = n.content_seed
			var entry := EnemyPlacer.pick(pool, enemies, n, EnemyPlacer.wanted_strength(pool, n, float(depth.get(id, 0.0)), difficulty, scale), rng)
			who = entry.enemy if entry != null else &""
		var def := enemies.enemy(who)
		if def != null and def.species == &"beast" and not out.has(who):
			out.append(who)
	Ids.sort(out)
	return out


func pick_label(p: StringName) -> String:
	var def := ContentPaths.load_asset("enemies", String(p)) as EnemyDef
	return Names.of(def) if def != null else String(p)


func why(ctx: Dictionary, p: StringName) -> String:
	var all := picks_in(ctx)
	if all.is_empty():
		return UiText.t("spec.no_beast")
	return UiText.t("spec.no_target") % pick_label(p) if p != &"" and not all.has(p) else ""


func start(m: SpecialtyModule) -> String:
	var run := m.run()
	if bool(run.module_input(SpecialtyModule.ID).get("keen", false)):
		m.data["keen"] = true     # 出征时的声望：跟局存，读档还在
	_point(m)
	if m.hints.is_empty():
		return UiText.t("spec.no_beast") if m.pick == &"" else UiText.t("spec.no_target") % pick_label(m.pick)
	return ""


func on_moved(m: SpecialtyModule, _node: MapNode) -> void:
	_point(m)


## 指着的还没走到就更新步数；走到了、走不到了的，补上下一处（辨迹没有抗性好写时标两处）
func _point(m: SpecialtyModule) -> void:
	var run := m.run()
	var want := 2 if keen(m) and _resist(run, m.pick) == "" else 1
	var told := SpecialtyRoute.still_ahead(run, m.hints)
	while told.size() < want:
		var next := _nearest(run, m.pick, told.map(func(h: Dictionary) -> int: return int(h["to"])))
		if next.is_empty():
			break
		told.append(next)
	m.hints = told
	m.updated.emit()


## 最近一个还没去过、守着 [param beast] 的普通战斗点
static func _nearest(run: RunState, beast: StringName, skip: Array = []) -> Dictionary:
	var from := run.travel.current_id
	var dist := MapNavigator.distance_map(run.map, from)
	var ids: Array = dist.keys()
	ids.sort()
	var best := {}
	for id: int in ids:
		var n := run.map.get_node(id)
		if id == from or skip.has(id) or n.is_visited() or n.type != &"battle" or beast == &"" or String(n.content.get("enemy", "")) != String(beast):
			continue
		if best.is_empty() or int(dist[id]) < int(best["steps"]):
			best = {"kind": String(TRAIL), "enemy": String(beast), "from": from, "to": id, "steps": int(dist[id])}
	return best


#region 每次打赢：兽材二选一
func on_loot(m: SpecialtyModule, _node: MapNode, corpse: GridInventory) -> void:
	var run := m.run()
	var content: Dictionary = run.events.last_battle.get("content", {})
	if corpse == null or m.pick == &"" or String(content.get("enemy", "")) != String(m.pick):
		return
	var swap: Dictionary = m.data.get_or_add("swap", {})
	for inst: ItemInstance in corpse.items():
		if _is_part(inst.def):
			var two := _choices(run, inst)
			if not two.is_empty():
				swap[str(inst.uid)] = two


static func _is_part(def: ItemDef) -> bool:
	return def != null and def.tags.has(&"material") and def.tags.has(PART) and not def.is_unique()


## 两样同稀有度、不是它自己的兽材；只从一处出的（`no_random_source`）不算
static func _choices(run: RunState, inst: ItemInstance) -> Array:
	var all: Array[StringName] = []
	for id in run.items.ids():
		var def := run.items.get_def(id)
		if id != inst.def.id and _is_part(def) and def.rarity == inst.def.rarity and not def.tags.has(&"no_random_source"):
			all.append(id)
	Ids.sort(all)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("trail_swap:%d:%d" % [run.run_seed, inst.uid])
	var out: Array = []
	while out.size() < CHOICES and not all.is_empty():
		out.append(String(all.pop_at(rng.randi_range(0, all.size() - 1))))
	return out


func actions(m: SpecialtyModule, inst: ItemInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if TradeKits.touched(inst):     # KIT-03：分猎包换过的那件不再换
		return out
	var swap: Dictionary = m.data.get("swap", {})
	for id in swap.get(str(Bundle.noted(inst, swap)), []):     # CHK-1225-106：打了捆的，捆里哪件还能换就列哪件
		var def := m.run().items.get_def(StringName(String(id)))
		if def != null:
			out.append({"id": StringName("trail_%s" % id), "label": UiText.t("spec.trail_swap") % Names.of(def),
				"why": UiText.t("act.locked") if inst.is_locked_by_player() else "", "run": swap_part.bind(m, inst, def)})
	return out


## 换掉这一件：原位摆得下就在原位，不然另找地方；都放不下就不换、不扣这一次
func swap_part(m: SpecialtyModule, inst: ItemInstance, def: ItemDef) -> String:
	var run := m.run()
	var uid := Bundle.noted(inst, m.data.get("swap", {}))
	if uid == ItemInstance.NONE or TradeKits.touched(inst) or not run.board.has_item(inst.uid):
		return ""
	if not replace(run, inst, def, uid):
		return UiText.t("spec.trail_full") % Names.of(def)
	(m.data["swap"] as Dictionary).erase(str(uid))     # 换来的那件不再换
	m.updated.emit()
	return UiText.t("spec.trail_done") % [Names.of(inst.def), Names.of(def)]


## 背包里的 [param inst] 换成一件 [param def]：原位优先，都放不下就原样放回、返回 false。[param uid] = 一捆里换哪一件（不写 = 末尾那件）
static func replace(run: RunState, inst: ItemInstance, def: ItemDef, uid: int = ItemInstance.NONE) -> bool:
	var at := inst.origin
	var rot := inst.rotation
	var fresh := ItemInstance.create(def, 0)
	if Bundle.units(inst) > 1:     # CHK-1225-150：一捆只换一件，剩下的占着原位
		if not run.board.try_add(fresh, true):
			return false
		if uid == ItemInstance.NONE:
			Bundle.take_one(run.board, inst.uid)
		else:
			Bundle.take_uid(run.board, inst, uid)
		run.refresh_encumbrance()
		return true
	run.board.begin_batch()
	run.board.remove(inst.uid)
	var ok := run.board.place(fresh, at, 0) or run.board.try_add(fresh, true)
	if not ok:
		run.board.put_back(inst, at, rot)
	run.board.end_batch()
	if ok:
		run.refresh_encumbrance()
	return ok
#endregion


#region 辨迹
static func keen(m: SpecialtyModule) -> bool:
	return bool(m.data.get("keen", false))


func rows(m: SpecialtyModule) -> Array[Dictionary]:
	if not keen(m) or m.pick == &"":
		return []
	var parts: PackedStringArray = []
	var resist := _resist(m.run(), m.pick)
	if resist != "":
		parts.append(resist)
	var drop := _drop(m.run(), m.pick)
	if drop != null:
		parts.append(UiText.t("spec.trail_drop") % Names.of(drop))
	if parts.is_empty():
		return []
	return [{"name": pick_label(m.pick), "side": UiText.t("spec.comma").join(parts), "def": null}]


## 它的一种抗性：元素之躯、免疫的状态、格挡，写头一个有的
static func _resist(run: RunState, beast: StringName) -> String:
	var def := run.enemies.enemy(beast)
	if def == null:
		return ""
	if def.element_body != &"":
		return UiText.t("strip.special_immune") % ReactionResolver.element_name(def.element_body)
	if not def.immune_buffs.is_empty():
		var buff := run.buff_defs.get(def.immune_buffs[0]) as BuffDef
		if buff != null:
			return UiText.t("strip.special_immune") % Names.of(buff)
	var block := int(def.base_stats.get("block", def.base_stats.get(&"block", 0)))
	return "%s %d" % [UiText.t("spec.trail_block"), block] if block > 0 else ""


## 一种可能掉的兽材：招牌里最常见的那样
static func _drop(run: RunState, beast: StringName) -> ItemDef:
	var def := run.enemies.enemy(beast)
	var best: ItemDef = null
	for id in (def.signature if def != null else [] as Array[StringName]):
		var it := run.items.get_def(id)
		if _is_part(it) and (best == null or it.rarity < best.rarity):
			best = it
	return best
#endregion
