# 云端 · 四角色正式入口与撤离结算定向自测

实测 `main` 提交 [fa2c83d7](https://github.com/oZlUche/packsoudc/commit/fa2c83d7c88c542d6af18e3ede09059420abe807)。Godot 4.7.1 `a13da4feb`，浅克隆副本、独立 HOME 和 XDG 目录。seccomp 禁用 `socket`、`connect`、`io_uring_setup`，测试启动前尝试创建 socket 并确认被拒。

## 结果

7 个套件、294 项断言通过，退出 0。新增定向探针 51 项。自由模式，小图，难度 3，种子 2，从出生点 5 正式出征。测试夹具准备教程、解锁、持牌和物品。四条路径均使用地图角色按钮，再定位到本局的免费撤离点 18，经地图确认进入正式结算。四条路径均拒绝再次撤离。

| 角色 | 正式入口及专项 | 撤离结算 |
| --- | --- | --- |
| 布鲁图斯 | 地图「取货」选中物品再点「取到脚下」，扣一次额度 | 对照绷带 UID 12 一份。既有路线复测确认只有装包的矿石能结算，地上矿石丢失 |
| 占星师 | 地图「改星」可打开，选中不扣，确认只扣一次。既有专项补查星路归航与撤离 | 对照绷带 UID 12 一份。归航前整理后，脚下矿石未自动装包 |
| 机关师 | 持传动与并联牌，地图「传动」可点且有预览。既有专项覆盖串联、并联的战斗调用和撤离 | 对照绷带 UID 11 一份 |
| 拾荒者 | 地图「拆分」消耗原件。既有专项覆盖取词条预览、操作、续玩与结算清除 | 对照绷带 UID 9 一份。临时词条离场还原 |

## 磁盘与工具

工作盘原可用空间为 0，沙箱无法初始化。清理 20 份旧临时测试副本的可重建 `.godot` 缓存后恢复到 4.9 GB。下载并校验官方 4.7.1 后，在隔离副本导入资源，测试结束时约余 1.2 GB。编辑器导入阶段的 TCP 监听报错来自断网限制，导入退出 0。测试退出报告 ObjectDB 114557 个实例及 9521 个资源仍在使用，未归因。定向专项无失败断言或脚本错误，重复撤离拒绝是预期负例。

## 复现及边界

安装并校验官方 Godot 4.7.1，在独立测试副本禁网导入。把下方探针放入 `tests/ui/test_cloud_role_entry_settlement.gd`，从副本运行：

```sh
godot --headless -s res://tests/run_tests.gd -- \
  /test_cloud_role_entry_settlement.gd /test_role_actions_01.gd \
  /test_roles_68.gd /test_roles_80.gd /test_roles_82.gd /test_scav_move_01.gd
```

新增探针隔离撤离这一环节，直接定位到本局生成的撤离点。自然抽牌、任意随机地图、鼠标坐标点击、完整画面、战败结算及占星师换命未专项验证。后续合入的布鲁图斯专属事件不在本次实测版本。

<details>
<summary>定向探针</summary>

```gdscript
extends RefCounted

const Entry := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")

static func frame_roles_at_extract(t: TestCase, root: Window) -> void:
	for role: StringName in [&"brutus", &"astrologer", &"mechanist", &"scavenger"]:
		t.begin("Cloud role entry / extraction: %s" % role)
		UiText.lang = "zh"
		var prefix := "cloud_entry_%s" % role
		Support.cleanup(prefix)
		var game: Variant = Setup._game(root, prefix, false)
		_check_role(t, game, role)
		game.free()
		Support.cleanup(prefix)

static func _check_role(t: TestCase, game: Variant, role: StringName) -> void:
	var reason := Entry.prepare(t, game, role)
	t.eq(reason, "", "选择角色并从正式出征入口进图")
	if not reason.is_empty():
		return
	var flow: GameFlow = game.flow
	var run := flow.run
	var marker := ItemInstance.create(run.items.get_def(&"bandage"))
	if not run.board.try_add(marker, true):
		t.check(false, "结算对照物入袋")
		return
	var screen: Variant = game.base()
	var role_box: Node = screen.hud_part(&"role_actions")
	var button := Entry._press(role_box, String(Entry.WANT[role][0]))
	t.check(button != null and not button.disabled, "角色操作按钮可用")
	if button == null or button.disabled:
		return
	if role == &"mechanist":
		t.check(not button.tooltip_text.is_empty(), "正式传动按钮显示预览")
	else:
		t.check(screen.confirm_open(), "按钮打开正式操作")
		if not screen.confirm_open():
			return
		Entry._execute(t, game, role)
		screen.cancel_extract()
	var extract_node: MapNode
	for node_id in run.map.node_ids():
		var node := run.map.get_node(node_id)
		if NodeEvents.effective_type(node) == &"extract" and run.events.extract_fee(node) == 0:
			extract_node = node
			break
	t.check(extract_node != null, "找到本局免费撤离点")
	if extract_node == null:
		return
	# 定向切片：定位到真实撤离点，撤离和结算由正式流程完成。
	run.travel.current_id = extract_node.id
	t.check(screen.extract() and screen.confirm_open(), "地图撤离开启确认")
	t.check(screen.confirm_extract(), "正式撤离确认成功")
	if flow.result == null:
		t.check(false, "产生结算")
		return
	t.check(flow.result.is_extracted(), "成功撤离结算")
	t.eq(flow.result.character_id, role, "归属本角色")
	var carried := flow.result.carried.filter(func(it: ItemInstance) -> bool: return it.uid == marker.uid)
	t.eq(carried.size(), 1, "对照物仅结算一次")
	t.check(not flow.extract(), "重复撤离被拒绝")
	print("ROLE_SETTLEMENT ", role, " exit=", extract_node.id, " uid=", marker.uid, " carried_matches=", carried.size())
```

</details>
