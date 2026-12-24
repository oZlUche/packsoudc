# 云端82 · 引星征途正式路线开发自测

基线 main `a26667365b304004b1cb9828d44800b576723e1c`。本次补足 [#2950](https://github.com/oZlUche/packsoudc/pull/2950) 留下的征途正式入口证据。生产文件未改。Godot 4.7.1.stable.official.a13da4feb 断网副本，临时 HOME，执行 `--headless --script res://tests/run_tests.gd -- core92`。最终运行前对照副本的 core、ui、data、tests 和 project.godot，将五份偏离副本换回基线版本。

自由模式小图、难度 3、种子 2、出生 5、携款 100。夹具补经验，从正式升级面板取得引星；未注入路线或修改敌人。地图点征途，从 5 徒步经 6 搜索、15 休整、22 商店、28 休整到 0 核心。15 处存退续玩，恢复节点、征途类型及二站进度。抵达后星数为 5，核心开场标记已消费，正式战斗进入 `defeated / boss_lost` 结算。

17 项断言通过，退出 0，跳过 0。开发侧证实正常地图可选征途并走到核心战败结算。未核对胜利、撤离、六星阈值、额外发动实际伤害及自然升级频率。此报告提供复现场景，独验结论另行登记。

## 临时探针

在隔离副本内将 `tests/ui/test_roles_82.gd` 复制为 `tests/ui/test_core92.gd`，再用 `git apply --unidiff-zero` 应用下列差异。

```diff
--- a/tests/ui/test_core92.gd
+++ b/tests/ui/test_core92.gd
@@ -58,2 +57,0 @@
-	var ore := ItemInstance.create(r.items.get_def(&"iron_ore"))
-	t.check(r.storage.admit(ore), "起点留物")
@@ -63 +61 @@
-		if b.text.begins_with("归航") and not b.is_queued_for_deletion():
+		if b.text.begins_with("征途") and not b.is_queued_for_deletion():
@@ -68,2 +66,3 @@
-	t.check(selected and state.get("kind") == "extract", "从地图选择归航")
-	if state.is_empty():
+	t.check(selected and state.get("kind") == "core", "从地图选择征途")
+	print("CORE92 selected ", selected, " ", state, " choices ", preload("res://core/run/guide_route.gd").choices(r).keys())
+	if not selected or state.is_empty():
@@ -76,0 +76 @@
+		print("CORE92 step ", stop, " ", r.map.get_node(int(stop)).type)
@@ -88,0 +89,9 @@
+		if stop == 15:
+			if not f.save_and_quit() or not f.continue_run():
+				t.check(false, "征途中途续玩")
+				return
+			r = f.run
+			state = r.map.layout_meta.get("star_guide", {})
+			t.eq(r.travel.current_id, 15, "续玩仍在休整点")
+			t.eq(int(state.get("lit", -1)), 2, "续玩保留征途进度")
+			t.eq(String(state.get("kind", "")), "core", "续玩保留征途类型")
@@ -90,35 +99,6 @@
-	if not f.save_and_quit() or not f.continue_run():
-		t.check(false, "末站续玩")
-		return
-	if f.screen == GameFlow.Screen.EVENT:
-		if f.run.events.pending_event() != null:
-			f.choose_event(1)
-		else:
-			f.resume()
-	Guard._finish_map(game)
-	m = game.base()
-	for b in m._skills_box.find_children("*", "Button", true, false):
-		if b.text == "归航 · 撤离前整理":
-			b.pressed.emit()
-			break
-	if not m.confirm_open():
-		t.check(false, "打开正常撤离")
-		return
-	for b in m._confirm.find_children("*", "Button", true, false):
-		if b.text.begins_with("归航"):
-			b.pressed.emit()
-			break
-	if not m.confirm_open():
-		t.check(false, "打开回收列表")
-		return
-	for box in m._confirm.find_children("*", "CheckBox", true, false):
-		if box.has_meta("index") and box.text.contains(Names.of(ore.def)):
-			box.button_pressed = true
-			break
-	for b in m._confirm.find_children("*", "Button", true, false):
-		if b.text == "取到脚下":
-			b.pressed.emit()
-			break
-	t.check(f.run.storage.has_item(ore.uid), "起点原件到脚下")
-	t.eq(m._haul_mode(), "", "回收仅一次")
-	t.check(m.extract() and m.confirm_extract(), "重新确认撤离")
+	print("CORE92 arrival ", state, " current ", r.travel.current_id, " screen ", f.screen)
+	t.eq(r.travel.current_id, 0, "抵达核心节点")
+	t.eq(int(state.get("stars", 0)), 5, "五站星数")
+	t.check(bool(state.get("opening_used", false)), "核心开场效果已消费")
+	t.eq(f.screen, GameFlow.Screen.RESULT, "核心战进入正式结算")
+	t.check(f.result != null, "生成结算结果")
@@ -126 +106 @@
-		t.eq(f.result.destinations.get(ore.uid, {}).get("target"), "lost", "地面物不自动装包")
+		print("CORE92 outcome ", f.result.outcome, " reason ", f.result.reason)
```
