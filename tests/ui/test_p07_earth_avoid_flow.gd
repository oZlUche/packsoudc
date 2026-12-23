## P07-L1-01 正式流程（Godot 4.7.1，种子 38，候选开关开、奉大地）：
## 万神院大地页「下次暂避」与「推荐分担」并列 → 点【厚实】写盘 → 写盘失败：账号不变、给【重试】→ 重试成功
## → 出征：本趟复制一次 → 途中改偏好不追 → 普通选牌：真实发牌没有【厚实】、选牌说明一行 → 存盘重启继续：已发三张不动、说明还在
## → 万神院恢复默认 → 下一趟出征不暂避；候选开关关：大地页不显示、出征不复制。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const F := preload("res://tests/ui/test_p07_1f_memory_flow.gd")
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const PREFIX := "p07_l1_01_avoid"
const THICK := &"god_earth_thick"


static func _chip(p: Control, cid: StringName) -> Button:
	return p.find_child("Avoid_" + String(cid), true, false) as Button


static func _gone(n: Node) -> void:
	if n != null and is_instance_valid(n):
		n.free()


static func frame_pantheon_to_pick(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-01 · 万神院选【厚实】（写盘失败可重试）→ 出征固化 → 途中改偏好不追 → 真实普通选牌没有它、说明一行 → 存盘重启继续：三张不动 → 恢复默认 → 下一趟不暂避")
	UiText.lang = "zh"
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_battle_coins = true
	flow.settings.p07_encounter = true
	Formal.open_temple(flow, TempLayers.EARTH)
	t.check(flow.earth_avoid_open(), "候选开关开、大地神殿开：大地页给「下次暂避」")
	var p := F._panel(flow, root)
	var row := p.find_child("EarthAvoid", true, false)
	t.not_null(row, "大地页有「下次暂避」一块")
	t.not_null(p.find_child("EarthPrefs", true, false), "和「推荐分担」放在同一行（并列）")
	var thick := _chip(p, THICK)
	t.check(thick != null and not thick.disabled, "【厚实】可点")
	var compress := _chip(p, &"god_earth_compress")
	t.check(compress != null and compress.disabled and compress.tooltip_text.contains("提炼"), "【压缩】灰着，写明【提炼】还要先拿到它")
	t.check(thick != null and thick.tooltip_text.contains(P07EarthAvoid.tx("may_change")), "停上去：牌的说明 + 「其他选项也可能变化」")
	t.eq(String((p.find_child("AvoidState", true, false) as Label).text), P07EarthAvoid.tx("next_none"), "默认：下次出发不暂避")
	# 写盘失败
	flow.newer_slot = 1     # 更新版本的存档只读 = 写不成
	t.eq(p.set_avoid(THICK), "save_failed", "写盘失败")
	t.eq(flow.meta.earth_avoid, {}, "账号不变")
	t.eq(String((p.find_child("AvoidState", true, false) as Label).text), P07EarthAvoid.tx("save_failed"), "写明没能保存")
	var again := p.find_child("AvoidRetry", true, false) as Button
	t.not_null(again, "给【重试】")
	flow.newer_slot = 0
	if again != null:
		again.pressed.emit()
	t.eq(flow.meta.earth_avoid, {"earth": ["god_earth_thick"]}, "重试：写成")
	t.eq(MetaSave.read(flow.items, flow.meta_path).earth_avoid, {"earth": ["god_earth_thick"]}, "盘上也是【厚实】")
	t.check(_chip(p, THICK).button_pressed, "【厚实】按下")
	t.check(String((p.find_child("AvoidState", true, false) as Label).text).begins_with(P07EarthAvoid.tx("next") % P07EarthAvoid.card_name(flow.buff_defs, THICK)), "写明下次出发尽量避开【厚实】")
	_gone(p)
	# 出征
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, TempLayers.EARTH)
	t.not_null(run, "奉大地出征")
	if run == null:
		R._free(g)
		return
	t.eq([run.earth_avoid.get("ban", ""), run.earth_avoid.get("god", "")], ["god_earth_thick", "earth"], "出征确认：本趟复制一次")
	flow.meta.earth_avoid = {"earth": ["god_earth_ram"]}     # 途中在别处改了下一趟的偏好
	var lv := LevelModule.of(run)
	R._to_normal_pick(lv)
	var map = g.base()
	t.check(map.show_level_pick() or map.level_pick_open(), "普通选牌打开")
	var panel: LevelPickPanel = map.level_pick_panel()
	var ids := lv.offer()
	print("L1-01 实局 第 %d 级 发牌 %s 判定 %s 计数 %d" % [lv.level(), ids, run.earth_avoid.get("last", {}), lv.draws])
	t.check(not ids.has(THICK), "真实发牌：没有【厚实】")
	t.eq(String(run.earth_avoid["ban"]), "god_earth_thick", "途中改偏好：本趟不追")
	var line := P07EarthAvoid.tx("batch_applied") % P07EarthAvoid.card_name(run.buff_defs, THICK)
	t.check(panel != null and panel._note.visible and panel._note.text.contains(line), "选牌说明：本趟尽量避开【厚实】，其他选项也可能变化")
	# 存盘、重启继续
	t.check(flow.save(), "存盘")
	var shown := lv.offer_ids.duplicate()
	var disk := F._fresh(flow)
	disk.buff_defs = flow.buff_defs     # 重启后的定义表（真游戏开机时就有；_fresh 只读档）
	disk.faith_defs = flow.faith_defs
	t.check(disk.continue_run(), "重启继续")
	var back := disk.run
	t.eq(back.earth_avoid.get("ban", "") if back != null else "", "god_earth_thick", "读回来仍是出发时的【厚实】")
	t.eq(LevelModule.of(back).offer_ids if back != null else [], shown, "已发三张不动")
	t.eq(P07EarthAvoid.note(LevelModule.of(back)) if back != null else "", line, "说明还在")
	R._free(g)
	# 恢复默认 → 下一趟不暂避
	var g2 := Formal.game(root, PREFIX + "_2")
	var f2: GameFlow = g2.flow
	f2.settings.earth_trial = true
	f2.settings.p07_faith_runs = true
	f2.settings.p07_battle_coins = true
	f2.settings.p07_encounter = true
	Formal.open_temple(f2, TempLayers.EARTH)
	f2.meta.earth_avoid = {"earth": ["god_earth_thick"]}
	var p2 := F._panel(f2, root)
	var reset := p2.find_child("AvoidDefault", true, false) as Button
	t.check(reset != null and not reset.disabled, "【恢复默认】可点")
	if reset != null:
		reset.pressed.emit()
	t.eq(f2.meta.earth_avoid, {}, "恢复默认：没有偏好")
	_gone(p2)
	var r2 := Formal.depart(g2, int(R.ROUTE["seed"]), &"", -1, TempLayers.EARTH)
	t.eq(r2.earth_avoid if r2 != null else {"missing": true}, {}, "下一趟：不暂避，不写字段")
	R._free(g2)


static func frame_switch_off(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-01 · 候选开关关：大地页不显示「下次暂避」，出征不复制（账号里的偏好留着）")
	var g := Formal.game(root, PREFIX + "_off")
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = false
	flow.settings.p07_faith_runs = false
	flow.settings.p07_battle_coins = false
	flow.settings.p07_encounter = false
	Formal.open_temple(flow, TempLayers.EARTH)
	flow.meta.earth_avoid = {"earth": ["god_earth_thick"]}
	var p := F._panel(flow, root)
	t.is_null(p.find_child("EarthAvoid", true, false), "大地页不显示")
	_gone(p)
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, TempLayers.EARTH)
	t.eq(run.earth_avoid if run != null else {"missing": true}, {}, "出征不复制")
	t.eq(flow.meta.earth_avoid, {"earth": ["god_earth_thick"]}, "账号里的偏好留着")
	R._free(g)
