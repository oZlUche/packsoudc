## PAGES-01 巡路员的五页纸（docs/plans/2026-12-23-log-pages.md）。
##
## 五张主图各藏一页日志：这一页没收过，开局按 [constant CHANCE] 掷一次，掷中就顶掉一则普通事件。
## 收起来那一刻立一面局外旗标（旗名 = 事件 id，由事件里的 `set_flag` 立），战败也留着；放回原处不立，以后还会遇到。
## 五页齐了，第一次回营地弹 [constant HOME_EVENT]，送出【巡路员的挎包】（[method give]，只送一次，记在 [constant GIVEN]）；
## 弄丢了在图鉴的日志页花 [constant REMAKE_FUNDS] 重做。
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
const CHANCE := 0.25
const HOME_EVENT := &"event_pages_home"
const SATCHEL := &"wardens_satchel"
const GIVEN := &"wardens_satchel_given"
const REMAKE_FUNDS := 60


static func found(meta: MetaState, chapter_id: StringName) -> bool:
	return meta != null and PAGES.has(chapter_id) and meta.flag(PAGES[chapter_id]) > 0


static func complete(meta: MetaState) -> bool:
	return PAGES.keys().all(func(id: StringName) -> bool: return found(meta, id))


## 新开的一局：这一页还没收过就掷一次，掷中顶掉一则普通事件。返回放在哪个点，没放返回 -1。
## 写进节点内容，跟着地图存档，读档不重抽
static func place(state: RunState, meta: MetaState) -> int:
	if state == null or state.map == null or state.chapter == null or state.node_rules == null or meta == null:
		return -1
	var chapter := state.chapter.id
	if not PAGES.has(chapter) or found(meta, chapter):
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("log_page:%s:%d" % [chapter, state.run_seed])
	if rng.randf() >= CHANCE:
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
	state.map.get_node(at).content["event"] = String(PAGES[chapter])
	return at


## 该不该弹回营那一则：五页齐了、包还没送过
static func home_due(meta: MetaState) -> bool:
	return meta != null and meta.flag(GIVEN) == 0 and complete(meta)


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
