# 云端 · 四角色战败结算定向自测

补齐[四角色正式入口与撤离自测](2026-12-29-cloud-four-role-entry.md)的失败分支。实测主线快照 `fa2c83d7c88c542d6af18e3ede09059420abe807`。Godot 4.7.1 `a13da4feb`，隔离副本和独立用户目录。seccomp 禁 socket、connect 和 io_uring_setup，建 socket 探针被拒。

1 个套件、63 项断言通过，退出 0。布鲁图斯取货、占星师改星、机关师传动预览、拾荒者拆分均经正常出征和角色入口触发。以 `RunState.fail(&"countdown")` 构造失败，再由游戏处理结算和回营。四角色的普通绷带均判失，仓库未补发，回营只记一局一败。当局存档不可继续，重复提交不重记。绷带 UID 依次为 4、4、4、3。

- 游戏行为：没有已确认的失败断言。负例覆盖重复结算。
- 工具日志：退出报告 ObjectDB 39523 个实例及 9519 个资源仍在用，未定位归因。
- 边界：未实打败仗或等待倒计时自然耗尽，未覆盖保险、献祭、特殊留存或其他种子。后续内容改动不计入该快照。

将下方独立探针放入测试副本的 `tests/ui/test_cloud_role_defeat.gd`。断网并导入资源后，运行 `godot --headless -s res://tests/run_tests.gd -- /test_cloud_role_defeat.gd`。

<details>
<summary>定向探针</summary>

```gdscript
extends RefCounted

const Entry := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")

static func frame_roles_at_extract(t: TestCase, root: Window) -> void:
	for role: StringName in [&"brutus", &"astrologer", &"mechanist", &"scavenger"]:
		t.begin("Cloud role entry / defeat: %s" % role)
		UiText.lang = "zh"
		var prefix := "cloud_defeat_%s" % role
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
	var runs := flow.meta.runs
	var deaths := flow.meta.deaths
	var warehouse := flow.meta.warehouse.item_count()
	t.check(run.fail(&"countdown"), "构造限时失败，进入正式战败链路")
	flow.resume()
	t.eq(flow.screen, GameFlow.Screen.RESULT, "正式战败结算画面")
	if flow.result == null:
		t.check(false, "产生战败结算")
		return
	t.check(not flow.result.is_extracted(), "不计为成功撤离")
	t.eq(flow.result.character_id, role, "战败归属本角色")
	t.eq(flow.result.destinations.get(marker.uid, {}).get("target"), "lost", "普通背包物品判失")
	t.eq(flow.result.carried.size(), 0, "无带出物")
	flow.finish_result()
	t.eq([flow.meta.runs, flow.meta.deaths], [runs + 1, deaths + 1], "回营只记一局一败")
	t.eq(flow.meta.warehouse.item_count(), warehouse, "仓库没有补发")
	t.check(not flow.has_save(), "已结束的局不能续玩")
	flow.finish_result()
	t.eq([flow.meta.runs, flow.meta.deaths], [runs + 1, deaths + 1], "重复回营不重记")
	print("ROLE_DEFEAT ", role, " lost_uid=", marker.uid)
```

</details>
