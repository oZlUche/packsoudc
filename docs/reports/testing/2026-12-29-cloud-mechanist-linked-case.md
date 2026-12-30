# 机关师 · 机关匣跨图进化自测

对应[机关师设计](../../plans/2026-12-18-mechanist.md)、[连图设计](../../plans/2026-12-24-linked-expedition.md)与近期[选牌入口调整 #3713](https://github.com/oZlUche/packsoudc/pull/3713)。本轮针对跨图实例、进化与归属，复用已有正式接口。

- Godot 4.7.1 断网，两套件 200 项通过，退出 0、0 跳过、0 未覆盖。新增跨图 20 项，原进化 180 项。隔离快照 `fa2c83d7c88c542d6af18e3ede09059420abe807` 叠加现有测试环境、主线第二图输入修订及同版连图夹具。核心连图逻辑、机关匣、活扣、品质进化、角色定义、原测试与核对主线 `e9ead6045df0da095976a9de95f36d7c58de4943` 文件一致。
- 出征使用魔法废墟、普通难度、小图、种子 5。夹具给经验并构造核心战胜收尾，分别在第一图与第二图走角色正式进化规则。第一图升紫只用掉一张普通选牌，经正式「接着走」进入机关沙漏。换图后从局档续玩，实例 UID、格形与阶段保持。第二图升金再用一张普通选牌，资源模板仍为蓝。
- 第二图由夹具触发撤离，正式结算将进化后的机关匣记为借件回收。
- 版本边界。核对主线 `e9ead6045df0da095976a9de95f36d7c58de4943` 的下一图、续图资格、携带与保存调用。续玩入口的主线差异是损坏档和「今天的路」备份分支，本次使用可正常读取的局档。测试未覆盖这些分支、自然核心战、自然升级、普通撤离路线、升红与续改跨图、选牌屏视觉。
- 夹具问题。初版探针触发了类型推断警告，修正显式类型后执行。随后对比整件状态时出现续玩自动补出的两个零值字段，改为核对实例编号、格形、尺寸与阶段。构造撤离后补调用正式流程刷新，随后核对固定借包通过 lent_bags 展示，区别于配发道具的去向表。结果页展示归还的金匣，带回清单没有该实例。退出仍有对象和资源未释放日志，归属未定位。未修改玩法或调用模型。

## 复现

在隔离副本保存下列探针为 `tests/run/test_cloud_mechanist_link.gd`：

```sh
godot --headless --path . -s res://tests/run_tests.gd -- /test_cloud_mechanist_link.gd /test_evolution_78.gd
```

```gdscript
extends RefCounted

const Link := preload("res://tests/run/test_link_01.gd")
const S := preload("res://tests/run/flow_support.gd")

static func run_mechanist_case(t: TestCase) -> void:
	t.begin("机关师 · 同一机关匣跨图续玩和进化")
	var content := Link._content()
	var flow := Link._flow(t, content, 5, true, &"mechanist")
	if flow.run == null:
		return
	var r := flow.run
	t.eq(r.character_id, &"mechanist", "正式角色")
	var lv := LevelModule.of(r)
	var box := MechanistCase.box_of(r)
	t.check(box != null and box.state.has("role_loan"), "开局借用机关匣")
	if box == null or not _ready(lv):
		t.check(false, "第一图到首次进化")
		return
	var uid := box.uid
	var pending := lv.pending()
	t.check(MechanistCase.evolve(lv, -1), "第一图进化")
	t.eq(lv.pending(), pending - 1, "正确消耗一张普通选牌")
	t.eq(MechanistCase.stage(r), 1, "首次进化只记一次")
	var shape := box.def.shape.cell_count()
	var dims: Array = box.state.get("gear_dims", []).duplicate()
	Link._win(flow)
	t.eq(flow.screen, GameFlow.Screen.LINK, "正式连图入口")
	if flow.screen != GameFlow.Screen.LINK:
		return
	var next := flow.chapter_of(Link.NEXT)
	t.eq(flow.take_link(next), "", "从正式入口去机关沙漏")
	t.eq(flow.run.chapter.id, Link.NEXT, "进入下一张图")
	box = MechanistCase.box_of(flow.run)
	if box == null:
		t.check(false, "换图没有丢机关匣")
		return
	t.eq([box.uid, box.def.shape.cell_count(), box.state.get("gear_dims"), MechanistCase.stage(flow.run)],
		[uid, shape, dims, 1], "实例、形状与进化记录随身带到下一张")
	var loaded := Link._reload(flow, content)
	t.check(Link.t_ok and loaded.run != null, "换图存档续玩")
	if not Link.t_ok or loaded.run == null:
		return
	r = loaded.run
	box = MechanistCase.box_of(r)
	if box == null:
		t.check(false, "续玩没有丢机关匣")
		return
	t.eq([box.uid, MechanistCase.stage(r)], [uid, 1], "同一个匣、同一进化状态")
	t.check(loaded.pick_spawn(r.map.entry_ids[0]), "第二图正式选出生点")
	S.settle(loaded)
	lv = LevelModule.of(r)
	t.check(_ready(lv), "按原等级继续到下一次进化")
	if not MechanistCase.can_evolve(lv):
		return
	pending = lv.pending()
	t.check(MechanistCase.evolve(lv, -1), "原匣继续升金")
	t.eq([box.def.rarity, MechanistCase.stage(r), lv.pending(), box.uid], [4, 2, pending - 1, uid], "不同阶段、一次支付、编号原样")
	t.eq(r.items.get_def(&"gear_case").rarity, 2, "共享资源仍为蓝")
	r.force_extract()
	loaded.resume()
	S.settle(loaded)
	t.check(loaded.result != null and loaded.result.is_extracted(), "第二图正式结算")
	if loaded.result != null:
		t.check(loaded.result.lent_bags.any(func(item: ItemInstance) -> bool: return item.def.id == &"gear_case" and item.def.rarity == 4), "结算页显示要归还的金机关匣")
		t.check(not loaded.result.carried.any(func(item: ItemInstance) -> bool: return item.uid == uid or item.def.id == &"gear_case"), "进化匣没有作为玩家所得带回")
	S.cleanup(Link.PREFIX)


static func _ready(lv: LevelModule) -> bool:
	for _i in 30:
		if MechanistCase.can_evolve(lv):
			return true
		if lv.pending() == 0:
			lv.gain(lv.rules().cost_at(lv.level()), &"test")
		elif lv.pick(0) == &"":
			return false
	return false
```
