# 云端 · 四角色正式入口与撤离结算主线复测

实测主线 [`c8c350a1d637a83fe59aa0f55861d169e394a08b`](https://github.com/oZlUche/packsoudc/commit/c8c350a1d637a83fe59aa0f55861d169e394a08b)。Godot 4.7.1 `a13da4feb`，隔离项目副本与独立 XDG 目录。用 seccomp 禁止 `socket`、`connect`、`io_uring_setup`，启动前确认 socket 被拒。

## 正式入口与结算

7 个套件、294 项断言通过，退出 0，跳过及未覆盖均为 0。其中四角色定向探针通过 51 项。退出时报告 114612 个 ObjectDB 对象和 9548 项资源仍在使用，归因待查。

复用 [#3649 的四角色探针](2026-12-29-cloud-four-role-entry.md)。自由模式小图、难度 3、种子 2、出生点 5。夹具准备教程、持牌和结算对照物。用正常出征和地图角色按钮，定向定位到生成的免费撤离点 18，再走正式撤离确认。

| 角色 | 入口 | 撤离结算 |
| --- | --- | --- |
| 布鲁图斯 | 取货确认后物品到脚下，额度扣一次 | 对照绷带 UID 12 携出一份 |
| 占星师 | 改星打开面板，预先选中不扣次，确认只扣一次 | 对照绷带 UID 12 携出一份 |
| 机关师 | 持传动与并联牌，传动按钮可用，显示预览 | 对照绷带 UID 11 携出一份 |
| 拾荒者 | 拆分执行后消耗原件 | 对照绷带 UID 9 携出一份 |

四角色重复撤离都被拒绝。这是预期负向用例。既有定向套件还验证了布鲁图斯装包与落地矿石的撤离去向、占星师归航、机关师传动实战，以及拾荒者临时词条的结算清除。主探针按局部切片定位撤离点，未覆盖各角色自然抽牌、全图实走或实体鼠标。

## 环境恢复

工作盘起初可用 642 MB。先清理四份旧快照的可重建 Godot 导入缓存，复测资源导入后约可用 890 MB。再清理两份旧快照的导入缓存，可用空间回到约 1.4 GB。首次隔离副本漏带 `tools` 下的脚本，编辑器无法加载自动加载项。补入主线脚本后，第一轮导入到 59% 达到超时上限，再次启动后导入完成，退出 0。断网导致编辑器调试 TCP 监听被拒为预期日志。

## 复现

在目标主线的隔离副本放入 [#3649 报告](2026-12-29-cloud-four-role-entry.md) 内的 `tests/ui/test_cloud_role_entry_settlement.gd`，断网导入后执行：

```sh
godot --headless -s res://tests/run_tests.gd -- \
  /test_cloud_role_entry_settlement.gd /test_role_actions_01.gd \
  /test_roles_68.gd /test_roles_80.gd /test_roles_82.gd /test_scav_move_01.gd
```

探针 SHA-256 为 `75eddd81345a518ca3df12ada719672669e7250443c251b3c48f1e10f346ef67`。

## 机关师 · 离合与第 11 节点受控胜利

沿 [CHK-1225-187 修复](https://github.com/oZlUche/packsoudc/commit/aa4cd3303d4d2ed824b5082bb222d2a3ae99185f) 和 [#3764 原线独验](https://github.com/oZlUche/packsoudc/pull/3764)。`test_gear_187.gd` 的 22 项均通过。同进程的早期胜局探针有失败，见下段。

补测以自由模式种子 5 出征，用受控核心胜利前置走正式连图到机关沙漏，出生点 3。各图进化后，实走到第 11 节点的精英司拍。在战前按 `test_gear_187.gd` 的 A 档重建十件摆位，存档后由正式 `GameDirector` 续玩。胜局夹具只在本场开战回调把玩家生命上限设为 10000、对手设为 1。触发正式铜章的 `pressed` 信号，经正常战斗模拟产生胜利。进入回放后调用继续，走正式战利品页的拾取接口。

实际拿到两件战利品（当局 UID 31、32），待拾取清空。再存退续玩，实走至免费撤离点 24。借匣归还一次，未计入携出。首次收纳 17，重复 0。15 项断言通过，退出 0，跳过及未覆盖均为 0。退出报告 16912 个 ObjectDB 对象和 9117 项资源仍在使用，归因待查。

早期探针用视口事件和直接控件按放均未触发开战。改用铜章信号后，初始装备样本实际打输。正式通过的样本改为上述 A 档和生命夹具。这次证据覆盖信号后的实战和结算。自然胜局、完整回放播放、鼠标命中与实体鼠标、两件战利品单独在仓库的读回及放弃分支仍待覆盖。

将下方探针保存为 `tests/ui/test_cloud_node11_win.gd` 并在同样的断网环境执行：

```sh
godot --headless --fixed-fps 20 --resolution 1920x1080 -s res://tests/run_tests.gd -- /test_cloud_node11_win.gd
```

探针 SHA-256 为 `603d8bfd4e282e37c4a31b20d8370b9f8faa0aeb6b3845e37c943ae07e9f8beb`。

<details>
<summary>节点 11 定向探针</summary>

```gdscript
extends RefCounted

const Gear := preload("res://tests/battle/test_gear_187.gd")
const Link := preload("res://tests/run/test_link_01.gd")
const S := preload("res://tests/run/flow_support.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")

static func wait_node11(t: TestCase, root: Window) -> void:
	t.hold()
	await _run(t, root)
	t.release()

static func _run(t: TestCase, root: Window) -> void:
	t.begin("机关师第二图节点 11 受控胜利及撤离")
	var source := Link._flow(t, Link._content(), 5, true, &"mechanist")
	if source.run == null:
		return
	if not Gear._evolve(source.run, [-1]):
		t.check(false, "第一图机关匣升紫")
		return
	Link._win(source)
	if source.take_link(source.chapter_of(Link.NEXT)) != "" or not source.pick_spawn(3):
		t.check(false, "正式连图和出生点 3")
		return
	S.settle(source)
	if not Gear._evolve(source.run, [-1, 8, 12]):
		t.check(false, "第二图机关匣升红续改")
		return
	if not S.walk_to(source, 11, GameFlow.Screen.PREBATTLE):
		t.check(false, "走到节点 11")
		return
	t.eq(source.screen, GameFlow.Screen.PREBATTLE, "节点 11 战前屏")
	var pending: Dictionary = source.run.events.pending_battle.get("content", {})
	print("NODE11_PENDING ", pending)
	if source.screen != GameFlow.Screen.PREBATTLE or String(pending.get("enemy", "")) != "beat_keeper":
		t.check(false, "节点 11 为原精英敌人")
		return
	var run := source.run
	var box := MechanistCase.box_of(run)
	for bags in [false, true]:
		for item: ItemInstance in run.board.items():
			if item != box and item.def.is_bag == bags:
				run.board.remove(item.uid)
	for row: Array in Gear.LAYOUT:
		var item := ItemInstance.create(run.items.get_def(row[0]))
		if not run.board.place(item, row[1], row[2]):
			t.check(false, "摆入 A 档样件 %s" % row[0])
			return
	t.eq(run.board.items().size(), 10, "A 档十件摆位")
	if not source.save():
		t.check(false, "保存战前布局")
		return
	var game: Variant = Setup._game(root, "cloud_node11_win", false)
	var f: GameFlow = game.flow
	DirAccess.copy_absolute(source.save_path, f.save_path)
	DirAccess.copy_absolute(source.meta_path, f.meta_path)
	f.meta = MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	if f.meta == null or not f.continue_run():
		t.check(false, "正式入口读回战前局档")
		return
	var events := f.run.events
	var prior: Callable = events.hooks._at(&"before_battle")
	events.hooks.register(&"before_battle", func(me: CombatantSpec, enemy: CombatantSpec, kind: StringName) -> void:
		prior.call(me, enemy, kind)
		enemy.max_hp = StatMath.ONE
		me.max_hp = StatMath.from_float(10000.0))
	var battle_signal := {}
	events.battle_finished.connect(func(node: MapNode, result: BattleResult, won: bool) -> void:
		battle_signal.assign({"node": node.id, "won": won, "winner": result.winner}))
	await root.get_tree().process_frame
	var prep: Variant = game.overlay()
	if prep == null or f.screen != GameFlow.Screen.PREBATTLE:
		t.check(false, "续玩恢复正式战前叠层")
		return
	if prep.coach() != null:
		prep.coach().dismiss()
		await root.get_tree().process_frame
	var button: Rect2 = prep.control_rect(&"fight_button")
	if not button.has_area() or prep.can_start() != "":
		t.check(false, "正式开战铜章可用")
		return
	var lane: PrebattleLane = prep._lane
	t.check(lane.pressed.is_connected(prep._on_lane_pressed), "铜章已接正式开战")
	lane.pressed.emit()
	print("NODE11_BATTLE ", battle_signal, " screen=", f.screen)
	t.eq(battle_signal, {"node": 11, "won": true, "winner": 0}, "正式结算记录模拟胜利")
	t.eq(f.screen, GameFlow.Screen.BATTLE, "铜章进入回放")
	if f.screen != GameFlow.Screen.BATTLE:
		return
	var replay: Variant = game.overlay()
	replay.proceed()
	t.eq(f.screen, GameFlow.Screen.LOOT, "胜利进入战利品")
	if f.screen != GameFlow.Screen.LOOT:
		return
	var loot := f.run.pending_loot.items().map(func(it: ItemInstance) -> int: return it.uid)
	var moved := f.take_all_loot()
	t.check(moved > 0, "正式拾取实际战利品")
	t.check(f.run.pending_loot == null, "待拾取清空")
	print("NODE11_LOOT ", loot, " taken=", moved)
	S.settle(f)
	t.check(f.save_and_quit() and f.continue_run(), "拾取后存退续玩")
	S.walk_to(f, 24, GameFlow.Screen.EVENT)
	if f.result == null:
		f.extract()
	if f.result == null:
		t.check(false, "免费撤离产生结算")
		return
	t.check(f.result.is_extracted(), "成功撤离")
	t.eq(f.result.lent_bags.filter(func(it: ItemInstance) -> bool: return it.def.id == &"gear_case").size(), 1, "借匣归还一次")
	t.check(not f.result.carried.any(func(it: ItemInstance) -> bool: return it.def.id == &"gear_case"), "借匣未进携出")
	var first := f.store_all()
	var repeat := f.store_all()
	t.check(int(first.get("moved", 0)) > 0, "首次收纳实物")
	t.eq(int(repeat.get("moved", -1)), 0, "重复收纳无新增")
	print("NODE11_STORE ", first, " / ", repeat)
	game.free()
```

</details>
