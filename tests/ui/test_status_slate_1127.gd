## 作者 11-27（确认清单 85 A / 86 OK）：状态与委托合成地图左上一块深石板，两节各自可收起（收起只剩「状态 N」「委托 x / y」）、
## 收起记在设置里；没内容的节不显示、都没有整块不显示；经验值条上缘贴着栏石面下沿，栏里多一行也不往下掉
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const Slate := preload("res://ui/hud/widgets/status_slate_widget.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Dispose := preload("res://tests/run/test_run_dispose_236.gd")


class FakeFlow:
	extends RefCounted
	var settings := GameSettings.new()
	var saved := 0

	func save_settings() -> void:
		saved += 1


class FakeScreen:
	extends Control
	var flow := FakeFlow.new()


static func run_split(t: TestCase) -> void:
	t.begin("11-27 · 状态名字末尾括号里的来源拆到右边")
	t.eq(Array(Slate.split_source("耐久（科技）")), ["耐久", "科技"], "全角括号")
	t.eq(Array(Slate.split_source("Hauling (Tech)")), ["Hauling", "Tech"], "半角括号")
	t.eq(Array(Slate.split_source("迅捷")), ["迅捷", ""], "没括号：右边空")


static func run_resume_drops_missing_meta_buff(t: TestCase) -> void:
	t.begin("作者 11-30 · 读档回来：定义已删的局外 buff（413 删掉的精英悬赏科技）丢掉，状态栏不留裸 id")
	var c := Dispose._content()
	var f := Support.flow(c, "slate1130")
	var lo: LoadoutDef = c.loadouts[0] if not c.loadouts.is_empty() else null
	var run := f.begin(c.chapter, lo, 11)
	if run == null:
		t.check(false, "开不了局")
		return
	var kept := run.meta_buffs.duplicate()
	run.meta_buffs.append(&"tech_elite_bounty_1")
	f._adopt(run)
	t.check(not run.meta_buffs.has(&"tech_elite_bounty_1"), "删掉的 buff id 没了")
	t.eq(Array(run.meta_buffs), Array(kept), "还在的局外 buff 照旧")
	f.to_main_menu()
	Support.cleanup("slate1130")


static func frame_slate(t: TestCase, root: Window) -> void:
	t.begin("11-27 · 左上石板：状态 / 委托两节、各自收起并记进设置、没内容不显示")
	var c := CS._content()
	var run := CS._start(c, CS._character(c, &"marcus"))
	if run == null:
		t.check(false, "开不了局")
		return
	run.meta_buffs.clear()
	var screen := FakeScreen.new()
	root.add_child(screen)
	var host := HudHost.new()
	host.size = Vector2(1600, 900)
	screen.add_child(host)
	host.setup(run, screen, HudLayout.default_for("map"))
	host.arrange()
	var slate = host.widget(&"status_slate")
	t.not_null(slate, "石板造出来了")
	if slate == null:
		screen.free()
		return
	t.check(not slate.visible, "没有状态也没带委托：整块不显示")
	# 状态：一条科技给的局外 buff（作者 11-30：不列），一条局内有时限的
	var tech_def := load("res://data/run_buffs/tech_hauling_1.tres") as RunBuffDef
	var timed_def := load("res://data/run_buffs/weakened.tres") as RunBuffDef
	var tech_id := tech_def.id
	var timed_id := timed_def.id
	run.buff_defs[tech_id] = tech_def
	run.buff_defs[timed_id] = timed_def
	run.meta_buffs.append(tech_id)
	BuffModule.of(run).grant(timed_id)     # 发信号：石板自己刷
	t.check(slate.visible, "有状态：石板显示")
	var rows: Array[String] = slate._status.row_texts()
	t.eq(rows.size(), 1, "科技那条不列：状态只一行")
	t.check(Slate.is_tech_buff(tech_id) and tech_id in run.meta_buffs, "科技 buff 照常带着（生效），只是不列")
	t.eq(rows[0], "%s|%s" % [Slate.split_source(Names.of(run.buff_defs[timed_id]))[0], UiText.t("hud.slate_left") % run.buff_defs[timed_id].duration_steps], "有时限的：右边「剩 N 步」")
	t.check(not slate._comm.visible and not slate._dash.visible, "没带委托：委托节和虚线不显示")
	# 委托
	var cm := CommissionModule.of(run)
	cm.tracked = [{"id": "cartographers_verify_vein", "stage": 0, "pick": "", "done": 0}] as Array[Dictionary]
	cm.progressed.emit(&"cartographers_verify_vein", 0, false)
	t.check(slate._comm.visible and slate._dash.visible, "带了委托：委托节和虚线显示")
	t.eq(slate._comm.count_l.text, UiText.t("commission.progress") % [0, 1], "委托标题后面「已办成 / 带了几条」")
	t.eq(slate._comm.row_texts().size(), 1, "委托一行")
	var crow := slate._comm.rows.get_child(0) as Control
	t.check(crow != null and crow.mouse_filter == Control.MOUSE_FILTER_STOP, "作者 12-04：委托行能停上去看要做什么")
	var tip := String(slate.commission_rows()[0]["tip"])
	t.check(tip.begins_with(Names.of(Commissions.def(&"cartographers_verify_vein"))) and tip.contains("\n"), "悬浮窗写全名和要做的事")
	t.check(not slate._status.count_l.visible, "状态节展开时标题后面不写数")
	# 收起状态节
	var flow: FakeFlow = screen.flow
	slate._status.knob.pressed.emit()
	t.check(not flow.settings.status_open and flow.saved == 1, "点圆钮：状态节收起、记进设置并存了")
	t.check(not slate._status.rows.visible and slate._status.count_l.visible, "收起：行藏起来，标题后面写条数")
	t.eq(slate._status.count_l.text, "1", "「状态 1」")
	t.check(slate._comm.rows.visible, "委托节不受影响")
	slate._comm.knob.pressed.emit()
	t.check(not flow.settings.commissions_open, "委托节也收起")
	t.eq(slate.text(), "%s 1\n%s %s" % [UiText.t("hud.slate_status"), UiText.t("hud.slate_commissions"), UiText.t("commission.progress") % [0, 1]], "两节都收起：只剩两行标题")
	t.check(GameSettings.from_dict(flow.settings.to_dict()).status_open == false, "收起存进设置文件读回来还是收着（下一局照旧）")
	# 新的一块（下一局）照设置
	var host2 := HudHost.new()
	host2.size = Vector2(1600, 900)
	screen.add_child(host2)
	host2.setup(run, screen, HudLayout.default_for("map"))
	t.check(not host2.widget(&"status_slate")._status.rows.visible, "重新造：照设置收着")
	slate._status.knob.pressed.emit()
	t.check(flow.settings.status_open and slate._status.rows.visible, "再点：展开")
	screen.free()


static func frame_xp_flush(t: TestCase, root: Window) -> void:
	t.begin("11-27（86 OK）· 经验值条上缘贴着栏石面下沿；栏里多一行（侵蚀）也不往下掉")
	var c := CS._content()
	var run := CS._start(c, CS._character(c, &"marcus"))
	if run == null:
		t.check(false, "开不了局")
		return
	var host := HudHost.new()
	host.size = Vector2(1600, 900)
	root.add_child(host)
	host.setup(run, null, HudLayout.default_for("map"))
	host.arrange()
	var xp := host.widget(HudLayout.XP_BAR)
	var stone := load("res://ui/hud/widgets/hud_bar.gd").design_height() as float
	t.eq(xp.position.y, stone, "经验值条的上缘 = 栏石面高 %d" % int(stone))
	host.free()
