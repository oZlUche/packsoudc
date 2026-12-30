# 拾荒者 · 打捆跨图与结算补测

关联[打捆修复 #3730](https://github.com/oZlUche/packsoudc/pull/3730) 和[机关师连图补测 #3731](https://github.com/oZlUche/packsoudc/pull/3731)。本轮检查同一趟的送回与携带两条归属路径。

- Godot 4.7.1 断网，1 个套件 27 项通过、0 跳过、0 未覆盖，退出 0。隔离快照 `fa2c83d7c88c542d6af18e3ede09059420abe807` 叠加主线 `70eb385fe198fdad06bb4234fd40a3cae7738089` 的打捆实现、连图入口的第二图构建函数及连图夹具。连图逻辑文件与该主线一致。主线结算的差异涉及牺牲品拆捆、战败托付剩余和局外迁移，本样本使用正常撤离及可正常读取的存档。
- 从魔法废墟选拾荒者出征。夹具在第一图放四件铁矿石，按现有打捆规则分成两捆，构造首领胜利。按正式连图入口把一捆放上送回台，另一捆随身带到机关沙漏。
- 第一捆按原局内两件编号登记并拆成两件入仓，连图续玩不重复发放。第二捆读档保留两件原编号，拆出一件到脚下，拾回后构造撤离。第二图按原局内编号分别结算，回营收纳时分配局外编号。仓库和返营棋盘合计只增加四件，局外编号唯一。
- 首跑的两处断言按旧局内编号读取返营实例，并只统计了仓库，遗漏返营棋盘。调整为对照原编号去向账、返营两处的数量与局外编号。中间一次探针把库存容器列表误当成强类型数组，虽然收集器退出 0，仍排除该次。修正夹具后复验通过。引擎退出仍报告对象和资源未释放，归属未定位。
- 未覆盖自然首领战、自然获取、战败遗失包裹、各类材料消费或完整玩家路线。独立验收与原修复另行跟踪，本轮无代码修改和模型调用。

## 复现

在隔离副本把下列探针存为 `tests/run/test_cloud_scavenger_link.gd`：

```sh
godot --headless --path . -s res://tests/run_tests.gd -- /test_cloud_scavenger_link.gd
```

```gdscript
extends RefCounted

const Link := preload("res://tests/run/test_link_01.gd")
const S := preload("res://tests/run/flow_support.gd")
const Bundle := preload("res://core/run/scavenger_bundle.gd")
const ORE := &"iron_ore"

static func run_two_bundles(t: TestCase) -> void:
	t.begin("拾荒者 · 送一捆回营，带一捆过图")
	var content := Link._content()
	var flow := Link._flow(t, content, 5, true, &"scavenger")
	if flow.run != null:
		_play(t, flow, content)
	S.cleanup(Link.PREFIX)


static func _play(t: TestCase, flow: GameFlow, content: TestSupport.Content) -> void:
	var r := flow.run
	t.eq(r.character_id, &"scavenger", "从正式出征入口选拾荒者")
	var old_stock := _stock(flow.meta)
	var sent := _pack(t, r)
	var kept := _pack(t, r)
	if sent.is_empty() or kept.is_empty():
		return
	Link._win(flow)
	t.eq(flow.screen, GameFlow.Screen.LINK, "正式连图入口")
	if flow.screen != GameFlow.Screen.LINK:
		return
	var bed := r.cart as HomeBed
	t.check(InventoryService.transfer_auto(r.board, sent[0], bed.bed), "从棋盘放一捆上送回台")
	t.eq(flow.take_link(flow.chapter_of(Link.NEXT)), "", "送一捆并接着走")
	if flow.run.chapter.id != Link.NEXT:
		t.check(false, "已切入第二图")
		return
	r = flow.run
	t.eq(_stock(flow.meta), old_stock + 2, "第一捆拆为两件入仓")
	t.eq(_uids(LinkedTrip.sent_items(r.link["first"], r.items)), sent, "第一图送回清单各件 UID 唯一")
	t.check(r.board.get_item(sent[0]) == null and r.board.get_item(sent[1]) == null, "送回件不在新图棋盘")
	var reloaded := Link._reload(flow, content)
	t.check(Link.t_ok and reloaded.run != null, "连图后读局内和局外档")
	if not Link.t_ok or reloaded.run == null:
		return
	r = reloaded.run
	t.eq(_stock(reloaded.meta), old_stock + 2, "续玩不重复给第一捆")
	t.check(reloaded.pick_spawn(r.map.entry_ids[0]), "第二图选出生点")
	S.settle(reloaded)
	var bundle := r.board.get_item(kept[0])
	t.check(bundle != null, "随身一捆仍在")
	if bundle == null:
		return
	t.eq(_uids(Bundle.unpack(bundle)), kept, "一捆保留原件 UID")
	t.check(Bundle.split(r, bundle), "正式拆分规则退一件到脚下")
	t.eq(bundle.stack_count(), 1, "拆后手上只余一件")
	t.check(InventoryService.transfer_auto(r.storage, kept[1], r.board), "把拆出的原件拾回")
	r.force_extract()
	reloaded.resume()
	S.settle(reloaded)
	t.check(reloaded.result != null and reloaded.result.is_extracted(), "第二图正常计算结果")
	if reloaded.result == null:
		return
	for uid in kept:
		t.eq(reloaded.result.destinations.get(uid, {}).get("target"), "carried", "第二图原编号逐件列在携带去向")
	t.eq(_uids(reloaded.result.carried).size(), 2, "返营重新编号后仍有两件")
	t.eq(_stock(reloaded.meta), old_stock + 2, "第一捆单独在仓库")
	var returned := _uids(reloaded.meta.board.items()) if reloaded.meta.board != null else []
	t.eq(returned.size(), 2, "第二捆的两件在返营棋盘")
	var all := _uids(reloaded.meta.warehouse.items()) + returned
	t.eq(all.size(), old_stock + 4, "仓库和返营棋盘合计只增加四件")
	t.eq(all.size(), all.filter(func(uid: int) -> bool: return all.count(uid) == 1).size(), "局外编号互不重复")
	t.eq(_uids(LinkedTrip.sent_items(reloaded.result.first, r.items)), sent, "第一图仍保留单独清单")


static func _pack(t: TestCase, r: RunState) -> Array[int]:
	var a := ItemInstance.create(r.items.get_def(ORE))
	var b := ItemInstance.create(r.items.get_def(ORE))
	if not r.board.try_add(a) or not r.storage.admit(b):
		t.check(false, "放置同种测试材料")
		return []
	for item: ItemInstance in [a,b]:
		r.record_source(item, "search")
		r.found_marks[str(item.uid)] = String(ORE)
	t.check(Bundle.join(r, b, r.storage, a, r.board), "按打捆规则合两件")
	return _uids(Bundle.unpack(a))


static func _uids(items: Array) -> Array[int]:
	var out: Array[int] = []
	for item: ItemInstance in items:
		if item.def.id == ORE:
			out.append(item.uid)
	out.sort()
	return out


static func _stock(meta: MetaState) -> int:
	var n := 0
	for item: ItemInstance in meta.warehouse.items():
		if item.def.id == ORE:
			n += item.stack_count()
	return n
```
