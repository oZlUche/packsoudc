## PAGES-01 巡路员的五页纸（docs/plans/2026-12-23-log-pages.md）。
##
## 五张主图各藏一页日志：这一页没收过，开局按 [constant CHANCE] 掷一次，掷中就顶掉一则普通事件。
## 收起来那一刻立一面局外旗标（旗名 = 事件 id，由事件里的 `set_flag` 立），战败也留着；放回原处不立，以后还会遇到。
## 五页齐了，第一次回营地弹 [constant HOME_EVENT]，送出【巡路员的挎包】（[method give]，只送一次，记在 [constant GIVEN]）；
## 弄丢了在图鉴的日志页花 [constant REMAKE_FUNDS] 重做。
##
## PAGES-02 后两页（docs/plans/2026-12-23-log-pages-2.md）：收到挎包以后才有，办法同上（[constant LATER]、[constant LATER_CHANCE]）；
## 两页都有了，回营弹 [constant LATER_HOME_EVENT]，立 [constant MENDED]：这个存档的挎包从此早一次（[method every_of]），重做的也是
class_name LogPages
extends RefCounted

## 章节 id → 那一页的事件 id，按日子排
const PAGES := {
	&"free_mode": &"event_page_ruins",
	&"clockwork_hourglass": &"event_page_hourglass",
	&"thunder_ridge": &"event_page_ridge",
	&"sunken_mine": &"event_page_mine",
	&"frozen_ford": &"event_page_ford",
}
## 后两页：收到挎包以后才出现、图鉴才提
const LATER := {
	&"tangled_wood": &"event_page_wood",
	&"stranded_hulk": &"event_page_hulk",
}
const CHANCE := 0.25
## 设计要「只差这两页时正常玩五趟左右凑齐」：两页各等 1 / 0.4 = 2.5 趟
const LATER_CHANCE := 0.4
const HOME_EVENT := &"event_pages_home"
const SATCHEL := &"wardens_satchel"
const GIVEN := &"wardens_satchel_given"
const LATER_HOME_EVENT := &"event_pages_home_later"
const MENDED := &"wardens_satchel_mended"
const REMAKE_FUNDS := 60


static func found(meta: MetaState, chapter_id: StringName) -> bool:
	return meta != null and page_of(chapter_id) != &"" and meta.flag(page_of(chapter_id)) > 0


## 这张图那一页的事件 id；没有返回空
static func page_of(chapter_id: StringName) -> StringName:
	return PAGES.get(chapter_id, LATER.get(chapter_id, &""))


## 后两页开了没有：挎包送过
static func later_open(meta: MetaState) -> bool:
	return meta != null and meta.flag(GIVEN) > 0


## 图鉴里写哪几张图，按日子排
static func listed(meta: MetaState) -> Array:
	return PAGES.keys() + LATER.keys() if later_open(meta) else PAGES.keys()


static func complete(meta: MetaState) -> bool:
	return PAGES.keys().all(func(id: StringName) -> bool: return found(meta, id))


## 新开的一局：这一页还没收过就掷一次，掷中顶掉一则普通事件。返回放在哪个点，没放返回 -1。
## 写进节点内容，跟着地图存档，读档不重抽
static func place(state: RunState, meta: MetaState) -> int:
	if state == null or state.map == null or state.chapter == null or state.node_rules == null or meta == null:
		return -1
	var chapter := state.chapter.id
	if not listed(meta).has(chapter) or found(meta, chapter):
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("log_page:%s:%d" % [chapter, state.run_seed])
	if rng.randf() >= (LATER_CHANCE if LATER.has(chapter) else CHANCE):
		return -1
	var table: Dictionary = state.node_rules.events_by_type.get("event", {})
	var spots: Array[int] = []
	for id in state.map.node_ids():
		var node := state.map.get_node(id)
		if node.type == &"event" and not node.content.has("event_group") and table.has(String(node.content.get("event", ""))):
			spots.append(id)
	if spots.is_empty():
		return -1
	var at := spots[rng.randi_range(0, spots.size() - 1)]
	state.map.get_node(at).content["event"] = String(page_of(chapter))
	return at


## 该不该弹回营那一则：五页齐了、包还没送过
static func home_due(meta: MetaState) -> bool:
	return meta != null and meta.flag(GIVEN) == 0 and complete(meta)


## 该不该弹后两页的回营那一则
static func mend_due(meta: MetaState) -> bool:
	return later_open(meta) and meta.flag(MENDED) == 0 and LATER.keys().all(func(id: StringName) -> bool: return found(meta, id))


## 挎包变好（只一次）。返回变没变
static func mend(meta: MetaState) -> bool:
	if not mend_due(meta):
		return false
	meta.set_flag(MENDED)
	return true


## [param def] 这只包每第几次走到新地方免一步（0 = 没有）；挎包变好以后早一次
static func every_of(def: ItemDef, meta: MetaState) -> int:
	var n := def.bag_new_place_every
	return n - 1 if def.id == SATCHEL and meta != null and meta.flag(MENDED) > 0 else n


## 送包（只一次）：放上包架。返回那只包；送过了、没有定义返回 null
static func give(meta: MetaState, items: ItemDatabase) -> ItemInstance:
	if not home_due(meta) or items == null or items.get_def(SATCHEL) == null:
		return null
	meta.set_flag(GIVEN)
	return _make(meta, items)


## 能不能重做：送过、哪儿都找不到了（遗失包裹里那只还能取回，也算在）
static func lost(meta: MetaState, items: ItemDatabase) -> bool:
	return meta != null and items != null and items.get_def(SATCHEL) != null and meta.flag(GIVEN) > 0 \
		and not UniqueItems.owned(SATCHEL, meta, null, items)


## 花钱重做一只。钱不够、没丢返回 null，什么也不动
static func remake(meta: MetaState, items: ItemDatabase) -> ItemInstance:
	if not lost(meta, items) or meta.funds < REMAKE_FUNDS:
		return null
	meta.spend_funds(REMAKE_FUNDS)
	return _make(meta, items)


static func _make(meta: MetaState, items: ItemDatabase) -> ItemInstance:
	var inst := ItemInstance.create(items.get_def(SATCHEL), 0)
	inst.uid = meta.allocate_uid()
	if not meta.rack.insert(inst):
		meta.reward_pending.append(inst)     # 包架满了：先存着，回营地再放
	meta.light_codex(inst.def)
	meta.changed.emit()
	return inst
