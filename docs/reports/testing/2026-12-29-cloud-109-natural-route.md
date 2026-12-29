# 云端109 · 学者从教学到普通出征撤离

开发定向自测，[候选 #3676](https://github.com/oZlUche/packsoudc/pull/3676) 头 `713d712f269981d986aa0e9d655c352550cc5f42`。Godot 4.7.1 断网，1 个套件 52 项通过，0 跳过、0 未覆盖，退出 0。隔离副本为 `fa2c83d7c88c542d6af18e3ede09059420abe807` 叠加候选及此前回归所需数字样式依赖。发布前核主线 `4838d316ffbf4ba7d4010f83f93772c80035adef`。

- 夹具预置序章和已有首次废墟撤离，令教学可选。教学从出征界面进图，走到调查点、交记录，局外档读回资格。从同档回营后选学者出征。普通局使用小图、种子 2、进阶 3、100 金、出生点 5。沿现有开局夹具跳过开局选牌，关闭界面淡入和走路动画。调查升级若先弹选牌，使用正式的收起选牌动作，让收获页继续显示。
- 普通局路线 5 → 14 → 4 → 13 → 21 → 22 → 16 → 22 → 21。沿地图的实际道路行进，调查 4 和 16。不改节点、遇敌率、行进位置或搜索产物。在 13 选择离开，在 21 首次选择稍后撤离。
- 第一处只显示 1/2，第二处显示并入账依难度换算后的 10 基础经验。按「全部拾取」装入实际搜获。21 号撤离点扣除该点应付费用，入账清单与实际装入的搜获一致，两件借件回收。
- 定向过程中的夹具问题。初选 13 作为第二处时，普通搜索路径留在事件层；改选 16，办理离开 21 时按真实「再看看」选项。早期探针过早访问等待显示的事件或商店界面，产生脚本错误，即使测试收集器退出 0，也已排除该次。最终复跑无脚本错误，退出仍有对象和资源未释放提示，未定位归属。
- 独验 [#3706](https://github.com/oZlUche/packsoudc/pull/3706) 的复验头 `713d712f269981d986aa0e9d655c352550cc5f42`，六套件 2,828 项；本报告只增加一条真实道路，未覆盖从新档连续手玩两段序章、其他随机种子或 P11 复评。玩法尚未开放至主线。无模型调用。

## 复现探针

在候选的独立副本将下段保存为 `tests/ui/test_cloud_scholar_route_probe.gd`，断网运行：

```sh
godot --headless --path . -s res://tests/run_tests.gd -- /test_cloud_scholar_route_probe.gd
```

```gdscript
extends RefCounted

const Entry := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")
const ScholarTests := preload("res://tests/ui/test_scholar_departure.gd")

static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("学者 · 教学后正式出征、两处调查和付费撤离")
	const SLOT := "cloud_scholar_walk_test"
	UiText.lang = "zh"
	var game: Variant = Setup._game(root, SLOT, false)
	var flow: GameFlow = game.flow
	flow.settings.ui_fades = false
	flow.meta.chapter_extractions["free_mode"] = 1
	flow.show_meta()
	flow.new_run()
	if ScholarTests._lesson(t, game, SLOT, true):
		flow.finish_result()
		_walk(t, game)
	game.free()
	Support.cleanup(SLOT)


static func _walk(t: TestCase, game: Variant) -> void:
	var start := Entry.prepare(t, game, &"scholar")
	t.eq(start, "", "教学后从正常选角出征")
	if not start.is_empty():
		return
	var flow: GameFlow = game.flow
	var run := flow.run
	t.eq(run.travel.current_id, 5, "出生于种子 2 的 5 号点")
	if not _step(t, game, 14):
		return
	if flow.screen == GameFlow.Screen.SHOP:
		flow.run.events.current_shop.leave()
	if flow.screen != GameFlow.Screen.MAP:
		t.check(false, "离开 14 号商店后回地图")
		return
	if not _survey(t, game, 4, false):
		return
	for id in [13, 21, 22]:
		if not _pass(t, game, id):
			return
	if not _survey(t, game, 16, true) or not _pass(t, game, 22):
		return
	if not _step(t, game, 21):
		return
	var fee := run.events.extract_fee(run.current_node())
	var balance := run.wallet.balance
	var acquired: Array[StringName] = []
	for item: ItemInstance in run.board.items():
		if not item.state.has("role_loan"):
			acquired.append(item.def.id)
	t.check(not acquired.is_empty(), "真实搜获已经装入行囊")
	t.check(fee > 0, "该点确实收费")
	if flow.screen == GameFlow.Screen.EVENT:
		t.check(flow.run.events.pending_event().id == &"extract_default", "撤离点显示正式选项")
		t.check(flow.choose_event(0), "从撤离事件确认付费撤离")
	else:
		var map: Variant = game.base()
		t.check(map.extract() and map.confirm_extract(), "付费撤离按正式确认完成")
	if flow.result == null:
		t.check(false, "撤离结果生成")
		return
	t.eq(flow.result.balance, balance - fee, "撤离实际扣除应付费用")
	var carried: Array[StringName] = []
	for item: ItemInstance in flow.result.carried:
		carried.append(item.def.id)
	carried.sort()
	acquired.sort()
	t.eq(carried, acquired, "只结算真实搜获，考察匣和记录板已回收")


static func _step(t: TestCase, game: Variant, id: int) -> bool:
	var stepped: bool = game.base().step(id)
	t.check(stepped, "沿道路进入 %d" % id)
	print("SCHOLAR WALK ", id, " ", game.flow.screen, " ", game.flow.run.events.pending.get("event"))
	return stepped


static func _pass(t: TestCase, game: Variant, id: int) -> bool:
	if not _step(t, game, id):
		return false
	var flow: GameFlow = game.flow
	if flow.screen == GameFlow.Screen.SHOP:
		flow.run.events.current_shop.leave()
	if flow.screen == GameFlow.Screen.EVENT:
		var pending := flow.run.events.pending_event()
		if pending != null:
			flow.choose_event(1 if pending.id == &"extract_default" else pending.options.size() - 1)
	if flow.screen != GameFlow.Screen.MAP:
		t.check(false, "经过 %d 后回到地图（屏 %s）" % [id, flow.screen])
		return false
	return true


static func _survey(t: TestCase, game: Variant, id: int, last: bool) -> bool:
	if not _step(t, game, id):
		return false
	var flow: GameFlow = game.flow
	var level := LevelModule.of(flow.run)
	var before := level.xp
	if flow.screen != GameFlow.Screen.EVENT or not flow.choose_event(0) or flow.screen != GameFlow.Screen.SEARCH:
		t.check(false, "%d 号点普通搜索进入收获页（屏 %s，事件 %s）" % [id, flow.screen, flow.run.events.pending.get("event")])
		return false
	var map: Variant = game.base()
	if game.overlay() == null and map.level_pick_open():
		map.close_level_pick()
	game._try_release()
	var search: Variant = game.overlay()
	if search == null:
		t.check(false, "收获界面节点可用")
		return false
	var expected := "调查完成，获得 %s 经验" % String.num(10 * level.mult(), 2) if last else "已调查 1/2 处"
	t.eq(search.notice_layer().current_text(), expected, "%d 号点调查反馈" % id)
	t.eq(level.xp, before + 10 * level.mult() if last else before, "%d 号点经验账" % id)
	search.take_all()
	t.check(flow.close_search(), "关闭收获页")
	var pending := flow.run.events.pending_event()
	if flow.screen == GameFlow.Screen.EVENT and pending != null:
		t.check(flow.choose_event(pending.options.size() - 1), "离开搜索点")
	if flow.screen != GameFlow.Screen.MAP:
		t.check(false, "调查后回到地图")
		return false
	return true
```
